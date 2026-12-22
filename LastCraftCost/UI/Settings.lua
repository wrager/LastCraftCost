local addonName, ns = ...
local registered = false

local function priceSources()
    local choices = Settings.CreateControlTextContainer()
    choices:Add("Auctionator", "Auctionator")
    choices:Add("TradeSkillMaster", "TradeSkillMaster")
    return choices:GetData()
end

local function priceHint()
    local hint = ns.Text.pricePriorityHint
    if not ns.HasPrices() then hint = hint .. "\n" .. ns.Text.statusInactive end
    if ns.IsAdapterDegraded and ns.IsAdapterDegraded() then hint = hint .. "\n" .. ns.Text.statusDegraded end
    return hint
end

function ns.InitSettings()
    if type(LastCraftCostSettings) ~= "table" then LastCraftCostSettings = {} end
    if LastCraftCostSettings.priority ~= "TradeSkillMaster" then
        LastCraftCostSettings.priority = "Auctionator"
    end
    if type(LastCraftCostSettings.tsmUI) ~= "boolean" then LastCraftCostSettings.tsmUI = true end
end

function ns.RegisterSettings()
    if registered or not Settings then return end

    local category = Settings.RegisterVerticalLayoutCategory(addonName)
    local setting = Settings.RegisterAddOnSetting(category, addonName .. "_priority", "priority",
        LastCraftCostSettings, "string", ns.Text.pricePriority, "Auctionator")
    setting:SetValueChangedCallback(ns.ScheduleRefresh)
    local dropdown = Settings.CreateDropdownInitializer(setting, priceSources, priceHint)
    Settings.RegisterInitializer(category, dropdown)
    if type(Settings.CreateCheckbox) == "function" then
        local overlay = Settings.RegisterAddOnSetting(category, addonName .. "_tsmUI", "tsmUI",
            LastCraftCostSettings, "boolean", ns.Text.tsmUI, true)
        overlay:SetValueChangedCallback(ns.OnTSMUISettingChanged)
        Settings.CreateCheckbox(category, overlay, ns.Text.tsmUIHint)
    end
    Settings.RegisterAddOnCategory(category)
    registered = true
end
