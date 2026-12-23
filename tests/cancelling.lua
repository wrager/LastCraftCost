local _, ns = ...
local events = { UndercutScanStart = "start", UndercutStatus = "status" }
Auctionator.Cancelling = { Events = events }
local receiver
Auctionator.EventBus = { Register = function(_, listener, names)
    assert(not receiver and #names == 2)
    receiver = listener
end }
local function emit(...) receiver:ReceiveEvent(...) end
AuctionatorCancellingFrameMixin = { OnLoad = function(self) self.loaded = true end }
AuctionatorSellingFrame = tab
function view:IsVisible() return false end
ns.AuctionatorAdapter.attach()
local frame, box = cancellingTab()
AuctionatorCancellingFrame = frame
AuctionatorCancellingFrameMixin.OnLoad(frame)
local listing = frame.ResultsListing
local a, b = unpack(box.rows)
local bronze = { id = 910, itemKey = { itemID = 2841 }, itemLink = "item:2841", quantity = 14, price = 314 }
local secondLot = { id = 4294967297, itemKey = bronze.itemKey, itemLink = bronze.itemLink, price = 350 }
local unknown = { id = 2841, itemKey = { itemID = 2000 }, price = 314 }
local function mark(row)
    local triangle, equal = row.textures[1], row.labels[1]
    if triangle and not triangle.hidden then
        assert(equal.hidden and triangle.point[1] == "LEFT")
        return triangle.coords[3] == 1 and "+" or "-"
    elseif equal and not equal.hidden then
        return equal.text
    end
end
ns.SaveBatch(2841, 248)
prices[bronze.itemLink] = 240
a.rowData, b.rowData = bronze, unknown
listing:UpdateTable()
assert(mark(a) == "-" and not mark(b), "Use the market price before the undercut scan")
ns.RefreshSelling()
ns.RefreshSelling()
Auctionator.Database:SetPrice(bronze.itemLink, 314)
assert(mark(a) == "+")
emit("start")
emit("status", nil, true, 240, 1)
emit("status", 0 / 0, true, 240, 1)
assert(not ns.IsAdapterDegraded(), "An invalid auction ID must not pause the adapter")
local hidden = bronze.id
function issecretvalue(value) return hidden ~= nil and value == hidden end
local masked = {}
hidden, listing.shown = masked, masked
local each = box.ForEachFrame
function box:ForEachFrame() error("Cannot inspect an unreadable listing") end
ns.AuctionatorAdapter.showAuctions()
box.ForEachFrame, listing.shown, hidden = each, true, bronze.id
emit("status", bronze.id, true, 240, 1)
assert(mark(a) == "+", "Ignore scan results with an unreadable auction ID")
hidden = 240
emit("status", bronze.id, true, 240, 1)
hidden = nil
box.callback()
assert(not mark(a), "An unreadable minimum must stay unavailable after a redraw")
emit("status", bronze.id, true, 240, 1)
assert(mark(a) == "-" and not mark(b))
a.rowData, b.rowData = secondLot, bronze
box.callback()
assert(mark(a) == "+" and mark(b) == "-")
emit("status", secondLot.id, false, 262, 0)
assert(mark(a) == "=" and mark(b) == "-")
assert(prices[bronze.itemLink] == 314 and bronze.price == 314)
emit("start")
assert(mark(a) == "+" and mark(b) == "+")
emit("status", bronze.id, false, nil, 0)
assert(not mark(b))
emit("status", bronze.id, true, 240, 4)
assert(mark(b) == "-")
ns.AuctionatorAdapter.close()
listing:UpdateTable()
assert(mark(b) == "+")
listing.shown = false
emit("status", bronze.id, true, 240, 1)
assert(mark(b) == "+")
listing.shown = true
listing:UpdateTable()
assert(mark(b) == "-")
emit("start")
prices[bronze.itemLink] = nil
listing:UpdateTable()
assert(not mark(a) and not mark(b))
emit("status", bronze.id, false, 314, 0)
assert(mark(b) == "+")
ns.SaveBatch(2841, nil)
ns.RefreshSelling()
assert(not mark(b))
ns.SaveBatch(2841, 248)
a.rowData, b.rowData = unknown, nil
box.callback()
assert(not mark(a) and not mark(b))
assert(#a.textures == 1 and #b.labels == 1)
Auctionator.API.v1.GetAuctionPriceByItemID = function(_, id) assert(id == 2841) return 240 end
a.rowData = { id = 99, itemKey = { itemID = 2841 } }
listing:UpdateTable()
assert(mark(a) == "-")

a.rowData.itemLink = "item:999"
listing:UpdateTable()
assert(not mark(a), "A mismatched link must not fall back to another item's price")

LastCraftCostSettings = { priority = "TradeSkillMaster" }
TSM_API = { GetCustomPriceValue = function() return 314 end }
prices[bronze.itemLink] = 240
a.rowData, b.rowData = bronze, secondLot
emit("start")
assert(mark(a) == "+" and mark(b) == "+")
emit("status", bronze.id, true, 240, 1)
assert(mark(a) == "-" and mark(b) == "+")
bronze.cancelled = true
box.callback()
assert(not mark(a) and mark(b) == "+", "A pending cancellation must hide even a scanned marker")
bronze.cancelled = false
listing:UpdateTable()
assert(mark(a) == "-" and mark(b) == "+")
emit("status", secondLot.id, false, nil, 0)
assert(mark(a) == "-" and not mark(b))
assert(ns.GetQuote(2841).profit == 50 and bronze.price == 314)
emit("start")
assert(mark(a) == "+" and mark(b) == "+")
emit("status", secondLot.id, false, 262, 0)
assert(mark(b) == "=")
function box:ForEachFrame() error("Scroll box replaced") end
box.callback()
assert(ns.IsAdapterDegraded() and not mark(a) and not mark(b), "Cancelling kept stale auction markers")
