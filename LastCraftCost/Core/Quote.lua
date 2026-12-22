local _, ns = ...
local AH_KEEP_PERCENT = 95

function ns.MarkColor(mark)
    if mark == "+" then return 0.25, 1, 0.32 end
    if mark == "-" then return 1, 0.23, 0.18 end
    return 0.76, 0.76, 0.76
end

function ns.FormatProfit(amount, mark, moneyText, suffix)
    local sign = mark == "=" and "= " or mark
    return sign .. moneyText(math.abs(amount)) .. (suffix and (" " .. suffix) or "")
end

function ns.CostAndThreshold(itemID)
    local _, cost = ns.GetBatch(itemID)
    if cost then return cost, math.ceil(cost * 100 / AH_KEEP_PERCENT) end
end

function ns.SaleResult(price, cost, quantity)
    local profit = math.floor(price * quantity * AH_KEEP_PERCENT / 100) - cost * quantity
    return profit, profit > 0 and "+" or profit < 0 and "-" or "="
end

function ns.QuoteAt(itemID, buyout)
    local cost, threshold = ns.CostAndThreshold(itemID)
    buyout = ns.WholeCopper(buyout)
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
