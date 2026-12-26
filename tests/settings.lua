local addonName, ns = ...
local category, controls = {}, {}
local onEvent, options, hint, checkbox, details, registrations, pending
local saved = { [2841] = { cost = 248, source = "vendor" } }
LastCostDB = { ["3:Alpha Alliance"] = saved }
LastCostSettings = { priority = "bad", tsmUI = "bad" }
ns.InitSettings()
assert(LastCostSettings.priority == "Auctionator" and LastCostSettings.tsmUI == true)
assert(LastCostSettings.shiftDetails == true)
LastCostSettings.shiftDetails = "invalid"
ns.InitSettings()
assert(LastCostSettings.shiftDetails == true)
LastCostSettings.shiftDetails = false
LastCostSettings.priority, LastCostSettings.tsmUI = "TradeSkillMaster", false

Settings = {}
function Settings.RegisterVerticalLayoutCategory(name)
    assert(name == addonName and not registrations)
    registrations = true
    return category
end
function Settings.RegisterAddOnSetting(parent, variable, key, db, kind, label, default)
    assert(parent == category and variable == addonName .. "_" .. key and db == LastCostSettings)
    if key == "priority" then
        assert(kind == "string" and default == "Auctionator" and label == ns.Text.pricePriority)
    elseif key == "shiftDetails" then
        assert(kind == "boolean" and default == true and label == ns.Text.shiftDetails)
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
    return { kind = "dropdown", control = control }
end
function Settings.CreateCheckboxInitializer(control, _, tooltip)
    if control == controls.shiftDetails then
        assert(not tooltip)
    else
        assert(control == controls.tsmUI and tooltip == ns.Text.tsmUIHint)
    end
    return { kind = "checkbox", control = control }
end
local registeredControls = {}
function Settings.RegisterInitializer(parent, initializer)
    assert(parent == category and type(initializer) == "table")
    registeredControls[initializer.kind] = initializer.control
    if initializer.kind == "checkbox" then
        if initializer.control == controls.shiftDetails then details = initializer.control
        else checkbox = initializer.control end
    end
end
function Settings.RegisterAddOnCategory(parent)
    assert(parent == category and options and registeredControls.dropdown and registeredControls.checkbox)
end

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
assert(registrations and LastCostSettings.priority == "TradeSkillMaster" and LastCostSettings.tsmUI == false)
assert(registeredControls.dropdown == controls.priority and checkbox == controls.tsmUI)
assert(details and details == controls.shiftDetails and LastCostSettings.shiftDetails == false)
assert(hint() == ns.Text.pricePriorityHint .. "\n" .. ns.Text.statusInactive)
assert(not ns.batches)
fire("PLAYER_ENTERING_WORLD")
assert(ns.GetRecord(2841) == saved[2841] and ns.QuoteAt(2841, 314).profit == 50)
fire("AUCTION_HOUSE_SHOW")
checkbox:SetValue(true)
assert(not running and not visible and pending)
pending()
pending = nil
assert(not forecast, "Automatic market quotes require a pricing addon")
TSM_API = {
    GetCustomPriceValue = function() return 240 end,
    IsUIVisible = function() return true end,
    GetItemName = function() return "Bronze Bar" end,
    ParseMoneyString = function() return 314 end,
}
fire("ADDON_LOADED", "TradeSkillMaster")
assert(visible and running, "Loading TradeSkillMaster must start the overlay in an open auction house")
assert(hint() == ns.Text.pricePriorityHint, "Loading a price source must clear the inactive status in the tooltip")
checkbox:SetValue(false)
fire("AUCTION_HOUSE_CLOSED")
Auctionator = { API = { v1 = { GetAuctionPriceByItemID = function() return 314 end } } }
fire("ADDON_LOADED", "Auctionator")
pending()
assert(hint() == ns.Text.pricePriorityHint and forecast.profit == -20)
pending = nil
details:SetValue(true)
assert(pending and LastCostSettings.shiftDetails and not LastCostSettings.tsmUI)
pending()
assert(forecast.profit == -20)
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
assert(not visible and not running and hint() == ns.Text.pricePriorityHint .. "\n" .. ns.Text.statusDegraded)
local auctionator, tsm = Auctionator, TSM_API
Auctionator, TSM_API = nil, nil
assert(hint() == ns.Text.pricePriorityHint .. "\n" .. ns.Text.statusInactive .. "\n" .. ns.Text.statusDegraded)
Auctionator, TSM_API = auctionator, tsm
checkbox:SetValue(false)
assert(hint() == ns.Text.pricePriorityHint, "Disabling the only failed integration clears its warning")
checkbox:SetValue(true)
assert(visible and running and hint() == ns.Text.pricePriorityHint)
fire("AUCTION_HOUSE_CLOSED")
checkbox:SetValue(false)
checkbox:SetValue(true)
assert(not visible and not running)
assert(LastCostDB["3:Alpha Alliance"] == saved and saved[2841].cost == 248)
