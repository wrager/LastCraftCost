local addonName, ns = ...
gsub, strmatch = string.gsub, string.match
strfind, strsub, gmatch, max = string.find, string.sub, string.gmatch, math.max
format, strlower, tinsert = string.format, string.lower, table.insert
min, abs, floor = math.min, math.abs, math.floor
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
function LibStub(name)
    assert(name == "LibBonusId")
    return {}
end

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
ns.batches = { [2841] = { cost = 248, complete = true } }
assert(not ns.GetQuote(2841))
assert(ns.SaleResult(TSM_API.ParseMoneyString(colored), ns.CostAndThreshold(2841), 14) == 704)
local adapter = ns.TSMAdapter
local visible = TSM_API.IsUIVisible
TSM_API.IsUIVisible = nil
assert(not adapter.isAvailable())
assert(ns.HasTSM() and ns.ReagentPrice(2320) == 10)
TSM_API.IsUIVisible = visible

-- AuctionDB decodes base-32 prices from the AppHelper payload.
local function prices(rows)
    return 'return {downloadTime=1600000000,fields={"itemString","minBuyout"},data={' .. rows .. '}}'
end
appData = {
    realm = { AUCTIONDB_NON_COMMODITY_DATA = prices('{8211,s4},{"i:8211::i32",15g}') },
    altRealm = { AUCTIONDB_NON_COMMODITY_DATA = prices("{8211,7g},{2847,34}") },
    commodity = { AUCTIONDB_COMMODITY_DATA = prices("{2841,9q},{2320,7}") },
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
function itemInfo.GetName(item) if item == "i:2847" then return "Copper Shortsword" end end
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

local Frame = {}
Frame.__index = Frame
local function frame(kind)
    return setmetatable({ kind = kind or "Frame", TSMSetDebugObject = true, children = {}, regions = {} }, Frame)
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
end
function Frame:GetObjectType() return self.kind end
function Frame:GetParent() return self.parent end
function Frame:GetChildren() return unpack(self.children) end
function Frame:GetRegions() return unpack(self.regions) end
function Frame:GetScrollChild() return self.children[1] end
function Frame:GetText() return self.text end
function Frame:IsForbidden() return false end
function Frame:IsVisible() return not self.hidden and (not self.parent or self.parent:IsVisible()) end
function Frame:IsShown() return not self.hidden end
function Frame:HookScript(name, fn) self[name] = fn end

-- Let Acquire build the tree even when it chains style setters between child additions.
local function chain(self) return self end
local function recording(t) return setmetatable(t, { __index = function() return chain end }) end
local values = {
    itemString = "i:2847", stackSize = 3, numStacks = 2, numProcessed = 0, buyoutValue = 314, bidValue = 205,
    ["isCommodity and itemBuyout or buyout"] = 314,
}
local function binding(value)
    local function map(self, fn)
        if value ~= nil then return binding(fn(value)) end
        return self
    end
    return recording({ value = value, Map = map, MapNonNil = map })
end
local function formState()
    return recording({
        WithAutoStorePaused = function() return ipairs({ true }) end,
        Publisher = function(_, key) return binding(values[key]) end,
        PublisherForFunctionWithKeys = function(_, fn, ...)
            local args = {}
            for i, key in ipairs({ ... }) do args[i] = values[key] end
            return binding(fn(unpack(args)))
        end,
    })
end
local classes, elements = {}, {}
modules.UIElements = elements
function elements.Define(name)
    classes[name] = { _STATE_SCHEMA = recording({}), _AddActionScripts = chain, __private = {}, __protected = {} }
    return classes[name]
end
local function bindText(self, text)
    if type(text) == "table" then text = rawget(text, "value") end
    if text ~= nil then
        if self.frame.kind == "EditBox" then self.frame.text = tostring(text)
        else self.frame:Label(tostring(text)) end
    end
    return self
end
function elements.New(kind)
    local input = kind == "Input" or kind == "NumberInput"
    local element = recording({
        frame = frame(input and "EditBox" or "Frame"), _state = formState(), __super = recording({}),
        SetText = bindText, SetValue = bindText,
        BindElement = function(self, state, key) state[key] = self return self end,
        AddChild = function(self, child) self.frame:AddChild(child.frame) return self end,
        AddChildIf = function(self, condition, child) return condition and self:AddChild(child) or self end,
    })
    if classes[kind] then classes[kind].Acquire(element) end
    return element
end
for _, name in ipairs({ "AuctioningBagScrollTable", "PostingPriceFields", "ShoppingPostDialogPriceView",
    "AuctioningPostDetails", "AuctioningCancelDetails", "AuctioningEditDialog" }) do
    loadInstalled("TradeSkillMaster/App/AuctionUI/" .. name .. ".lua", "TradeSkillMaster", addon)
end

local function buildBagTable()
    local container = frame()
    local header = container:AddChild(frame())
    local scroll = container:AddChild(frame("ScrollFrame"))
    local row = scroll:AddChild(frame()):AddChild(frame("Button"))
    row.highlightSelected = true
    local bags = recording({
        __super = { __init = function(_, columns) header.cells = columns end },
        _data = { item_tooltip = {} },
        _query = { Iterator = function()
            return function(_, previous)
                if not previous then return 1, "i:2847", itemInfo.GetTexture(), "Post", "Weapons" end
            end
        end },
    })
    local class = classes.AuctioningBagScrollTable
    class.__init(bags)
    for key in pairs(header.cells) do bags._data[key] = {} end
    class.__protected._HandleQueryUpdate(bags)
    for key in pairs(header.cells) do row:Label(assert(bags._data[key][1])) end
    return container, row
end

local bags, row = buildBagTable()
local manual = elements.New("ShoppingPostDialogPriceView").frame
values.stackSize = 2
local queue = elements.New("AuctioningPostDetails").frame
values.stackSize, values.buyoutValue = 1, 500
local editor = elements.New("AuctioningEditDialog").frame
local cancel = elements.New("AuctioningCancelDetails").frame

Enum, NUM_TOTAL_EQUIPPED_BAG_SLOTS = { BagIndex = { Backpack = 0 } }, 0
C_Container = {
    GetContainerNumSlots = function() return 1 end,
    GetContainerItemInfo = function()
        return { itemID = 2847, hyperlink = "item:2847", stackCount = 3, isBound = false }
    end,
}
C_Item = { GetItemInfoInstant = function(id) return id, nil, nil, nil, itemInfo.GetTexture() end }
ItemLocation = { CreateEmpty = function()
    return {
        SetBagAndSlot = function(self, bag, slot) self.valid = bag == 0 and slot == 1 end,
        IsValid = function(self) return self.valid end,
    }
end }
C_AuctionHouse = { IsSellItemValid = function(location) return location:IsValid() end }
UISpecialFrames, TSMAuctionWindow = { "TSMAuctionWindow" }, frame()
TSMAuctionWindow.resizeBtn = true
TSMAuctionWindow:AddChild(frame()):Label(BROWSE)
TSMAuctionWindow:AddChild(bags)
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
ns.batches[2847] = { cost = 50 }
assert(adapter.isAvailable())
adapter.open()
assert(marker and marker.price == 60 and marker.mark == "+")
assert(not panel.hidden and sale.id == 2847 and sale.buyout == 314 and sale.count == 3)
manual.hidden = true
TSMAuctionWindow:AddChild(queue)
adapter.tick()
assert(not panel.hidden and sale.id == 2847 and sale.buyout == 314 and sale.count == 2)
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
