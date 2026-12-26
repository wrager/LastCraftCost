local addonName, ns = ...
local function money()
    local field = createRegion()
    field.Label = createRegion()
    field.MoneyInput = { GoldBox = createRegion(), SilverBox = createRegion(), CopperBox = createRegion() }
    function field:GetAmount() return self.amount or 0 end
    function field:SetAmount(amount) self.amount = amount end
    function field:input(name, amount)
        self.amount = amount
        local box = self.MoneyInput[name]
        box.scripts.OnTextChanged(box, true)
    end
    return field
end
local function item(id, name)
    return {
        itemID = id, itemName = name, itemLink = "item:" .. id, auctionable = true,
        locations = { {} }, itemCount = 1, count = 1,
    }
end
local function button(info)
    local b = createRegion()
    function b:SetItemInfo(value) self.itemInfo = value end
    function b:OnClick() return self.itemInfo end
    function b:OnEnter() return self.itemInfo.itemLink end
    b:SetItemInfo(info)
    return b
end
sword, potion = item(25, "Sword"), item(118, "Potion")
first, second = button(sword), button(potion)
view = createRegion()
view.groups = { { buttons = { first, second } } }
function view:UpdateGroupHeights() self.updates = (self.updates or 0) + 1 end
form = createRegion()
form.Price, form.BidPrice = money(), money()
form.TitleArea = createRegion()
form.TitleArea.Text = createRegion()
form.Quantity = { InputBox = createRegion(), amount = 1 }
function form.Quantity:GetNumber() return self.amount end
function form.Quantity:SetNumber(value) self.amount = value end
function form.Quantity:input(value)
    self.amount = value
    self.InputBox.scripts.OnTextChanged(self.InputBox, true)
end
function form:Update() self.updated = true end
function form:UnlockItem() self.itemInfo = nil end
function form:UpdateSalesPrice(price, bid)
    self.Price:SetAmount(price)
    self.BidPrice:SetAmount(bid or 0)
end
tab = createRegion()
tab.SaleItemFrame = form
tab.BagListing = createRegion()
tab.BagListing.View = view
AuctionatorSellingTabMixin = { OnLoad = function(self) self.loaded = true end }
if not Auctionator then
    prices = { [sword.itemLink] = 1100000, [potion.itemLink] = 20000 }
    Auctionator = { API = { v1 = {
        GetAuctionPriceByItemLink = function(caller, link)
            assert(caller == addonName)
            return prices[link]
        end,
    } } }
    Auctionator.Database = { SetPrice = function(_, link, amount) prices[link] = amount end }
end
function view:IsVisible() return true end
function ns.ScheduleRefresh() ns.RefreshSelling() end
ns.OpenMarket("Selling")
ns.SaveRecord(25, 1000000)
ns.SaveRecord(118, 10000)

function cancellingTab()
    ScrollBoxListMixin = { Event = { OnDataRangeChanged = "range" } }
    local box = { rows = { createRegion(), createRegion() } }
    function box:RegisterCallback(event, fn, owner)
        assert(event == "range" and not self.callback and owner)
        self.callback = function() fn(owner) end
    end
    function box:ForEachFrame(fn)
        for _, row in ipairs(self.rows) do fn(row) end
    end
    local listing = { ScrollArea = { ScrollBox = box }, shown = true }
    function listing:IsVisible() return self.shown end
    function listing:UpdateTable() self.updates = (self.updates or 0) + 1 end
    return { ResultsListing = listing }, box
end
