local _, ns = ...
function time() return 1800000000 end
function canaccessvalue(value) return value ~= 4 end
function date(format, ts)
    assert(format == "*t" and ts <= 4102444800, "Date outside supported range")
    if ts == 1 then error("Date unavailable") end
    if ts == 2 then return {} end
    local month = ts == 3 and 13 or 12
    return { month = month, day = 20, hour = 8, min = 5 }
end

for _, ts in ipairs({ 1e30, 4102444801, math.huge, 0 / 0, -1, 0, "bad", 1, 2, 3, 4 }) do
    local age, stamp = ns.AgeBadge(ts), ns.CraftDate(ts)
    assert(age == nil and stamp == nil, "Invalid record date accepted: " .. tostring(ts))
end
assert(ns.AgeBadge(4102444800) == "(" .. string.format(ns.Text.age, 0) .. ")" and ns.CraftDate(4102444800))

local secretName = "Hidden Smith"
function issecretvalue(value) return value == secretName end
local fullName, fallbackName, classToken = "Test Smith-Alpha", "Test", "MAGE"
function GetUnitName(unit, full) assert(unit == "player" and full == true) return fullName end
function UnitName(unit) assert(unit == "player") return fallbackName, "Alpha" end
function UnitClass(unit) assert(unit == "player") return "Mage", classToken, 8 end
local function checkPlayer(expectedName, expectedClass)
    local player, class = ns.CurrentPlayer()
    assert(player == expectedName and class == expectedClass)
end
checkPlayer("Test Smith-Alpha", "MAGE")
for _, invalid in ipairs({ "", true, secretName }) do
    fullName = invalid
    checkPlayer("Test", "MAGE")
end
fullName, classToken = nil, ""
checkPlayer("Test", nil)
GetUnitName, classToken = nil, secretName
checkPlayer("Test", nil)
fallbackName = secretName
checkPlayer(nil, nil)
UnitName, UnitClass = nil, nil
checkPlayer(nil, nil)
assert(ns.ShortName("Test Smith-Alpha") == "Test" and ns.ShortName("Test-Alpha") == "Test")
assert(ns.ShortName("Test") == "Test" and ns.ShortName("Test\tSmith") == "Test")
for _, invalid in ipairs({ "", " Test", "-Alpha", secretName, {}, 123 }) do assert(not ns.ShortName(invalid)) end

LastCostDB = "corrupt"
ns.InitStore()
assert(LastCostDB.version == 1)
local key, item = "3:Alpha Alliance", 2841
local valid = { complete = true, cost = 248, date = 1e30, extra = "kept", crafter = "Old Smith", crafterClass = "WARRIOR" }
local market = {
    [item] = valid,
    [1] = { complete = false, cost = 80 },
    [2] = { cost = -10 },
    [3] = { cost = 0 / 0 },
    [4] = { cost = math.huge },
    [5] = "bad",
    [6] = {},
}
local other = { [item] = { complete = true, cost = 10 } }
market["2841"] = { cost = 100 }
market[7] = { cost = 11.5 }
market[8] = { cost = 20, source = "unknown", crafter = {}, crafterClass = true }
market[9] = { cost = 50, source = "vendor", player = "New Smith", crafter = "Old Smith", class = "MAGE", crafterClass = "PRIEST" }
market[10] = { cost = 60, source = "auction", player = "", crafter = "Other Smith", class = {}, crafterClass = "MAGE" }
LastCostDB = { version = 0 / 0, [key] = market, other = other, metadata = "kept" }
ns.OpenMarket(key)
assert(LastCostDB.version == 1 and LastCostDB.metadata == "kept")
assert(ns.batches == market and other[item].complete)
for i = 1, 7 do assert(market[i] == nil) end
assert(not market["2841"] and market[8].cost == 20 and market[8].source == "craft")
assert(not market[8].player and not market[8].class and not market[8].crafter and not market[8].crafterClass)
assert(market[9].source == "vendor" and market[9].player == "New Smith" and market[9].class == "MAGE")
assert(market[10].source == "auction" and market[10].player == "Other Smith" and market[10].class == "MAGE")
ns.SaveRecord(9, 1.5)
assert(not ns.GetRecord(9))
local batch, cost = ns.GetRecord(item)
assert(batch == valid and cost == 248 and batch.source == "craft" and batch.date == 1e30 and batch.extra == "kept")
assert(batch.player == "Old Smith" and batch.class == "WARRIOR")
assert(not batch.complete and not batch.crafter and not batch.crafterClass)
assert(not ns.AgeBadge(batch.date) and not ns.CraftDate(batch.date))
local validate, validations = ns.WholeCopper, 0
function ns.WholeCopper(value)
    validations = validations + 1
    return validate(value)
end
ns.OpenMarket(key)
assert(validations == 0 and ns.batches == market, "Entering another zone must not revalidate every saved cost")
ns.WholeCopper = validate
ns.SaveRecord(item, nil)
assert(market[item] == nil)
ns.SaveRecord(item, 125, "vendor", time(), "Test Smith", "MAGE")
batch = ns.GetRecord(item)
assert(batch.cost == 125 and batch.source == "vendor" and batch.date == time() and batch.complete == nil)
assert(batch.player == "Test Smith" and batch.class == "MAGE")
ns.SaveRecord(item, 130, "bad source", "bad timestamp", "", false)
batch = ns.GetRecord(item)
assert(batch.cost == 130 and batch.source == "craft" and not batch.date and not batch.player and not batch.class)
ns.OpenMarket("")
ns.SaveRecord(item, 24)
assert(not ns.GetRecord(item) and ns.batches == nil and market[item] == batch)
LastCostDB.version = 2
ns.OpenMarket("other")
assert(LastCostDB.version == 2 and LastCostDB.metadata == "kept")
assert(ns.GetRecord(item).cost == 10 and market[item] == batch)
for _, timestamp in ipairs({ 0 / 0, math.huge, -1, 0, 4 }) do
    ns.SaveRecord(item, 100, "auction", timestamp)
    assert(ns.GetRecord(item).cost == 100 and ns.GetRecord(item).date == nil, "Invalid timestamp " .. tostring(timestamp))
end
ns.OpenMarket("version")
assert(LastCostDB.version == 2 and ns.batches == nil, "A market must not replace the schema version")
