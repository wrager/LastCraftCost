local _, ns = ...
local bags = {}
ns.TSMBags = bags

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
    return groups[path][key] and key or base
end

function bags.read()
    local items, groups = {}, {}
    for bag = Enum.BagIndex.Backpack, NUM_TOTAL_EQUIPPED_BAG_SLOTS do
        for slot = 1, C_Container.GetContainerNumSlots(bag) do
            local info = ns.ReadableTable(C_Container.GetContainerItemInfo(bag, slot))
            local id = info and ns.ItemID(info.itemID)
            local count = id and ns.ItemID(info.stackCount)
            local link = count and ns.MatchingLink(id, info.hyperlink)
            local variant = link and ns.VariantKey(id, link)
            if variant and ns.Readable(info.isBound) == false then
                local key, converted = ns.TSMItemString(id, link)
                local bucket = converted and key or variant
                if not items[bucket] then
                    items[bucket] = { id = id, key = key, posting = postingString(key, "i:" .. id, groups) }
                end
                table.insert(items[bucket], { bag = bag, slot = slot, count = count, variant = variant, link = link })
            end
        end
    end
    return items
end

local function sellableQuantity(item)
    if item.count then return item.count end
    local location = ItemLocation:CreateEmpty()
    item.count, item.links = 0, {}
    for _, slot in ipairs(item) do
        location:SetBagAndSlot(slot.bag, slot.slot)
        if ns.Readable(location:IsValid()) and ns.Readable(C_AuctionHouse.IsSellItemValid(location, false)) then
            item.count = item.count + slot.count
            item.links[slot.variant] = slot.link
        end
    end
    return item.count
end

function bags.resolve(inventory, name, manual, icon)
    if not name then return end
    local id, match
    for _, item in pairs(inventory) do
        local key = manual and item.key or item.posting
        item[key] = item[key] or ns.Readable(TSM_API.GetItemName(key))
        local matches = item[key] == name
        if matches and icon then
            local texture = ns.Readable(select(5, C_Item.GetItemInfoInstant(item.id)))
            if type(texture) ~= "number" then return end
            matches = texture == icon
        end
        if matches then
            if id and id ~= item.id then return end
            id = item.id
            if sellableQuantity(item) > 0 then
                if manual then
                    match = math.min(match or item.count, item.count)
                else
                    match = match == nil and item or false
                end
            end
        end
    end
    return id, match
end

function bags.quote(item)
    local result
    for _, link in pairs(item.links) do
        local quote = ns.GetQuote(item.id, link)
        if not quote or result and quote.mark ~= result.mark then return end
        result = quote
    end
    return result
end
