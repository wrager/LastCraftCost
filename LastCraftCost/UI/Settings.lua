local addonName, ns = ...
local registered = false

local function priceSources()
    local choices = Settings.CreateControlTextContainer()
    choices:Add("Auctionator", "Auctionator")
    choices:Add("TradeSkillMaster", "TradeSkillMaster")
    return choices:GetData()
end

function ns.RegisterSettings()
    if registered then return end
    if type(LastCraftCostSettings) ~= "table" then LastCraftCostSettings = {} end
    if LastCraftCostSettings.priority ~= "TradeSkillMaster" then
        LastCraftCostSettings.priority = "Auctionator"
    end
    if not Settings then return end

    local category = Settings.RegisterVerticalLayoutCategory(addonName)
    local setting = Settings.RegisterAddOnSetting(category, addonName .. "_priority", "priority",
        LastCraftCostSettings, "string", ns.Text.pricePriority, "Auctionator")
    setting:SetValueChangedCallback(ns.ScheduleRefresh)
    local dropdown = Settings.CreateDropdownInitializer(setting, priceSources, ns.Text.pricePriorityHint)
    Settings.RegisterInitializer(category, dropdown)
    Settings.RegisterAddOnCategory(category)
    registered = true
end
