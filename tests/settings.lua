local addonName, ns = ...
local category, controls = {}, {}
local onEvent, options, hint, checkbox, registrations, pending
local saved = { [2841] = { cost = 248 } }
LastCraftCostDB = { ["3:Alpha Alliance"] = saved }
LastCraftCostSettings = { priority = "bad", tsmUI = "bad" }
ns.InitSettings()
assert(LastCraftCostSettings.priority == "Auctionator" and LastCraftCostSettings.tsmUI == true)
LastCraftCostSettings.priority, LastCraftCostSettings.tsmUI = "TradeSkillMaster", false

Settings = {}
function Settings.RegisterVerticalLayoutCategory(name)
    assert(name == addonName and not registrations)
    registrations = true
    return category
end
function Settings.RegisterAddOnSetting(parent, variable, key, db, kind, label, default)
    assert(parent == category and variable == addonName .. "_" .. key and db == LastCraftCostSettings)
    if key == "priority" then
        assert(kind == "string" and default == "Auctionator" and label == ns.Text.pricePriority)
    else
        assert(key == "tsmUI" and kind == "boolean" and default == true and label == ns.Text.tsmUI)
    end
    local control = {}
    function control:SetValueChangedCallback(callback) self.changed = callback end
    function control:SetValue(value)
        db[key] = value
        self.changed(self, value)
    end
    controls[key] = control
    return control
end
function Settings.CreateControlTextContainer()
    local choices = {}
    return {
        Add = function(_, key, label) assert(key == label) table.insert(choices, key) end,
        GetData = function() return choices end,
    }
end
function Settings.CreateDropdownInitializer(control, getChoices, tooltip)
    assert(control == controls.priority)
    options, hint = getChoices, tooltip
    return control
end
function Settings.RegisterInitializer(parent, control)
    assert(parent == category and control == controls.priority)
end
function Settings.CreateCheckbox(parent, control, tooltip)
    assert(parent == category and control == controls.tsmUI and tooltip == ns.Text.tsmUIHint)
    checkbox = control
end
function Settings.RegisterAddOnCategory(parent) assert(parent == category and options and checkbox) end

local running, visible
function CreateFrame()
    return {
        RegisterEvent = function(_, event) assert(event) end,
        SetScript = function(_, _, fn) onEvent = fn end,
    }
end
local function fire(event) onEvent(nil, event) end
C_Timer = {
    After = function(_, fn) pending = fn end,
    NewTicker = function(delay, fn)
        assert(delay == 0.15 and not running)
        running = fn
        return { Cancel = function() running = nil end }
    end,
}
function GetCurrentRegion() return 3 end
function UnitFactionGroup() return "Alliance" end
function GetNormalizedRealmName() return "Alpha" end
local forecast
function ns.RefreshTooltips() forecast = ns.GetQuote(2841) end
function ns.TSMAdapter.open() visible = true end
function ns.TSMAdapter.close() visible = false end
function ns.TSMAdapter.tick() error("DOM layout changed") end
loadEvents(addonName, ns)
fire("PLAYER_LOGIN")
ns.RegisterSettings()
assert(registrations and LastCraftCostSettings.priority == "TradeSkillMaster" and LastCraftCostSettings.tsmUI == false)
assert(hint():find(ns.Text.statusInactive, 1, true))
Auctionator = { API = { v1 = { GetAuctionPriceByItemID = function() return 314 end } } }
TSM_API = {
    GetCustomPriceValue = function() return 240 end,
    IsUIVisible = function() return true end,
    GetItemName = function() return "Bronze Bar" end,
    ParseMoneyString = function() return 314 end,
}
fire("PLAYER_ENTERING_WORLD")
pending()
assert(hint() == ns.Text.pricePriorityHint and forecast.profit == -20)
local choices = options()
assert(#choices == 2 and choices[1] == "Auctionator" and choices[2] == "TradeSkillMaster")
controls.priority:SetValue(choices[1])
pending()
assert(forecast.profit == 50)
controls.priority:SetValue(choices[2])
pending()
assert(forecast.profit == -20)
fire("AUCTION_HOUSE_SHOW")
assert(not running and not visible)
checkbox:SetValue(true)
assert(visible and running)
checkbox:SetValue(false)
assert(not visible and not running)
checkbox:SetValue(true)
running()
assert(not visible and not running and hint():find(ns.Text.statusDegraded, 1, true))
checkbox:SetValue(false)
checkbox:SetValue(true)
assert(visible and running and hint() == ns.Text.pricePriorityHint)
fire("AUCTION_HOUSE_CLOSED")
checkbox:SetValue(false)
checkbox:SetValue(true)
assert(not visible and not running)
assert(LastCraftCostDB["3:Alpha Alliance"] == saved and saved[2841].cost == 248)
