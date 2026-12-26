local addonName, ns = ...
local id, reads, price = 2841, 0, 14000
local function quote() return ns.GetQuote(id) end

assert(not quote())
ns.OpenMarket("Test")
assert(not quote())
ns.SaveRecord(id, 15000)
Auctionator = { API = { v1 = {
    GetAuctionPriceByItemID = function(caller, item)
        assert(caller == addonName and item == id)
        reads = reads + 1
        return price
    end,
} } }
for _, row in ipairs({
    { 14000, "-", -1700 }, { 15789, "-", -1 }, { 15790, "=", 0 }, { 15791, "+", 1 },
}) do
    price = row[1]
    local q = quote()
    assert(q.mark == row[2] and q.profit == row[3], price)
    assert(q.price == price and q.cost == 15000 and q.threshold == 15790)
end
ns.SaveRecord(id, 19)
price = 21
assert(quote().threshold == 20 and quote().profit == 0 and quote().mark == "=")
ns.SaveRecord(id, 20)
assert(quote().threshold == 22 and quote().profit == -1 and quote().mark == "-")
ns.SaveRecord(id, nil)
assert(not quote() and not ns.CostAndThreshold(id))
ns.SaveRecord(id, 20)
local batch = ns.GetRecord(id)

local secret = {}
issecretvalue = function(value) return value == secret end
local blocked = {}
canaccesstable = function(value) return value ~= blocked end
assert(ns.ReadableTable(batch) == batch and not ns.ReadableTable(secret) and not ns.ReadableTable(blocked))
assert(not ns.ReadableTable(42) and not ns.ReadableTable(nil))
local link = "|Hitem:2841|h[Bronze Bar]|h"
assert(ns.LinkItemID(link) == id and ns.MatchingLink(id, link) == link)
assert(not ns.MatchingLink(2840, link) and not ns.MatchingLink(nil, "bad"))
assert(not ns.LinkItemID("item:0") and not ns.LinkItemID(secret) and not ns.LinkItemID("bad"))
assert(not ns.LinkItemID("questitem:2841") and not ns.LinkItemID("item:2841abc"), "Match only complete item IDs")
assert(ns.DisplayItemName("|cff00ff00Bronze Bar|r") == "Bronze Bar")
assert(ns.DisplayItemName("|cnIQ2:Bronze Bar |A:Quality:12:12|a|r") == "Bronze Bar")
assert(ns.DisplayItemName("|cnIQ2:Bronze Bar |T:Quality:12:12|t|r") == "Bronze Bar")
assert(ns.DisplayItemName("|cnIQ2:Bronze Bar|r |cff888888x2|r") == "Bronze Bar", "Use the first colored name")
for _, prefix in ipairs({ "||c ", "|cff888888|r ", "|cff888888|T1333:0|t|r ", "||cff888888Fake||r " }) do
    assert(ns.DisplayItemName(prefix .. "|cnIQ2:Bronze Bar|r") == "Bronze Bar", prefix)
end
assert(ns.DisplayItemName("|cff00ff00Salt || Rock|r") == "Salt || Rock")
assert(not ns.DisplayItemName("|cnIQ1:|r") and not ns.DisplayItemName("Bronze Bar") and not ns.DisplayItemName(secret))
for _, bad in ipairs({ -1, 0, 1.5, "2841", 2147483648, math.huge, secret }) do
    assert(ns.GetQuote(bad) == nil)
end
local maximum = 2^53 - 1
assert(ns.WholeCopper(maximum) == maximum and ns.ValidPrice(0.07) == 0.07)
assert(not ns.WholeCopper(1e308) and not ns.ValidPrice(maximum + 1), "Prices must fit in exact copper")
for _, value in ipairs({ 0, -1, 21.5, math.huge, 0 / 0, "21", secret, 2^53 }) do
    price = value
    assert(not quote())
end
price = nil
local cost, threshold = ns.CostAndThreshold(id)
assert(not quote() and cost == 20 and threshold == 22)
price, reads = 23, 0
local q = quote()
assert(q.mark == "+" and q.profit == 1 and reads == 1)
ns.SaveRecord(id, nil)
assert(not quote())

local function copper(amount) return amount .. "c" end
assert(ns.FormatProfit(50, "+", copper, "each") == "+50c each")
assert(ns.FormatProfit(-20, "-", copper) == "-20c")
assert(ns.FormatProfit(0, "=", copper) == "0c")
assert(ns.FormatProfit(0, "+", copper) == "0c")
assert(ns.FormatProfit(50, "=", copper) == "50c")
assert(ns.InlineMarker("+") == "|TInterface\\Buttons\\UI-SortArrow:9:10:0:0:16:16:0:9:16:0:64:255:82|t")
assert(ns.InlineMarker("-") == "|TInterface\\Buttons\\UI-SortArrow:9:10:0:0:16:16:0:9:0:16:255:59:46|t")
assert(ns.InlineMarker("=") == "|cffc2c2c2=|r")

local largeProfit, largeMark = ns.SaleResult(99999999940, 94999999943, 4999)
assert(largeProfit == 0 and largeMark == "=", "Large sale at break-even returned " .. largeProfit)
assert(not ns.SaleResult(maximum, 1, 2) and not ns.SaleResult(1, maximum, 2))
ns.SaveRecord(id, maximum)
local largeCost, largeThreshold = ns.CostAndThreshold(id)
assert(largeCost == maximum and not largeThreshold, "Keep the cost when the threshold exceeds exact copper")

for _, row in ipairs({
    { 314, 1, 50, "+" }, { 314, 14, 704, "+" }, { 314, 28, 1408, "+" },
    { 262, 1, 0, "=" }, { 262, 2, 1, "+" }, { 261, 2, -1, "-" }, { 240, 1, -20, "-" },
}) do
    local profit, mark, fee = ns.SaleResult(row[1], 248, row[2])
    assert(profit == row[3] and mark == row[4])
    assert(fee == (row[1] - 248) * row[2] - profit)
end
assert(ns.QuoteAt(id, 314).fee == 16)

assert(ns.VariantKey(2841, "item:2841") == "2841")
assert(ns.VariantKey(2841, "|cnIQ1:|Hitem:2841::::::::32:1490:::::::::|h[Bronze Bar]|h|r") == "2841")
assert(not ns.VariantKey(8211, "item:8212"))
assert(not ns.VariantKey(8211, secret) and not ns.VariantKey(8211, nil))
local function variant(link) return ns.VariantKey(8211, link) end
assert(not variant("questitem:8211"))
for _, bad in ipairs({ "nan", "inf", "0x10", "1.5", "1e2" }) do
    assert(not variant("item:8211:" .. bad), "Invalid enchant " .. bad)
    assert(not variant("item:8211::::::::::::" .. bad), "Invalid bonus count " .. bad)
    assert(not variant("item:8211::::::::::::1:" .. bad), "Invalid bonus " .. bad)
    assert(not variant("item:8211::::::::::::0:" .. bad), "Invalid modifier count " .. bad)
    assert(not variant("item:8211::::::::::::0:1:" .. bad .. ":3"), "Invalid modifier type " .. bad)
    assert(not variant("item:8211::::::::::::0:1:29:" .. bad), "Invalid stat " .. bad)
end
assert(variant("item:8211:::::::viewer:::::0:1:28:unused:extra") == "8211")
local key = assert(variant("item:8211::::::-1:123:14:1485::1:2:12722:3524"))
assert(key == variant("item:8211:0:0:0:0:0:-1:456:21:1490::1:2:3524:12722"))
assert(key ~= variant("item:8211::::::-2:123:14:1485::1:2:12722:3524"))
assert(key ~= variant("item:8211::::::-1:123:14:1485::1:2:12718:3524"))
assert(not variant("item:8211::::::-1:123:14:1485::1:2:12722"))
local strength = assert(variant("item:8211::::::::::::1:12722:1:29:4"))
assert(strength ~= variant("item:8211::::::::::::1:12722:1:29:5"))
assert(strength == variant("item:8211::::::::::::1:12722:2:28:5239:29:4"))
assert(variant("item:8211::::::::::::0:1:9:20") ~= variant("item:8211::::::::::::0:1:9:21"))
assert(variant("item:8211::::::::::::0:1:30:1") ~= variant("item:8211::::::::::::0:1:30:2"))
