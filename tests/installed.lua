local addonName, ns = ...
local item, reagent, faction = 2841, 2840, "Alliance"
local listener
function time() return 1700000000 end
function LibStub(name)
    assert(name == "LibCBOR-1.0")
    return {}
end
function UnitFactionGroup() return faction end
function GetCurrentRegion() return 3 end
function GetNormalizedRealmName() return "Beta" end
function GetAutoCompleteRealms() return { "Beta", "Alpha" } end

Auctionator = {
    API = { v1 = {} }, Variables = {}, EventBus = {},
    Constants = { IsForever = true, SCAN_DAY_0 = 1600000000 },
    Config = { Options = {}, Get = function() return 30 end },
    IncrementalScan = { Events = { PricesProcessed = "prices" } },
    FullScan = { Events = { ScanComplete = "complete" } },
}
function Auctionator.EventBus:Register(receiver, events)
    assert(events[1] == "prices" and events[2] == "complete")
    listener = receiver
end
loadInstalled("Auctionator/Source/API/Internal.lua")
loadInstalled("Auctionator/Source/API/v1/GetAuctionPrice.lua")
loadInstalled("Auctionator/Source/API/v1/GetVendorPrice.lua")
loadInstalled("Auctionator/Source_ModernAH/Variables/Main.lua")
loadInstalled("Auctionator/Source/Database/Mixin.lua")
loadInstalled("Auctionator/Source_ModernAH/API/v1/RegisterForDBUpdate.lua")

assert(Auctionator.Variables.GetConnectedRealmRoot() == "Alpha Alliance")
assert(ns.MarketKey() == "3:" .. Auctionator.Variables.GetConnectedRealmRoot())
faction = "Horde"
assert(Auctionator.Variables.GetConnectedRealmRoot() == "Alpha Horde")
assert(ns.MarketKey() == "3:" .. Auctionator.Variables.GetConnectedRealmRoot())

AUCTIONATOR_VENDOR_PRICE_CACHE = { [tostring(reagent)] = 12000, [tostring(item)] = 100 }
Auctionator.Database = Auctionator.DatabaseMixin
local db = Auctionator.Database
db:Init({})
assert(ns.AuctionPrice(item) == nil and ns.ReagentPrice(reagent) == 12000)
db:SetPrice(tostring(reagent), 13000)
assert(ns.AuctionPrice(reagent) == 13000 and ns.ReagentPrice(reagent) == 12000)
db:SetPrice(tostring(reagent), 11000)
assert(ns.ReagentPrice(reagent) == 11000)

ns.batches = { [item] = { cost = 15000, complete = true, date = 123 } }
local quote
Auctionator.API.v1.RegisterForDBUpdate(addonName, function()
    quote = ns.GetQuote(item)
end)
db:SetPrice(tostring(item), 14000)
listener:ReceiveEvent("prices")
assert(quote.price == 14000 and quote.cost == 15000 and quote.profit == -1700)
db:SetPrice(tostring(item), 16000)
listener:ReceiveEvent("complete")
assert(quote.price == 16000 and quote.cost == 15000 and quote.profit == 200)
