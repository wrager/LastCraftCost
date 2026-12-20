local addonName, ns = ...
local frame = CreateFrame("Frame")
local queued

local function refresh()
    queued = false
    ns.RefreshTooltips()
    ns.RefreshSelling()
end

function ns.ScheduleRefresh()
    if queued then return end
    queued = true
    C_Timer.After(0, refresh)
end

local events = ns.CraftEvents

function events.PLAYER_LOGIN()
    LastCraftCostDB = LastCraftCostDB or {}
    ns.AttachCrafts()
    ns.AttachTooltips()
    ns.WatchSelling()
    Auctionator.API.v1.RegisterForDBUpdate(addonName, ns.ScheduleRefresh)
end

function events.PLAYER_ENTERING_WORLD()
    -- Auctionator groups connected realms and accounts for faction and realm rules in Forever.
    local realm = Auctionator.State.CurrentRealm or Auctionator.Variables.GetConnectedRealmRoot()
    local market = GetCurrentRegion() .. ":" .. realm
    LastCraftCostDB[market] = LastCraftCostDB[market] or {}
    ns.batches = LastCraftCostDB[market]
    ns.ScheduleRefresh()
end

function events.MODIFIER_STATE_CHANGED(key)
    if key == "LSHIFT" or key == "RSHIFT" then ns.RefreshTooltips() end
end

events.BAG_UPDATE_DELAYED = ns.ScheduleRefresh
events.AUCTION_HOUSE_SHOW = ns.ScheduleRefresh
-- Single-item searches on the Selling tab update prices without a scan notification.
events.ITEM_SEARCH_RESULTS_UPDATED = ns.ScheduleRefresh
events.COMMODITY_SEARCH_RESULTS_UPDATED = ns.ScheduleRefresh
events.AUCTION_HOUSE_AUCTION_CREATED = ns.ScheduleRefresh

frame:SetScript("OnEvent", function(_, event, ...)
    events[event](...)
end)
for event in pairs(events) do frame:RegisterEvent(event) end
