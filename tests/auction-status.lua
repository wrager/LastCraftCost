local addonName = ...
function GetCurrentRegion() return 3 end
function UnitFactionGroup() return "Alliance" end
function GetNormalizedRealmName() return "Alpha" end
Enum = { AuctionStatus = { Active = 0 } }
ERR_AUCTION_DATABASE_ERROR = "Auction database error"
LastCraftCostDB = { ["3:Alpha Alliance"] = { [2841] = { complete = true, cost = 248 } } }
prices["item:2841"] = 314
Auctionator.Cancelling = { Events = { UndercutScanStart = "scan", UndercutStatus = "status" } }
UISpecialFrames = {}

local function marker(row)
    local arrow = row.textures[1]
    if arrow and not arrow.hidden then return arrow.coords[3] == 1 and "+" or "-" end
    if row.labels[1] and not row.labels[1].hidden then return "=" end
    return nil
end

local function checkSession(withTSM)
    local now, queue, tickers = 1000, {}, {}
    function GetTime() return now end
    C_Timer = {
        After = function(delay, callback)
            assert(delay == 0)
            table.insert(queue, callback)
        end,
        NewTicker = function(delay, callback)
            assert(delay > 0)
            local ticker = { Cancel = function(self) tickers[self] = nil end }
            tickers[ticker] = callback
            return ticker
        end,
    }
    local function advance(seconds)
        now = now + seconds
        for _, tick in pairs(tickers) do tick() end
        while #queue > 0 do table.remove(queue, 1)() end
    end
    local onEvent, events = nil, {}
    function CreateFrame()
        return {
            SetScript = function(_, event, callback)
                assert(event == "OnEvent")
                onEvent = callback
            end,
            RegisterEvent = function(_, event) events[event] = true end,
        }
    end
    local function fire(event, ...)
        assert(events[event], event)
        onEvent(nil, event, ...)
        advance(0)
    end

    local tab, box = cancellingTab()
    AuctionatorCancellingFrame = tab
    local scan
    Auctionator.EventBus = { Register = function(_, listener) scan = listener end }
    local blizzard = form:CreateFontString()
    local rows = { form:CreateFontString(), form:CreateFontString() }
    ScrollBoxListMixin.Event.OnReleasedFrame = "release"
    blizzard.ScrollBox = {
        HasView = function() return true end,
        ForEachFrame = function(_, fn) for _, row in ipairs(rows) do fn(row) end end,
        RegisterCallback = function() end,
    }
    function blizzard:IsVisible() return not self.hidden end
    AuctionHouseFrame = { AuctionsFrame = {
        AllAuctionsList = blizzard, IsDisplayingBids = function() return false end,
    } }
    local lots = {}
    for i, row in ipairs(rows) do
        local id = 9812244700 + i
        local key = { itemID = 2841 }
        lots[i] = { auctionID = id, itemKey = key, itemLink = "item:2841", quantity = 4, buyoutAmount = 314, status = 0 }
        function row:GetRowData() return lots[i] end
        box.rows[i].rowData = { id = id, itemKey = key, itemLink = "item:2841", quantity = 4, price = 314 }
    end
    local id, owned = lots[1].auctionID, lots
    C_AuctionHouse = {
        CancelAuction = function(auctionID) assert(auctionID == id) end,
        GetNumOwnedAuctions = function() return #owned end,
        GetOwnedAuctionInfo = function(i) return owned[i] end,
    }
    C_TradeSkillUI = { CraftRecipe = function() error("Unexpected craft") end }
    local inTSM = withTSM
    TSM_API = withTSM and {
        GetCustomPriceValue = function() return 314 end,
        GetItemName = function() return "Bronze Bar" end,
        ParseMoneyString = function() return 314 end,
        IsUIVisible = function() return inTSM end,
    } or nil
    loadAddon(addonName, {})
    fire("PLAYER_LOGIN")
    fire("PLAYER_ENTERING_WORLD")
    fire("AUCTION_HOUSE_SHOW")
    scan:ReceiveEvent("status", id, true, 240)
    assert(marker(rows[1]) == "+" and marker(box.rows[1]) == "-")

    local function checkLists(expected, scanned, stage)
        blizzard:Show()
        blizzard.scripts.OnShow()
        local actual = marker(rows[1])
        assert(marker(rows[2]) == "+", stage .. ": the second Blizzard lot must stay marked")
        blizzard:Hide()
        blizzard.scripts.OnHide()
        tab.ResultsListing.shown = true
        box.callback()
        assert(marker(box.rows[2]) == "+", stage .. ": the second Auctionator lot must stay marked")
        assert(actual == expected and marker(box.rows[1]) == scanned,
            stage .. ": Blizzard " .. tostring(actual) .. ", Auctionator " .. tostring(marker(box.rows[1])))
    end
    tab.ResultsListing.shown = false
    if withTSM then blizzard:Hide() end
    C_AuctionHouse.CancelAuction(id)
    inTSM = false
    advance(0)
    checkLists(nil, nil, withTSM and "Pending from TSM" or "Pending from Blizzard without TSM")
    fire("UI_ERROR_MESSAGE", 0, ERR_AUCTION_DATABASE_ERROR)
    checkLists("+", "-", "Failed cancellation restores the market and scan prices")
    C_AuctionHouse.CancelAuction(id)
    advance(4)
    checkLists(nil, nil, "Before timeout")
    advance(1)
    assert(marker(box.rows[1]) == "-", "The visible tab must recover without another redraw")
    checkLists("+", "-", "Timed out")
    C_AuctionHouse.CancelAuction(id)
    fire("AUCTION_CANCELED", 0)
    advance(6)
    checkLists(nil, nil, "Confirmed before the owned list update")
    owned = { lots[2] }
    fire("OWNED_AUCTIONS_UPDATED")
    checkLists(nil, nil, "The old rows outlive the cancelled auction")
    fire("AUCTION_HOUSE_CLOSED")
    assert(not next(tickers))
    owned = lots
    id = id + 10
    lots[1].auctionID, box.rows[1].rowData.id = id, id
    fire("AUCTION_HOUSE_SHOW")
    checkLists("+", "+", "Reused rows show the new auction")
    scan:ReceiveEvent("status", id, true, 240)
    C_AuctionHouse.CancelAuction(id)
    fire("OWNED_AUCTIONS_UPDATED")
    checkLists(nil, nil, "A stale list update must not end the new request")
    fire("AUCTION_HOUSE_CLOSED")
    assert(not next(tickers))
    fire("AUCTION_HOUSE_SHOW")
    checkLists("+", "+", "Reopening clears the previous scan and pending request")
    fire("AUCTION_HOUSE_CLOSED")
    assert(not next(tickers))
end

checkSession(true)
checkSession(false)
