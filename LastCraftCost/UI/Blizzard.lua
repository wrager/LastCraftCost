local _, ns = ...
local anchors, lists = {}, {}

local function showSale(form)
    local item = form:IsVisible() and ns.Readable(form:GetItem())
    local id = item and item:IsValid() and ns.ItemID(C_Item.GetItemID(item))
    if not id then
        ns.ShowSale(anchors[form], nil)
        return
    end
    -- GetTotalPrice can fall back to the bid when the buyout is empty.
    ns.ShowSale(anchors[form], id, form.PriceInput:GetAmount(), form:GetQuantity())
end

local function watchSale(form)
    if not form or not form.GetItem or not form.GetQuantity or not form.UpdateTotalPrice
        or not form.PriceInput or not form.PriceInput.GetAmount then return end
    if not anchors[form] then
        local anchor = CreateFrame("Frame", nil, form)
        anchor:SetSize(320, 32)
        -- The space below Post shrinks when both quantity and bid are shown.
        anchor:SetPoint("TOPLEFT", form, "TOPLEFT", 246, 39)
        anchors[form] = anchor
        form:HookScript("OnShow", showSale)
        form:HookScript("OnHide", showSale)
        -- Commodities apply the stack count after the initial post state update.
        hooksecurefunc(form, "UpdateTotalPrice", showSale)
    end
    showSale(form)
end

local function auctionQuote(data)
    data = ns.Readable(data)
    if type(data) ~= "table" or (canaccesstable and not canaccesstable(data)) then return end
    if ns.Readable(data.status) ~= Enum.AuctionStatus.Active or ns.AuctionUnavailable(data.auctionID) then return end
    local key = ns.Readable(data.itemKey)
    if key and canaccesstable and not canaccesstable(key) then return end
    local id = key and ns.ItemID(key.itemID) or ns.ItemID(data.itemID)
    if id then return ns.GetQuote(id, data.itemLink) end
end

local function clearMarker(_, row)
    ns.ShowMarker(row, nil, true)
end

local function watchAuctions(auctions)
    local list = auctions and auctions.AllAuctionsList
    local box = list and list.ScrollBox
    if not box or not box.ForEachFrame or not box.HasView or not box.RegisterCallback then return end
    if not lists[box] then
        local function refresh()
            if not box:HasView() then return end
            local visible = list:IsVisible() and not auctions:IsDisplayingBids()
            box:ForEachFrame(function(row)
                local quote = visible and auctionQuote(row:GetRowData()) or nil
                ns.ShowMarker(row, quote, true)
            end)
        end
        lists[box] = refresh
        list:HookScript("OnShow", refresh)
        list:HookScript("OnHide", refresh)
        box:RegisterCallback(ScrollBoxListMixin.Event.OnReleasedFrame, clearMarker, lists)
        box:RegisterCallback(ScrollBoxListMixin.Event.OnDataRangeChanged, refresh, lists)
    end
    if list:IsVisible() then lists[box]() end
end

function ns.RefreshBlizzard()
    local frame = AuctionHouseFrame
    if not frame then return end
    watchSale(frame.ItemSellFrame)
    watchSale(frame.CommoditiesSellFrame)
    watchAuctions(frame.AuctionsFrame)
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

function ns.ActiveLots(group, key, list, auctionCount)
    local active, cancelling = 0, 0
    for _, lot in ipairs(group.item.listings) do
        if (not group.quantity or not lot.quantity or group.quantity == lot.quantity)
            and (not group.buyout or not lot.buyout or group.buyout == lot.buyout)
            and (not group.bid or not lot.bid or group.bid == lot.bid) then
            if ns.AuctionUnavailable(lot.id) then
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
        if not previous and list.height > auctionCount * group[1]:GetHeight() + 1 then return false end
        list.matches[key] = cancelling > 0 and total or 0
    end
    -- Only cancellations from My Auctions replace the time with "...".
    -- Old rows can survive until TSM redraws after an owned auction update.
    return cancelling <= group.pending and active >= #group
end

-- The item cells contain colored names and icons rather than item links.
-- Resolve only unambiguous names from this character's bags and active auctions.
function ns.OwnedItems(postingString)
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

function ns.SellableQuantity(item)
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

function ns.SingleVariant(matches, includeAuctions)
    local result
    for _, item in ipairs(matches) do
        if (includeAuctions and item.atAuction) or ns.SellableQuantity(item) > 0 then
            if result then return end
            result = item
        end
    end
    return result
end
