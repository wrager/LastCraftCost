local _, ns = ...

local MOD_TIMEWALKER_LEVEL, MOD_STAT_1, MOD_STAT_2 = 9, 29, 30

local function integer(field)
    if not field or field == "" then return 0 end
    if not field:match("^%-?%d+$") then return end
    local number = tonumber(field)
    if number and math.abs(number) < 2^53 then return number end
end

function ns.VariantKey(itemID, link)
    if not ns.MatchingLink(itemID, link) then return end
    local item = link:match("^item:([^|]+)") or link:match("|Hitem:([^|]+)")
    local fields = {}
    for value in (item .. ":"):gmatch("([^:]*):") do
        fields[#fields + 1] = value
    end

    -- Skip fields 8-12 because instance IDs and viewer details can differ across matching copies.
    local traits = {}
    for index = 2, 7 do
        local value = integer(fields[index])
        if not value then return end
        if value ~= 0 then traits[#traits + 1] = index .. "=" .. value end
    end
    local bonuses = integer(fields[13])
    if not bonuses or bonuses < 0 or (bonuses > 0 and #fields < 13 + bonuses) then return end
    for index = 14, 13 + bonuses do
        local bonus = integer(fields[index])
        if not bonus or bonus == 0 then return end
        traits[#traits + 1] = "b" .. bonus
    end
    local offset = 14 + bonuses
    local modifiers = integer(fields[offset])
    if not modifiers or modifiers < 0 or (modifiers > 0 and #fields < offset + 2 * modifiers) then return end
    for index = offset + 1, offset + 2 * modifiers, 2 do
        local kind = integer(fields[index])
        if not kind then return end
        if kind == MOD_TIMEWALKER_LEVEL or kind == MOD_STAT_1 or kind == MOD_STAT_2 then
            local value = integer(fields[index + 1])
            if not value then return end
            traits[#traits + 1] = "m" .. kind .. "=" .. value
        end
    end
    if #traits == 0 then return tostring(itemID) end
    table.sort(traits)
    return itemID .. ":" .. table.concat(traits, ":")
end
