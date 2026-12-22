local addonName, ns = ...
local frame = CreateFrame("Frame")
local queued, loggedIn, inWorld, active, watchingAuctionator
local pendingSuffixes

local tsm = ns.TSM
local logHistory, posted = {}, {}
local groupsHooked, postHooked
local watchedLogs = setmetatable({}, { __mode = "k" })

local function rememberVariant(previous, item)
    local key = item.variant or tostring(item.id)
    if previous == nil or previous == key then return key end
    return false
end

local function rememberPost(location)
    if not TSM_API.IsUIVisible("AUCTION") or not location or not location:IsValid() then return end
    -- A bag update can precede both the first log read and the new owned auction.
    local link = ns.Readable(C_Item.GetItemLink(location))
    local id = type(link) == "string" and ns.ItemID(tonumber(link:match("item:(%d+)")))
    local variant = id and ns.VariantKey(id, link)
    if not variant then return end
    local item = { id = id, variant = variant, itemString = ns.TSMItemString(id, link) }
    local key = tsm.postingString(item, {})
    posted[key] = rememberVariant(posted[key], item)
end

local function resetEmptyLog(content, _, height)
    -- TSM can empty and refill the log between ticks. Scrolling only reassigns its rows.
    if height == 0 and content:IsVisible() and content:GetParent():GetHeight() > 0 then
        logHistory, posted = {}, {}
    end
end

function tsm.rememberLogItems(content)
    if not watchedLogs[content] then
        content:HookScript("OnSizeChanged", resetEmptyLog)
        watchedLogs[content] = true
    end
    if content:GetHeight() == 0 then return end
    if tsm.inventory.logged == logHistory then return end
    tsm.inventory.logged = logHistory
    -- Scrolling can bring earlier entries back after their auctions have sold.
    for name, matches in pairs(tsm.inventory.posting) do
        if not matches then
            logHistory[name] = false
        elseif logHistory[name] ~= false then
            local history = logHistory[name] or {}
            for _, item in ipairs(matches) do
                if item.atAuction or #matches == 1 or ns.SellableQuantity(item) > 0 then
                    history.variant = rememberVariant(history.variant, item)
                end
                if item.atAuction then history.auction = rememberVariant(history.auction, item) end
            end
            logHistory[name] = history
        end
    end
end

function tsm.identifiesLogItem(name, item)
    local history = logHistory[name]
    if not history then return false end
    local key = item.variant or tostring(item.id)
    local request = posted[item.postingKey]
    if request ~= nil and request ~= key then return false end
    if history.variant == key then return true end
    return item.atAuction and not item.inBags and history.auction == key
end

function ns.WatchTSM()
    if type(TSM_API.IsUIVisible) ~= "function" or type(TSM_API.GetItemName) ~= "function"
        or type(TSM_API.ParseMoneyString) ~= "function" then return end
    if not groupsHooked and type(TSM_API.RegisterGroupItemCallback) == "function" then
        TSM_API.RegisterGroupItemCallback(addonName, function() tsm.inventory = nil end)
        groupsHooked = true
    end
    if not postHooked and C_AuctionHouse and type(C_AuctionHouse.PostItem) == "function" then
        hooksecurefunc(C_AuctionHouse, "PostItem", rememberPost)
        postHooked = true
    end
    return tsm.update
end

function tsm.clearLog()
    logHistory, posted = {}, {}
end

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

local events = {}
for event, fn in pairs(ns.CraftEvents) do events[event] = fn end

local function connect()
    if not loggedIn or not ns.HasPrices() then return end
    if not active then
        active = true
        ns.InitStore()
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
    ns.OpenMarket(ns.MarketKey())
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
    ns.WatchAuctions()
    ns.ScheduleRefresh()
end

function events.AUCTION_HOUSE_CLOSED()
    ns.ResetScanPrices()
    ns.CloseAuctions()
end

events.OWNED_AUCTIONS_UPDATED = ns.ScheduleRefresh
events.AUCTION_CANCELED = ns.AuctionCancelled
function events.UI_ERROR_MESSAGE(...)
    ns.CraftEvents.UI_ERROR_MESSAGE(...)
    ns.CancelError(...)
end
-- Single-item searches on the Selling tab update prices without a scan notification.
events.ITEM_SEARCH_RESULTS_UPDATED = ns.ScheduleRefresh
events.COMMODITY_SEARCH_RESULTS_UPDATED = ns.ScheduleRefresh
events.AUCTION_HOUSE_AUCTION_CREATED = ns.ScheduleRefresh

frame:SetScript("OnEvent", function(_, event, ...)
    if not active and event ~= "PLAYER_LOGIN" and event ~= "PLAYER_ENTERING_WORLD" and event ~= "ADDON_LOADED" then return end
    events[event](...)
end)
for event in pairs(events) do frame:RegisterEvent(event) end
