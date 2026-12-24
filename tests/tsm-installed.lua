local addonName, ns = ...
gsub, strmatch = string.gsub, string.match
strfind, strsub, gmatch, max = string.find, string.sub, string.gmatch, math.max
format, strlower = string.format, string.lower
tinsert, tremove, sort = table.insert, table.remove, table.sort
min, abs, floor, ceil = math.min, math.abs, math.floor, math.ceil
function wipe(t)
    for key in pairs(t) do t[key] = nil end
    return t
end
function strtrim(value) return value:match("^%s*(.-)%s*$") end
function strsplit(delimiter, text)
    local fields = {}
    for field in (text .. delimiter):gmatch("(.-)" .. delimiter) do
        table.insert(fields, field)
    end
    return unpack(fields)
end
function strjoin(delimiter, ...) return table.concat({ ... }, delimiter) end

WOW_PROJECT_CAMELOT = "wowf"
WOW_PROJECT_ID = WOW_PROJECT_CAMELOT
loadInstalled("TradeSkillMaster/LibBonusId/LibStub/LibStub.lua")
loadInstalled("TradeSkillMaster/LibBonusId/LibBonusId.lua")
local foreverBonusTestSample = {
    version = 3, product = "wowf", bonuses = {}, itemRangeStarts = {},
    itemTreeBonuses = { [8211] = 26 }, tooltipBonuses = { [12718] = true, [12722] = true },
}
LibStub("LibBonusId").LoadData(foreverBonusTestSample)

local query = {}
function query:Equal(field, count)
    assert(field == "numAvailable" and count == -1)
    return self
end
function query:SetUpdateCallback(callback)
    self.update = callback
    return self
end
function query:Iterator(item, price, quantity)
    assert(item == "itemString" and price == "price" and quantity == "stackSize")
    return function(_, previous)
        if not previous then return 1, "i:2320", 15, 4 end
    end
end

local vendor, api = {}, {}
local login, appData, lastQuote
local sources, initializers = {}, {}
local function onLoad(_, callback) table.insert(initializers, callback) end
local function callbacks()
    return {
        HasCallback = function(self, key) return self[key] ~= nil end,
        Add = function(self, fn, key)
            assert(key == addonName and type(fn) == "function")
            self[key] = fn
        end,
    }
end
local modules = {
    API = api,
    AuctionUI = { IsVisible = function() return true end },
    Group = {
        FormatPath = tostring,
        CreateItemsQuery = function()
            return { SetUpdateCallback = query.SetUpdateCallback }
        end,
    },
    ["Item.VendorBuy"] = vendor,
    ["Item.BonusIds"] = {},
    ["Item.ItemString"] = { OnModuleLoad = onLoad },
    SmartMap = {
        New = function(_, _, convert)
            return { CreateReader = function()
                return setmetatable({}, { __index = function(_, key) return convert(key) end })
            end }
        end,
    },
    ["Lua.Math"] = { Round = function(value) return math.floor(value + 0.5) end },
    ["Lua.String"] = {
        Escape = function(value) return (value:gsub("(%W)", "%%%1")) end,
        StrictMatch = function(value, pattern) return assert(value:match(pattern)) end,
    },
    ["Lua.Table"] = { Equal = function(a, b) return a.minBuyout == b.minBuyout end },
    ["BaseType.EnumType"] = {
        New = function(_, values) return values end,
        NewValue = function() return {} end,
    },
    CallbackRegistry = { NewWithKeys = callbacks, NewList = callbacks },
    ["Service.AddonSettings"] = {
        RegisterOnLoad = function(owner, callback)
            assert(owner == api and type(callback) == "function")
        end,
    },
    Vendor = { NewScannerQuery = function() return query end },
    VendorSell = { Retail = { ["i:2320"] = 10 } },
    AuctionDB = { OnModuleLoad = onLoad },
    ["Config.AuctionDBConfig"] = { OnModuleLoad = onLoad },
    AppHelper = { GetAndClearAuctionDBData = function() return appData end },
    ["Util.Lifecycle"] = {
        EVENT = { LOGIN = "LOGIN" },
        RegisterCallback = function(callback, event)
            assert(event == "LOGIN")
            login = callback
        end,
    },
    ["Item.ItemInfo"] = { FetchInfo = function(item) assert(item:match("^i:%d+")) end },
    ["Util.Log"] = { Info = string.format },
    ["UI.TimeFormat"] = { Duration = tostring },
    ["UI.ChatMessage"] = { PrintfUser = string.format, ColorUserAccentText = tostring },
    ["Util.CustomStringFormat"] = {
        FORMAT = { NUMBER = "number" },
        SetFormat = function(_, format) assert(format == "number") end,
    },
    CustomString = {
        SOURCE_TYPE = { PRICE_DB = "price" },
        RegisterSource = function(_, key, _, callback) sources[key] = callback end,
        InvalidateCache = function(key) assert(sources[key]) end,
    },
    ["Price.CustomPrice"] = {
        GetValue = function(source, item)
            if source == "vendorBuy" then return vendor.Get(item) end
            lastQuote = item
            local price = sources[source](item)
            if price then return price end
            return nil, "No auction data"
        end,
    },
}

local library = {}
local addon = { App = library, LibTSMUtil = library, LibTSMService = library,
    LibTSMApp = library, LibTSMTypes = library, LibTSMUI = library }
function library:From() return self end
function library:Init(name) return assert(modules[name], name) end
function library:Include(name) return modules[name] end
function library:IncludeClassType(name) return assert(modules[name], name) end
function library:DefineClassType(name)
    modules[name] = addon.LibTSMClass.DefineClass(name)
    return modules[name]
end
library.DefineInternalClassType = library.DefineClassType
function library.IsRetail() return false end
library.IsVanillaClassic, library.IsBCClassic = library.IsRetail, library.IsRetail
function library.IsForever() return true end
function library.GetTime() return 1700000000 end
library.Locale = { GetTable = function() return setmetatable({}, { __index = function(_, key) return key end }) end }

loadInstalled("TradeSkillMaster/LibTSMClass/LibTSMClass.lua", "TradeSkillMaster", addon)
loadInstalled("TradeSkillMaster/LibTSMUtil/Source/Format/MoneyFormatter.lua", "TradeSkillMaster", addon)
local money = modules.MoneyFormatter
local formatter = money.New()
local function moneyString(value) return formatter:ToString(value) end
modules["UI.Money"] = { FromString = money.FromString, ToStringForAH = moneyString, ToStringForUI = moneyString }
loadInstalled("TradeSkillMaster/LibTSMTypes/Source/Item/BonusIds.lua", "TradeSkillMaster", addon)
loadInstalled("TradeSkillMaster/LibTSMTypes/Source/Item/ItemString.lua", "TradeSkillMaster", addon)
loadInstalled("TradeSkillMaster/LibTSMTypes/Source/Group/Internal/ItemMap.lua", "TradeSkillMaster", addon)
loadInstalled("TradeSkillMaster/LibTSMService/Source/Item/VendorBuy.lua", "TradeSkillMaster", addon)
loadInstalled("TradeSkillMaster/LibTSMService/Source/AuctionDB/AuctionDB.lua", "TradeSkillMaster", addon)
loadInstalled("TradeSkillMaster/LibTSMApp/Source/Config/AuctionDBConfig.lua", "TradeSkillMaster", addon)
loadInstalled("TradeSkillMaster/App/API.lua", "TradeSkillMaster", addon)
for _, initialize in ipairs(initializers) do initialize() end

local colored = "3" .. money.GetSilverText() .. " 14" .. money.GetCopperText()
assert(TSM_API.ParseMoneyString(colored) == 314)
assert(TSM_API.ParseMoneyString(" 1g 2s 3c ") == 10203)
assert(TSM_API.ParseMoneyString("0c") == 0)
assert(not pcall(TSM_API.ParseMoneyString, ""))
assert(not pcall(TSM_API.ParseMoneyString, "314"))

local updated
vendor.Load({}, function(item) updated = item end)
assert(ns.HasTSM() and ns.HasPrices() and not ns.HasAuctionator())
assert(login())
assert(not TSM_API.GetCustomPriceValue("DBMinBuyout", "i:2841"))
assert(not ns.AuctionPrice(2320) and ns.ReagentPrice(2320) == 10)
ns.OpenMarket("Test")
ns.SaveBatch(2841, 248)
assert(not ns.GetQuote(2841))
assert(ns.SaleResult(TSM_API.ParseMoneyString(colored), ns.CostAndThreshold(2841), 14) == 704)
local adapter = ns.TSMAdapter
local visible = TSM_API.IsUIVisible
TSM_API.IsUIVisible = nil
assert(not adapter.isAvailable())
assert(ns.HasTSM() and ns.ReagentPrice(2320) == 10)
TSM_API.IsUIVisible = visible

local function base32Prices(rows)
    return 'return {downloadTime=1600000000,fields={"itemString","minBuyout"},data={' .. rows .. '}}'
end
appData = {
    realm = { AUCTIONDB_NON_COMMODITY_DATA = base32Prices('{8211,s4},{"i:8211::i32",15g}') },
    altRealm = { AUCTIONDB_NON_COMMODITY_DATA = base32Prices("{8211,7g},{2847,34}") },
    commodity = { AUCTIONDB_COMMODITY_DATA = base32Prices("{2841,9q},{2320,7}") },
    region = {},
}
assert(login())
assert(TSM_API.GetCustomPriceValue("DBMinBuyout", "i:2841") == 314)
assert(TSM_API.GetCustomPriceValue("DBAltMinBuyout", "i:2841") == 314)
assert(not pcall(TSM_API.GetCustomPriceValue, "DBMinBuyout", "item:2841"))
assert(ns.AuctionPrice(2841, "item:2841") == 314)
assert(ns.ReagentPrice(2841) == 314)
assert(ns.GetQuote(2841).profit == 50)
assert(TSM_API.GetCustomPriceValue("vendorBuy", "i:2320") == 10)
assert(ns.ReagentPrice(2320) == 7)
query.update(query)
assert(updated == "i:2320" and ns.ReagentPrice(2320) == 4)
assert(not ns.AuctionPrice(2840) and not ns.ReagentPrice(2840))

assert(TSM_API.GetCustomPriceValue("DBAltMinBuyout", "i:8211") == 240)
assert(TSM_API.GetCustomPriceValue("DBMinBuyout", "i:8211::i32") == 1200)
assert(TSM_API.GetCustomPriceValue("DBMinBuyout", "i:8211::i33") == 900)
local suffix = "item:8211:0:0:0:0:0:519"
assert(ns.AuctionPrice(8211, suffix) == 900 and lastQuote == "i:8211:519",
    "Send the variant to TSM even when AuctionDB returns a base price")
local bear = "item:8211::::::::14:1485::1:1:12722:1:28:5239:::::"
local eagle = "item:8211::::::::14:1485::1:1:12718:1:28:5239:::::"
local bearKey, eagleKey = "i:8211::1:12722", "i:8211::1:12718"
assert(TSM_API.ToItemString(bear) == bearKey and TSM_API.ToItemString(eagle) == eagleKey)
local bearWithExtraBonus = "item:8211::::::::14:1485::1:2:12722:999999:1:28:5239:::::"
assert(TSM_API.ToItemString(bearWithExtraBonus) == bearKey)
local bearVariant, extraVariant = ns.VariantKey(8211, bear), ns.VariantKey(8211, bearWithExtraBonus)
assert(bearVariant and extraVariant and bearVariant ~= extraVariant)
assert(ns.AuctionPrice(8211, bear) == 900 and lastQuote == bearKey)
assert(ns.AuctionPrice(8211, eagle) == 900 and lastQuote == eagleKey)
assert(TSM_API.GetCustomPriceValue("DBAltMinBuyout", "i:2847") == 100)
assert(not ns.AuctionPrice(2847) and not ns.ReagentPrice(2847))

LastCraftCostSettings = { priority = "TradeSkillMaster" }
Auctionator = { API = { v1 = { GetAuctionPriceByItemID = function() return 60 end } } }
assert(ns.AuctionPrice(8211) == 900)
assert(ns.AuctionPrice(2847) == 60 and ns.ReagentPrice(2847) == 60)

BROWSE, BID, BUYOUT = "Browse", "Bid", "Buyout"
AUCTION_HOUSE_BUYOUT_LABEL, AUCTION_HOUSE_QUANTITY_LABEL = "Buyout Price", "Quantity"
AUCTION_NUM_STACKS, AUCTION_STACK_SIZE, MAXIMUM_BID_PRICE = "Stacks", "Stack Size", 1000000
local quality, icon = nil, "|A:Professions-ChatIcon-Quality-Tier3:17:15::1|a"
local itemInfo = modules["Item.ItemInfo"]
local names = {
    ["i:2847"] = "Copper Shortsword", ["i:2320"] = "Coarse Thread",
    ["i:8211"] = "Wild Leather Vest", [bearKey] = "Wild Leather Vest of the Bear", [eagleKey] = "Wild Leather Vest of the Eagle",
}
function itemInfo.GetName(item) return names[item] end
function itemInfo.GetQuality() return 2 end
function itemInfo.GetCraftedQuality() return quality end
function itemInfo.GetTexture() return 1333 end
local UIUtils = {}
modules["Util.UIUtils"] = UIUtils
modules["Util.GlobalStrings"] = { Get = function(key) return _G[key] or key end }
modules["API.Currency"] = { GetMoney = function() return 10000 end }
modules["API.AuctionHouse"] = { TIME_LEFT_HOURS = { 0.5, 2, 12, 48 }, DURATIONS = {} }
modules["API.TradeSkill"] = {
    RECIPE_DIFFICULTY = library.Locale.GetTable(),
    GetCraftedQualityChatIcon = function(tier) assert(tier == 3) return icon end,
}
modules.FontObject = { FAMILY = library.Locale.GetTable(), WEIGHT = library.Locale.GetTable(), LoadPaths = assert }
modules["Lua.Table"].SetReadOnly = assert
modules["UI.HSLuv"] = {}
modules["UI.Theme"] = { OnModuleLoad = function(_, initialize) initialize() end }
loadInstalled("TradeSkillMaster/LibTSMUtil/Source/UI/HSLuv.lua", "TradeSkillMaster", addon)
loadInstalled("TradeSkillMaster/LibTSMUtil/Source/UI/Color.lua", "TradeSkillMaster", addon)
loadInstalled("TradeSkillMaster/LibTSMService/Source/UI/Theme.lua", "TradeSkillMaster", addon)
loadInstalled("TradeSkillMaster/LibTSMUI/Source/Util/UIUtils.lua", "TradeSkillMaster", addon)
local plain = UIUtils.GetDisplayItemName("i:2847")
assert(ns.DisplayItemName(plain) == "Copper Shortsword" and not plain:find(icon, 1, true))
quality = 3
local crafted = UIUtils.GetDisplayItemName("i:2847")
assert(ns.DisplayItemName(crafted) == "Copper Shortsword" and crafted:find(icon, 1, true))

-- TSM chains style setters while constructing frames even without a renderer.
local function chain(self) return self end
local function recording(t) return setmetatable(t, { __index = function() return chain end }) end
library.InitInternal = library.Init
modules["Util.Widgets"] = {}
modules["Util.WidgetsDebug"] = { CreateName = function() return nil end }
function CreateColor() return {} end
loadInstalled("TradeSkillMaster/LibTSMUI/Source/Util/Widgets.lua", "TradeSkillMaster", addon)
local Frame = modules["Util.Widgets"].CreateFrame({})
for _, name in ipairs({ "TSMSetScript", "TSMSetPropagate", "TSMSetShown", "TSMSubscribeBackdropColor",
    "TSMSetColorTexture", "TSMSubscribeColorTexture", "TSMSetTextureAndSize", "TSMSetFont",
    "TSMSetTextColor", "TSMSetVertexColor" }) do
    Frame[name] = chain
end
function Frame:__index(key)
    if Frame[key] then return Frame[key] end
    if key:match("^Set") or key:match("^Enable") or key:match("^Register") then return chain end
end
local function frame(kind)
    return setmetatable({ kind = kind or "Frame", children = {}, regions = {} }, Frame)
end
function Frame:AddChild(child)
    child.parent = self
    tinsert(self.children, child)
    return child
end
function Frame:Label(text)
    local label = frame("FontString")
    label.parent, label.text = self, text
    tinsert(self.regions, label)
    return label
end
function Frame:SetParent(parent)
    if self.parent then
        for i, child in ipairs(self.parent.children) do
            if child == self then tremove(self.parent.children, i) break end
        end
        self.parent = nil
    end
    if parent then parent:AddChild(self) end
end
function Frame:SetText(text) self.text = text end
function Frame:SetScrollChild(child) self.scrollChild = child end
function Frame:GetScrollChild() return self.scrollChild end
function Frame:GetWidth() return 400 end
function Frame:GetHeight() return 20 end
function Frame:Hide()
    if self.hidden then return end
    self.hidden = true
    if self.OnHide then self:OnHide() end
end
function Frame:Show() self.hidden = false end
function Frame:GetObjectType() return self.kind end
function Frame:GetParent() return self.parent end
function Frame:GetChildren() return unpack(self.children) end
function Frame:GetRegions() return unpack(self.regions) end
function Frame:GetText() return self.text end
function Frame:IsForbidden() return false end
function Frame:IsVisible() return not self.hidden and (not self.parent or self.parent:IsVisible()) end
function Frame:IsShown() return not self.hidden end
function Frame:HookScript(name, fn) self[name] = fn end

local values = {
    itemString = "i:2847", stackSize = 3, numStacks = 2, numProcessed = 0, buyoutValue = 314, bidValue = 205,
    ["isCommodity and itemBuyout or buyout"] = 314,
}
local function binding(value, subscribe)
    local function map(self, fn)
        local mapped = value ~= nil and fn(value) or nil
        return binding(mapped, subscribe and function(apply)
            subscribe(function(nextValue) if nextValue ~= nil then apply(fn(nextValue)) end end)
        end)
    end
    return recording({ value = value, _subscribe = subscribe, Map = map, MapNonNil = map })
end
local function formState()
    local data, listeners = {}, {}
    local methods = {
        WithAutoStorePaused = function() return ipairs({ true }) end,
        Publisher = function(_, key)
            local current = data[key] ~= nil and data[key] or values[key]
            return binding(current, function(apply)
                listeners[key] = listeners[key] or {}
                tinsert(listeners[key], apply)
            end)
        end,
        PublisherForFunctionWithKeys = function(_, fn, ...)
            local args = {}
            for i, key in ipairs({ ... }) do args[i] = data[key] ~= nil and data[key] or values[key] end
            return binding(fn(unpack(args)))
        end,
    }
    return setmetatable({}, {
        __index = function(_, key)
            if methods[key] then return methods[key] end
            if data[key] ~= nil then return data[key] end
            return chain
        end,
        __newindex = function(_, key, value)
            data[key] = value
            for _, apply in ipairs(listeners[key] or {}) do apply(value) end
        end,
    })
end
local define = addon.LibTSMClass.DefineClass
local function texture() return frame("Texture") end
local function fontString(_, parent) return parent:Label() end
local function newRecorder() return recording({}) end
local Element = define("Element")
Element._STATE_SCHEMA, Element.Draw = newRecorder(), chain
Element.__static._AddActionScripts = chain
function Element:__init() self._state = formState() end
function Element:Acquire() return self end
function Element:_CreateFrame(parent) return parent and parent:AddChild(frame()) or frame() end
function Element:_CreateScrollFrame(parent) return (parent or self._frame):AddChild(frame("ScrollFrame")) end
function Element:_CreateButton(parent) return parent:AddChild(frame("Button")) end
local function bindElement(self, state, key) rawset(state, key, self) return self end
local function addChild(self, child) self._frame:AddChild(child._frame) return self end
local function addChildIf(self, condition, child) return condition and addChild(self, child) or self end
Element.BindElement, Element.AddChild, Element.AddChildIf = bindElement, addChild, addChildIf
for _, name in ipairs({ "_CreateUIManager", "_CallbackToSendActionScript", "SetLayout", "SetPadding", "SetMargin",
    "SetSpacing", "SetWidth", "SetSize", "SetRoundedBackgroundColor", "SetBorderColor", "SetMouseEnabled",
    "SetManager", "SetAction", "SetHeight", "SetShown", "AddCancellable" }) do
    Element[name] = chain
end
function Element:IsVisible() return self._frame and self._frame:IsVisible() or false end
Element._CreateFontString, Element._CreateTexture = fontString, texture
Element._CreateRectangle, Element._CreateScrollbar, Element._GetOneShotPublisher = newRecorder, newRecorder, newRecorder
Element._GetDimension = Frame.GetWidth

local BaseFrame = define("BaseFrame", Element)
function BaseFrame:__init()
    self.__super:__init()
    self._frame = self:_CreateFrame()
end
local classes, elements = { Element = Element, BaseFrame = BaseFrame }, {}
modules.UIElements, modules.ComponentRegistry = elements, elements
function elements.Define(name, base, ...)
    classes[name] = define(name, assert(classes[base]), ...)
    return classes[name]
end
local function applyText(target, value)
    if value == nil or value == "" then return end
    if target.kind == "EditBox" then
        target.text = tostring(value)
    elseif target.regions[1] then
        target.regions[1].text = tostring(value)
    else
        target:Label(tostring(value))
    end
end
local function bindText(self, text)
    if type(text) == "table" then
        local subscribe = rawget(text, "_subscribe")
        if subscribe then subscribe(function(nextValue) applyText(self._frame, nextValue) end) end
        text = rawget(text, "value")
    end
    applyText(self._frame, text)
    return self
end
function elements.New(kind)
    if classes[kind] then
        local element = classes[kind]()
        element:Acquire()
        return element
    end
    local input = kind == "Input" or kind == "NumberInput"
    return recording({
        _frame = frame(input and "EditBox" or "Frame"), SetText = bindText, SetValue = bindText,
        BindElement = bindElement, AddChild = addChild, AddChildIf = addChildIf,
    })
end
modules.Rectangle, modules.Range, modules.CheckIndicator = {}, {}, {}
modules.DelayTimer = { New = newRecorder }
modules.ObjectPool = { New = function(_, class) return { Get = function() return class() end } end }
modules.Reactive = { CreateStateSchema = newRecorder }
modules["UI.TextureAtlas"] = { GetWidth = function() return 14 end }
modules["Util.Widgets"] = {
    CreateButton = function() return frame("Button") end, CreateTexture = texture, CreateFontString = fontString,
}
modules["Lua.Table"].KeyByValue = function(t, value)
    for key, entry in pairs(t) do if entry == value then return key end end
end
for _, name in ipairs({ "List/ListRow", "List/List", "List/ScrollTable", "Dialog/DialogFrame" }) do
    loadInstalled("TradeSkillMaster/LibTSMUI/Source/Components/" .. name .. ".lua", "TradeSkillMaster", addon)
end
for _, name in ipairs({ "AuctioningBagScrollTable", "PostingPriceFields", "ShoppingPostDialogPriceView",
    "AuctioningPostDetails", "AuctioningCancelDetails", "AuctioningEditDialog" }) do
    loadInstalled("TradeSkillMaster/App/AuctionUI/" .. name .. ".lua", "TradeSkillMaster", addon)
end

local bagItem = "i:2847"
function classes.AuctioningBagScrollTable:Populate(item)
    bagItem = item or bagItem
    if not self._settings then
        local cols = {}
        for id in pairs(self._colInfo) do tinsert(cols, { id = id, width = 100 }) end
        self._settings, self._settingsKey = { bags = { cols = cols } }, "bags"
        self._query = { Iterator = function()
            return function(_, previous)
                if not previous then return 1, bagItem, itemInfo.GetTexture(), "Post", "Weapons" end
            end
        end }
    end
    self:_HandleQueryUpdate()
end

local bags = classes.AuctioningBagScrollTable()
bags:Populate()
local row = bags._rowElements[1]._frame
local manual = elements.New("ShoppingPostDialogPriceView")._frame
values.stackSize = 2
local queue = elements.New("AuctioningPostDetails")._frame
values.stackSize, values.buyoutValue = 1, 500
local editor = elements.New("AuctioningEditDialog")._frame
local cancel = elements.New("AuctioningCancelDetails")._frame
assert(row.highlightSelected:GetObjectType() == "Texture", "Expected a ListRow selection texture")

Enum, NUM_TOTAL_EQUIPPED_BAG_SLOTS = { BagIndex = { Backpack = 0 } }, 0
local slots = {
    { itemID = 2847, hyperlink = "item:2847", stackCount = 3, isBound = false },
    { itemID = 2320, hyperlink = "item:2320", stackCount = 5, isBound = false },
}
C_Container = {
    GetContainerNumSlots = function() return #slots end,
    GetContainerItemInfo = function(_, slot) return slots[slot] end,
}
C_Item = { GetItemInfoInstant = function(id) return id, nil, nil, nil, itemInfo.GetTexture() end }
ItemLocation = { CreateEmpty = function()
    return {
        SetBagAndSlot = function(self, bag, slot) self.valid = bag == 0 and (slot == 1 or slot == 2) end,
        IsValid = function(self) return self.valid end,
    }
end }
C_AuctionHouse = { IsSellItemValid = function(location) return location:IsValid() end }
UISpecialFrames, TSMAuctionWindow = { "TSMAuctionWindow" }, frame()
TSMAuctionWindow.resizeBtn = true
TSMAuctionWindow:AddChild(frame()):Label(BROWSE)
TSMAuctionWindow:AddChild(bags._frame)
TSMAuctionWindow:AddChild(manual)
local panel, sale, marker
function CreateFrame(kind, _, parent)
    assert(kind == "Frame" and parent == TSMAuctionWindow)
    panel = recording({
        GetParent = function() return parent end,
        CreateTexture = function() return recording({}) end,
        Show = function(self) self.hidden = false end,
        Hide = function(self) self.hidden = true end,
    })
    return panel
end
function ns.ShowSale(anchor, id, buyout, count)
    assert(anchor == panel)
    sale = { id = id, buyout = buyout, count = count }
end
function ns.ShowMarker(button, quote, inRow)
    assert(button == row and inRow)
    marker = quote
end
ns.SaveBatch(2847, 50)
assert(adapter.isAvailable())
adapter.open()
assert(marker and marker.price == 60 and marker.mark == "+")
assert(not panel.hidden and sale.id == 2847 and sale.buyout == 314 and sale.count == 3)
bags:Populate("i:2320")
adapter.tick()
assert(bags._rowElements[1]._frame == row and not marker,
    "Reusing a ListRow for an unrecorded item must keep its marker cleared across ticks")
bags:Populate("i:2847")
manual.hidden = true
TSMAuctionWindow:AddChild(queue)
adapter.tick()
assert(marker and not panel.hidden and sale.id == 2847 and sale.buyout == 314 and sale.count == 2)
TSMAuctionWindow:AddChild(editor)
adapter.tick()
assert(not panel.hidden and sale.id == 2847 and sale.buyout == 500 and sale.count == 1)
queue.hidden, editor.hidden = true, true
local cancelScan = TSMAuctionWindow:AddChild(frame())
cancelScan:AddChild(frame()):AddChild(cancel)
sale = nil
adapter.tick()
assert(panel.hidden and not sale and marker, "Cancellation details must not show a sale")
adapter.close()
assert(not marker)

local levelKey = "i:8211::i32"
local members = { levelKey }
local function grouped(key) return modules["Lua.Table"].KeyByValue(members, key) ~= nil end
local itemMap = modules.GroupItemMap.New(grouped)
function modules.Group.GetRootPath() return "" end
function modules.Group.GetPathByItem(key) return grouped(itemMap:Translate(key)) and "Armor" or "" end
function modules.Group.ItemIterator(path, nested)
    assert(path == "Armor" and not nested)
    return ipairs(members)
end

local function checkVestSale(key)
    values.itemString = itemMap:Translate(key)
    values.numStacks, values.stackSize = 1, 1
    values["isCommodity and itemBuyout or buyout"], values.buyoutValue = 1200, 1300
    local details = TSMAuctionWindow:AddChild(elements.New("AuctioningPostDetails")._frame)
    adapter.tick()
    assert(not panel.hidden and sale.id == 8211 and sale.buyout == 1200 and sale.count == 1)
    local edit = TSMAuctionWindow:AddChild(elements.New("AuctioningEditDialog")._frame)
    adapter.tick()
    assert(not panel.hidden and sale.id == 8211 and sale.buyout == 1300 and sale.count == 1)
    details:Hide()
    edit:Hide()
end

quality = nil
slots[1] = { itemID = 8211, hyperlink = bear, stackCount = 1, isBound = false }
slots[2] = { itemID = 8211, hyperlink = eagle, stackCount = 1, isBound = false }
ns.SaveBatch(8211, 1000)
assert(TSM_API.GetGroupPathByItem(levelKey) == "Armor")
for _, key in ipairs({ bearKey, eagleKey }) do
    assert(modules["Item.ItemString"].ToLevel(key) == "i:8211", "The Forever sample has no item level data")
    assert(itemMap:Translate(key) == key and not TSM_API.GetGroupPathByItem(key))
end
bags:Populate(itemMap:Translate(bearKey))
adapter.open()
assert(marker and lastQuote == bearKey, "The level group leaves the Bear on its own row")
checkVestSale(bearKey)

members[1] = "i:8211"
itemMap:Invalidate()
assert(itemMap:Translate(bearKey) == "i:8211" and itemMap:Translate(eagleKey) == "i:8211")
bags:Populate(itemMap:Translate(eagleKey))
adapter.refresh()
assert(not marker, "A grouped row with two sellable variants must have no market marker")
checkVestSale(eagleKey)
members[2] = bearKey
itemMap:ValueChanged(bearKey)
adapter.refresh()
assert(marker and lastQuote == eagleKey, "Only the Eagle remains on the base row")
bags:Populate(itemMap:Translate(bearKey))
adapter.tick()
assert(marker and lastQuote == bearKey, "An explicitly grouped Bear keeps its own row")
adapter.close()

-- Synthetic ranges exercise the level group independently of the installed Forever data.
foreverBonusTestSample.itemRangeStarts = { 8211 }
foreverBonusTestSample.itemRangeLevels = { 32 }
foreverBonusTestSample.midnightItems = { [8211] = true }
names[levelKey] = names["i:8211"]
members[1], members[2] = levelKey, nil
itemMap:Invalidate()
slots[2] = nil
assert(itemMap:Translate(bearKey) == levelKey)
bags:Populate(levelKey)
adapter.open()
assert(marker and lastQuote == bearKey, "The level row needs a quote for its only sellable vest")
checkVestSale(bearKey)
adapter.close()
