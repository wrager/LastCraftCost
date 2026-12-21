local _, ns = ...
local bronze, sword = 2841, 2847
ns.batches = {
    [bronze] = { complete = true, cost = 248 },
    [sword] = { complete = true, cost = 1450 },
}
local market = { ["i:2841"] = 262, ["i:2847"] = 1400 }
TSM_API = {
    GetCustomPriceValue = function(source, item)
        assert(source == "DBMinBuyout")
        return market[item]
    end,
}
local function location(id)
    return { id = id, IsValid = function(self) return self.id ~= nil end }
end
C_Item = { GetItemID = function(item) return assert(item.id) end }
function CreateFrame(kind, name, parent)
    assert(kind == "Frame" and not name and not parent.anchor)
    local anchor = {}
    parent.anchor = anchor
    function anchor:SetSize(width, height) assert(width >= 260 and height == 32) end
    function anchor:SetPoint(_, owner) assert(owner == parent) end
    return anchor
end

function ns.ShowSale(anchor, id, buyout, quantity)
    anchor.id, anchor.buyout, anchor.quantity = id, buyout, quantity
end
function ns.ShowMarker(row, quote, inRow)
    assert(inRow)
    row.mark = quote and quote.mark
end
function hooksecurefunc(form, method, callback)
    assert(method == "UpdateTotalPrice" and not form.update)
    form.update = callback
end
local function sale(item, price, count)
    local form = { item = item, quantity = count, PriceInput = { value = price }, visible = true }
    function form:IsVisible() return self.visible end
    function form:GetItem() return self.item end
    function form:GetQuantity() return self.quantity end
    function form.PriceInput:GetAmount() return self.value end
    function form:HookScript(key, fn)
        assert(not self[key])
        self[key] = fn
    end
    function form:GetTotalPrice()
        local buyout = self.PriceInput:GetAmount()
        return (buyout > 0 and buyout or self.bid or 0) * self:GetQuantity()
    end
    function form:UpdateTotalPrice()
        self.total = self:GetTotalPrice()
        self:update()
    end
    return form
end

ns.RefreshBlizzard()
AuctionHouseFrame = { ItemSellFrame = {} }
ns.RefreshBlizzard()
local house = AuctionHouseFrame
local item = sale(location(sword), 1527, 1)
local commodity = sale(location(bronze), 314, 1)
commodity.visible = false
house.ItemSellFrame, house.CommoditiesSellFrame = item, commodity
ns.RefreshBlizzard()
ns.RefreshBlizzard()
assert(item.anchor.id == sword and item.anchor.buyout == 1527 and item.anchor.quantity == 1)
assert(not commodity.anchor.id)
item.bid, item.PriceInput.value = 900, 0
item:UpdateTotalPrice()
assert(item.anchor.id == sword and item.anchor.buyout == 0 and item.total == 900)
item.PriceInput.value, item.quantity = 1528, 3
item:UpdateTotalPrice()
assert(item.anchor.buyout == 1528 and item.anchor.quantity == 3)
item.visible = false
item:OnHide()
assert(not item.anchor.id)
commodity.visible = true
commodity:OnShow()
assert(commodity.anchor.id == bronze and commodity.anchor.quantity == 1)
commodity.quantity = 14
commodity:UpdateTotalPrice()
assert(commodity.anchor.buyout == 314 and commodity.anchor.quantity == 14)
commodity.quantity = 0
commodity:UpdateTotalPrice()
assert(commodity.anchor.id == bronze and commodity.anchor.quantity == 0)
commodity.item = location(nil)
commodity:UpdateTotalPrice()
assert(not commodity.anchor.id)
commodity.item = location(sword)
commodity:UpdateTotalPrice()
assert(commodity.anchor.id == sword)
commodity.item = nil
commodity:UpdateTotalPrice()
assert(not commodity.anchor.id)

Enum = { AuctionStatus = { Active = 0, Sold = 1 } }
ScrollBoxListMixin = { Event = { OnReleasedFrame = "release", OnDataRangeChanged = "refresh" } }
local function listing(data)
    local row = { data = data }
    function row:GetRowData() return self.data end
    local box = { row = row, ready = true }
    function box:HasView() return self.ready end
    function box:ForEachFrame(fn)
        assert(self.ready)
        fn(row)
    end
    function box:RegisterCallback(event, callback, owner)
        assert(not self[event])
        self[event] = function(...) callback(owner, ...) end
    end
    local list = { ScrollBox = box, visible = true }
    function list:IsVisible() return self.visible end
    function list:HookScript(event, callback)
        assert(not self[event])
        self[event] = callback
    end
    function list:SetVisible(visible)
        self.visible = visible
        local fn = self[visible and "OnShow" or "OnHide"]
        if fn then fn(self) end
    end
    return list
end
local own = { itemKey = { itemID = bronze }, status = 0, buyoutAmount = 240, quantity = 14 }
local mine = { itemID = bronze, containsOwnerItem = true, totalNumberOfOwners = 1, unitPrice = 240 }
local other = { itemID = bronze, containsOwnerItem = false, totalNumberOfOwners = 1 }
local alt = { itemID = bronze, containsAccountItem = true, totalNumberOfOwners = 1 }
local mixed = { itemID = bronze, containsOwnerItem = true, totalNumberOfOwners = 2 }
local equipment = { itemKey = { itemID = sword }, containsOwnerItem = true, totalNumberOfOwners = 1 }
local auctions = {
    AllAuctionsList = listing(own), ItemList = listing(equipment), CommoditiesList = listing(mixed),
    BidsList = listing(other), IsDisplayingBids = function(self) return self.bids end,
}
house.AuctionsFrame = auctions
house.ItemSellList, house.CommoditiesSellList = listing(other), listing(mine)
local all, goods = auctions.AllAuctionsList.ScrollBox, house.CommoditiesSellList.ScrollBox
all.ready = false
ns.RefreshBlizzard()
all.ready = true
all.refresh()
assert(all.row.mark == "=" and goods.row.mark == "=")
assert(auctions.ItemList.ScrollBox.row.mark == "-" and not auctions.CommoditiesList.ScrollBox.row.mark)
assert(not auctions.BidsList.ScrollBox.refresh and not house.ItemSellList.ScrollBox.row.mark)
goods.release(goods.row, 1)
assert(not goods.row.mark)
for _, data in ipairs({ other, mixed, mine, alt, mine, other }) do
    goods.row.data = data
    goods.refresh()
    assert(goods.row.mark == (data == mine and "=" or nil))
end
auctions.ItemList:SetVisible(false)
assert(not auctions.ItemList.ScrollBox.row.mark, "A hidden list kept its old marker")
auctions.bids = true
auctions.ItemList:SetVisible(true)
assert(not auctions.ItemList.ScrollBox.row.mark)
auctions.ItemList:SetVisible(false)
auctions.bids, market["i:2841"] = false, 314
auctions.ItemList:SetVisible(true)
assert(auctions.ItemList.ScrollBox.row.mark == "-", "Restore the marker without a scroll event")
ns.RefreshBlizzard()
assert(all.row.mark == "+" and own.buyoutAmount == 240)
own.status = Enum.AuctionStatus.Sold
all.refresh()
assert(not all.row.mark)
own.status, own.itemLink = Enum.AuctionStatus.Active, "item:2847"
all.refresh()
assert(not all.row.mark)
own.itemLink, market["i:2841"] = nil, nil
ns.RefreshBlizzard()
assert(not all.row.mark)
