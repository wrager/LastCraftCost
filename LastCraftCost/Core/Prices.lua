local addonName, ns = ...

local function auctionatorAPI()
    if type(Auctionator) ~= "table" or type(Auctionator.API) ~= "table" then return end
    local api = Auctionator.API.v1
    if type(api) ~= "table" then return end
    if type(api.GetAuctionPriceByItemID) == "function" or type(api.GetAuctionPriceByItemLink) == "function" then
        return api
    end
end

function ns.HasAuctionator()
    return auctionatorAPI() ~= nil
end

function ns.HasTSM()
    return type(TSM_API) == "table" and type(TSM_API.GetCustomPriceValue) == "function"
end

function ns.HasPrices()
    return ns.HasAuctionator() or ns.HasTSM()
end

local function readPrice(validate, fn, ...)
    if type(fn) ~= "function" then return end
    local ok, value = pcall(fn, ...)
    if ok then return validate(value) end
end

local function cheaper(auction, vendor)
    if auction and vendor then return math.min(auction, vendor) end
    return auction or vendor
end

local function auctionatorPrice(id, link, reagent)
    local api = auctionatorAPI()
    if not api then return end
    if link and api.GetAuctionPriceByItemLink then
        return readPrice(ns.WholeCopper, api.GetAuctionPriceByItemLink, addonName, link)
    end
    local auction = readPrice(ns.WholeCopper, api.GetAuctionPriceByItemID, addonName, id)
    if not reagent then return auction end
    return cheaper(auction, readPrice(ns.ValidPrice, api.GetVendorPriceByItemID, addonName, id))
end

function ns.TSMItemString(id, link)
    if link and type(TSM_API) == "table" and type(TSM_API.ToItemString) == "function" then
        local ok, variant = pcall(TSM_API.ToItemString, link)
        variant = ok and ns.Readable(variant)
        if type(variant) == "string" and tonumber(variant:match("^i:(%d+)")) == id then return variant, true end
    end
    return "i:" .. id, false
end

local function tsmPrice(id, link, reagent)
    if not ns.HasTSM() then return end
    local item = ns.TSMItemString(id, link)
    local auction = readPrice(ns.WholeCopper, TSM_API.GetCustomPriceValue, "DBMinBuyout", item)
    if not reagent then return auction end
    return cheaper(auction, readPrice(ns.ValidPrice, TSM_API.GetCustomPriceValue, "vendorBuy", item))
end

local function price(id, link, reagent)
    if not ns.ItemID(id) then return end
    if link and not ns.MatchingLink(id, link) then return end
    -- Auctionator only recognizes hyperlink colors with alphanumeric names.
    if link and not link:match("^|c%w+:?|H") then link = link:match("|H(item:[^|]+)|h") or link end
    local first, second = auctionatorPrice, tsmPrice
    if LastCraftCostSettings and LastCraftCostSettings.priority == "TradeSkillMaster" then
        first, second = second, first
    end
    return first(id, link, reagent) or second(id, link, reagent)
end

function ns.AuctionPrice(itemID, itemLink)
    return price(itemID, ns.Readable(itemLink), false)
end

function ns.ReagentPrice(itemID)
    return price(itemID, nil, true)
end

local function marketRealm()
    -- Keep the ruleset names and precedence used by saved Auctionator 360 markets.
    local unique = RegionalUniqueNamesEnabled and RegionalUniqueNamesEnabled()
    if not ns.IsReadable(unique) then return end
    if unique
        and type(C_GameRules) == "table" and type(C_GameRules.IsGameRuleActive) == "function"
        and type(Enum) == "table" and type(Enum.GameRule) == "table" then
        local active, rules = C_GameRules.IsGameRuleActive, Enum.GameRule
        local pvp, rp = ns.Readable(active(rules.PvPRuleset)), ns.Readable(active(rules.RPRuleset))
        if pvp == nil or rp == nil then return end
        if pvp then return rp and "RPPvP" or "PvP" end
        if rp then return "RP" end
        local hardcore = ns.Readable(active(rules.HardcoreRuleset))
        if hardcore ~= nil then return hardcore and "HC" or "PvE" end
        return
    end

    local realms = GetAutoCompleteRealms and GetAutoCompleteRealms()
    if not ns.IsReadable(realms) then return end
    if realms and not ns.ReadableTable(realms) then return end
    if not realms or #realms == 0 then return GetNormalizedRealmName and GetNormalizedRealmName() end
    local first
    for i = 1, #realms do
        local name = ns.Readable(realms[i])
        if type(name) ~= "string" or name == "" then return end
        if not first or name < first then first = name end
    end
    return first
end

function ns.MarketKey()
    if not GetCurrentRegion or not UnitFactionGroup then return end
    local region = ns.Readable(GetCurrentRegion())
    local faction = ns.Readable(UnitFactionGroup("player"))
    local realm = ns.Readable(marketRealm())
    if not region or type(faction) ~= "string" or faction == "" or type(realm) ~= "string" or realm == "" then return end
    return region .. ":" .. realm .. " " .. faction
end
