local addonName, ns = ...
local registered

local function priceSources()
    local choices = Settings.CreateControlTextContainer()
    choices:Add("Auctionator", "Auctionator")
    choices:Add("TradeSkillMaster", "TradeSkillMaster")
    return choices:GetData()
end

local function priceHint()
    local hint = ns.Text.pricePriorityHint
    if not ns.HasPrices() then hint = hint .. "\n" .. ns.Text.statusInactive end
    if ns.IsAdapterDegraded() then hint = hint .. "\n" .. ns.Text.statusDegraded end
    return hint
end

function ns.InitSettings()
    if type(LastCostSettings) ~= "table" then LastCostSettings = {} end
    if LastCostSettings.priority ~= "TradeSkillMaster" then
        LastCostSettings.priority = "Auctionator"
    end
    if type(LastCostSettings.tsmUI) ~= "boolean" then LastCostSettings.tsmUI = true end
    if type(LastCostSettings.shiftDetails) ~= "boolean" then LastCostSettings.shiftDetails = true end
end

function ns.RegisterSettings()
    if registered or not Settings then return end
    local category = Settings.RegisterVerticalLayoutCategory(addonName)
    local priority = Settings.RegisterAddOnSetting(category, addonName .. "_priority", "priority",
        LastCostSettings, "string", ns.Text.pricePriority, "Auctionator")
    priority:SetValueChangedCallback(ns.ScheduleRefresh)
    Settings.RegisterInitializer(category, Settings.CreateDropdownInitializer(priority, priceSources, priceHint))
    local overlay = Settings.RegisterAddOnSetting(category, addonName .. "_tsmUI", "tsmUI",
        LastCostSettings, "boolean", ns.Text.tsmUI, true)
    overlay:SetValueChangedCallback(ns.OnTSMUISettingChanged)
    Settings.RegisterInitializer(category, Settings.CreateCheckboxInitializer(overlay, nil, ns.Text.tsmUIHint))
    local details = Settings.RegisterAddOnSetting(category, addonName .. "_shiftDetails", "shiftDetails",
        LastCostSettings, "boolean", ns.Text.shiftDetails, true)
    details:SetValueChangedCallback(ns.ScheduleRefresh)
    Settings.RegisterInitializer(category, Settings.CreateCheckboxInitializer(details))
    Settings.RegisterAddOnCategory(category)
    registered = true
end
