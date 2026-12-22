local _, ns = ...
local bronze, sword = 2841, 2847
local inCombat = true
function InCombatLockdown() return inCombat end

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

local adapter = ns.BlizzardAdapter
assert(not adapter.isAvailable())
adapter.refresh()
AuctionHouseFrame = { ItemSellFrame = {} }
adapter.refresh()
local house = AuctionHouseFrame
local item = sale(location(sword), 1527, 1)
local commodity = sale(location(bronze), 314, 1)
commodity.visible = false
house.ItemSellFrame, house.CommoditiesSellFrame = item, commodity
adapter.refresh()
assert(not item.anchor and not commodity.anchor)
inCombat = false
assert(adapter.isAvailable())
adapter.refresh()
adapter.refresh()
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

item.visible, commodity.item = true, location(bronze)
adapter.refresh()
assert(item.anchor.id == sword and commodity.anchor.id == bronze)
local calls = 0
function commodity:GetItem()
    calls = calls + 1
    error("DOM layout changed")
end
commodity:UpdateTotalPrice()
commodity:UpdateTotalPrice()
assert(calls == 1 and ns.IsAdapterDegraded())
assert(not item.anchor.id and not commodity.anchor.id, "A Blizzard failure must clear both sale displays")
