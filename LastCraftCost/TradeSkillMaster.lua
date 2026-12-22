local addonName, ns = ...
local ticker, panel, window, inventory
local marked = {}

-- TSM 4.15 exposes auction visibility, but its UI callbacks only cover crafting.
-- Each application window registers its native frame in UISpecialFrames.
local function visible(frame)
    return type(frame) == "table" and frame.TSMSetDebugObject and not frame:IsForbidden() and frame:IsVisible()
end

local function textOf(region)
    if region:GetObjectType() == "FontString" and region:IsShown() then
        local text = ns.Readable(region:GetText())
        if text and text ~= "" then return text end
    end
end

local function caption(frame)
    for _, region in ipairs({ frame:GetRegions() }) do
        local text = textOf(region)
        if text then return text end
    end
end

local function auctionWindow()
    if not TSM_API.IsUIVisible("AUCTION") then return end
    for _, key in ipairs(UISpecialFrames) do
        local frame = _G[key]
        if visible(frame) and frame.resizeBtn then
            for _, child in ipairs({ frame:GetChildren() }) do
                if visible(child) and caption(child) == BROWSE then return frame end
            end
        end
    end
end

local cancelDeadlines, cancelled = {}, {}
local cancelHooked, groupsHooked
local watchedRows = setmetatable({}, { __mode = "k" })

local function watchRow(row)
    if watchedRows[row] then return end
    watchedRows[row] = true
    -- TSM hides pooled rows before reassigning them between timer updates.
    row:HookScript("OnHide", function(hidden) ns.ShowMarker(hidden, nil, true) end)
end

local function expireCancels()
    if not next(cancelDeadlines) then return end
    local now = GetTime()
    for id, deadline in pairs(cancelDeadlines) do
        if now >= deadline then
            cancelDeadlines[id] = nil
            inventory = nil
        end
    end
end

local function onlyPendingCancel()
    local id = next(cancelDeadlines)
    if id and not next(cancelDeadlines, id) then return id end
end

local function cancelStarted(auctionID)
    auctionID = ns.Readable(auctionID)
    if not ticker or type(auctionID) ~= "number" or auctionID <= 0 then return end
    -- Auctionator can request another cancellation before TSM's five-second timeout.
    cancelDeadlines[auctionID] = GetTime() + 5
    ns.RefreshTSM()
end

function ns.TSMCancelError(_, message)
    local id = onlyPendingCancel()
    if not id then return end
    message = ns.Readable(message)
    if message and (message == ERR_ITEM_NOT_FOUND or message == ERR_NOT_ENOUGH_MONEY or message == ERR_AUCTION_DATABASE_ERROR) then
        cancelDeadlines[id] = nil
        ns.RefreshTSM()
    end
end

function ns.TSMAuctionCancelled(auctionID)
    auctionID = ns.Readable(auctionID)
    if auctionID == 0 then auctionID = onlyPendingCancel() end
    if cancelDeadlines[auctionID] then
        cancelDeadlines[auctionID] = nil
        cancelled[auctionID] = true
        ns.RefreshTSM()
    end
end

local function rememberAuction(item, info)
    if not item then return end
    -- TSM displays a missing buyout as zero. A restricted value cannot distinguish rows.
    local price = ns.IsReadable(info.buyoutAmount) and (info.buyoutAmount or 0)
    item.listings = item.listings or {}
    table.insert(item.listings, {
        id = ns.Readable(info.auctionID),
        quantity = ns.Readable(info.quantity),
        buyout = price,
        bid = ns.IsReadable(info.bidAmount) and (info.bidAmount or price),
    })
end

local function columnText(row, cell)
    if not cell or not cell:IsShown() then return end
    local left = ns.Readable(cell:GetLeft())
    if not left then return end
    for _, region in ipairs({ row:GetRegions() }) do
        local text = textOf(region)
        local x = text and ns.Readable(region:GetLeft())
        if x and math.abs(x - left) < 1 then return text end
    end
end

local function columnPrice(row, cell)
    local text = columnText(row, cell)
    if not text then return end
    local ok, price = pcall(TSM_API.ParseMoneyString, text)
    if ok then return ns.Readable(price) end
end

local function groupLot(groups, item, row, cells, pending)
    local quantity = tonumber(columnText(row, cells.stackSize) or "")
    local buyout = columnPrice(row, cells.buyout)
    local bid = columnPrice(row, cells.currentBid)
    -- TSM exposes only the visible columns, not the auction ID.
    local key = table.concat({ item.variant or item.id, quantity or "", buyout or "", bid or "" }, ":")
    local group = groups[key]
    if not group then
        group = { item = item, quantity = quantity, buyout = buyout, bid = bid, pending = 0 }
        groups[key] = group
    end
    if pending then
        group.pending = group.pending + 1
    else
        table.insert(group, row)
    end
end

local function activeLots(group, key, list)
    local active, cancelling = 0, 0
    for _, lot in ipairs(group.item.listings) do
        if (not group.quantity or not lot.quantity or group.quantity == lot.quantity)
            and (not group.buyout or not lot.buyout or group.buyout == lot.buyout)
            and (not group.bid or not lot.bid or group.bid == lot.bid) then
            if cancelDeadlines[lot.id] or cancelled[lot.id] then
                cancelling = cancelling + 1
            else
                active = active + 1
            end
        end
    end
    if list and group[1] then
        -- A filtered list can still contain a cancelled row while its active twin is offscreen.
        local previous = list.matches[key]
        local total = active + cancelling
        if previous and total < previous then return false end
        if not previous and list.height > inventory.auctionCount * group[1]:GetHeight() + 1 then return false end
        list.matches[key] = cancelling > 0 and total or 0
    end
    -- Only cancellations from My Auctions replace the time with "...".
    -- Old rows can survive until TSM redraws after an owned auction update.
    return cancelling <= group.pending and active >= #group
end

local function postingString(item, groups)
    local key, base = item.itemString, "i:" .. item.id
    if key == base or not TSM_API.GetGroupPathByItem or not TSM_API.GetGroupItems then return key end
    local path = TSM_API.GetGroupPathByItem(key)
    if not path then return key end
    local members = groups[path]
    if not members then
        members = {}
        for _, member in ipairs(TSM_API.GetGroupItems(path, false, {})) do
            members[member] = true
        end
        groups[path] = members
    end
    -- TSM gives an explicit variant precedence even when its base is in the same group.
    if members[base] and not members[key] then return base end
    return key
end

-- The item cells contain colored names and icons rather than item links.
-- Resolve only unambiguous names from this character's bags and active auctions.
local function ownedItems()
    local items = { names = {}, posting = {}, pending = {} }
    local function add(id, link, source)
        id = ns.ItemID(id)
        if not id then return end
        link = ns.Readable(link)
        local variant = ns.VariantKey(id, link)
        if link and not variant then return end
        local key = variant or tostring(id)
        local item = items.pending[key]
        if not item then
            item = { id = id, link = link, variant = variant, itemString = ns.TSMItemString(id, link) }
            items.pending[key] = item
        end
        item[source] = true
        return item
    end
    for bag = Enum.BagIndex.Backpack, NUM_TOTAL_EQUIPPED_BAG_SLOTS do
        for slot = 1, C_Container.GetContainerNumSlots(bag) do
            local info = ns.Readable(C_Container.GetContainerItemInfo(bag, slot))
            if info and (not canaccesstable or canaccesstable(info)) then
                local item = add(info.itemID, info.hyperlink, "inBags")
                local count = ns.ItemID(info.stackCount)
                if item and count and ns.Readable(info.isBound) == false and ns.Readable(info.hyperlink) then
                    item.slots = item.slots or {}
                    table.insert(item.slots, { bag = bag, slot = slot, count = count })
                end
            end
        end
    end
    items.auctionCount = C_AuctionHouse.GetNumOwnedAuctions()
    for index = 1, items.auctionCount do
        local info = ns.Readable(C_AuctionHouse.GetOwnedAuctionInfo(index))
        if info and (not canaccesstable or canaccesstable(info)) and ns.Readable(info.status) == Enum.AuctionStatus.Active then
            local key = ns.Readable(info.itemKey)
            if key and (not canaccesstable or canaccesstable(key)) then
                local item = add(key.itemID, info.itemLink, "atAuction")
                rememberAuction(item, info)
            end
        end
    end
    local groups = {}
    for _, item in pairs(items.pending) do
        if item.slots or item.atAuction then item.postingString = postingString(item, groups) end
    end
    return items
end

local function indexName(index, name, item)
    local matches = index[name]
    if matches == nil then
        index[name] = { item, id = item.id, inBags = item.inBags }
    elseif matches and matches.id == item.id then
        table.insert(matches, item)
        matches.inBags = matches.inBags or item.inBags
    else
        index[name] = false
    end
end

local function resolveNames()
    for key, item in pairs(inventory.pending) do
        if not item.name then
            item.name = ns.Readable(TSM_API.GetItemName(item.itemString))
            if item.name then indexName(inventory.names, item.name, item) end
        end
        if item.postingString then
            local name = item.name
            if item.postingString ~= item.itemString then
                name = ns.Readable(TSM_API.GetItemName(item.postingString))
            end
            if name then
                indexName(inventory.posting, name, item)
                item.postingString = nil
            end
        end
        if item.name and not item.postingString then inventory.pending[key] = nil end
    end
end

local function namedItems(text, index)
    local name = text and text:match("|c%x%x%x%x%x%x%x%x(.-)|r")
    if name then return index[name] end
end

local function sellableQuantity(item)
    -- Bag updates rebuild the inventory. Validate each candidate only once per inventory.
    if item.sellable then return item.sellable end
    if not item.slots then return 0 end
    local location = ItemLocation:CreateEmpty()
    local count = 0
    for _, entry in ipairs(item.slots) do
        location:SetBagAndSlot(entry.bag, entry.slot)
        if ns.Readable(location:IsValid()) and ns.Readable(C_AuctionHouse.IsSellItemValid(location, false)) then
            count = count + entry.count
        end
    end
    item.sellable = count
    return count
end

local function singleVariant(matches, includeAuctions)
    local result
    for _, item in ipairs(matches) do
        if (includeAuctions and item.atAuction) or sellableQuantity(item) > 0 then
            if result then return end
            result = item
        end
    end
    return result
end

local function rowItem(row, mine, log)
    local item, pending
    for _, region in ipairs({ row:GetRegions() }) do
        -- My Auctions shows its left action icon only on sold rows, even with the bid column hidden.
        if mine and region:GetObjectType() == "Texture" and region.TSMSetTextureAndSize
            and region:IsShown() and region:GetPoint(1) == "LEFT" then return end
        local text = textOf(region)
        if text == "..." then pending = true end
        if text and text:match("^|T%d+:0|t ") then
            local matches = namedItems(text, mine and inventory.names or inventory.posting)
            local icon = tonumber(text:match("^|T(%d+)"))
            if not matches or select(5, C_Item.GetItemInfoInstant(matches.id)) ~= icon then return end
            if #matches == 1 then
                item = matches[1]
            elseif not mine then
                -- The posting log keeps the group name after an item leaves the bags.
                item = singleVariant(matches, log)
            end
        end
    end
    return item, pending
end

local function markRow(row, item, current, quotes)
    if quotes[item] == nil then quotes[item] = ns.GetQuote(item.id, item.link) or false end
    if not quotes[item] then return end
    watchRow(row)
    ns.ShowMarker(row, quotes[item], true)
    current[row] = true
end

local scrolledList

local function auctionList(scroll)
    -- TSM creates rows only for the viewport. The vertical slider spans the filtered list.
    local container = scroll:GetParent():GetParent():GetParent()
    for _, child in ipairs({ container:GetChildren() }) do
        if visible(child) and child:GetObjectType() == "Slider" and child:GetOrientation() == "VERTICAL" then
            local _, maximum = child:GetMinMaxValues()
            if maximum > 0 then
                local height = maximum + scroll:GetHeight()
                if not scrolledList or scrolledList.scroll ~= scroll or scrolledList.height ~= height then
                    scrolledList = { scroll = scroll, height = height, matches = {} }
                end
                return scrolledList
            end
        end
    end
    scrolledList = nil
end

local function markRows(header, current, quotes, posting)
    local cells = header.cells
    local bags = cells.selected and cells.operation and cells.group
    local mine = cells.currentBid and cells.timeLeft and cells.stackSize
    local log = posting and cells.index and cells.buyout and cells.operation and cells.info
    if not (bags or mine or log) then return end
    -- ScrollTable puts the header and vertical scroll frame under the same parent.
    for _, scroll in ipairs({ header:GetParent():GetChildren() }) do
        if visible(scroll) and scroll:GetObjectType() == "ScrollFrame" then
            local content = scroll:GetScrollChild()
            if not content then return end
            local groups = {}
            for _, row in ipairs({ content:GetChildren() }) do
                if visible(row) and row.highlightSelected then
                    local item, pending = rowItem(row, mine, log)
                    if item and (log or bags and item.inBags or mine and item.atAuction) then
                        if mine then
                            groupLot(groups, item, row, cells, pending)
                        elseif not pending then
                            markRow(row, item, current, quotes)
                        end
                    end
                end
            end
            local list = mine and auctionList(scroll)
            for key, group in pairs(groups) do
                if activeLots(group, key, list) then
                    for _, row in ipairs(group) do markRow(row, group.item, current, quotes) end
                end
            end
        end
    end
end

local function findProduct(form, index)
    for _, group in ipairs({ form:GetChildren() }) do
        if visible(group) then
            for _, child in ipairs({ group:GetChildren() }) do
                if visible(child) then
                    local matches = namedItems(caption(child), index)
                    if matches and matches.inBags then return matches end
                end
            end
        end
    end
end

local function readRow(row, label)
    local value
    for _, child in ipairs({ row:GetChildren() }) do
        if visible(child) then
            if child:GetObjectType() == "EditBox" then
                return ns.Readable(child:GetText()), true
            end
            local text = caption(child)
            if text and text ~= label then value = text end
        end
    end
    return value, false
end

local function findQuantity(buyoutRow, editing)
    local content = buyoutRow:GetParent()
    local quantityRows = editing and content:GetParent() or content
    for _, row in ipairs({ quantityRows:GetChildren() }) do
        -- The cancellation log uses the same columns as the posting log, but
        -- cancellation details put quantity and buyout on a single row.
        if row ~= buyoutRow and visible(row) then
            for _, child in ipairs({ row:GetChildren() }) do
                local text = visible(child) and caption(child)
                if text == AUCTION_HOUSE_QUANTITY_LABEL .. ":" or text == AUCTION_STACK_SIZE .. ":" then
                    return row, text
                end
            end
        end
    end
end

local function readForm(state)
    local manual = state.editing and state.quantityLabel == AUCTION_HOUSE_QUANTITY_LABEL .. ":"
    local matches = findProduct(state.form, manual and inventory.names or inventory.posting)
    if not matches then return end
    local id = matches.id
    local quantity = tonumber((readRow(state.quantityRow, state.quantityLabel)))
    if manual then
        local item = singleVariant(matches)
        if not item or not quantity or quantity > 5000 or quantity > sellableQuantity(item) then return id end
    end
    local ok, buyout = pcall(TSM_API.ParseMoneyString, state.price or "")
    buyout = ok and ns.ValidPrice(buyout)
    if buyout and buyout <= MAXIMUM_BID_PRICE then return id, buyout, quantity end
    return id
end

local function scan(frame, state)
    if frame.cells then
        if frame.cells.item then table.insert(state.headers, frame) end
        return
    end
    if frame.highlightSelected then return end
    local label = caption(frame)
    if label == AUCTION_HOUSE_BUYOUT_LABEL .. ":" or label == BUYOUT .. ":" then
        local row = frame:GetParent()
        local price, editing = readRow(row, label)
        local quantityRow, quantityLabel = findQuantity(row, editing)
        if not quantityRow then return end
        if not editing then state.posting = true end
        if editing or not state.editing then
            state.form, state.price, state.editing = row:GetParent():GetParent(), price, editing
            state.quantityRow, state.quantityLabel = quantityRow, quantityLabel
        end
    end
    for _, child in ipairs({ frame:GetChildren() }) do
        if visible(child) then scan(child, state) end
    end
end

local function clearPrevious(current)
    for row in pairs(marked) do
        if not current[row] then ns.ShowMarker(row, nil, true) end
    end
    marked = current
end

local function showSale(root, id, buyout, quantity)
    if not id or not ns.CostAndThreshold(id) then
        if panel then panel:Hide() end
        return
    end
    if not panel then
        panel = CreateFrame("Frame", nil, root)
        panel:SetSize(320, 32)
        panel:SetClampedToScreen(true)
        local background = panel:CreateTexture(nil, "BACKGROUND")
        background:SetPoint("TOPLEFT", -8, 4)
        background:SetPoint("BOTTOMRIGHT", 8, -4)
        background:SetColorTexture(0.05, 0.06, 0.08, 0.96)
    end
    if panel:GetParent() ~= root then panel:SetParent(root) end
    panel:ClearAllPoints()
    panel:SetPoint("TOPRIGHT", root, "BOTTOMRIGHT", -8, -5)
    ns.ShowSale(panel, id, buyout, quantity)
    panel:Show()
end

local function update()
    expireCancels()
    local root = auctionWindow()
    if not root then
        if window then
            clearPrevious({})
            if panel then panel:Hide() end
            inventory, window = nil, nil
        end
        return
    end
    if not window then scrolledList = nil end
    window = root
    inventory = inventory or ownedItems()
    resolveNames()
    local state = { headers = {} }
    scan(root, state)
    local rows, quotes = {}, {}
    for _, header in ipairs(state.headers) do
        markRows(header, rows, quotes, state.posting)
    end
    clearPrevious(rows)
    if state.form then
        showSale(root, readForm(state))
    elseif panel then
        panel:Hide()
    end
end

function ns.RefreshTSM()
    inventory = nil
    if ticker then update() end
end

function ns.WatchTSM()
    if ticker or type(TSM_API.IsUIVisible) ~= "function" or type(TSM_API.GetItemName) ~= "function"
        or type(TSM_API.ParseMoneyString) ~= "function" then return end
    if not cancelHooked and type(C_AuctionHouse.CancelAuction) == "function" then
        hooksecurefunc(C_AuctionHouse, "CancelAuction", cancelStarted)
        cancelHooked = true
    end
    if not groupsHooked and type(TSM_API.RegisterGroupItemCallback) == "function" then
        TSM_API.RegisterGroupItemCallback(addonName, function() inventory = nil end)
        groupsHooked = true
    end
    -- Pooled fields replace their scripts on reuse. Observe only while the AH is open.
    ticker = C_Timer.NewTicker(0.15, update)
end

function ns.CloseTSM()
    if ticker then ticker:Cancel() end
    if panel then panel:Hide() end
    clearPrevious({})
    cancelDeadlines, cancelled = {}, {}
    ticker, inventory, window = nil, nil, nil
end
