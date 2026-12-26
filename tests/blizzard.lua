local _, ns = ...
local bronze, sword = 2841, 2847
ns.OpenMarket("Test")
ns.SaveRecord(bronze, 248)
ns.SaveRecord(sword, 1450, "vendor")
local inCombat = true
function InCombatLockdown() return inCombat end

local function location(id)
    return { id = id, IsValid = function(self) return self.id ~= nil end }
end
C_Item = { GetItemID = function(item) return assert(item.id) end }
function CreateFrame(kind, name, parent)
    assert(kind == "Frame" and not name and not parent.anchor)
    local anchor = createRegion()
    parent.anchor = anchor
    function anchor:SetSize(width, height) assert(width >= 260 and height == 32) end
    function anchor:SetPoint(_, owner) assert(owner == parent) end
    return anchor
end

local function checkDisplay(form, cost, profit, count, source)
    local costLabel, amount, profitLabel, result = unpack(form.anchor.labels)
    assert(costLabel.point[1] == "TOPLEFT" and amount.point[1] == "TOPRIGHT")
    assert(profitLabel.point[5] < costLabel.point[5] and result.point[1] == "TOPRIGHT")
    assert(costLabel.hidden == (not cost) and amount.hidden == (not cost))
    assert(profitLabel.hidden == (not profit) and result.hidden == (not profit))
    if cost then
        assert(costLabel.text == ns.SaleSourceLabel(source or "craft"))
        assert(amount.text == "<" .. cost .. ">" and table.concat(amount.color, ",") == "1,1,1")
    end
    if profit then
        local suffix = count == 1 and ns.Text.single or string.format(ns.Text.quantity, count)
        local sign = profit:sub(1, 1)
        local mark = sign == "<" and "=" or sign
        assert(profitLabel.text == ns.Text.saleProfit and table.concat(result.color, ",") == "1,1,1")
        assert(result.text == profit .. " " .. suffix .. " " .. ns.InlineMarker(mark), result.text)
    end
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
assert(#item.anchor.labels == 4, "Blizzard should display both rows of the sale widget")
checkDisplay(item, 1450, "<0>", 1, "vendor")
ns.SaveRecord(sword, 1450, "auction")
item.PriceInput.value = 1526
item:UpdateTotalPrice()
checkDisplay(item, 1450, "-<1>", 1, "auction")
local hidden = {}
function issecretvalue(value) return value == hidden end
item.visible = hidden
adapter.refresh(item)
checkDisplay(item)
item.visible = true
checkDisplay(commodity)
item.bid, item.PriceInput.value = 900, 0
item:UpdateTotalPrice()
assert(item.total == 900)
checkDisplay(item, 1450, nil, nil, "auction")
item.PriceInput.value, item.quantity = 1528, 3
item:UpdateTotalPrice()
checkDisplay(item, 1450, "+<4>", 3, "auction")
item.visible = false
item:OnHide()
checkDisplay(item)
commodity.visible = true
commodity:OnShow()
checkDisplay(commodity, 248, "+<50>", 1)
commodity.quantity = 14
commodity:UpdateTotalPrice()
checkDisplay(commodity, 248, "+<704>", 14)
commodity.quantity = 0
commodity:UpdateTotalPrice()
checkDisplay(commodity, 248)
commodity.item = location(nil)
commodity:UpdateTotalPrice()
checkDisplay(commodity)
commodity.item = location(sword)
commodity:UpdateTotalPrice()
checkDisplay(commodity, 1450, nil, nil, "auction")
commodity.item = nil
commodity:UpdateTotalPrice()
checkDisplay(commodity)

item.visible, commodity.item = true, location(bronze)
adapter.refresh()
checkDisplay(item, 1450, "+<4>", 3, "auction")
checkDisplay(commodity, 248)
local calls = 0
function commodity:GetItem()
    calls = calls + 1
    error("DOM layout changed")
end
commodity:UpdateTotalPrice()
commodity:UpdateTotalPrice()
assert(calls == 1 and ns.IsAdapterDegraded())
checkDisplay(item)
checkDisplay(commodity)
