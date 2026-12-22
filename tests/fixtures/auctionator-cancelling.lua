local _, ns = ...
assert(Auctionator.DatabaseMixin and Auctionator.Database == Auctionator.DatabaseMixin, "Lost the installed price database")
function CreateFromMixins(mixin) return setmetatable({}, { __index = mixin }) end
function CreateAndInitFromMixin(mixin)
    local obj = CreateFromMixins(mixin)
    obj:Init()
    return obj
end
Auctionator.Debug = { Message = function() end }
Auctionator.Cancelling = {}
Auctionator.AH = { Events = {} }
Auctionator.Config.Options.UNDERCUT_ITEMS_AHEAD = "itemsAhead"
function Auctionator.Config.Get(key) return key == "itemsAhead" and 0 or 30 end
function Auctionator.Utilities.Slice(t, lo, hi) return { unpack(t, lo, hi) } end
loadInstalled("Auctionator/Source/Utilities/EventBusMixin.lua")
loadInstalled("Auctionator/Source/Cancelling/Events.lua")
loadInstalled("Auctionator/Source/Components/ResultsListing/Mixins/AuctionatorResultsRow.lua")
loadInstalled("Auctionator/Source_ModernAH/Tabs/ResultsListing/Mixins/CancellingListResultsRow.lua")
loadInstalled("Auctionator/Source_ModernAH/Utilities/ItemKeyString.lua")
loadInstalled("Auctionator/Source_ModernAH/Tabs/Cancelling/Mixins/UndercutScan.lua")

local tab, box = cancellingTab()
AuctionatorCancellingFrame = tab
local row = setmetatable(box.rows[1], { __index = AuctionatorCancellingListResultsRowMixin })
row.SelectedHighlight = { SetShown = function(self, value) self.shown = value end }
row.BidderHighlight = { SetShown = row.SelectedHighlight.SetShown }
function row:SetAlpha(alpha) self.alpha = alpha end
local key = { itemID = 2841, itemSuffix = 0, itemLevel = 0, battlePetSpeciesID = 0 }
row:Populate({ id = 91, itemKey = key, itemLink = "item:2841", price = 314, quantity = 14 }, 1)
Auctionator.Database:SetPrice("2841", 314)
ns.batches[2841] = { cost = 248, complete = true }
ns.RefreshSelling()
local arrow = assert(row.textures[1], "Missing indicator on the Auctionator row")
assert(not arrow.hidden and arrow.coords[3] == 1)
local scan = setmetatable({
    currentAuction = { auctionID = 91, itemKey = key },
    seenAuctionResults = {}, seenItemMinPrice = {}, undercutAuctions = {},
}, { __index = AuctionatorUndercutScanMixin })
Auctionator.EventBus:RegisterSource(scan, "scan")
scan:ProcessUndercutResult(scan.currentAuction, { [91] = 5 }, 240)
assert(not arrow.hidden and arrow.coords[3] == 0 and #scan.undercutAuctions == 1)
scan:ProcessUndercutResult(scan.currentAuction, { [91] = 0 }, 262)
assert(arrow.hidden and not row.labels[1].hidden and row.labels[1].text == "=")
assert(ns.AuctionPrice(2841, "item:2841") == 314 and row.rowData.price == 314)
