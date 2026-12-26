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
local connected = true
function GetAutoCompleteRealms() return connected and { "Beta", "Alpha" } or {} end

Auctionator = {
    API = { v1 = {} }, Variables = {}, EventBus = {},
    Constants = { IsForever = true, IsRetail = true, SCAN_DAY_0 = 1600000000 },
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

local function checkMarket(realm)
    local root = Auctionator.Variables.GetConnectedRealmRoot()
    assert(root == realm .. " " .. faction)
    assert(ns.MarketKey() == "3:" .. root)
end
checkMarket("Alpha")
faction = "Horde"
checkMarket("Alpha")
connected = false
checkMarket("Beta")
connected = true
local rules = { PvPRuleset = 1, RPRuleset = 2, HardcoreRuleset = 3 }
local active = {}
Enum = { GameRule = rules }
C_GameRules = { IsGameRuleActive = function(rule) return active[rule] or false end }
function RegionalUniqueNamesEnabled() return true end
checkMarket("PvE")
active[rules.HardcoreRuleset] = true
checkMarket("HC")
active[rules.RPRuleset] = true
checkMarket("RP")
active[rules.PvPRuleset] = true
checkMarket("RPPvP")
active[rules.RPRuleset] = false
checkMarket("PvP")
RegionalUniqueNamesEnabled = nil

AUCTIONATOR_VENDOR_PRICE_CACHE = { [tostring(reagent)] = 12000, [tostring(item)] = 100 }
Auctionator.Database = Auctionator.DatabaseMixin
local db = Auctionator.Database
db:Init({})
assert(ns.AuctionPrice(item) == nil and ns.ReagentPrice(reagent) == 12000)
db:SetPrice(tostring(reagent), 13000)
assert(ns.AuctionPrice(reagent) == 13000 and ns.ReagentPrice(reagent) == 12000)
db:SetPrice(tostring(reagent), 11000)
assert(ns.ReagentPrice(reagent) == 11000)

ns.OpenMarket("Test")
ns.SaveRecord(item, 15000, "craft", 123)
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

local bear = "item:8211::::::::14:1485::1:1:12722:1:28:5239:::::"
local eagle = "item:8211::::::::14:1485::1:1:12718:1:28:5239:::::"
local names = {
    [2847] = "Copper Shortsword",
    [8211] = "Wild Leather Vest",
    [bear] = "Wild Leather Vest of the Bear",
    [eagle] = "Wild Leather Vest of the Eagle",
}
Enum = { ItemClass = { Weapon = 2, Armor = 4 }, TooltipDataType = { Item = 0 }, BagIndex = { Backpack = 0 } }
local classes = { [2847] = Enum.ItemClass.Weapon, [8211] = Enum.ItemClass.Armor }
Auctionator.Utilities = {}
loadInstalled("Auctionator/Source/Utilities/DBKeyFromLink.lua")
loadInstalled("Auctionator/Source_ModernAH/Utilities/IsEquipment.lua")
function strsplit(delimiter, text)
    assert(delimiter == ":")
    return text:match("^([^:]+):([^:]+)")
end
C_Item = {
    GetItemInfoInstant = function(link)
        local id = ns.LinkItemID(link)
        return id, nil, nil, nil, nil, classes[id]
    end,
    GetItemNameByID = function(key)
        if names[key] then return names[key] end
        if ns.LinkItemID(key) == 2847 then return names[2847] end
        local bonus = tonumber(key:match("::1:1:(%d+):"))
        local utilities = Auctionator.Utilities
        return "Sample " .. utilities.SuffixLabels[utilities.SuffixBonusIDs[bonus]]
    end,
}
local loaded, sample = false, { callbacks = {} }
Item = {}
function Item:CreateFromItemID(id)
    assert(id == 10259)
    names[id] = "Sample"
    return sample
end
function sample:ContinueOnItemLoad(callback)
    if self.loaded then callback() else table.insert(self.callbacks, callback) end
end
function Item:CreateFromItemLink() return self end
function Item:IsItemEmpty() return false end
function Item:ContinueOnItemLoad(callback)
    if loaded then callback() end
end
loadInstalled("Auctionator/Data_Forever/Suffixes.lua")
db:SetPrice("8211", 900)
db:SetPrice("gr:8211:7", 1200)

local onItem, onEvent, pending
function CreateFrame()
    return {
        SetScript = function(_, name, fn) assert(name == "OnEvent") onEvent = fn end,
        RegisterEvent = function(_, name) assert(type(name) == "string") end,
    }
end
C_Timer = { After = function(delay, fn) assert(delay == 0 and not pending) pending = fn end }
local function tick()
    local refresh = pending
    pending = nil
    if refresh then refresh() end
end
TooltipDataProcessor = { AddTooltipPostCall = function(_, callback) onItem = callback end }
function IsShiftKeyDown() return true end
function GetMoneyString(amount) return tostring(amount) end
NUM_TOTAL_EQUIPPED_BAG_SLOTS = 0
C_Container = {
    GetContainerNumSlots = function() return 2 end,
    GetContainerItemID = function() return 8211 end,
    GetContainerItemInfo = function(_, slot)
        return { itemID = 8211, stackCount = 1, hyperlink = slot == 1 and bear or eagle }
    end,
}
local tip = { values = {} }
function tip:IsForbidden() return false end
function tip:IsShown() return self.shown end
function tip:HookScript(event) assert(event == "OnTooltipCleared") end
function tip:NumLines() return #self.values end
function tip:AddDoubleLine(_, value)
    local right = createRegion()
    right:SetText(value)
    table.insert(self.values, right)
end
function tip:GetLeftLine() return createRegion() end
function tip:GetRightLine(index) return self.values[index] end
function tip:Show() self.shown = true end
local function login()
    loadEvents(addonName, ns)
    onEvent(nil, "PLAYER_LOGIN")
    onEvent(nil, "PLAYER_ENTERING_WORLD")
    tick()
    assert(not ns.IsAdapterDegraded())
end
login()
ns.SaveRecord(8211, 1000)
assert(ns.GetQuote(8211, bear).profit == -145)
loaded = true
assert(ns.GetQuote(8211, bear).profit == -145, "The vest loaded before Auctionator's suffixes")
onItem(tip, { id = 8211, hyperlink = bear })
assert(tip.values[2].text == ns.FormatPercent(-145, 1000) .. ", " .. ns.WithUnit("-145") .. " " .. ns.InlineMarker("-"))
sample.loaded = true
onEvent(nil, "ITEM_DATA_LOAD_RESULT", 10259, true)
for _, callback in ipairs(sample.callbacks) do callback() end
tick()
assert(ns.GetQuote(8211, bear).profit == 140)
assert(ns.GetQuote(8211, eagle).profit == -145)
local expected = ns.FormatPercent(140, 1000) .. ", " .. ns.WithUnit("+140") .. " " .. ns.InlineMarker("+")
assert(tip.values[2].text == expected, "Stale profit after suffixes loaded: " .. tip.values[2].text)
assert(#tip.values == 2 and tip.values[1].text == ns.WithUnit("1000"), "Shift counted a vest with a different suffix")
login()
local uncolored = setmetatable({ values = {} }, { __index = tip })
onItem(uncolored, { hyperlink = "|H" .. bear .. "|h[" .. names[bear] .. "]|h" })
assert(uncolored.values[2].text == expected, "Shift lost the variant price for an uncolored link")
assert(#uncolored.values == 2)
