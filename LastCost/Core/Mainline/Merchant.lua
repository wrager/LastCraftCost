local _, ns = ...

local PURCHASE_TTL = 5
local pendingByItem = {}
local buyAttached, buybackAttached

local function bagCount(itemID)
    if not C_Container or not C_Container.GetContainerNumSlots or not C_Container.GetContainerItemInfo
        or not Enum or not Enum.BagIndex or not Enum.BagIndex.Backpack or not NUM_TOTAL_EQUIPPED_BAG_SLOTS then return end
    local total = 0
    for bag = Enum.BagIndex.Backpack, NUM_TOTAL_EQUIPPED_BAG_SLOTS do
        for slot = 1, C_Container.GetContainerNumSlots(bag) do
            local info = C_Container.GetContainerItemInfo(bag, slot)
            if not ns.IsReadable(info) then return end
            if info then
                info = ns.ReadableTable(info)
                if not info or not ns.IsReadable(info.itemID) then return end
                if ns.ItemID(info.itemID) == itemID then
                    local count = ns.ItemID(info.stackCount)
                    if not count then return end
                    total = total + count
                end
            end
        end
    end
    return total
end

local function merchantCost(index)
    if C_MerchantFrame and C_MerchantFrame.GetItemInfo then
        local info = ns.ReadableTable(C_MerchantFrame.GetItemInfo(index))
        if info then return info.price, info.stackCount, info.hasExtendedCost, info.currencyID end
    elseif GetMerchantItemInfo then
        local _, _, price, stackCount, _, _, _, extendedCost, currencyID = GetMerchantItemInfo(index)
        return price, stackCount, extendedCost, currencyID
    end
end

local function prune(now)
    for itemID, queue in pairs(pendingByItem) do
        while queue[1] and now - queue[1].at > PURCHASE_TTL do table.remove(queue, 1) end
        if #queue == 0 then pendingByItem[itemID] = nil end
    end
end

local function captureBuy(index, quantity)
    index = ns.ItemID(index)
    if not index or not GetMerchantItemLink then return end
    local itemID = ns.LinkItemID(GetMerchantItemLink(index))
    if not itemID then return end
    local price, stackCount, extendedCost, currencyID = merchantCost(index)
    price, stackCount = ns.WholeCopper(price), ns.ItemID(stackCount)
    if not price or not stackCount or not ns.IsReadable(extendedCost) or extendedCost
        or not ns.IsReadable(currencyID) or currencyID ~= nil then return end
    if GetMerchantItemCostInfo and ns.Readable(GetMerchantItemCostInfo(index)) ~= 0 then return end
    if not ns.IsReadable(quantity) then return end
    local expected = stackCount
    if quantity ~= nil then expected = ns.ItemID(quantity) end
    if not expected then return end

    local now = GetTime()
    prune(now)
    local queue = pendingByItem[itemID]
    if not queue then
        local baseline = bagCount(itemID)
        if not baseline then return end
        queue = { baseline = baseline }
        pendingByItem[itemID] = queue
    end
    local player, class = ns.CurrentPlayer()
    queue[#queue + 1] = {
        expected = expected, unitCost = math.ceil(price / stackCount), at = now, player = player, class = class,
    }
end

local function cancelBuyback(index)
    index = ns.ItemID(index)
    if not index or not GetBuybackItemLink then return end
    local itemID = ns.LinkItemID(GetBuybackItemLink(index))
    if itemID then pendingByItem[itemID] = nil end
end

function ns.AttachMerchant()
    if not hooksecurefunc then return end
    if not buyAttached and type(BuyMerchantItem) == "function" then
        hooksecurefunc("BuyMerchantItem", captureBuy)
        buyAttached = true
    end
    if not buybackAttached and type(BuybackItem) == "function" then
        hooksecurefunc("BuybackItem", cancelBuyback)
        buybackAttached = true
    end
end

function ns.ConfirmMerchantPurchases()
    if not next(pendingByItem) then return end
    prune(GetTime())
    local confirmed
    for itemID, queue in pairs(pendingByItem) do
        local count = bagCount(itemID)
        while count and queue[1] and count >= queue.baseline + queue[1].expected do
            local entry = table.remove(queue, 1)
            -- One arrival can satisfy only one purchase's expected quantity.
            queue.baseline = queue.baseline + entry.expected
            ns.SaveRecord(itemID, entry.unitCost, "vendor", time(), entry.player, entry.class)
            confirmed = true
        end
        if #queue == 0 then pendingByItem[itemID] = nil end
    end
    return confirmed
end
