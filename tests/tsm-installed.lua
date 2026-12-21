local _, ns = ...
gsub, strmatch = string.gsub, string.match
strfind, strsub, gmatch, max = string.find, string.sub, string.gmatch, math.max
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

local formatter = { __static = {}, __private = {} }
local vendor, api = {}, {}
local login, appData, lastQuote
local sources, initializers = {}, {}
local function onLoad(_, callback) table.insert(initializers, callback) end
local modules = {
    API = api,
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
    CallbackRegistry = { NewWithKeys = function() return {} end },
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
function library:From() return self end
function library:Init(name) return assert(modules[name], name) end
function library:Include(name) return modules[name] end
function library:IncludeClassType(name) return assert(modules[name], name) end
function library:DefineClassType(name)
    assert(name == "MoneyFormatter")
    return formatter
end
function library.IsRetail() return false end
function library.IsForever() return true end
function library.GetTime() return 1700000000 end
library.Locale = { GetTable = function() return setmetatable({}, { __index = function(_, key) return key end }) end }

local addon = { App = library, LibTSMUtil = library, LibTSMService = library, LibTSMApp = library, LibTSMTypes = library }
loadInstalled("TradeSkillMaster/LibTSMUtil/Source/Format/MoneyFormatter.lua", "TradeSkillMaster", addon)
modules["UI.Money"] = formatter.__static
loadInstalled("TradeSkillMaster/LibTSMTypes/Source/Item/BonusIds.lua", "TradeSkillMaster", addon)
loadInstalled("TradeSkillMaster/LibTSMTypes/Source/Item/ItemString.lua", "TradeSkillMaster", addon)
loadInstalled("TradeSkillMaster/LibTSMService/Source/Item/VendorBuy.lua", "TradeSkillMaster", addon)
loadInstalled("TradeSkillMaster/LibTSMService/Source/AuctionDB/AuctionDB.lua", "TradeSkillMaster", addon)
loadInstalled("TradeSkillMaster/LibTSMApp/Source/Config/AuctionDBConfig.lua", "TradeSkillMaster", addon)
loadInstalled("TradeSkillMaster/App/API.lua", "TradeSkillMaster", addon)
for _, initialize in ipairs(initializers) do initialize() end

local money = formatter.__static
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
local visible = TSM_API.IsUIVisible
TSM_API.IsUIVisible = nil
ns.WatchTSM()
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
