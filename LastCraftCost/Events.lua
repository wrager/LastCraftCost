local addonName, ns = ...
local frame = CreateFrame("Frame")
local queued, loggedIn, inWorld, active, watchingAuctionator
local pendingSuffixes

local function refresh()
    local checkOnly = queued == "suffixes"
    queued = nil
    if pendingSuffixes and (next(pendingSuffixes.SuffixesToLabel) or next(pendingSuffixes.SuffixesExtraChecks)) then
        pendingSuffixes = nil
    elseif checkOnly then
        return
    end
    ns.RefreshTooltips()
    if watchingAuctionator then ns.RefreshSelling() end
    ns.RefreshBlizzard()
    if ns.HasTSM() then ns.RefreshTSM() end
end

function ns.ScheduleRefresh()
    if not active then return end
    if not queued then C_Timer.After(0, refresh) end
    queued = "refresh"
end

local events = ns.CraftEvents

local function connect()
    if not loggedIn or not ns.HasPrices() then return end
    if not active then
        active = true
        LastCraftCostDB = LastCraftCostDB or {}
        ns.RegisterSettings()
        ns.AttachCrafts()
        ns.AttachTooltips()
    end
    if not watchingAuctionator and ns.HasAuctionator() then
        watchingAuctionator = true
        local utilities = Auctionator.Utilities
        if utilities and utilities.SuffixesToLabel and utilities.SuffixesExtraChecks then
            pendingSuffixes = utilities
        end
        ns.WatchSelling()
        local register = Auctionator.API.v1.RegisterForDBUpdate
        if register then register(addonName, ns.ScheduleRefresh) end
    end
    if not inWorld then return end
    local market = ns.MarketKey()
    if market then LastCraftCostDB[market] = LastCraftCostDB[market] or {} end
    ns.batches = market and LastCraftCostDB[market]
    ns.ScheduleRefresh()
end

function events.PLAYER_LOGIN()
    loggedIn = true
    connect()
end

function events.ADDON_LOADED(name)
    if name == "Auctionator" or name == "TradeSkillMaster" then
        connect()
    elseif name == "Blizzard_AuctionHouseUI" then
        ns.ScheduleRefresh()
    end
end

function events.PLAYER_ENTERING_WORLD()
    inWorld = true
    connect()
end

function events.MODIFIER_STATE_CHANGED(key)
    if key == "LSHIFT" or key == "RSHIFT" then ns.RefreshTooltips() end
end

function events.ITEM_DATA_LOAD_RESULT(itemID, success)
    if not ns.Readable(success) then return end
    if ns.CostAndThreshold(itemID) then
        ns.ScheduleRefresh()
    elseif pendingSuffixes and not queued then
        -- Auctionator builds the localized suffix index from a different item.
        -- Check next frame so its load callback can run after ours.
        queued = "suffixes"
        C_Timer.After(0, refresh)
    end
end

events.BAG_UPDATE_DELAYED = ns.ScheduleRefresh
function events.AUCTION_HOUSE_SHOW()
    if ns.HasTSM() then ns.WatchTSM() end
    ns.ScheduleRefresh()
end

function events.AUCTION_HOUSE_CLOSED()
    ns.ResetScanPrices()
    if ns.HasTSM() then ns.CloseTSM() end
end

events.OWNED_AUCTIONS_UPDATED = ns.ScheduleRefresh
events.AUCTION_CANCELED = ns.TSMAuctionCancelled
events.UI_ERROR_MESSAGE = ns.TSMCancelError
-- Single-item searches on the Selling tab update prices without a scan notification.
events.ITEM_SEARCH_RESULTS_UPDATED = ns.ScheduleRefresh
events.COMMODITY_SEARCH_RESULTS_UPDATED = ns.ScheduleRefresh
events.AUCTION_HOUSE_AUCTION_CREATED = ns.ScheduleRefresh

frame:SetScript("OnEvent", function(_, event, ...)
    if not active and event ~= "PLAYER_LOGIN" and event ~= "PLAYER_ENTERING_WORLD" and event ~= "ADDON_LOADED" then return end
    events[event](...)
end)
for event in pairs(events) do frame:RegisterEvent(event) end
