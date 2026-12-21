local _, ns = ...
local recipe, item = 2334, 2458
local otherRecipe, otherItem = 2335, 2459
local now, begin, refreshes = 1800000000, nil, 0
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
    GetRemainingRecasts = function() return 0 end,
    GetRecipeInfo = function(id) return id == recipe end,
    GetRecipeSchematic = function(id, recraft)
        assert(not recraft)
        if id == recipe then return plan end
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
    assert(owner == C_TradeSkillUI and method == "CraftRecipe")
    begin = fn
end
ns.batches = {}
function ns.ScheduleRefresh() refreshes = refreshes + 1 end
ns.AttachCrafts()
local e = ns.CraftEvents

local function success(guid)
    now = now + 1
    e.UNIT_SPELLCAST_SUCCEEDED("player", guid, recipe)
end
local function batch() return ns.batches[item] end
local function cost() return batch().cost end
local function craft(guid, choices)
    begin(recipe, 1, choices)
    success(guid)
end

e.TRADE_SKILL_CRAFT_BEGIN(recipe)
begin(recipe, 2, {})
e.UNIT_SPELLCAST_SUCCEEDED("party1", "foreign", recipe)
e.UNIT_SPELLCAST_SUCCEEDED("player", "unrelated", 1)
assert(not batch())
success("first")
assert(batch().complete and cost() == 29, "A successful craft immediately records the unit cost from the recipe")
assert(not e.TRADE_SKILL_ITEM_CRAFTED_RESULT and not e.CHAT_MSG_LOOT)
assert(batch().date == now and batch().crafter == "First Smith" and refreshes == 1)
assert(batch().crafterClass == "WARRIOR")
for key in pairs(batch()) do
    assert(key == "complete" or key == "cost" or key == "date" or key == "crafter" or key == "crafterClass")
end

crafter, surname, class = "Second", nil, "MAGE"
ah[2] = 5
success("first")
assert(cost() == 29 and batch().crafter == "First Smith" and refreshes == 1, "A duplicate success event must leave the cost unchanged")
e.TRADE_SKILL_CRAFT_BEGIN(recipe)
success("second")
assert(batch().crafterClass == "MAGE")
assert(cost() == 25 and batch().crafter == "Second" and batch().date == now and refreshes == 2, "The latest successful craft replaces the previous one")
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
begin(recipe, 3, choices)
choices[1] = nil
ah[3] = 11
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
assert(not batch().complete and not cost(), "A missing price must clear the previous cost")
ah[2] = 20
assert(not cost())
success("priced")
assert(batch().complete and cost() == 40, "Each successful craft in a series uses the prices at the time of success")

e.TRADE_SKILL_CRAFT_BEGIN(recipe)
ah[2] = 9
success("external")
assert(cost() == 29)
plan.quantityMin, plan.quantityMax = 1, 2
success("without-begin")
assert(cost() == 20, "Divide 29c by 1.5 and round only the result")
plan.quantityMax = nil
craft("unknown-output")
assert(not batch().complete and not cost())
plan.quantityMin, plan.quantityMax = 2, 1
craft("invalid-output")
assert(not batch().complete and not cost())

npc[1], ah[2], ah[3] = 3.5, 2, 11
plan.quantityMin, plan.quantityMax = 2, 2
craft("optional", { { dataSlotIndex = 3, reagent = { itemID = 3 }, quantity = 1 } })
assert(cost() == 10)
plan.quantityMin, plan.quantityMax = 1, 1
slots[1].reagents[2] = { itemID = 3 }
craft("ambiguous")
assert(not batch().complete)
begin(recipe, 3, { { dataSlotIndex = 1, reagent = { itemID = 3 }, quantity = 2 } })
success("chosen")
assert(cost() == 24)
ah[3] = 10
e.TRADE_SKILL_CRAFT_BEGIN(recipe)
success("chosen-again")
assert(cost() == 22, "Repeated crafts use the selected reagent")
e.UPDATE_TRADESKILL_CAST_STOPPED(false)
success("after-stop")
assert(not batch().complete, "Stopping a series clears the reagent selection for the next one")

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
