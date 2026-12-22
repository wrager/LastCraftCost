local addonName, ns = ...
local registered
local delegates = {}

local function secure(fn)
    if type(fn) ~= "function" then return fn end
    -- Registering initializers directly from addon code taints Blizzard's Options search in 1.60.1.
    if not delegates[fn] then
        delegates[fn] = type(CreateSecureDelegate) == "function" and CreateSecureDelegate(fn) or fn
    end
    return delegates[fn]
end

local function priceSources()
    local choices = secure(Settings.CreateControlTextContainer)()
    secure(choices.Add)(choices, "Auctionator", "Auctionator")
    secure(choices.Add)(choices, "TradeSkillMaster", "TradeSkillMaster")
    return choices:GetData()
end

local function priceHint()
    local hint = ns.Text.pricePriorityHint
    if not ns.HasPrices() then hint = hint .. "\n" .. ns.Text.statusInactive end
    if ns.IsAdapterDegraded() then hint = hint .. "\n" .. ns.Text.statusDegraded end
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
    local priority = Settings.RegisterAddOnSetting(category, addonName .. "_priority", "priority",
        LastCraftCostSettings, "string", ns.Text.pricePriority, "Auctionator")
    priority:SetValueChangedCallback(ns.ScheduleRefresh)
    Settings.RegisterInitializer(category,
        secure(Settings.CreateDropdownInitializer)(priority, secure(priceSources), secure(priceHint)))
    local overlay = Settings.RegisterAddOnSetting(category, addonName .. "_tsmUI", "tsmUI",
        LastCraftCostSettings, "boolean", ns.Text.tsmUI, true)
    overlay:SetValueChangedCallback(ns.OnTSMUISettingChanged)
    if type(Settings.CreateCheckboxInitializer) == "function" then
        Settings.RegisterInitializer(category,
            secure(Settings.CreateCheckboxInitializer)(overlay, nil, ns.Text.tsmUIHint))
    elseif type(Settings.CreateCheckbox) == "function" then
        Settings.CreateCheckbox(category, overlay, ns.Text.tsmUIHint)
    end
    Settings.RegisterAddOnCategory(category)
    registered = true
end
