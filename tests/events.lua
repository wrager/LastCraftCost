local addonName, ns = ...
local frame, events, queue, onEvent, onPrice = {}, {}, {}
local refreshes, reads, price, region = 0, 0, 14000, 3
local current, timer
local starts, stops = 0, 0
function CreateFrame(kind)
    assert(kind == "Frame")
    return frame
end
function frame:SetScript(key, fn)
    assert(key == "OnEvent" and not onEvent)
    onEvent = fn
end
function frame:RegisterEvent(event)
    assert(not events[event])
    events[event] = true
end
local function fire(event, ...)
    assert(events[event], event)
    onEvent(frame, event, ...)
end
C_Timer = { After = function(delay, fn)
    assert(delay == 0)
    table.insert(queue, fn)
end }
local function tick()
    assert(#queue == 1)
    table.remove(queue, 1)()
    assert(#queue == 0)
end
function C_Timer.NewTicker(delay, fn)
    assert(delay == 0.15 and not timer)
    timer, starts = fn, starts + 1
    return { Cancel = function() timer, stops = nil, stops + 1 end }
end
function ns.RefreshTooltips()
    refreshes = refreshes + 1
end

function GetCurrentRegion() return region end
local faction = "Alliance"
function UnitFactionGroup() return faction end
function GetNormalizedRealmName() return "Beta" end
local realms = {}
function GetAutoCompleteRealms() return realms end
local attachments = 0
function ns.AttachCrafts() attachments = attachments + 1 end
function ns.AttachTooltips() error("Tooltip processor unavailable") end
local sellingReady, sellingRefreshes = false, 0
local adapter = ns.AuctionatorAdapter
function adapter.attach()
    assert(not sellingReady)
    sellingReady = true
    ns.WatchSelling()
end
function adapter.refresh()
    assert(sellingReady)
    current = ns.GetQuote(101)
    sellingRefreshes = sellingRefreshes + 1
end
local source = { API = { v1 = {
    RegisterForDBUpdate = function(caller, fn)
        assert(caller == addonName and not onPrice)
        onPrice = fn
    end,
    GetAuctionPriceByItemID = function()
        reads = reads + 1
        return price
    end,
} } }
local registered
Settings = {
    RegisterVerticalLayoutCategory = function(name) return name end,
    RegisterAddOnSetting = function(_, _, key)
        return { key = key, SetValueChangedCallback = function(_, fn) assert(fn) end }
    end,
    CreateDropdownInitializer = function(_, _, hint) return hint end,
    RegisterInitializer = function(_, control)
        if type(control) == "function" then assert(control():find(ns.Text.statusInactive, 1, true)) end
    end,
    CreateCheckboxInitializer = function(control, _, hint)
        assert(control.key == "tsmUI" and hint == ns.Text.tsmUIHint or control.key == "shiftDetails" and hint == nil)
        return {}
    end,
    RegisterAddOnCategory = function(name)
        registered = name
        error("Settings unavailable")
    end,
}
LastCostDB = { untouched = true }
local saved = LastCostDB
loadEvents(addonName, ns)
assert(events.UI_ERROR_MESSAGE, "Generic errors must reset pending auction buyouts")
assert(#queue == 0)
fire("PLAYER_LOGIN")
assert(registered == addonName and LastCostSettings.tsmUI and LastCostSettings.shiftDetails)
assert(attachments == 1 and saved.version == 1 and not ns.batches and #queue == 0,
    "Login must initialize the store and hooks before opening a market or refreshing")
assert(not saved["3:Beta Alliance"], "Login must not create a market using the fallback realm")
local availabilityChecks, available = 0, ns.TSMAdapter.isAvailable
function ns.TSMAdapter.isAvailable()
    availabilityChecks = availabilityChecks + 1
    return available()
end
fire("AUCTION_HOUSE_SHOW")
fire("ADDON_LOADED", "Blizzard_AuctionHouseUI")
assert(availabilityChecks == 0 and #queue == 0, "Pre-world auction events must wait to start the overlay and refresh")
fire("AUCTION_HOUSE_CLOSED")
realms = { "Beta", "Alpha" }
fire("PLAYER_ENTERING_WORLD")
assert(ns.batches and ns.batches == saved["3:Alpha Alliance"] and not saved["3:Beta Alliance"])
fire("AUCTION_HOUSE_SHOW")
fire("AUCTION_HOUSE_CLOSED")
fire("BAG_UPDATE_DELAYED")
fire("UNIT_SPELLCAST_SUCCEEDED", "player", "inactive", 101)
assert(attachments == 1 and ns.batches and #queue == 1)
assert(LastCostDB == saved and saved.untouched and saved.version == 1)
tick()
local standaloneRefreshes = refreshes
Auctionator = source
Auctionator.Constants = { IsForever = true }
for _, failed in ipairs({ "create", "subscribe" }) do
    Item = {}
    function Item:CreateFromItemID(id)
        if failed == "create" then error("Cannot create item") end
        return self
    end
    function Item:ContinueOnItemLoad() error("Cannot subscribe") end
    ns.WatchSelling()
    assert(onPrice == ns.ScheduleRefresh)
    onPrice = nil
end
Item = nil
fire("ADDON_LOADED", "Auctionator")
assert(not ns.IsAdapterDegraded() and onPrice == ns.ScheduleRefresh)
tick()
assert(availabilityChecks == 1, "Loading Auctionator must leave the auction house closed")
ns.TSMAdapter.isAvailable = available
assert(LastCostDB.version == 1)
assert(not current and reads == 0)
ns.SaveRecord(101, 15000, "craft", 1)
fire("BAG_UPDATE_DELAYED")
tick()
assert(current.profit == -1700 and reads == 1)
price = 15791
onPrice()
fire("ITEM_SEARCH_RESULTS_UPDATED")
fire("COMMODITY_SEARCH_RESULTS_UPDATED")
fire("AUCTION_HOUSE_AUCTION_CREATED")
fire("BAG_UPDATE_DELAYED")
tick()
assert(current.mark == "+" and reads == 2 and refreshes == standaloneRefreshes + 3)
region = 1
fire("PLAYER_ENTERING_WORLD")
tick()
assert(not current)
region, faction = 3, "Horde"
fire("PLAYER_ENTERING_WORLD")
tick()
assert(not current)
faction = "Alliance"
fire("PLAYER_ENTERING_WORLD")
tick()
assert(attachments == 1 and current.mark == "+" and reads == 3)
fire("AUCTION_HOUSE_SHOW")
fire("BAG_UPDATE_DELAYED")
tick()
assert(sellingRefreshes == refreshes - standaloneRefreshes)

local previous = refreshes
fire("MODIFIER_STATE_CHANGED", "LCTRL", 1)
assert(refreshes == previous)
fire("MODIFIER_STATE_CHANGED", "RSHIFT", 1)
fire("MODIFIER_STATE_CHANGED", "RSHIFT", 0)
fire("MODIFIER_STATE_CHANGED", "LSHIFT", 1)
fire("MODIFIER_STATE_CHANGED", "LSHIFT", 0)
assert(refreshes == previous + 4 and sellingRefreshes == previous - standaloneRefreshes and #queue == 0)

local realm = LastCostDB["3:Alpha Alliance"]
assert(realm == ns.batches)
faction = nil
fire("PLAYER_ENTERING_WORLD")
tick()
assert(not ns.batches and not current)
faction = "Alliance"
fire("PLAYER_ENTERING_WORLD")
tick()
assert(ns.batches == realm)
local blizzard = 0
AuctionHouseFrame = {}
function ns.BlizzardAdapter.refresh() blizzard = blizzard + 1 end
fire("ADDON_LOADED", "Blizzard_AuctionHouseUI")
fire("ADDON_LOADED", "Auctionator")
tick()
assert(attachments == 1 and blizzard == 1)
local reset, blizzardClosed = 0, 0
function adapter.close() reset = reset + 1 end
function ns.BlizzardAdapter.close() blizzardClosed = blizzardClosed + 1 end
fire("AUCTION_HOUSE_CLOSED")
assert(reset == 1 and blizzardClosed == 1, "Closing the auction house must clear both sale forms")
assert(not timer and starts == 0)
fire("UNIT_SPELLCAST_FAILED_QUIET", "player", "rejected", 101)
assert(#queue == 0, "Failed crafts must not refresh auction windows")

local vest = "item:8211::::::::14:1485::1:1:12722:1:28:5239:::::"
local loaded, tooltip, marker, sellingMarker = false
ns.SaveRecord(8211, 1000)
ns.SaveRecord(8212, nil)
function Auctionator.API.v1.GetAuctionPriceByItemLink(caller, link)
    assert(caller == addonName and link == vest)
    return loaded and 1200 or 900
end
function ns.RefreshTooltips() tooltip = ns.GetQuote(8211, vest) end
function ns.BlizzardAdapter.refresh() marker = ns.GetQuote(8211, vest).mark end
function adapter.refresh() sellingMarker = ns.GetQuote(8211, vest).mark end
fire("BAG_UPDATE_DELAYED")
tick()
assert(tooltip.profit == -145 and marker == "-" and sellingMarker == "-")
loaded = true
fire("MODIFIER_STATE_CHANGED", "LSHIFT", 1)
assert(tooltip.profit == 140 and marker == "-" and sellingMarker == "-" and #queue == 0)
assert(events.ITEM_DATA_LOAD_RESULT, "No item load notification to refresh stale vest markers")

local hidden = {}
function issecretvalue(value) return value == hidden end
fire("ITEM_DATA_LOAD_RESULT", 8211, false)
fire("ITEM_DATA_LOAD_RESULT", 8211, hidden)
fire("ITEM_DATA_LOAD_RESULT", hidden, true)
fire("ITEM_DATA_LOAD_RESULT", 8212, true)
fire("ITEM_DATA_LOAD_RESULT", 8213, true)
assert(#queue == 0)
fire("ITEM_DATA_LOAD_RESULT", 8211, true)
fire("ITEM_DATA_LOAD_RESULT", 8211, true)
tick()
assert(tooltip.profit == 140 and marker == "+" and sellingMarker == "+")

local failed, closed = 0, 0
local tsm = ns.TSMAdapter
function tsm.isAvailable() return true end
function tsm.open() assert(not timer) end
function tsm.tick()
    failed = failed + 1
    error("DOM layout changed")
end
function tsm.close() closed = closed + 1 end
fire("AUCTION_HOUSE_SHOW")
fire("AUCTION_HOUSE_SHOW")
tick()
local lateTick = assert(timer)
lateTick()
assert(ns.IsAdapterDegraded() and closed == 1 and not timer and stops == 1)
lateTick()
fire("AUCTION_HOUSE_CLOSED")
fire("AUCTION_HOUSE_SHOW")
tick()
assert(not timer and starts == 1 and failed == 1 and closed == 1)

function time() return 1800000000 end
function UnitClass() return "Mage", "MAGE" end
C_TradeSkillUI = { GetRecipeSchematic = function()
    return { outputItemID = 8211, quantityMin = 1, quantityMax = 1, reagentSlotSchematics = {
        { quantityRequired = 1, reagents = { { itemID = 1234 } } },
    } }
end }
price = 1300
fire("TRADE_SKILL_CRAFT_BEGIN", 101)
fire("UNIT_SPELLCAST_SUCCEEDED", "player", "after-failure", 101)
tick()
assert(ns.GetRecord(8211).cost == 1300 and tooltip.profit == -160 and marker == "-" and sellingMarker == "-")

function ns.RefreshTooltips() error("Tooltip unavailable") end
price = 1000
fire("MODIFIER_STATE_CHANGED", "LSHIFT", 0)
fire("TRADE_SKILL_CRAFT_BEGIN", 101)
fire("UNIT_SPELLCAST_SUCCEEDED", "player", "broken-tooltip", 101)
tick()
assert(marker == "+" and sellingMarker == "+", "Tooltip errors must not block sale updates")

local attempts = 0
function adapter.refresh() attempts = attempts + 1 error("Auctionator frame replaced") end
function adapter.close() error("Broken cleanup") end
fire("BAG_UPDATE_DELAYED")
tick()
ns.OnTSMUISettingChanged()
assert(ns.IsAdapterDegraded() and timer, "Resetting TSM must not reset Auctionator")
fire("BAG_UPDATE_DELAYED")
tick()
assert(attempts == 1 and failed == 1)
fire("AUCTION_HOUSE_CLOSED")
assert(not timer and stops == 2)
