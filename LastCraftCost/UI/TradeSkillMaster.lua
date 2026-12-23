local addonName, ns = ...
local inventory, panel, groupsHooked
local marked, current, sale = setmetatable({}, { __mode = "k" }), 0, {}

local function postingString(key, base, groups)
    if key == base or not TSM_API.GetGroupPathByItem or not TSM_API.GetGroupItems then return key end
    local ok, path = pcall(TSM_API.GetGroupPathByItem, key)
    if not ok or not path then return key end
    if not groups[path] then
        local loaded, members = pcall(TSM_API.GetGroupItems, path, false, {})
        if not loaded or not ns.ReadableTable(members) then return key end
        groups[path] = {}
        for _, member in ipairs(members) do groups[path][member] = true end
    end
    return groups[path][base] and not groups[path][key] and base or key
end

local function ownedItems()
    local items, groups = {}, {}
    for bag = Enum.BagIndex.Backpack, NUM_TOTAL_EQUIPPED_BAG_SLOTS do
        for slot = 1, C_Container.GetContainerNumSlots(bag) do
            local info = ns.ReadableTable(C_Container.GetContainerItemInfo(bag, slot))
            local id = info and ns.ItemID(info.itemID)
            local count = id and ns.ItemID(info.stackCount)
            local link = count and ns.MatchingLink(id, info.hyperlink)
            local variant = link and ns.VariantKey(id, link)
            if variant and ns.Readable(info.isBound) == false then
                if not items[variant] then
                    local key = ns.TSMItemString(id, link)
                    items[variant] = { id = id, link = link, key = key, posting = postingString(key, "i:" .. id, groups) }
                end
                table.insert(items[variant], { bag, slot, count })
            end
        end
    end
    return items
end
local function sellableQuantity(item)
    if item.count then return item.count end
    local location, count = ItemLocation:CreateEmpty(), 0
    for _, slot in ipairs(item) do
        location:SetBagAndSlot(slot[1], slot[2])
        if ns.Readable(location:IsValid()) and ns.Readable(C_AuctionHouse.IsSellItemValid(location, false)) then
            count = count + slot[3]
        end
    end
    item.count = count
    return count
end

local function resolve(name, manual)
    if not name then return end
    local id, match
    for _, item in pairs(inventory) do
        local key = manual and item.key or item.posting
        item[key] = item[key] or ns.Readable(TSM_API.GetItemName(key))
        if item[key] == name then
            if id and id ~= item.id then return end
            id = item.id
            if sellableQuantity(item) > 0 then match = manual and math.min(match or item.count, item.count) or match == nil and item or false end
        end
    end
    return id, match
end

local function visible(frame)
    return type(frame) == "table" and frame.TSMSetDebugObject and not frame:IsForbidden() and ns.Readable(frame:IsVisible())
end
local function parentOf(frame, steps)
    for i = 1, steps do
        if type(frame) ~= "table" or type(frame.GetParent) ~= "function" then return end
        frame = frame:GetParent()
    end
    return frame
end
local function visit(filter, fn, context, ...)
    for i = 1, select("#", ...) do
        local child = select(i, ...)
        if filter(child) then
            local value, extra = fn(child, context)
            if value then return value, extra end
        end
    end
end
local function eachChild(frame, fn, context)
    if type(frame) == "table" and frame.GetChildren then return visit(visible, fn, context, frame:GetChildren()) end
end
local function shownText(region) return region:GetObjectType() == "FontString" and ns.Readable(region:IsShown()) end
local function findRegionText(region, pattern)
    local text = ns.Readable(region:GetText())
    if text and text ~= "" and (not pattern or text:match(pattern)) then return text end
end
local function caption(frame, pattern) return visit(shownText, findRegionText, pattern, frame:GetRegions()) end
local function browse(child) return caption(child) == BROWSE end
local function auctionWindow()
    if not TSM_API.IsUIVisible("AUCTION") then return end
    for _, key in ipairs(UISpecialFrames) do
        local root = _G[key]
        if visible(root) and root.resizeBtn and eachChild(root, browse) then return root end
    end
end

local function clearRow(row)
    marked[row] = false
    ns.ShowMarker(row, nil, true)
end
local function markRow(row)
    if not row.highlightSelected then return end
    local text = caption(row, "^|T%d+:0|t ")
    local id, item = resolve(ns.DisplayItemName(text))
    if not item or select(5, C_Item.GetItemInfoInstant(id)) ~= tonumber(text:match("^|T(%d+)")) then return end
    if item.tick ~= current then item.tick, item.quote = current, ns.GetQuote(id, item.link) end
    if not item.quote then return end
    if marked[row] == nil then row:HookScript("OnHide", clearRow) end
    marked[row] = current
    ns.ShowMarker(row, item.quote, true)
end
local function markScroll(scroll)
    if scroll:GetObjectType() == "ScrollFrame" then eachChild(scroll:GetScrollChild(), markRow) end
end
local function markRows(header)
    local cells = header.cells
    if not (cells.selected and cells.operation and cells.group) then return end
    eachChild(parentOf(header, 1), markScroll)
end

local function input(child)
    if child:GetObjectType() == "EditBox" then return ns.Readable(child:GetText()) or "", true end
end
local function field(child, label)
    local text = caption(child)
    if text ~= label then return text end
end
local function quantityLabel(child)
    local text = caption(child)
    if text == AUCTION_HOUSE_QUANTITY_LABEL .. ":" or text == AUCTION_STACK_SIZE .. ":" then return text end
end
local function findQuantity(row, buyoutRow)
    if row ~= buyoutRow then return eachChild(row, quantityLabel), row end
end
local function scan(frame)
    if frame.cells then return markRows(frame) end
    if frame.highlightSelected then return end
    local label = caption(frame)
    if label == AUCTION_HOUSE_BUYOUT_LABEL .. ":" or label == BUYOUT .. ":" then
        local row, form = parentOf(frame, 1), parentOf(frame, 3)
        local price, editing = eachChild(row, input)
        local quantity, source = eachChild(editing and form or parentOf(row, 1), findQuantity, row)
        if form and source and (editing or not sale.editing) then
            sale.form, sale.price, sale.editing = form, price or eachChild(row, field, label), editing
            sale.manual = editing and quantity == AUCTION_HOUSE_QUANTITY_LABEL .. ":"
            sale.quantity = ns.ItemID(tonumber((eachChild(source, editing and input or field, quantity))))
        end
    end
    eachChild(frame, scan)
end
local function product(child) return resolve(ns.DisplayItemName(caption(child)), sale.manual) end
local function readForm()
    local id, item = eachChild(sale.form, eachChild, product)
    local count = sale.quantity
    if not id or not count or sale.manual and (not item or count > 5000 or count > item) then return id end
    local ok, price = pcall(TSM_API.ParseMoneyString, sale.price or "")
    if ok and ns.ValidPrice(price) and price <= MAXIMUM_BID_PRICE then return id, price, count end
    return id
end

local function showSale(root, id, price, count)
    if not ns.CostAndThreshold(id) then return panel and panel:Hide() end
    if not panel and InCombatLockdown and InCombatLockdown() then return end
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
    panel.autoWidth = true
    panel:ClearAllPoints()
    panel:SetPoint("TOPRIGHT", root, "BOTTOMRIGHT", -8, -5)
    ns.ShowSale(panel, id, price, count)
    panel:Show()
end

function ns.CanWatchTSM()
    if LastCraftCostSettings and LastCraftCostSettings.tsmUI == false then return false end
    return ns.HasTSM() and type(TSM_API.IsUIVisible) == "function" and type(TSM_API.GetItemName) == "function"
        and type(TSM_API.ParseMoneyString) == "function"
end
function ns.CloseTSM()
    inventory, sale.form = nil, nil
    if panel then panel:Hide() end
    for row, tick in pairs(marked) do if tick then clearRow(row) end end
end
function ns.TickTSM()
    local root = ns.CanWatchTSM() and auctionWindow()
    if not root then return ns.CloseTSM() end
    inventory = inventory or ownedItems()
    current, sale.form, sale.editing = current + 1, nil, nil
    scan(root)
    for row, tick in pairs(marked) do
        if tick and tick ~= current then clearRow(row) end
    end
    showSale(root, readForm())
end
local function invalidate() inventory = nil end
function ns.RefreshTSM() invalidate() ns.TickTSM() end
function ns.OpenTSM()
    if not groupsHooked and type(TSM_API.RegisterGroupItemCallback) == "function" then
        TSM_API.RegisterGroupItemCallback(addonName, invalidate)
        groupsHooked = true
    end
    ns.RefreshTSM()
end
ns.TSMAdapter = {
    name = "TradeSkillMaster", isAvailable = ns.CanWatchTSM, open = ns.OpenTSM,
    tick = ns.TickTSM, refresh = ns.RefreshTSM, close = ns.CloseTSM,
}
