local _, ns = ...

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
