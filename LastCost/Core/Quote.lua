local _, ns = ...
local AH_FEE_DIVISOR = 20

function ns.MarkColor(mark)
    if mark == "+" then return 0.25, 1, 0.32 end
    if mark == "-" then return 1, 0.23, 0.18 end
    return 0.76, 0.76, 0.76
end

function ns.InlineMarker(mark)
    if mark == "+" then return "|TInterface\\Buttons\\UI-SortArrow:9:10:0:0:16:16:0:9:16:0:64:255:82|t" end
    if mark == "-" then return "|TInterface\\Buttons\\UI-SortArrow:9:10:0:0:16:16:0:9:0:16:255:59:46|t" end
    return "|cffc2c2c2=|r"
end

function ns.FormatProfit(amount, mark, moneyText, suffix)
    local sign = (mark == "=" or amount == 0) and "" or mark
    return sign .. moneyText(math.abs(amount)) .. (suffix and (" " .. suffix) or "")
end

function ns.CostAndThreshold(itemID)
    local _, cost = ns.GetRecord(itemID)
    if cost then return cost, ns.ValidPrice(cost + math.ceil(cost / (AH_FEE_DIVISOR - 1))) end
end

function ns.SaleResult(price, cost, quantity)
    local gross, materials = price * quantity, cost * quantity
    if not ns.ValidPrice(gross) or not ns.ValidPrice(materials) then return end
    local fee = math.ceil(gross / AH_FEE_DIVISOR)
    local profit = gross - fee - materials
    return profit, profit > 0 and "+" or profit < 0 and "-" or "=", fee
end

function ns.QuoteAt(itemID, buyout)
    local cost, threshold = ns.CostAndThreshold(itemID)
    buyout = ns.WholeCopper(buyout)
    if not cost or not buyout then return end
    local profit, mark, fee = ns.SaleResult(buyout, cost, 1)
    return {
        cost = cost, threshold = threshold, price = buyout, profit = profit,
        mark = mark, fee = fee,
    }
end

function ns.GetQuote(itemID, itemLink)
    if ns.CostAndThreshold(itemID) then return ns.QuoteAt(itemID, ns.AuctionPrice(itemID, itemLink)) end
end
