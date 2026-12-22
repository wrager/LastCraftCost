local addonName, ns = ...
local registeredCategory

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

local function warning(category, title, hint, visible)
    local header = CreateSettingsListSectionHeaderInitializer(title, hint)
    header:AddShownPredicate(visible)
    Settings.RegisterInitializer(category, header)
end

function ns.RefreshSettingsStatus()
    if registeredCategory and SettingsPanel:IsShown() and SettingsPanel:GetCurrentCategory() == registeredCategory then
        SettingsInbound.RepairDisplay()
    end
end

function ns.InitSettings()
    if type(LastCraftCostSettings) ~= "table" then LastCraftCostSettings = {} end
    if LastCraftCostSettings.priority ~= "TradeSkillMaster" then
        LastCraftCostSettings.priority = "Auctionator"
    end
    if type(LastCraftCostSettings.tsmUI) ~= "boolean" then LastCraftCostSettings.tsmUI = true end
end

function ns.RegisterSettings()
    if registeredCategory or not Settings then return end

    local category = Settings.RegisterVerticalLayoutCategory(addonName)
    warning(category, ns.Text.inactiveTitle, ns.Text.statusInactive, function() return not ns.HasPrices() end)
    warning(category, ns.Text.degradedTitle, ns.Text.statusDegraded, ns.IsAdapterDegraded)
    local setting = Settings.RegisterAddOnSetting(category, addonName .. "_priority", "priority",
        LastCraftCostSettings, "string", ns.Text.pricePriority, "Auctionator")
    setting:SetValueChangedCallback(ns.ScheduleRefresh)
    local dropdown = Settings.CreateDropdownInitializer(setting, priceSources, priceHint)
    Settings.RegisterInitializer(category, dropdown)
    local overlay = Settings.RegisterAddOnSetting(category, addonName .. "_tsmUI", "tsmUI",
        LastCraftCostSettings, "boolean", ns.Text.tsmUI, true)
    overlay:SetValueChangedCallback(ns.OnTSMUISettingChanged)
    Settings.CreateCheckbox(category, overlay, ns.Text.tsmUIHint)
    Settings.RegisterAddOnCategory(category)
    registeredCategory = category
end
