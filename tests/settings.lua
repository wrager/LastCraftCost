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
local warnings, shown = {}, {}
function CreateSettingsListSectionHeaderInitializer(title, tooltip)
    local header = { title = title, tooltip = tooltip }
    function header:AddShownPredicate(predicate) self.shouldShow = predicate end
    return header
end
function Settings.RegisterInitializer(parent, control)
    assert(parent == category)
    if control ~= controls.priority then table.insert(warnings, control) end
end
SettingsPanel = {
    IsShown = function() return true end,
    GetCurrentCategory = function() return category end,
}
SettingsInbound = {}
function SettingsInbound.RepairDisplay()
    shown = {}
    for _, header in ipairs(warnings) do
        if header.shouldShow() then shown[header.title] = header.tooltip end
    end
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
local function fire(event, ...) onEvent(nil, event, ...) end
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
SettingsInbound.RepairDisplay()
assert(shown[ns.Text.inactiveTitle] == ns.Text.statusInactive and not shown[ns.Text.degradedTitle],
    "The inactive warning must be visible without hovering")
assert(hint():find(ns.Text.statusInactive, 1, true))
fire("PLAYER_ENTERING_WORLD")
fire("AUCTION_HOUSE_SHOW")
checkbox:SetValue(true)
assert(not running and not visible and not pending)
TSM_API = {
    GetCustomPriceValue = function() return 240 end,
    IsUIVisible = function() return true end,
    GetItemName = function() return "Bronze Bar" end,
    ParseMoneyString = function() return 314 end,
}
fire("ADDON_LOADED", "TradeSkillMaster")
assert(visible and running, "Loading TradeSkillMaster must start the overlay in an open auction house")
assert(not next(shown), "Loading a price source must clear the inactive warning on the open page")
checkbox:SetValue(false)
fire("AUCTION_HOUSE_CLOSED")
Auctionator = { API = { v1 = { GetAuctionPriceByItemID = function() return 314 end } } }
fire("ADDON_LOADED", "Auctionator")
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
assert(shown[ns.Text.degradedTitle] == ns.Text.statusDegraded and not shown[ns.Text.inactiveTitle],
    "An overlay error must update the open settings page")
checkbox:SetValue(false)
checkbox:SetValue(true)
assert(visible and running and hint() == ns.Text.pricePriorityHint)
assert(not next(shown), "Resuming the overlay must clear its warning")
fire("AUCTION_HOUSE_CLOSED")
checkbox:SetValue(false)
checkbox:SetValue(true)
assert(not visible and not running)
assert(LastCraftCostDB["3:Alpha Alliance"] == saved and saved[2841].cost == 248)
