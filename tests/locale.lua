local addonName, ns = ...
local loadLocale = compileAddon(localeSource, "@Core/Locale.lua")
local translations = {}
local required = {
    "sourceCraft", "sourceVendor", "sourceAuction", "age", "unit", "saleProfit", "quantity", "profit",
    "shiftDetails", "shiftHint",
    "pricePriority", "pricePriorityHint", "tsmUI", "tsmUIHint", "statusInactive", "statusDegraded",
}
local sources = {
    craft = { "sourceCraft", "LastCost: Crafted" },
    vendor = { "sourceVendor", "LastCost: Vendor buy" },
    auction = { "sourceAuction", "LastCost: Auction buy" },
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
    translations[code] = text
    for _, key in ipairs(required) do
        assert(type(text[key]) == "string" and text[key]:find("%S"), code .. "." .. key)
    end
    local chinese = code == "zhCN" or code == "zhTW"
    local separator = chinese and string.char(239, 188, 154) or code == "frFR" and " :" or ":"
    local seen = {}
    for source, field in pairs(sources) do
        local label = text[field[1]]
        assert(label:match("^LastCost") and label:sub(-#separator) ~= separator and not seen[label], code)
        assert((label == field[2]) == english, code .. "." .. source)
        assert(ns.SourceLabel(source) == label and ns.SaleSourceLabel(source) == label .. separator, code)
        seen[label] = true
    end
    assert(ns.SourceLabel(nil) == text.sourceCraft and ns.SourceLabel("unknown") == text.sourceCraft, code)
    assert(ns.SaleSourceLabel(nil) == text.sourceCraft .. separator, code)
    assert(text.saleProfit == text.profit .. separator, code)
    for _, key in ipairs({ "pricePriorityHint", "statusInactive" }) do
        assert(text[key]:find("Auctionator", 1, true) and text[key]:find("TradeSkillMaster", 1, true), code .. "." .. key)
        if english then
            for _, term in ipairs({ "vendor and auction purchases", "saved costs", "craft cost", "market quotes" }) do
                assert(text[key]:lower():find(term, 1, true), key .. ": " .. term)
            end
        end
    end
    if english then assert(text.statusDegraded:find("estimates", 1, true), code .. ".statusDegraded") end
    assert(text.shiftDetails:find("Shift", 1, true) and text.shiftHint:find("Shift", 1, true), code)
    if code == "koKR" then assert(text.unit:sub(1, 2) == "/ ") end
    assert(text.age:find("%d", 1, true) and text.quantity:find("%d", 1, true), code)
    assert(string.format(text.quantity, 14):find("14"), code)
    local space = code == "ruRU" and "" or " "
    assert(ns.WithUnit("248") == "248" .. space .. text.unit, code)
    assert(ns.WithUnit("248", 1) == ns.WithUnit("248"), code)
    assert(ns.WithUnit("6944", 28) == "6944" .. space .. string.format(text.quantity, 28), code)
    if code == "ruRU" then
        assert(ns.WithUnit("248"):find("^248/%S") and ns.WithUnit("6944", 28):find("^6944/28 "), code)
        assert(text.age:match("^%%d %S+$"), code)
    end
    local comma = code == "ruRU" or code == "deDE" or code == "esES" or code == "frFR"
        or code == "itIT" or code == "ptBR" or code == "ptPT"
    local decimal = comma and "," or "."
    assert(ns.FormatPercent(50, 248) == "+20" .. decimal .. "2%", code)
    assert(ns.FormatPercent(1408, 6944) == "+20" .. decimal .. "3%", code)
    assert(ns.FormatPercent(-20, 248) == "-8" .. decimal .. "1%", code)
    assert(ns.FormatPercent(0, 248) == "0%", code)
    assert(ns.FormatPercent(1, 10000) == "+<0" .. decimal .. "1%", code)
    assert(ns.FormatPercent(-1, 10000) == "-<0" .. decimal .. "1%", code)
    if text.single ~= nil then
        assert(type(text.single) == "string" and text.single:find("%S") and not text.single:find("%", 1, true), code)
    else
        assert(string.format(text.quantity, 1):find("1"), code)
    end
    for age, days in pairs({ [-1] = 0, [0] = 0, [86399] = 0, [86400] = 1, [172800] = 2 }) do
        assert(ns.AgeBadge(now - age) == "(" .. string.format(text.age, days) .. ")", code)
    end
    if english then assert(ns.AgeBadge(now - 172800) == "(2d ago)") end
    assert(ns.AgeBadge(nil) == nil, code)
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
