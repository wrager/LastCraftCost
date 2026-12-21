local addonName, ns = ...
local category, setting = {}, {}
local onChange, options, registered, dropdown
local refreshes, registrations = 0, 0
local saved = { [2841] = { cost = 248, complete = true } }
LastCraftCostDB = { ["3:Alpha Alliance"] = saved }
ns.batches = saved
Auctionator = { API = { v1 = { GetAuctionPriceByItemID = function() return 314 end } } }
TSM_API = { GetCustomPriceValue = function() return 240 end }

local forecast
function ns.ScheduleRefresh()
    refreshes = refreshes + 1
    forecast = ns.GetQuote(2841)
end

ns.RegisterSettings()
assert(LastCraftCostSettings.priority == "Auctionator")
LastCraftCostSettings.priority = "TradeSkillMaster"

Settings = {}
function Settings.RegisterVerticalLayoutCategory(name)
    assert(name == addonName)
    registrations = registrations + 1
    return category
end
function Settings.RegisterAddOnSetting(parent, variable, key, db, kind, label, default)
    assert(parent == category and variable == addonName .. "_priority")
    assert(db == LastCraftCostSettings and key == "priority" and db[key] == "TradeSkillMaster")
    assert(kind == "string" and default == "Auctionator")
    assert(label == ns.Text.pricePriority and label ~= nil and label ~= "")
    local english = clientLocale == "enUS" or clientLocale == "enGB" or clientLocale == "unknown"
    assert((label == "Preferred price source") == english)
    function setting:SetValue(value)
        db[key] = value
        onChange(self, value)
    end
    return setting
end
function setting:SetValueChangedCallback(callback)
    onChange = callback
end
function Settings.CreateControlTextContainer()
    local choices = {}
    return {
        Add = function(_, key, label)
            assert(key == label)
            table.insert(choices, key)
        end,
        GetData = function() return choices end,
    }
end
function Settings.CreateDropdownInitializer(control, getChoices, tooltip)
    assert(control == setting and tooltip == ns.Text.pricePriorityHint and tooltip and tooltip ~= "")
    options = getChoices
    return { setting = control }
end
function Settings.RegisterInitializer(parent, initializer)
    assert(parent == category and initializer.setting == setting)
    dropdown = initializer
end
function Settings.RegisterAddOnCategory(parent)
    assert(parent == category and options and onChange and dropdown)
    registered = true
end

ns.RegisterSettings()
ns.RegisterSettings()
assert(registered and registrations == 1 and refreshes == 0)
local choices = options()
assert(#choices == 2 and choices[1] == "Auctionator" and choices[2] == "TradeSkillMaster")
setting:SetValue(choices[1])
assert(LastCraftCostSettings.priority == "Auctionator" and refreshes == 1 and forecast.profit == 50)
setting:SetValue(choices[2])
assert(LastCraftCostSettings.priority == "TradeSkillMaster" and refreshes == 2 and forecast.profit == -20)
assert(LastCraftCostDB["3:Alpha Alliance"] == saved and saved[2841].cost == 248)
