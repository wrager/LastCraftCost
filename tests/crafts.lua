local _, ns = ...
local recipe, item = 2334, 2458
local otherRecipe, otherItem = 2335, 2459
local enchantBracer = 7418
local now = 1800000000
local hooked, recipeLevel, onCraftCall
local ah, npc = { [1] = 11, [2] = 9 }, { [1] = 10, [2] = 20 }
local slots = {
    { dataSlotIndex = 1, required = true, quantityRequired = 2, reagents = { { itemID = 1 } } },
    { dataSlotIndex = 2, required = true, quantityRequired = 1, reagents = { { itemID = 2 } } },
    { dataSlotIndex = 3, required = false, quantityRequired = 1, reagents = { { itemID = 3 } } },
}
local plan = { outputItemID = item, quantityMin = 1, quantityMax = 1, reagentSlotSchematics = slots }
Auctionator = { API = { v1 = {
    GetAuctionPriceByItemID = function(_, id) return ah[id] end,
    GetVendorPriceByItemID = function(_, id) return npc[id] end,
} } }
C_TradeSkillUI = {
    GetRecipeInfo = function(id) return id == recipe or id == enchantBracer end,
    GetRecipeSchematic = function(id, recraft, level)
        assert(not recraft)
        recipeLevel = level
        if id == recipe then return plan end
        if id == enchantBracer then
            return { quantityMin = 1, quantityMax = 1, reagentSlotSchematics = slots }
        end
        if id == otherRecipe then
            return { outputItemID = otherItem, quantityMin = 1, quantityMax = 1, reagentSlotSchematics = slots }
        end
    end,
}
local crafter, surname, class = "First", "Smith", "WARRIOR"
function UnitName(unit)
    assert(unit == "player")
    return crafter, surname
end
function GetUnitName(unit, showSurname)
    assert(showSurname)
    local first, surname = UnitName(unit)
    return surname and first .. " " .. surname or first
end
function UnitClass(unit)
    assert(unit == "player")
    return "Class", class
end
function time() return now end
GetTime = time
function hooksecurefunc(owner, method, fn)
    assert(owner == C_TradeSkillUI and method == "CraftRecipe", "Only hook CraftRecipe")
    assert(not hooked, "Only one CraftRecipe hook is needed")
    hooked = true
    local original = owner[method]
    owner[method] = function(...)
        original(...)
        fn(...)
    end
end
ns.OpenMarket("3:Alpha Alliance")
ns.AttachCrafts()
assert(not hooked, "Craft hooks require callable APIs")
function C_TradeSkillUI.CraftRecipe(...)
    if onCraftCall then onCraftCall(...) end
end
function C_TradeSkillUI.CraftEnchant() end
ns.AttachCrafts()
ns.AttachCrafts()
assert(hooked)
local begin = function(...) C_TradeSkillUI.CraftRecipe(...) end
local e = ns.CraftEvents

local function success(guid)
    now = now + 1
    return e.UNIT_SPELLCAST_SUCCEEDED("player", guid, recipe)
end
local function batch() return ns.batches[item] end
local function cost() return batch() and batch().cost end
local function craft(guid, choices)
    begin(recipe, 1, choices)
    success(guid)
end

e.TRADE_SKILL_CRAFT_BEGIN(recipe)
begin(recipe, 2, {})
e.UNIT_SPELLCAST_SUCCEEDED("party1", "foreign", recipe)
e.UNIT_SPELLCAST_SUCCEEDED("player", "unrelated", 1)
assert(not batch())
assert(success("first"))
assert(cost() == 29, "A successful craft immediately records the unit cost from the recipe")
assert(batch().date == now and batch().player == "First Smith")
assert(batch().class == "WARRIOR" and batch().source == "craft")
for key in pairs(batch()) do
    assert(key == "cost" or key == "date" or key == "player" or key == "class" or key == "source")
end

crafter, surname, class = "Second", nil, "MAGE"
ah[2] = 5
assert(not success("first"))
assert(cost() == 29 and batch().player == "First Smith", "A duplicate success event must leave the cost unchanged")
e.TRADE_SKILL_CRAFT_BEGIN(recipe)
assert(success("second"))
assert(batch().class == "MAGE")
assert(cost() == 25 and batch().player == "Second" and batch().date == now, "The latest successful craft replaces the previous one")
ah[2] = 9
assert(cost() == 25, "A new scan must leave the previous craft cost unchanged")

local saved = batch()
begin(recipe, 7)
e.UNIT_SPELLCAST_INTERRUPTED("player", "cancel", recipe)
begin(recipe, 1)
e.UNIT_SPELLCAST_FAILED("player", "fail", recipe)
assert(batch() == saved)
begin(recipe, 7)
success("partial")
e.TRADE_SKILL_CRAFT_BEGIN(recipe)
e.UNIT_SPELLCAST_INTERRUPTED("player", "next", recipe)
assert(cost() == 29, "Cancelling the remaining crafts preserves the last successful craft")

local choices = { { dataSlotIndex = 3, reagent = { itemID = 3 }, quantity = 1 } }
ah[3] = 11
begin(recipe, 1, choices, 3)
assert(recipeLevel == 3)
begin(recipe, 1, choices, "invalid")
assert(recipeLevel == nil, "An invalid level must not reach the schematic")
saved = batch()
e.TRADE_SKILL_CRAFT_BEGIN(enchantBracer)
assert(not e.UNIT_SPELLCAST_SUCCEEDED("player", "enchant", enchantBracer))
assert(batch() == saved and not ns.batches[enchantBracer], "An enchant without an output leaves estimates intact")
success("after-enchant")
assert(cost() == 29, "An enchant without an output clears the unstarted selection")
begin(recipe, 1, choices)
now = now + 60
e.TRADE_SKILL_CRAFT_BEGIN(recipe)
success("delayed")
assert(cost() == 40, "A late start must preserve the selected reagents")

begin(recipe, 1, choices)
e.UNIT_SPELLCAST_FAILED_QUIET("player", "rejected", recipe)
success("after-refusal")
assert(cost() == 29, "An explicit failure must discard the pending selection")
onCraftCall = function(id)
    onCraftCall = nil
    e.UNIT_SPELLCAST_FAILED_QUIET("player", "sync-rejected", id)
end
begin(recipe, 1, choices)
e.TRADE_SKILL_CRAFT_BEGIN(recipe)
success("after-sync-refusal")
assert(cost() == 29, "A synchronous failure inside CraftRecipe before hooksecurefunc must not stick")
local function reject(id)
    onCraftCall = nil
    e.UNIT_SPELLCAST_FAILED_QUIET("player", "between-crafts", id)
end
begin(recipe, 2)
success("basic-first")
onCraftCall = reject
begin(recipe, 1, choices)
e.TRADE_SKILL_CRAFT_BEGIN(recipe)
success("basic-second")
assert(cost() == 29, "A rejected choice changed the cost of the next craft to " .. cost())
begin(recipe, 3, choices)
success("optional-first")
onCraftCall = reject
begin(recipe, 1)
onCraftCall = reject
begin(otherRecipe, 1)
e.TRADE_SKILL_CRAFT_BEGIN(recipe)
success("optional-second")
assert(cost() == 40, "Failed attempts must preserve the optional reagent of a running series")
e.UPDATE_TRADESKILL_CAST_STOPPED(false)
success("stopped-optional")
assert(cost() == 29, "A stopped series must release its optional reagent")

for _, failure in ipairs({ e.UNIT_SPELLCAST_FAILED, e.UNIT_SPELLCAST_FAILED_QUIET }) do
    for _, event in ipairs({ "unhooked", "begin", "start", "close", "stop", "success", "rejected" }) do
        begin(recipe, 2, choices)
        success("first-" .. event)
        local guid = "next-" .. event
        if event == "rejected" then
            onCraftCall = function(id)
                onCraftCall = nil
                failure("player", "denied", id)
                e.UNIT_SPELLCAST_START("party1", "foreign", id)
                failure("player", "unrelated", 1)
                e.UNIT_SPELLCAST_SUCCEEDED("player", "unrelated", 1)
            end
            begin(recipe, 1)
        else
            failure("player", "full", recipe)
            if event == "close" then e.TRADE_SKILL_CLOSE() end
            if event == "stop" then e.UPDATE_TRADESKILL_CAST_STOPPED(false) end
            if event == "success" then e.UNIT_SPELLCAST_SUCCEEDED("player", "immediate", recipe) end
            if event ~= "unhooked" then
                onCraftCall = function(id)
                    onCraftCall = nil
                    if event == "begin" then e.TRADE_SKILL_CRAFT_BEGIN(id) end
                    if event == "start" then e.UNIT_SPELLCAST_START("player", guid, id) end
                end
                begin(recipe, 1, {})
            end
        end
        e.TRADE_SKILL_CRAFT_BEGIN(recipe)
        success(guid)
        assert(cost() == (event == "rejected" and 40 or 29), event .. " after failure cost " .. cost())
    end
end

begin(recipe, 1, choices)
e.TRADE_SKILL_CLOSE()
e.TRADE_SKILL_CRAFT_BEGIN(recipe)
success("after-close")
assert(cost() == 29, "Closing the profession window must clear an unstarted selection")
begin(recipe, 1, choices)
begin(recipe, 1, {})
success("replaced")
assert(cost() == 29, "A new request for the same recipe replaces the pending selection")

onCraftCall = function(id)
    onCraftCall = nil
    e.TRADE_SKILL_CRAFT_BEGIN(id)
    e.UNIT_SPELLCAST_START("player", "sync-started", id)
end
begin(recipe, 2, choices)
e.TRADE_SKILL_CRAFT_BEGIN(enchantBracer)
begin(recipe, 1, {})
e.UNIT_SPELLCAST_FAILED_QUIET("player", "rejected-mid-cast", recipe)
e.TRADE_SKILL_CLOSE()
success("sync-started")
assert(cost() == 40, "Rejected mid-cast clicks and closing the window must not wipe an active cast")
e.TRADE_SKILL_CRAFT_BEGIN(recipe)
e.UNIT_SPELLCAST_START("player", "second-in-series", recipe)
begin(otherRecipe, 1)
success("second-in-series")
assert(cost() == 40, "The second craft in a series must keep optional reagents despite mid-cast clicks")

local secret, blocked = {}, { choices[1] }
local closed = setmetatable({}, { __index = function() error("Inaccessible schematic data") end })
function issecretvalue(value) return value == secret end
function canaccesstable(value) return value ~= blocked and value ~= closed end
local original = plan
for _, field in ipairs({ "plan", "output", "slots", "slot", "required", "options", "first" }) do
    ns.SaveRecord(item, 40)
    local options = field == "options" and closed or { field == "first" and closed or { itemID = 2 } }
    local slot = { required = field == "required" and secret or true, quantityRequired = 1, reagents = options }
    plan = field == "plan" and closed or {
        outputItemID = field == "output" and secret or item, quantityMin = 1, quantityMax = 1,
        reagentSlotSchematics = field == "slots" and closed or { slots[1], field == "slot" and closed or slot },
    }
    craft("inaccessible-" .. field)
    if field == "plan" or field == "output" then
        assert(cost() == 40, "An unknown output cannot replace a known estimate")
    else
        assert(not batch(), "Incomplete materials cannot produce a partial cost: " .. field)
    end
end
plan = original
begin(nil, "bad", "bad")
begin(secret, secret, secret)
begin(recipe, "bad", "bad")
success("invalid-arguments")
assert(cost() == 29)
saved = batch()
begin(recipe, 1, blocked)
e.UNIT_SPELLCAST_INTERRUPTED("player", "blocked-cancel", recipe)
assert(batch() == saved, "An interrupted craft with unreadable choices must keep the previous estimate")
for index, selection in ipairs({ blocked, secret }) do
    ns.SaveRecord(item, 40)
    begin(recipe, 1, selection)
    assert(cost() == 40, "An unreadable selection must leave the previous estimate intact until success")
    success("blocked-selection-" .. index)
    assert(not batch(), "An unreadable selection must clear the estimate after success, got " .. tostring(cost()))
end
craft("flat", { "bad", secret, { quantity = secret, dataSlotIndex = 3, itemID = 3 },
    { dataSlotIndex = 3, itemID = 3, quantity = 1 } })
assert(cost() == 40, "Keep the flat selection after skipping invalid choices")

begin(recipe, 3, choices)
choices[1] = nil
success("released")
assert(cost() == 40, "Clearing the selection after CraftRecipe must preserve the optional reagent, got " .. tostring(cost()))
ah[3] = 12
e.TRADE_SKILL_CRAFT_BEGIN(recipe)
success("released-again")
assert(cost() == 41, "The next craft must price the same selection at the new price")
e.UNIT_SPELLCAST_INTERRUPTED("player", "interrupted", recipe)
assert(cost() == 41)
e.TRADE_SKILL_CRAFT_BEGIN(recipe)
success("without-selection")
assert(cost() == 29, "An interrupted series must not leave selected reagents behind")

slots[1].reagents[2] = { itemID = 3 }
local choice = { dataSlotIndex = 1, reagent = { itemID = 3 }, quantity = 1 }
begin(recipe, 2, { choice, { dataSlotIndex = 1, reagent = { itemID = 1 }, quantity = 1 } })
choice.reagent.itemID = 2
choice.dataSlotIndex, choice.quantity = 3, 2
success("reused")
assert(cost() == 31, "Keep both choices for a split slot even if the caller reuses nested tables")
slots[1].reagents[2] = nil
e.TRADE_SKILL_CRAFT_BEGIN(otherRecipe)
e.UNIT_SPELLCAST_SUCCEEDED("player", "other", otherRecipe)
assert(ns.batches[otherItem].cost == 29 and cost() == 31, "A different recipe starts without the previous selection")

ah[2], npc[2] = nil, nil
begin(recipe, 2)
success("missing")
assert(batch() == nil, "A missing price must clear the previous cost")
ah[2] = 20
assert(not cost())
success("priced")
assert(cost() == 40, "Each successful craft in a series uses the prices at the time of success")

e.TRADE_SKILL_CRAFT_BEGIN(recipe)
ah[2] = 9
success("external")
assert(cost() == 29)
plan.quantityMin, plan.quantityMax = 1, 2
success("without-begin")
assert(cost() == 20, "Divide 29c by 1.5 and round only the result")
plan.quantityMax = nil
ns.SaveRecord(item, 40, "vendor")
craft("unknown-output")
assert(batch() == nil)
plan.quantityMin, plan.quantityMax = 2, 1
craft("invalid-output")
assert(batch() == nil)

npc[1], ah[2], ah[3] = 3.5, 2, 11
plan.quantityMin, plan.quantityMax = 2, 2
craft("optional", { { dataSlotIndex = 3, reagent = { itemID = 3 }, quantity = 1 } })
assert(cost() == 10)
plan.quantityMin, plan.quantityMax = 1, 1
slots[1].reagents[2] = { itemID = 3 }
craft("ambiguous")
assert(batch() == nil)
begin(recipe, 3, { { dataSlotIndex = 1, reagent = { itemID = 3 }, quantity = 2 } })
success("chosen")
assert(cost() == 24)
ah[3] = 10
e.TRADE_SKILL_CRAFT_BEGIN(recipe)
success("chosen-again")
assert(cost() == 22, "Repeated crafts use the selected reagent")
e.UPDATE_TRADESKILL_CAST_STOPPED(false)
success("after-stop")
assert(batch() == nil, "Stopping a series clears the reagent selection for the next one")

slots[1].reagents[2] = nil
slots[1].quantityRequired = 100
npc[1] = 7 / 100
craft("vendor-stack")
assert(cost() == 9, "The stack costs 7c and the other reagent costs 2c")
slots[2].required = false
craft("one-stack")
assert(cost() == 7, "One stack of 100 costs 7c")
slots[1].quantityRequired = 101
craft("one-extra")
assert(cost() == 8, "Round up the extra 0.07c")

slots[1].quantityRequired, ah[1], npc[1] = 1, 1200, nil
plan.quantityMin, plan.quantityMax = 2, 2
craft("two")
assert(cost() == 600, "Two parts made from 12s of materials cost 6s each")
plan.quantityMin, plan.quantityMax = 1, 3
craft("one-to-three")
assert(cost() == 600, "Use the midpoint for a yield of 1 to 3 parts")

slots[1].quantityRequired, ah[1] = 2, 2^53 - 1
craft("inexact-total")
assert(not cost(), "An unsafe reagent total cannot be used to calculate a unit cost")
ah[1] = 1200
craft("safe-total")
assert(cost() == 1200)
slots[1].quantityRequired, ah[1] = 1001, 99999999999
craft("half-copper")
assert(cost() == 50049999999500, "Round a large unit cost ending in half a copper up")

saved = batch()
C_TradeSkillUI.GetRecipeInfo = nil
success("missing-info")
C_TradeSkillUI = nil
success("missing-api")
assert(batch() == saved)
