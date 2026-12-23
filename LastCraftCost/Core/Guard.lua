local _, ns = ...

function ns.IsReadable(value)
    if issecretvalue and issecretvalue(value) then return false end
    if canaccessvalue and not canaccessvalue(value) then return false end
    return true
end

function ns.Readable(value)
    if ns.IsReadable(value) then return value end
    return nil
end

function ns.ReadableTable(value)
    value = ns.Readable(value)
    if type(value) == "table" and (not canaccesstable or canaccesstable(value)) then
        return value
    end
end

function ns.ItemID(value)
    value = ns.Readable(value)
    if type(value) == "number" and value > 0 and value < 2147483648 and value == math.floor(value) then
        return value
    end
end

function ns.ValidPrice(value)
    value = ns.Readable(value)
    if type(value) == "number" and value > 0 and value < math.huge then return value end
end

function ns.WholeCopper(value)
    value = ns.ValidPrice(value)
    if value and value == math.floor(value) then return value end
end

function ns.LinkItemID(link)
    link = ns.Readable(link)
    if type(link) ~= "string" then return end
    local id, delimiter = link:match("^item:(%d+)(.?)")
    if not id then id, delimiter = link:match("|Hitem:(%d+)(.?)") end
    if delimiter == "" or delimiter == ":" or delimiter == "|" then return ns.ItemID(tonumber(id)) end
end

function ns.MatchingLink(itemID, link)
    itemID = ns.ItemID(itemID)
    if itemID and ns.LinkItemID(link) == itemID then return link end
end

function ns.DisplayItemName(text)
    text = ns.Readable(text)
    if type(text) ~= "string" then return end
    local first = text:match("|c(.-)|r")
    if not first then return end
    local name = first:match("^%x%x%x%x%x%x%x%x(.*)") or first:match("^n[^:]+:(.*)")
    if name then
        name = name:gsub("%s*|[AT][^|]+|[at]%s*$", "")
        if name ~= "" then return name end
    end
end

local MOD_TIMEWALKER_LEVEL, MOD_STAT_1, MOD_STAT_2 = 9, 29, 30

function ns.VariantKey(itemID, link)
    link = ns.Readable(link)
    local item = type(link) == "string" and link:match("item:([^|]+)")
    if not item or not ns.ItemID(itemID) then return end
    local fields = {}
    for value in (item .. ":"):gmatch("([^:]*):") do
        fields[#fields + 1] = tonumber(value) or 0
    end
    if fields[1] ~= itemID then return end

    -- Skip fields 8-12 because instance IDs and viewer details can differ across matching copies.
    local traits = {}
    for index = 2, 7 do
        local value = fields[index] or 0
        if value ~= 0 then traits[#traits + 1] = index .. "=" .. value end
    end
    local bonuses = fields[13] or 0
    if bonuses < 0 or (bonuses > 0 and #fields < 13 + bonuses) then return end
    for index = 14, 13 + bonuses do
        if fields[index] == 0 then return end
        traits[#traits + 1] = "b" .. fields[index]
    end
    local offset = 14 + bonuses
    local modifiers = fields[offset] or 0
    if modifiers < 0 or (modifiers > 0 and #fields < offset + 2 * modifiers) then return end
    for index = offset + 1, offset + 2 * modifiers, 2 do
        local kind = fields[index]
        if kind == MOD_TIMEWALKER_LEVEL or kind == MOD_STAT_1 or kind == MOD_STAT_2 then
            traits[#traits + 1] = "m" .. kind .. "=" .. fields[index + 1]
        end
    end
    if #traits == 0 then return tostring(itemID) end
    table.sort(traits)
    return itemID .. ":" .. table.concat(traits, ":")
end
