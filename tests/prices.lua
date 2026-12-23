local addonName, ns = ...
local region, faction = 3, "Alliance"
local realms = { "Beta", "Alpha", "Gamma" }
function GetCurrentRegion() return region end
function UnitFactionGroup(unit)
    assert(unit == "player")
    return faction, "Localized name"
end
function GetNormalizedRealmName() return "Beta" end
function GetAutoCompleteRealms() return realms end

assert(not ns.HasPrices() and not ns.HasAuctionator() and not ns.HasTSM())
assert(ns.TSMItemString(2841, "item:2841") == "i:2841")
assert(not ns.AuctionPrice(2841) and not ns.ReagentPrice(2841))
assert(ns.MarketKey() == "3:Alpha Alliance")
assert(realms[1] == "Beta")
local hidden = {}
local closed = setmetatable({}, { __index = function() error("Closed realm list") end })
function canaccesstable(value) return value ~= closed end
function issecretvalue(value) return value == hidden end
realms = closed
assert(not ns.MarketKey())
realms = { "Beta", hidden }
assert(not ns.MarketKey())
realms = { hidden, "Alpha" }
assert(not ns.MarketKey())
for _, name in ipairs({ "GetCurrentRegion", "UnitFactionGroup" }) do
    local original = _G[name]
    _G[name] = nil
    assert(not ns.MarketKey())
    _G[name] = original
end
realms = {}
assert(ns.MarketKey() == "3:Beta Alliance")
faction, region = "Horde", 1
assert(ns.MarketKey() == "1:Beta Horde")
faction = nil
assert(not ns.MarketKey())
faction, region = "Alliance", 3

local rules = { PvPRuleset = 1, RPRuleset = 2, HardcoreRuleset = 3 }
local active = {}
function RegionalUniqueNamesEnabled() return true end
assert(ns.MarketKey() == "3:Beta Alliance")
realms = { "Beta", "Alpha" }
C_GameRules = {}
assert(ns.MarketKey() == "3:Alpha Alliance")
C_GameRules.IsGameRuleActive = function(rule) return active[rule] or false end
assert(ns.MarketKey() == "3:Alpha Alliance")
Enum = { GameRule = rules }
for _, rule in pairs(rules) do
    active[rule] = hidden
    assert(not ns.MarketKey(), "Unreadable rule must not select a different market")
    active[rule] = nil
end
assert(ns.MarketKey() == "3:PvE Alliance")
active[rules.HardcoreRuleset] = true
assert(ns.MarketKey() == "3:HC Alliance")
active[rules.RPRuleset] = true
assert(ns.MarketKey() == "3:RP Alliance")
active[rules.PvPRuleset] = true
assert(ns.MarketKey() == "3:RPPvP Alliance")
active[rules.RPRuleset] = false
assert(ns.MarketKey() == "3:PvP Alliance")

local id, link = 2841, "|cnIQ1:|Hitem:2841:::::::::|h[Bronze Bar]|h|r"
local ah, vendor = { [id] = 100 }, {}
local auctionReads, tsmReads = 0, 0
local function auctionatorPrice(prices, caller, key)
    auctionReads = auctionReads + 1
    assert(caller == addonName)
    return prices[key]
end
local api = {
    GetAuctionPriceByItemID = function(...) return auctionatorPrice(ah, ...) end,
    GetAuctionPriceByItemLink = function(...) return auctionatorPrice(ah, ...) end,
    GetVendorPriceByItemID = function(...) return auctionatorPrice(vendor, ...) end,
}
Auctionator = { API = { v1 = api }, State = { CurrentRealm = "Other Horde" } }
assert(ns.MarketKey() == "3:PvP Alliance")
assert(ns.HasPrices() and ns.HasAuctionator() and not ns.HasTSM())
assert(ns.ReagentPrice(id) == 100 and ns.AuctionPrice(id) == 100)
ah[link], vendor[id] = 314, 3.5
assert(ns.AuctionPrice(id, link) == 314 and ns.ReagentPrice(id) == 3.5)
ah[link], vendor[id] = nil, nil
assert(not ns.AuctionPrice(id, link))

local swordItem = "item:2847::::::::32:1490:::::::::"
local uncolored = "|H" .. swordItem .. "|h[Copper Shortsword]|h"
local sword = "|cnIQ2:" .. uncolored .. "|r"
local tsm = {
    DBMinBuyout = { ["i:2841"] = 60, ["i:2847"] = 1100, ["i:2847::i32"] = 1200 },
    vendorBuy = { ["i:2841"] = 80 },
}
TSM_API = {
    GetCustomPriceValue = function(source, item)
        tsmReads = tsmReads + 1
        local price = tsm[source][item]
        if not price then return nil, "No price" end
        return price
    end,
    ToItemString = function(value)
        if value == link then return "i:2841" end
        if value == sword or value == swordItem then return "i:2847::i32" end
    end,
}
assert(ns.HasAuctionator() and ns.HasTSM())
ah[id], ah[link] = 21.5, 21.5
assert(ns.AuctionPrice(id) == 60 and ns.AuctionPrice(id, link) == 60, "Skip fractional buyouts before fallback")
assert(ns.ReagentPrice(id) == 60)
ah[id], ah[link], tsmReads = 100, nil, 0
assert(ns.ReagentPrice(id) == 100 and tsmReads == 0)
assert(ns.AuctionPrice(id) == 100 and tsmReads == 0)
assert(ns.AuctionPrice(id, link) == 60 and tsmReads == 1)
ah[id], vendor[id] = nil, 75
assert(ns.ReagentPrice(id) == 75 and tsmReads == 1)
assert(ns.AuctionPrice(id) == 60 and tsmReads == 2)
vendor[id] = nil
assert(ns.ReagentPrice(id) == 60 and tsmReads == 4)
ah[2840] = 220
assert(ns.ReagentPrice(2840) == 220 and tsmReads == 4)
assert(ns.AuctionPrice(2847, sword) == 1200 and ns.AuctionPrice(2847) == 1100)
assert(not ns.AuctionPrice(id, sword))
ah[swordItem] = 1300
local before = tsmReads
assert(ns.AuctionPrice(2847, uncolored) == 1300 and tsmReads == before)
local named = "|cnITEM_EPIC_COLOR:" .. uncolored .. "|r"
assert(ns.AuctionPrice(2847, named) == 1300 and tsmReads == before, "Preserve the item string for named colors")
assert(not ns.AuctionPrice(id, uncolored))
ns.OpenMarket("Test")
ns.SaveBatch(id, 75)
assert(ns.GetQuote(id).profit == -18)
ah[id] = 100
assert(ns.GetQuote(id).profit == 20)

LastCraftCostSettings = { priority = "TradeSkillMaster" }
tsm.DBMinBuyout["i:2841"] = 21.5
assert(ns.AuctionPrice(id) == 100 and ns.ReagentPrice(id) == 80)
tsm.DBMinBuyout["i:2841"] = 60
assert(ns.AuctionPrice(2847, uncolored) == 1200)
assert(ns.AuctionPrice(2847, named) == 1200)
assert(ns.GetQuote(id).profit == -18 and ns.batches[id].cost == 75)
auctionReads, tsmReads = 0, 0
ah[id], vendor[id] = 100, 10
assert(ns.AuctionPrice(id) == 60 and tsmReads == 1)
assert(ns.ReagentPrice(id) == 60 and tsmReads == 3 and auctionReads == 0)
tsm.DBMinBuyout["i:2841"] = nil
assert(ns.ReagentPrice(id) == 80 and auctionReads == 0)
assert(ns.AuctionPrice(id) == 100 and auctionReads == 1)
tsm.vendorBuy["i:2841"] = nil
assert(ns.ReagentPrice(id) == 10 and auctionReads == 3)

local secret, inaccessible = {}, {}
function issecretvalue(value) return value == secret end
function canaccessvalue(value) return value ~= inaccessible end
for _, invalid in ipairs({ 0, -1, "12", 0 / 0, math.huge, secret, inaccessible }) do
    tsm.DBMinBuyout["i:2841"], tsm.vendorBuy["i:2841"] = invalid, invalid
    assert(ns.ReagentPrice(id) == 10 and ns.AuctionPrice(id) == 100)
    assert(not ns.AuctionPrice(invalid) and not ns.ReagentPrice(invalid))
end
local getPrice = TSM_API.GetCustomPriceValue
TSM_API.GetCustomPriceValue = function(source)
    if source == "DBMinBuyout" then error("Price data unavailable") end
    return 39
end
assert(ns.ReagentPrice(id) == 39 and ns.AuctionPrice(id) == 100)
TSM_API.GetCustomPriceValue = getPrice
LastCraftCostSettings.priority = "Auctionator"
tsm.DBMinBuyout["i:2841"], tsm.vendorBuy["i:2841"] = 300, 200
api.GetAuctionPriceByItemID = function() error("Database unavailable") end
assert(ns.ReagentPrice(id) == 10 and ns.AuctionPrice(id) == 300)
vendor[id] = secret
assert(ns.ReagentPrice(id) == 200)

Auctionator = nil
assert(ns.HasPrices() and not ns.HasAuctionator() and ns.HasTSM())
assert(ns.MarketKey() == "3:PvP Alliance")
assert(ns.AuctionPrice(id) == 300 and ns.ReagentPrice(id) == 200)
assert(not ns.AuctionPrice(2840) and not ns.ReagentPrice(2840))
TSM_API, Auctionator = {}, { API = { v1 = {} } }
assert(not ns.HasPrices() and not ns.AuctionPrice(id) and not ns.ReagentPrice(id))
