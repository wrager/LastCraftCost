local _, ns = ...
local now, player, class = 100, "Elena Smith-Alpha", "MAGE"
function GetTime() return now end
function time() return 1800000000 + now end
function GetUnitName(unit, full) assert(unit == "player" and full) return player end
function UnitClass(unit) assert(unit == "player") return "Mage", class end
function GetCurrentRegion() return 3 end
function UnitFactionGroup() return "Alliance" end
function GetNormalizedRealmName() return "Alpha" end

local addonRefresh, refreshes, blizzardRefreshes, tooltipAttachments = nil, 0, 0, 0
C_Timer = { After = function(delay, fn)
    assert(delay == 0 and not addonRefresh)
    addonRefresh = fn
end }
function ns.RefreshTooltips() refreshes = refreshes + 1 end
function ns.AttachTooltips() tooltipAttachments = tooltipAttachments + 1 end
AuctionHouseFrame = {}
function ns.BlizzardAdapter.refresh() blizzardRefreshes = blizzardRefreshes + 1 end

local function fire(event, ...)
    local before = refreshes
    assert(fireAddonEvent(event, ...), event)
    if addonRefresh then
        local fn = addonRefresh
        addonRefresh = nil
        fn()
    end
    return refreshes > before
end

local hooked = {}
function hooksecurefunc(target, method, after)
    if type(target) == "string" then target, method, after = _G, target, method end
    assert(type(target[method]) == "function" and not hooked[method], method)
    hooked[method] = true
    local original = target[method]
    target[method] = function(...)
        original(...)
        after(...)
    end
end

local auctionKinds = { AuctionWon = 1, BidPlaced = 2 }
Enum = { BagIndex = { Backpack = 0 }, AuctionHouseNotification = auctionKinds }
NUM_TOTAL_EQUIPPED_BAG_SLOTS = 4
local bags = { [0] = {}, [4] = {} }
C_Container = {
    GetContainerNumSlots = function(bag) return bags[bag] and #bags[bag] or 0 end,
    GetContainerItemInfo = function(bag, slot) return bags[bag][slot] end,
}
local function bagStack(bag, slot, itemID, stackCount)
    bags[bag][slot] = { itemID = itemID, stackCount = stackCount }
end

local item, bundle, recipe = 101, 102, 1001
local merchant = {
    { itemID = item, price = 90, stackCount = 1, costItems = 0 },
    { itemID = bundle, price = 101, stackCount = 4, hasExtendedCost = false, costItems = 0 },
}
local hidden = {}
function issecretvalue(value) return value == hidden end
function GetMerchantItemLink(index) return "item:" .. merchant[index].itemID end
function GetMerchantItemCostInfo(index) return merchant[index].costItems end
local modernMerchant = { GetItemInfo = function(index) return merchant[index] end }
C_MerchantFrame = modernMerchant
function GetMerchantItemInfo(index)
    assert(not C_MerchantFrame.GetItemInfo, "Use modern merchant data whenever the API is available")
    local info = merchant[index]
    return "Test Item", 1, info.price, info.stackCount, -1, true, true, info.hasExtendedCost, info.currencyID
end
function GetBuybackItemLink() return "item:" .. item end
function BuyMerchantItem() end
function BuybackItem() end

local tiers, searchResults, bidResults, auctionDetails = {}, {}, {}, {}
C_AuctionHouse = {
    StartCommoditiesPurchase = function() end,
    ConfirmCommoditiesPurchase = function() end,
    CancelCommoditiesPurchase = function() end,
    GetNumCommoditySearchResults = function(id) assert(id == item) return #tiers end,
    GetCommoditySearchResultInfo = function(id, index) assert(id == item) return tiers[index] end,
    GetNumItemSearchResults = function(key) assert(key.itemID == item) return #searchResults end,
    GetItemSearchResultInfo = function(key, index) assert(key.itemID == item) return searchResults[index] end,
    GetNumBids = function() return #bidResults end,
    GetBidInfo = function(index) return bidResults[index] end,
    GetAuctionInfoByID = function(id) return auctionDetails[id] end,
}
local ah = C_AuctionHouse

local basicReagent, chosenReagent = 211, 212
C_TradeSkillUI = {
    CraftRecipe = function() end,
    GetRecipeInfo = function(id) return id == recipe end,
    GetRecipeSchematic = function(id)
        assert(id == recipe)
        return { outputItemID = item, quantityMin = 1, quantityMax = 1, reagentSlotSchematics = {
            { required = true, dataSlotIndex = 1, quantityRequired = 1,
                reagents = { { itemID = basicReagent }, { itemID = chosenReagent } } },
        } }
    end,
}
local choices = { { itemID = chosenReagent, dataSlotIndex = 1, quantity = 1 } }
local function startCraft(guid)
    fire("TRADE_SKILL_CRAFT_BEGIN", recipe)
    fire("UNIT_SPELLCAST_START", "player", guid, recipe)
end
local function finishCraft(guid)
    return fire("UNIT_SPELLCAST_SUCCEEDED", "player", guid, recipe)
end

local function record(id, cost, source)
    local saved = assert(ns.GetRecord(id), "Missing " .. source .. " record for " .. id)
    assert(saved.cost == cost and saved.source == source, "Unexpected " .. saved.source .. " cost " .. saved.cost)
    assert(saved.date == time() and saved.player == player and saved.class == class)
    return saved
end

assert(not fire("PLAYER_LOGIN") and not ns.batches and LastCostDB.version == 1)
assert(tooltipAttachments == 1)
for _, method in ipairs({ "CraftRecipe", "BuyMerchantItem", "BuybackItem", "StartCommoditiesPurchase",
    "ConfirmCommoditiesPurchase", "CancelCommoditiesPurchase" }) do assert(hooked[method], method) end
assert(fire("PLAYER_ENTERING_WORLD"))
assert(ns.batches == LastCostDB["3:Alpha Alliance"] and not ns.HasPrices() and blizzardRefreshes == 1)
assert(tooltipAttachments == 1 and not hooked.PlaceBid)
function ah.PlaceBid() end
assert(fire("ADDON_LOADED", "Blizzard_AuctionHouseUI") and hooked.PlaceBid)
ns.AttachCrafts()
ns.AttachMerchant()
ns.AttachAuctionPurchases()

bagStack(0, 1, item, 1)
bagStack(4, 1, item, 2)
BuyMerchantItem(1)
fire("BAG_UPDATE_DELAYED")
assert(not ns.GetRecord(item))
bagStack(4, 1, item, 3)
fire("BAG_UPDATE_DELAYED")
local vendorRecord = record(item, 90, "vendor")
assert(ns.QuoteAt(item, 100).profit == 5 and not ns.GetQuote(item))

BuyMerchantItem(2)
fireAddonEvent("MERCHANT_CLOSED")
bagStack(0, 2, bundle, 3)
fire("BAG_UPDATE_DELAYED")
assert(not ns.GetRecord(bundle))
now = now + 5
bagStack(0, 2, bundle, 4)
fire("BAG_UPDATE_DELAYED")
record(bundle, 26, "vendor")

merchant[2].price = 120
BuyMerchantItem(2, 2)
bagStack(0, 2, bundle, 6)
merchant[2].price = 124
BuyMerchantItem(2, 3)
bagStack(0, 2, bundle, 9)
fire("BAG_UPDATE_DELAYED")
record(bundle, 31, "vendor")

merchant[2].price = 128
BuyMerchantItem(2, 2)
merchant[2].price = 132
BuyMerchantItem(2, 2)
bagStack(0, 2, bundle, 11)
fire("BAG_UPDATE_DELAYED")
local firstArrival = record(bundle, 32, "vendor")
fire("BAG_UPDATE_DELAYED")
assert(ns.GetRecord(bundle) == firstArrival)
now = now + 6
bagStack(0, 2, bundle, 13)
fire("BAG_UPDATE_DELAYED")
assert(ns.GetRecord(bundle) == firstArrival)

merchant[1].price = 91
BuyMerchantItem(1)
BuyMerchantItem(1)
BuyMerchantItem(2, 1)
BuybackItem(1)
bagStack(4, 1, item, 5)
bagStack(0, 2, bundle, 14)
fire("BAG_UPDATE_DELAYED")
assert(ns.GetRecord(item) == vendorRecord)
local bundleRecord = record(bundle, 33, "vendor")
BuyMerchantItem(1)
fire("BAG_UPDATE_DELAYED")
assert(ns.GetRecord(item) == vendorRecord, "Buyback must also reset the baseline for the next purchase")
bagStack(4, 1, item, 6)
fire("BAG_UPDATE_DELAYED")
vendorRecord = record(item, 91, "vendor")

for _, invalid in ipairs({
    { field = "stackCount" }, { field = "stackCount", value = 0 }, { field = "stackCount", value = 1.5 },
    { field = "stackCount", value = hidden }, { field = "price", value = 0 }, { field = "price", value = 12.5 },
    { field = "hasExtendedCost", value = true }, { field = "hasExtendedCost", value = hidden },
    { field = "currencyID", value = 42 }, { field = "currencyID", value = hidden },
    { field = "costItems" }, { field = "costItems", value = 1 }, { field = "costItems", value = hidden },
}) do
    local info, field = merchant[2], invalid.field
    local valid = info[field]
    info[field] = invalid.value
    BuyMerchantItem(2)
    info[field] = valid
    bags[0][2].stackCount = bags[0][2].stackCount + 4
    fire("BAG_UPDATE_DELAYED")
    assert(ns.GetRecord(bundle) == bundleRecord, field)
end
for _, quantity in ipairs({ 0, -1, 1.5, false, "2", hidden }) do
    BuyMerchantItem(2, quantity)
    bags[0][2].stackCount = bags[0][2].stackCount + 4
    fire("BAG_UPDATE_DELAYED")
    assert(ns.GetRecord(bundle) == bundleRecord, "Invalid non-nil quantity changed the record")
end
C_MerchantFrame = {}
merchant[2].currencyID = 12
BuyMerchantItem(2, 2)
bags[0][2].stackCount = bags[0][2].stackCount + 2
fire("BAG_UPDATE_DELAYED")
assert(ns.GetRecord(bundle) == bundleRecord, "The legacy merchant API also reports currencies")
merchant[2].currencyID, merchant[2].price = nil, 137
BuyMerchantItem(2, 2)
bags[0][2].stackCount = bags[0][2].stackCount + 2
fire("BAG_UPDATE_DELAYED")
record(bundle, 35, "vendor")
C_MerchantFrame = modernMerchant

C_TradeSkillUI.CraftRecipe(recipe, 3, choices)
startCraft("standalone-vendor")
assert(not finishCraft("standalone-vendor") and ns.GetRecord(item) == vendorRecord)

local function tier(price, quantity, owned)
    return { unitPrice = price, quantity = quantity, numOwnerItems = owned }
end
local function quoteCommodity(quantity, unitPrice, totalPrice)
    ah.StartCommoditiesPurchase(item, quantity)
    assert(not fire("COMMODITY_PRICE_UPDATED", unitPrice, totalPrice))
end
local function buyCommodity(quantity, unitPrice, totalPrice)
    quoteCommodity(quantity, unitPrice, totalPrice)
    ah.ConfirmCommoditiesPurchase(item, quantity)
    assert(fire("COMMODITY_PURCHASE_SUCCEEDED"))
end

tiers = { tier(10, 7) }
buyCommodity(3, 10, 30)
local auctionRecord = record(item, 10, "auction")
startCraft("standalone-auction")
assert(not finishCraft("standalone-auction") and ns.GetRecord(item) == auctionRecord)

tiers = { tier(9, 5, 4), tier(15, 2), tier(23, 9) }
buyCommodity(3, 9, 39)
record(item, 15, "auction")
buyCommodity(4, 9, 62)
record(item, 23, "auction")

tiers = { tier(3, 5), tier(10, 3), tier(20, 3) }
buyCommodity(4, 3, 26)
record(item, 10, "auction")
buyCommodity(4, 3, 50)
record(item, 20, "auction")
buyCommodity(4, 3, 60)
record(item, 20, "auction")
buyCommodity(4, 4, 61)
record(item, 16, "auction")
buyCommodity(4, 24, 61)
record(item, 24, "auction")
tiers = { tier(1, 10, 10), tier(2.5, 100), tier(7, 1) }
buyCommodity(4, hidden, 22)
record(item, 6, "auction")
tiers = { tier(2, 1000000000), tier(8, 1000000000) }
buyCommodity(1000000000, 2, 2000000000 + 6 * 750000000)
auctionRecord = record(item, 8, "auction")

tiers = { tier(66, 2), tier(88, 3) }
for _, cancel in ipairs({ ah.CancelCommoditiesPurchase, function() fire("COMMODITY_PRICE_UNAVAILABLE") end }) do
    quoteCommodity(3, 66, 220)
    cancel()
    ah.ConfirmCommoditiesPurchase(item, 3)
    assert(not fire("COMMODITY_PURCHASE_SUCCEEDED") and ns.GetRecord(item) == auctionRecord)
end
quoteCommodity(3, 66, 220)
ah.ConfirmCommoditiesPurchase(item, 2)
ah.ConfirmCommoditiesPurchase(bundle, 3)
assert(not fire("COMMODITY_PURCHASE_SUCCEEDED") and ns.GetRecord(item) == auctionRecord)
quoteCommodity(3, 66, 220)
ah.ConfirmCommoditiesPurchase(item, 3)
quoteCommodity(2, 66, 132)
ah.ConfirmCommoditiesPurchase(bundle, 2)
assert(not fire("COMMODITY_PURCHASE_SUCCEEDED") and ns.GetRecord(item) == auctionRecord,
    "A mismatched confirmation must clear an earlier confirmed purchase")
quoteCommodity(3, 66, 220)
now = now + 11
ah.ConfirmCommoditiesPurchase(item, 3)
assert(not fire("COMMODITY_PURCHASE_SUCCEEDED") and ns.GetRecord(item) == auctionRecord)
quoteCommodity(3, 66, 220)
ah.ConfirmCommoditiesPurchase(item, 3)
now = now + 11
assert(not fire("COMMODITY_PURCHASE_SUCCEEDED") and ns.GetRecord(item) == auctionRecord)

for _, failure in ipairs({ "COMMODITY_PURCHASE_FAILED", "AUCTION_HOUSE_CLOSED" }) do
    quoteCommodity(3, 66, 220)
    ah.ConfirmCommoditiesPurchase(item, 3)
    quoteCommodity(2, 66, 132)
    fire(failure)
    ah.ConfirmCommoditiesPurchase(item, 2)
    assert(not fire("COMMODITY_PURCHASE_SUCCEEDED") and ns.GetRecord(item) == auctionRecord, failure)
end
quoteCommodity(3, 66, 220)
ah.ConfirmCommoditiesPurchase(item, 3)
ah.CancelCommoditiesPurchase()
quoteCommodity(2, 66, 132)
fire("COMMODITY_PRICE_UNAVAILABLE")
now = now + 10
assert(fire("COMMODITY_PURCHASE_SUCCEEDED"))
auctionRecord = record(item, 88, "auction")
assert(not fire("COMMODITY_PURCHASE_SUCCEEDED") and ns.GetRecord(item) == auctionRecord)

local largeAuctionID = 4294967297
local itemKey = { itemID = item }
searchResults = { { auctionID = largeAuctionID, quantity = 12, buyoutAmount = 600 } }
fire("ITEM_SEARCH_RESULTS_UPDATED")
fire("ITEM_SEARCH_RESULTS_UPDATED", itemKey)
ah.PlaceBid(largeAuctionID, 600)
assert(not fire("AUCTION_HOUSE_PURCHASE_COMPLETED", largeAuctionID + 1) and ns.GetRecord(item) == auctionRecord)
assert(fire("AUCTION_HOUSE_PURCHASE_COMPLETED", largeAuctionID))
auctionRecord = record(item, 600, "auction")
assert(not fire("AUCTION_HOUSE_SHOW_NOTIFICATION", auctionKinds.AuctionWon) and ns.GetRecord(item) == auctionRecord)

searchResults[1] = { auctionID = 2, quantity = 3, itemKey = itemKey, buyoutAmount = 700 }
fire("ITEM_SEARCH_RESULTS_ADDED", itemKey)
ah.PlaceBid(2, 700)
assert(fire("AUCTION_HOUSE_SHOW_NOTIFICATION", auctionKinds.AuctionWon))
record(item, 700, "auction")
fire("ITEM_SEARCH_RESULTS_ADDED", { { auctionID = 3, quantity = 2, itemKey = itemKey, buyoutAmount = 800 } })
ah.PlaceBid(3, 801)
assert(fire("AUCTION_HOUSE_PURCHASE_COMPLETED", 3))
record(item, 800, "auction")

bidResults = { { auctionID = 4, itemKey = itemKey, buyoutAmount = 900 } }
fire("BIDS_UPDATED")
ah.PlaceBid(4, 900)
assert(fire("AUCTION_HOUSE_SHOW_NOTIFICATION", auctionKinds.AuctionWon))
record(item, 900, "auction")
auctionDetails[5] = { itemKey = itemKey, buyoutAmount = 1200 }
ah.PlaceBid(5, 1200)
assert(fire("AUCTION_HOUSE_PURCHASE_COMPLETED", 5))
auctionRecord = record(item, 1200, "auction")

for _, invalidID in ipairs({ 0, 2^53, 1.5, "2", hidden }) do
    fire("ITEM_SEARCH_RESULTS_ADDED", { { auctionID = invalidID, itemKey = itemKey, buyoutAmount = 1400 } })
    ah.PlaceBid(invalidID, 1400)
    assert(not fire("AUCTION_HOUSE_SHOW_NOTIFICATION", auctionKinds.AuctionWon))
end
fire("ITEM_SEARCH_RESULTS_ADDED", { { auctionID = 6, itemKey = itemKey, buyoutAmount = 0 } })
ah.PlaceBid(6, 100)
assert(not fire("AUCTION_HOUSE_PURCHASE_COMPLETED", 6))
ah.PlaceBid(4, 900)
ah.PlaceBid(4, 899)
assert(not fire("AUCTION_HOUSE_SHOW_NOTIFICATION", auctionKinds.AuctionWon))
ah.PlaceBid(4, 900)
now = now + 11
assert(not fire("AUCTION_HOUSE_PURCHASE_COMPLETED", 4))
for _, rejection in ipairs({ "AUCTION_HOUSE_SHOW_ERROR", "UI_ERROR_MESSAGE", "AUCTION_HOUSE_SHOW_NOTIFICATION",
    "AUCTION_HOUSE_CLOSED" }) do
    ah.PlaceBid(4, 900)
    fire(rejection, auctionKinds.BidPlaced)
    assert(not fire("AUCTION_HOUSE_PURCHASE_COMPLETED", 4) and ns.GetRecord(item) == auctionRecord, rejection)
end
ah.PlaceBid(4, 900)
assert(not fire("AUCTION_HOUSE_SHOW_NOTIFICATION", auctionKinds.AuctionWon), "Closing the AH clears the bid index")

local reagentPrice = 45
Auctionator = { API = { v1 = { GetAuctionPriceByItemID = function(_, id)
    if id == chosenReagent then return reagentPrice end
end } } }
fire("ADDON_LOADED", "Auctionator")
assert(ns.HasPrices() and not finishCraft("standalone-auction") and ns.GetRecord(item) == auctionRecord)
startCraft("priced-series")
ah.PlaceBid(5, 1200)
fire("UI_ERROR_MESSAGE", 1, "An unrelated action failed")
assert(finishCraft("priced-series"), "UI errors must leave the craft request and reagent choices intact")
local craftRecord = record(item, 45, "craft")
assert(not fire("AUCTION_HOUSE_PURCHASE_COMPLETED", 5) and ns.GetRecord(item) == craftRecord)

ah.PlaceBid(5, 1200)
fire("AUCTION_HOUSE_PURCHASE_COMPLETED", 5)
record(item, 1200, "auction")
reagentPrice = nil
C_TradeSkillUI.CraftRecipe(recipe, 1, choices)
startCraft("unknown-price")
assert(finishCraft("unknown-price") and not ns.GetRecord(item))
