local _, ns = ...

function ns.Readable(value)
    if issecretvalue and issecretvalue(value) then return nil end
    if canaccessvalue and not canaccessvalue(value) then return nil end
    return value
end

function ns.ItemID(value)
    value = ns.Readable(value)
    if type(value) == "number" and value > 0 and value < 2147483648 and value == math.floor(value) then
        return value
    end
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
