local addonName, ns = ...
local category, controls = {}, {}
local onEvent, options, hint, checkbox, details, registrations, pending
local saved = { [2841] = { cost = 248 } }
LastCraftCostDB = { ["3:Alpha Alliance"] = saved }
LastCraftCostSettings = { priority = "bad", tsmUI = "bad" }
ns.InitSettings()
assert(LastCraftCostSettings.priority == "Auctionator" and LastCraftCostSettings.tsmUI == true)
assert(LastCraftCostSettings.shiftDetails == true)
LastCraftCostSettings.shiftDetails = "invalid"
ns.InitSettings()
assert(LastCraftCostSettings.shiftDetails == true)
LastCraftCostSettings.shiftDetails = false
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
assert(registrations and LastCraftCostSettings.priority == "TradeSkillMaster" and LastCraftCostSettings.tsmUI == false)
assert(registeredControls.dropdown == controls.priority and checkbox == controls.tsmUI)
assert(details and details == controls.shiftDetails and LastCraftCostSettings.shiftDetails == false)
assert(hint() == ns.Text.pricePriorityHint .. "\n" .. ns.Text.statusInactive)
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
assert(hint() == ns.Text.pricePriorityHint, "Loading a price source must clear the inactive status in the tooltip")
checkbox:SetValue(false)
fire("AUCTION_HOUSE_CLOSED")
Auctionator = { API = { v1 = { GetAuctionPriceByItemID = function() return 314 end } } }
fire("ADDON_LOADED", "Auctionator")
pending()
assert(hint() == ns.Text.pricePriorityHint and forecast.profit == -20)
pending = nil
details:SetValue(true)
assert(pending and LastCraftCostSettings.shiftDetails and not LastCraftCostSettings.tsmUI)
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
assert(LastCraftCostDB["3:Alpha Alliance"] == saved and saved[2841].cost == 248)
