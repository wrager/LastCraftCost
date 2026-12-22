local addonName, ns = ...
local frame, events, queue, onEvent, onPrice = {}, {}, {}
local refreshes, reads, price, region = 0, 0, 14000, 3
local current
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
function ns.RefreshTooltips()
    refreshes = refreshes + 1
end

function GetCurrentRegion() return region end
local faction = "Alliance"
function UnitFactionGroup() return faction end
function GetNormalizedRealmName() return "Alpha" end
local attachments = 0
function ns.AttachCrafts() attachments = attachments + 1 end
local sellingReady, sellingRefreshes = false, 0
function ns.WatchSelling()
    assert(not sellingReady)
    sellingReady = true
end
function ns.RefreshSelling()
    assert(sellingReady)
    current = ns.GetQuote(101)
    sellingRefreshes = sellingRefreshes + 1
end
Auctionator = { State = { CurrentRealm = "Alpha Alliance" }, API = { v1 = {
    RegisterForDBUpdate = function(caller, fn)
        assert(caller == addonName and not onPrice)
        onPrice = fn
    end,
    GetAuctionPriceByItemID = function()
        reads = reads + 1
        return price
    end,
} } }
Auctionator.Utilities = { SuffixesToLabel = { ["of the Bear"] = 7 }, SuffixesExtraChecks = {} }
local craftErrors = 0
function ns.CraftEvents.UI_ERROR_MESSAGE() craftErrors = craftErrors + 1 end
loadEvents(addonName, ns)
assert(events.ADDON_LOADED and not ns.RefreshBags and not ns.AttachBags)
assert(not events.TRADE_SKILL_ITEM_CRAFTED_RESULT and not events.CHAT_MSG_LOOT)
assert(#queue == 0)
fire("PLAYER_LOGIN")
fire("PLAYER_ENTERING_WORLD")
tick()
assert(LastCraftCostDB.version == 1)
assert(not current and reads == 0)
ns.batches[101] = { complete = true, cost = 15000, date = 1 }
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
assert(current.mark == "+" and reads == 2 and refreshes == 3)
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
assert(sellingRefreshes == refreshes)

local previous = refreshes
fire("MODIFIER_STATE_CHANGED", "LCTRL", 1)
assert(refreshes == previous)
fire("MODIFIER_STATE_CHANGED", "RSHIFT", 1)
fire("MODIFIER_STATE_CHANGED", "RSHIFT", 0)
fire("MODIFIER_STATE_CHANGED", "LSHIFT", 1)
fire("MODIFIER_STATE_CHANGED", "LSHIFT", 0)
assert(refreshes == previous + 4 and sellingRefreshes == previous and #queue == 0)

local realm = LastCraftCostDB["3:Alpha Alliance"]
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
function ns.RefreshBlizzard() blizzard = blizzard + 1 end
fire("ADDON_LOADED", "Blizzard_AuctionHouseUI")
fire("ADDON_LOADED", "Auctionator")
tick()
assert(attachments == 1 and blizzard == 1)
local reset = 0
function ns.ResetScanPrices() reset = reset + 1 end
fire("AUCTION_HOUSE_CLOSED")
assert(reset == 1)
assert(events.AUCTION_CANCELED and events.UI_ERROR_MESSAGE)
fire("AUCTION_CANCELED", 0)
fire("UI_ERROR_MESSAGE", 1, "Unrelated error")
assert(craftErrors == 1 and #queue == 0, "The craft handler must see errors while an auction is open")

local vest = "item:8211::::::::14:1485::1:1:12722:1:28:5239:::::"
local loaded, tooltip, marker, sellingMarker = false
ns.batches[8211] = { complete = true, cost = 1000 }
ns.batches[8212] = { complete = false }
function Auctionator.API.v1.GetAuctionPriceByItemLink(caller, link)
    assert(caller == addonName and link == vest)
    return loaded and 1200 or 900
end
function ns.RefreshTooltips() tooltip = ns.GetQuote(8211, vest) end
function ns.RefreshBlizzard() marker = ns.GetQuote(8211, vest).mark end
function ns.RefreshSelling() sellingMarker = ns.GetQuote(8211, vest).mark end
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

local function loadSuffixes(beforeEvent)
    local utilities = { SuffixesToLabel = {}, SuffixesExtraChecks = {} }
    Auctionator.Utilities = utilities
    local redraws = 0
    function Auctionator.API.v1.GetAuctionPriceByItemLink(_, link)
        assert(link == vest)
        return (utilities.SuffixesToLabel["of the Bear"] or utilities.SuffixesExtraChecks[1]) and 1200 or 900
    end
    function ns.RefreshSelling()
        redraws = redraws + 1
        sellingMarker = ns.GetQuote(8211, vest).mark
    end
    events, onEvent, onPrice, sellingReady = {}, nil, nil, false
    loadEvents(addonName, ns)
    fire("PLAYER_LOGIN")
    fire("PLAYER_ENTERING_WORLD")
    tick()
    assert(tooltip.profit == -145 and marker == "-" and sellingMarker == "-")
    for id = 9001, 9020 do fire("ITEM_DATA_LOAD_RESULT", id, true) end
    if #queue > 0 then tick() end
    assert(redraws == 1, "Unrelated item loads must not redraw the auction lists")
    fire("ITEM_DATA_LOAD_RESULT", 9021, true)
    fire("ITEM_DATA_LOAD_RESULT", 8211, true)
    tick()
    assert(redraws == 2, "A deferred suffix check must not swallow the vest's own load event")

    if beforeEvent then utilities.SuffixesToLabel["of the Bear"] = 7 end
    fire("ITEM_DATA_LOAD_RESULT", 10259, true)
    if not beforeEvent then utilities.SuffixesExtraChecks[1] = 12722 end
    fire("MODIFIER_STATE_CHANGED", "LSHIFT", 1)
    assert(tooltip.profit == 140)
    if #queue > 0 then tick() end
    assert(marker == "+" and sellingMarker == "+" and redraws == 3,
        "Markers missed the loaded vest's variant price after Auctionator learned its suffix")
    fire("ITEM_DATA_LOAD_RESULT", 10259, true)
    fire("ITEM_DATA_LOAD_RESULT", 9021, true)
    assert(#queue == 0, "Stop checking after Auctionator has its suffixes")
end
loadSuffixes(true)
loadSuffixes(false)
