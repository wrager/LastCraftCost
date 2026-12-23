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
    local age, stamp = ns.CraftAge(ts), ns.CraftDate(ts)
    assert(age == nil and stamp == nil, "Invalid craft date accepted: " .. tostring(ts))
end
assert(ns.CraftAge(4102444800) and ns.CraftDate(4102444800))

LastCraftCostDB = "corrupt"
ns.InitStore()
assert(LastCraftCostDB.version == 1)
local key, item = "3:Alpha Alliance", 2841
local valid = { complete = true, cost = 248, date = 1e30, extra = "kept" }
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
market[8] = { cost = 20, crafter = {}, crafterClass = true }
LastCraftCostDB = { version = 0 / 0, [key] = market, other = other, metadata = "kept" }
ns.OpenMarket(key)
assert(LastCraftCostDB.version == 1 and LastCraftCostDB.metadata == "kept")
assert(ns.batches == market and other[item].complete)
for i = 1, 7 do assert(market[i] == nil) end
assert(not market["2841"] and market[8].cost == 20 and not market[8].crafter and not market[8].crafterClass)
ns.SaveBatch(9, 1.5)
assert(not ns.GetBatch(9))
local batch, cost = ns.GetBatch(item)
assert(batch == valid and cost == 248 and batch.complete == nil and batch.extra == "kept")
assert(not ns.CraftAge(batch.date) and not ns.CraftDate(batch.date))
local validate, validations = ns.WholeCopper, 0
function ns.WholeCopper(value)
    validations = validations + 1
    return validate(value)
end
ns.OpenMarket(key)
assert(validations == 0 and ns.batches == market, "Entering another zone must not revalidate every saved cost")
ns.WholeCopper = validate
ns.SaveBatch(item, nil)
assert(market[item] == nil)
ns.SaveBatch(item, 125, time(), "Test Smith", "MAGE")
batch = ns.GetBatch(item)
assert(batch.cost == 125 and batch.date == time() and batch.complete == nil)
assert(batch.crafter == "Test Smith" and batch.crafterClass == "MAGE")
ns.SaveBatch(item, 130, "bad", "", false)
batch = ns.GetBatch(item)
assert(batch.cost == 130 and not batch.date and not batch.crafter and not batch.crafterClass)
ns.OpenMarket("")
ns.SaveBatch(item, 24)
assert(not ns.GetBatch(item) and ns.batches == nil and market[item] == batch)
LastCraftCostDB.version = 2
ns.OpenMarket("other")
assert(LastCraftCostDB.version == 2 and LastCraftCostDB.metadata == "kept")
assert(ns.GetBatch(item).cost == 10 and market[item] == batch)
for _, timestamp in ipairs({ 0 / 0, math.huge, -1, 0, 4 }) do
    ns.SaveBatch(item, 100, timestamp)
    assert(ns.GetBatch(item).cost == 100 and ns.GetBatch(item).date == nil, "Invalid timestamp " .. tostring(timestamp))
end
ns.OpenMarket("version")
assert(LastCraftCostDB.version == 2 and ns.batches == nil, "A market must not replace the schema version")
