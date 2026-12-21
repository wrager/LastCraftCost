local _, ns = ...

function ns.IsReadable(value)
    if issecretvalue and issecretvalue(value) then return false end
    if canaccessvalue and not canaccessvalue(value) then return false end
    return true
end

function ns.Readable(value)
    if ns.IsReadable(value) then return value end
    return nil
end

function ns.ItemID(value)
    value = ns.Readable(value)
    if type(value) == "number" and value > 0 and value < 2147483648 and value == math.floor(value) then
        return value
    end
end

function ns.VariantKey(itemID, link)
    link = ns.Readable(link)
    local item = type(link) == "string" and link:match("item:([^|]+)")
    if not item or not ns.ItemID(itemID) then return end
    local fields = {}
    for value in (item .. ":"):gmatch("([^:]*):") do
        fields[#fields + 1] = tonumber(value) or 0
    end
    if fields[1] ~= itemID then return end

    -- Fields 2-7 carry enchants, gems and the random suffix. The next five
    -- include the unique instance ID and viewer details, which can differ across copies.
    local traits = {}
    for index = 2, 7 do
        local value = fields[index] or 0
        if value ~= 0 then traits[#traits + 1] = index .. "=" .. value end
    end
    local bonuses = fields[13] or 0
    if bonuses < 0 or (bonuses > 0 and #fields < 13 + bonuses) then return end
    for index = 14, 13 + bonuses do
        if fields[index] == 0 then return end
        traits[#traits + 1] = "b" .. fields[index]
    end
    -- Match the drop level and extra stats that TradeSkillMaster keeps when comparing items.
    local offset = 14 + bonuses
    local modifiers = fields[offset] or 0
    if modifiers < 0 or (modifiers > 0 and #fields < offset + 2 * modifiers) then return end
    for index = offset + 1, offset + 2 * modifiers, 2 do
        local kind = fields[index]
        if kind == 9 or kind == 29 or kind == 30 then
            traits[#traits + 1] = "m" .. kind .. "=" .. fields[index + 1]
        end
    end
    if #traits == 0 then return tostring(itemID) end
    table.sort(traits)
    return itemID .. ":" .. table.concat(traits, ":")
end

function ns.MarkColor(mark)
    if mark == "+" then return 0.25, 1, 0.32 end
    if mark == "-" then return 1, 0.23, 0.18 end
    return 0.76, 0.76, 0.76
end

function ns.ValidPrice(value)
    value = ns.Readable(value)
    if type(value) == "number" and value > 0 and value < math.huge then return value end
end

function ns.CostAndThreshold(itemID)
    itemID = ns.ItemID(itemID)
    local batch = itemID and ns.batches and ns.batches[itemID]
    local cost = batch and batch.complete and ns.ValidPrice(batch.cost)
    if cost then return cost, math.ceil(cost * 100 / 95) end
end

function ns.SaleResult(price, cost, quantity)
    local profit = math.floor(price * quantity * 95 / 100) - cost * quantity
    return profit, profit > 0 and "+" or profit < 0 and "-" or "="
end

function ns.QuoteAt(itemID, buyout)
    local cost, threshold = ns.CostAndThreshold(itemID)
    buyout = ns.ValidPrice(buyout)
    if not cost or not buyout then return end
    local profit, mark = ns.SaleResult(buyout, cost, 1)
    return {
        cost = cost, threshold = threshold, price = buyout, profit = profit,
        mark = mark,
    }
end

function ns.GetQuote(itemID, itemLink)
    if ns.CostAndThreshold(itemID) then return ns.QuoteAt(itemID, ns.AuctionPrice(itemID, itemLink)) end
end
