local _, ns = ...
local view, tsm = ns.TSMView, {}
ns.TSM = tsm
local panel, window
local marked = {}
local watchedRows = setmetatable({}, { __mode = "k" })

local function watchRow(row)
    if watchedRows[row] then return end
    watchedRows[row] = true
    -- TSM hides pooled rows before reassigning them between timer updates.
    row:HookScript("OnHide", function(hidden) ns.ShowMarker(hidden, nil, true) end)
end

local function groupLot(groups, item, row, cells, pending)
    local quantity = tonumber(view.columnText(row, cells.stackSize) or "")
    local buyout = view.columnPrice(row, cells.buyout)
    local bid = view.columnPrice(row, cells.currentBid)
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

function tsm.postingString(item, groups)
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
    for key, item in pairs(tsm.inventory.pending) do
        if not item.name then
            item.name = ns.Readable(TSM_API.GetItemName(item.itemString))
            if item.name then indexName(tsm.inventory.names, item.name, item) end
        end
        if item.postingString then
            local name = item.name
            if item.postingString ~= item.itemString then
                name = ns.Readable(TSM_API.GetItemName(item.postingString))
            end
            if name then
                indexName(tsm.inventory.posting, name, item)
                tsm.inventory.logged = nil
                item.postingKey = item.postingString
                item.postingString = nil
            end
        end
        if item.name and not item.postingString then tsm.inventory.pending[key] = nil end
    end
end

local function namedItems(text, index)
    local name = text and text:match("|c%x%x%x%x%x%x%x%x(.-)|r")
    if name then return index[name], name end
end

local function rowItem(row, mine, log)
    local item, pending
    for _, region in ipairs({ row:GetRegions() }) do
        -- My Auctions shows its left action icon only on sold rows, even with the bid column hidden.
        if mine and region:GetObjectType() == "Texture" and region.TSMSetTextureAndSize
            and region:IsShown() and region:GetPoint(1) == "LEFT" then return end
        local text = view.textOf(region)
        if text == "..." then pending = true end
        if text and text:match("^|T%d+:0|t ") then
            local matches, name = namedItems(text, mine and tsm.inventory.names or tsm.inventory.posting)
            local icon = tonumber(text:match("^|T(%d+)"))
            if not matches or select(5, C_Item.GetItemInfoInstant(matches.id)) ~= icon then return end
            if #matches == 1 then
                item = matches[1]
            elseif not mine then
                -- The posting log keeps the group name after an item leaves the bags.
                item = ns.SingleVariant(matches, log)
            end
            if log and item and not tsm.identifiesLogItem(name, item) then return end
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

local function markRows(header, current, quotes, posting)
    local cells = header.cells
    local bags = cells.selected and cells.operation and cells.group
    local mine = cells.currentBid and cells.timeLeft and cells.stackSize
    local log = posting and cells.index and cells.buyout and cells.operation and cells.info
    if not (bags or mine or log) then return end
    -- ScrollTable puts the header and vertical scroll frame under the same parent.
    for _, scroll in ipairs({ header:GetParent():GetChildren() }) do
        if view.visible(scroll) and scroll:GetObjectType() == "ScrollFrame" then
            local content = scroll:GetScrollChild()
            if not content then return end
            if log then tsm.rememberLogItems(content) end
            local groups = {}
            for _, row in ipairs({ content:GetChildren() }) do
                if view.visible(row) and row.highlightSelected then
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
            local list = mine and view.auctionList(scroll)
            for key, group in pairs(groups) do
                if ns.ActiveLots(group, key, list, tsm.inventory.auctionCount) then
                    for _, row in ipairs(group) do markRow(row, group.item, current, quotes) end
                end
            end
        end
    end
end

local function findProduct(form, index)
    for _, group in ipairs({ form:GetChildren() }) do
        if view.visible(group) then
            for _, child in ipairs({ group:GetChildren() }) do
                if view.visible(child) then
                    local matches = namedItems(view.caption(child), index)
                    if matches and matches.inBags then return matches end
                end
            end
        end
    end
end

local function readForm(state)
    local manual = state.editing and state.quantityLabel == AUCTION_HOUSE_QUANTITY_LABEL .. ":"
    local matches = findProduct(state.form, manual and tsm.inventory.names or tsm.inventory.posting)
    if not matches then return end
    local id = matches.id
    local quantity = tonumber((view.readRow(state.quantityRow, state.quantityLabel)))
    if manual then
        local item = ns.SingleVariant(matches)
        if not item or not quantity or quantity > 5000 or quantity > ns.SellableQuantity(item) then return id end
    end
    local ok, buyout = pcall(TSM_API.ParseMoneyString, state.price or "")
    buyout = ok and ns.ValidPrice(buyout)
    if buyout and buyout <= MAXIMUM_BID_PRICE then return id, buyout, quantity end
    return id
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

function tsm.update(refresh)
    if refresh then tsm.inventory = nil end
    local root = view.auctionWindow()
    if not root then
        if window then
            clearPrevious({})
            if panel then panel:Hide() end
            tsm.inventory, window = nil, nil
        end
        return
    end
    if not window then view.scrolledList = nil end
    window = root
    tsm.inventory = tsm.inventory or ns.OwnedItems(tsm.postingString)
    resolveNames()
    local state = { headers = {} }
    view.scan(root, state)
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

function ns.CloseTSM()
    if panel then panel:Hide() end
    clearPrevious({})
    tsm.clearLog()
    tsm.inventory, window = nil, nil
end
