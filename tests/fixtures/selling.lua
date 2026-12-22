function GetMoneyString(value, withIcons)
    assert(withIcons and value >= 0)
    return "<fallback:" .. value .. ">"
end

local function coins(value, size)
    assert(value >= 0 and size == 10)
    return "<" .. value .. ">"
end
C_CurrencyInfo = { GetCoinTextureString = coins }
local addonName, ns = ...
local function region()
    local frame = { labels = {}, textures = {}, scripts = {} }
    function frame:ClearAllPoints() self.point = nil end
    function frame:SetPoint(...) self.point = { ... } end
    function frame:SetWordWrap(value) self.wrapped = value end
    function frame:SetText(value) self.text = value end
    function frame:SetTextColor(...) self.color = { ... } end
    function frame:GetStringWidth() return #(self.text or "") * 5 end
    function frame:SetShown(value) self.hidden = not value end
    function frame:Hide() self.hidden = true end
    function frame:Show() self.hidden = false end
    function frame:CreateFontString(_, layer, font)
        local label = region()
        label.font = font
        table.insert(self.labels, label)
        return label
    end
    function frame:CreateTexture()
        local texture = region()
        function texture:SetTexture(path) self.path = path end
        function texture:SetSize(w, h) self.width, self.height = w, h end
        function texture:SetTexCoord(...) self.coords = { ... } end
        function texture:SetVertexColor(...) self.color = { ... } end
        table.insert(self.textures, texture)
        return texture
    end
    function frame:HookScript(name, fn)
        assert(not self.scripts[name], name)
        self.scripts[name] = fn
    end
    return frame
end

function hooksecurefunc(owner, name, fn)
    local original = assert(owner[name])
    owner[name] = function(...)
        original(...)
        fn(...)
    end
end

local function money()
    local field = region()
    field.Label = region()
    field.MoneyInput = { GoldBox = region(), SilverBox = region(), CopperBox = region() }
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
    local b = region()
    function b:SetItemInfo(value) self.itemInfo = value end
    function b:OnClick() return self.itemInfo end
    function b:OnEnter() return self.itemInfo.itemLink end
    b:SetItemInfo(info)
    return b
end
sword, potion = item(25, "Sword"), item(118, "Potion")
first, second = button(sword), button(potion)
view = region()
view.groups = { { buttons = { first, second } } }
function view:UpdateGroupHeights() self.updates = (self.updates or 0) + 1 end
form = region()
form.Price, form.BidPrice = money(), money()
form.TitleArea = region()
form.TitleArea.Text = region()
form.Quantity = { InputBox = region(), amount = 1 }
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
tab = region()
tab.SaleItemFrame = form
tab.BagListing = region()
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
ns.batches = { [25] = { cost = 1000000, complete = true }, [118] = { cost = 10000, complete = true } }

function cancellingTab()
    ScrollBoxListMixin = { Event = { OnDataRangeChanged = "range" } }
    local box = { rows = { region(), region() } }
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
