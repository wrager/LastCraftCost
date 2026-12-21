local _, ns = ...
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

-- The item cells contain colored names and icons rather than item links.
-- Resolve only unambiguous names from this character's bags and active auctions.
local function ownedItems()
    local items = { names = {}, bags = {}, auctions = {}, pending = {} }
    local function add(id, source)
        id = ns.ItemID(id)
        if id then
            source[id] = true
            items.pending[id] = true
        end
    end
    for bag = Enum.BagIndex.Backpack, NUM_TOTAL_EQUIPPED_BAG_SLOTS do
        for slot = 1, C_Container.GetContainerNumSlots(bag) do
            add(C_Container.GetContainerItemID(bag, slot), items.bags)
        end
    end
    for index = 1, C_AuctionHouse.GetNumOwnedAuctions() do
        local info = ns.Readable(C_AuctionHouse.GetOwnedAuctionInfo(index))
        if info and (not canaccesstable or canaccesstable(info)) and ns.Readable(info.status) == Enum.AuctionStatus.Active then
            local key = ns.Readable(info.itemKey)
            if key and (not canaccesstable or canaccesstable(key)) then add(key.itemID, items.auctions) end
        end
    end
    return items
end

local function resolveNames()
    for id in pairs(inventory.pending) do
        local name = ns.Readable(TSM_API.GetItemName("i:" .. id))
        if name then
            inventory.pending[id] = nil
            if inventory.names[name] == nil then
                inventory.names[name] = id
            else
                inventory.names[name] = false
            end
        end
    end
end

local function itemID(text)
    local name = text and text:match("|c%x%x%x%x%x%x%x%x(.-)|r")
    if name then return inventory.names[name] end
end

local function rowItem(row, mine)
    local id
    for _, region in ipairs({ row:GetRegions() }) do
        -- My Auctions shows its left action icon only on sold rows, even with the bid column hidden.
        if mine and region:GetObjectType() == "Texture" and region.TSMSetTextureAndSize
            and region:IsShown() and region:GetPoint(1) == "LEFT" then return end
        local text = textOf(region)
        if text == "..." then return end
        if text and text:match("^|T%d+:0|t ") then
            id = itemID(text)
            local icon = tonumber(text:match("^|T(%d+)"))
            if id and select(5, C_Item.GetItemInfoInstant(id)) ~= icon then return end
        end
    end
    return id
end

local function markRows(header, current, quotes)
    local cells = header.cells
    if not cells.item then return end
    local bags = cells.selected and cells.operation and cells.group
    local mine = cells.currentBid and cells.timeLeft and cells.stackSize
    local log = cells.index and cells.buyout and cells.operation and cells.info
    if not (bags or mine or log) then return end
    -- ScrollTable puts the header and vertical scroll frame under the same parent.
    for _, scroll in ipairs({ header:GetParent():GetChildren() }) do
        if visible(scroll) and scroll:GetObjectType() == "ScrollFrame" then
            local content = scroll:GetScrollChild()
            if not content then return end
            for _, row in ipairs({ content:GetChildren() }) do
                if visible(row) and row.highlightSelected then
                    local id = rowItem(row, mine)
                    if id and (log or bags and inventory.bags[id] or mine and inventory.auctions[id]) then
                        if quotes[id] == nil then quotes[id] = ns.GetQuote(id) or false end
                        if quotes[id] then
                            ns.ShowMarker(row, quotes[id], true)
                            current[row] = true
                        end
                    end
                end
            end
        end
    end
end

local function findProduct(form)
    for _, group in ipairs({ form:GetChildren() }) do
        if visible(group) then
            for _, child in ipairs({ group:GetChildren() }) do
                if visible(child) then
                    local id = itemID(caption(child))
                    if id and inventory.bags[id] then return id end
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

local function readForm(buyoutRow, label)
    local price, editing = readRow(buyoutRow, label)
    local content = buyoutRow:GetParent()
    local form = content:GetParent()
    local quantityRows = editing and form or content
    for _, row in ipairs({ quantityRows:GetChildren() }) do
        if visible(row) then
            for _, child in ipairs({ row:GetChildren() }) do
                local text = visible(child) and caption(child)
                if text == AUCTION_HOUSE_QUANTITY_LABEL .. ":" or text == AUCTION_STACK_SIZE .. ":" then
                    local id = findProduct(form)
                    if not id then return end
                    local quantity = tonumber((readRow(row, text)))
                    if editing and quantity then
                        local limit = 5000
                        if text == AUCTION_HOUSE_QUANTITY_LABEL .. ":" then
                            local available = ns.ItemID(TSM_API.GetBagQuantity("i:" .. id))
                            limit = math.min(limit, available or 0)
                        end
                        if quantity > limit then return id end
                    end
                    local ok, buyout = pcall(TSM_API.ParseMoneyString, price or "")
                    buyout = ok and ns.ValidPrice(buyout)
                    if buyout and buyout <= MAXIMUM_BID_PRICE then return id, buyout, quantity end
                    return id
                end
            end
        end
    end
end

local function scan(frame, state)
    if frame.cells then
        markRows(frame, state.rows, state.quotes)
        return
    end
    if frame.highlightSelected then return end
    local label = caption(frame)
    if label == AUCTION_HOUSE_BUYOUT_LABEL .. ":" or label == BUYOUT .. ":" then
        local row = frame:GetParent()
        local _, editing = readRow(row, label)
        if editing or not state.editing then
            state.row, state.label, state.editing = row, label, editing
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
    local root = auctionWindow()
    if not root then
        if window then
            clearPrevious({})
            if panel then panel:Hide() end
            inventory, window = nil, nil
        end
        return
    end
    window = root
    inventory = inventory or ownedItems()
    resolveNames()
    local state = { rows = {}, quotes = {} }
    scan(root, state)
    clearPrevious(state.rows)
    if state.row then
        showSale(root, readForm(state.row, state.label))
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
        or type(TSM_API.ParseMoneyString) ~= "function" or type(TSM_API.GetBagQuantity) ~= "function" then return end
    -- Pooled fields replace their scripts on reuse. Observe only while the AH is open.
    ticker = C_Timer.NewTicker(0.15, update)
end

function ns.CloseTSM()
    if ticker then ticker:Cancel() end
    if panel then panel:Hide() end
    clearPrevious({})
    ticker, inventory, window = nil, nil, nil
end
