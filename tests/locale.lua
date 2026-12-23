local addonName, ns = ...
local loadLocale = compileAddon(localeSource, "@Core/Locale.lua")
local translations = {}
local required = {
    "lastCraft", "age", "unit", "saleProfit", "quantity", "breakEven", "profit",
    "pricePriority", "pricePriorityHint", "saleCost", "tsmUI", "tsmUIHint", "statusInactive", "statusDegraded",
}
local now = 1800000000
function time() return now end
function date(format, timestamp)
    assert(format == "*t" and type(timestamp) == "number")
    return { month = 12, day = 20, hour = 8, min = 5 }
end

local count = 0
for code in localeCodes:gmatch("%S+") do
    assert(not translations[code], code)
    count = count + 1
    clientLocale = code
    loadLocale(addonName, ns)
    local text = ns.Text
    local english = code == "enUS" or code == "enGB" or code == "unknown"
    assert((text.lastCraft == "Last crafted") == english, code)
    if english then assert(text.statusDegraded:find("estimates", 1, true), code .. ".statusDegraded") end
    translations[code] = text
    for _, key in ipairs(required) do
        assert(type(text[key]) == "string" and text[key]:find("%S"), code .. "." .. key)
    end
    local chinese = code == "zhCN" or code == "zhTW"
    local separator = chinese and string.char(239, 188, 154) or code == "frFR" and " :" or ":"
    assert(text.saleCost == text.lastCraft .. separator and text.saleProfit:sub(-#separator) == separator, code)
    if code == "koKR" then assert(text.unit:sub(1, 2) == "/ ") end
    assert(text.age:find("%d", 1, true) and text.quantity:find("%d", 1, true), code)
    assert(string.format(text.quantity, 14):find("14"), code)
    if text.single ~= nil then
        assert(type(text.single) == "string" and text.single:find("%S") and not text.single:find("%", 1, true), code)
    else
        assert(string.format(text.quantity, 1):find("1"), code)
    end
    for age, days in pairs({ [-1] = 0, [0] = 0, [86399] = 0, [86400] = 1, [259200] = 3 }) do
        local prefix = text.saleCost .. (chinese and "" or " ")
        assert(ns.CraftAge(now - age) == prefix .. string.format(text.age, days), code)
    end
    local day
    if text.monthDay then
        day = string.format(text.monthDay, 12, 20)
        assert(day:find("12.*20"), code)
    else
        assert(#text.months == 12, code)
        for _, month in ipairs(text.months) do assert(month:find("%S"), code) end
        day = "20" .. (text.daySuffix or " ") .. text.months[12]
    end
    assert(ns.CraftDate(now) == day .. " 08:05", code)
end
assert(count == 14)

for alias, target in pairs({ unknown = "enUS", enGB = "enUS", ptPT = "ptBR" }) do
    for key, value in pairs(translations[target]) do
        local actual = translations[alias][key]
        if key == "months" then
            assert(table.concat(actual, ",") == table.concat(value, ","), alias)
        else
            assert(actual == value, alias .. "." .. key)
        end
    end
end
