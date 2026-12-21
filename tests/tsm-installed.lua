local _, ns = ...
gsub, strmatch = string.gsub, string.match
function strtrim(value) return value:match("^%s*(.-)%s*$") end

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
local buyouts = { ["i:2841"] = 314, ["i:2320"] = 7 }
local modules = {
    API = api,
    ["Item.VendorBuy"] = vendor,
    ["Item.ItemString"] = {
        Get = function(item)
            local id = item:match("^item:(%d+)$")
            return id and "i:" .. id or item:match("^i:%d+$")
        end,
        ParseLevel = function(item) return item:match("::i(%d+)") end,
    },
    ["Lua.Math"] = { Round = function(value) return math.floor(value + 0.5) end },
    ["Lua.String"] = { Escape = function(value) return (value:gsub("(%W)", "%%%1")) end },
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
    ["Price.CustomPrice"] = {
        GetValue = function(source, item)
            if source == "vendorBuy" then return vendor.Get(item) end
            assert(source == "DBMinBuyout")
            if not buyouts[item] then return nil, "No auction data" end
            return buyouts[item]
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

local addon = { App = library, LibTSMUtil = library, LibTSMService = library }
loadInstalled("TradeSkillMaster/LibTSMUtil/Source/Format/MoneyFormatter.lua", "TradeSkillMaster", addon)
modules["UI.Money"] = formatter.__static
loadInstalled("TradeSkillMaster/LibTSMService/Source/Item/VendorBuy.lua", "TradeSkillMaster", addon)
loadInstalled("TradeSkillMaster/App/API.lua", "TradeSkillMaster", addon)

local money = formatter.__static
local colored = "3" .. money.GetSilverText() .. " 14" .. money.GetCopperText()
assert(TSM_API.ParseMoneyString(colored) == 314)
assert(TSM_API.ParseMoneyString(" 1g 2s 3c ") == 10203)
assert(TSM_API.ParseMoneyString("0c") == 0)
assert(not pcall(TSM_API.ParseMoneyString, ""))
assert(not pcall(TSM_API.ParseMoneyString, "314"))
assert(ns.SaleResult(TSM_API.ParseMoneyString(colored), 248, 14) == 704)

local updated
vendor.Load({}, function(item) updated = item end)
assert(ns.HasTSM() and ns.HasPrices() and not ns.HasAuctionator())
assert(TSM_API.GetCustomPriceValue("DBMinBuyout", "i:2841") == 314)
assert(not pcall(TSM_API.GetCustomPriceValue, "DBMinBuyout", "item:2841"))
assert(ns.AuctionPrice(2841, "item:2841") == 314)
assert(ns.ReagentPrice(2841) == 314)
assert(TSM_API.GetCustomPriceValue("vendorBuy", "i:2320") == 10)
assert(ns.ReagentPrice(2320) == 7)
query.update(query)
assert(updated == "i:2320" and ns.ReagentPrice(2320) == 4)
buyouts["i:2320"] = nil
assert(not ns.AuctionPrice(2320) and ns.ReagentPrice(2320) == 4)
assert(not ns.AuctionPrice(2840) and not ns.ReagentPrice(2840))
