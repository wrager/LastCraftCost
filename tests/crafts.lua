local _, ns = ...
local recipe, item = 2334, 2458
local otherRecipe, otherItem = 2335, 2459
local now, hooked = 1800000000, {}
local enchantCalls, craftCalls, recipeLevel, onCraftCall = 0, 0, nil, nil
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
    GetRecipeInfo = function(id) return id == recipe end,
    GetRecipeSchematic = function(id, recraft, level)
        assert(not recraft)
        recipeLevel = level
        if id == recipe then return plan end
        if id == 999 then return {} end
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
    assert(owner == C_TradeSkillUI and (method == "CraftRecipe" or method == "CraftEnchant"))
    assert(not hooked[method], "Only one " .. method .. " hook is needed")
    hooked[method] = true
    local original = owner[method]
    owner[method] = function(...)
        original(...)
        fn(...)
    end
end
ns.OpenMarket("3:Alpha Alliance")
ns.AttachCrafts()
assert(not hooked.CraftRecipe and not hooked.CraftEnchant, "Craft hooks require callable APIs")
function C_TradeSkillUI.CraftRecipe(...)
    craftCalls = craftCalls + 1
    if onCraftCall then onCraftCall(...) end
end
function C_TradeSkillUI.CraftEnchant(...)
    enchantCalls = enchantCalls + 1
    if onCraftCall then onCraftCall(...) end
end
ns.AttachCrafts()
ns.AttachCrafts()
assert(hooked.CraftRecipe and hooked.CraftEnchant)
local begin = function(...) C_TradeSkillUI.CraftRecipe(...) end
local enchant = function(...) C_TradeSkillUI.CraftEnchant(...) end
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
assert(batch().date == now and batch().crafter == "First Smith")
assert(batch().crafterClass == "WARRIOR")
for key in pairs(batch()) do
    assert(key == "cost" or key == "date" or key == "crafter" or key == "crafterClass")
end

crafter, surname, class = "Second", nil, "MAGE"
ah[2] = 5
assert(not success("first"))
assert(cost() == 29 and batch().crafter == "First Smith", "A duplicate success event must leave the cost unchanged")
e.TRADE_SKILL_CRAFT_BEGIN(recipe)
assert(success("second"))
assert(batch().crafterClass == "MAGE")
assert(cost() == 25 and batch().crafter == "Second" and batch().date == now, "The latest successful craft replaces the previous one")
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
assert(enchantCalls == 0, "CraftEnchant has not been called yet")
enchant(recipe, 1, choices, { bag = 0, slot = 1 })
assert(enchantCalls == 1)
success("enchant")
assert(cost() == 40 and recipeLevel == nil, "An enchant location must not act as a recipe level")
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
begin(999, 1)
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

begin(recipe, 1, choices)
begin(999, 1)
success("after-enchant")
assert(cost() == 29, "A recipe without an output item clears the previous selection")

local secret, blocked = {}, { choices[1] }
function issecretvalue(value) return value == secret end
function canaccesstable(value) return value ~= blocked end
begin(nil, "bad", "bad")
begin(secret, secret, secret)
begin(recipe, "bad", "bad")
success("invalid-arguments")
assert(cost() == 29)
begin(recipe, secret, blocked)
success("blocked-arguments")
assert(cost() == 29)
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

saved = batch()
C_TradeSkillUI.GetRecipeInfo = nil
success("missing-info")
C_TradeSkillUI = nil
success("missing-api")
assert(batch() == saved)
