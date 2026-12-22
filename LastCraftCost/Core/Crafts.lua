local _, ns = ...
local events = {}
ns.CraftEvents = events

local activeRecipe, lastGUID
local attached = false
local function recipe(id, count, selected, level)
    id = ns.ItemID(id)
    if not id or type(C_TradeSkillUI) ~= "table" then return end
    count = ns.ItemID(count) or 1
    local ok, plan = pcall(C_TradeSkillUI.GetRecipeSchematic, id, false, level)
    if not ok or not plan then return end
    local output = ns.ItemID(plan.outputItemID)
    if not output then return end
    local minimum, maximum = ns.ItemID(plan.quantityMin), ns.ItemID(plan.quantityMax)
    local units
    if minimum and maximum and minimum <= maximum then units = (minimum + maximum) / 2 end
    -- TradeSkillMaster releases the reagent entries and clears the list as soon as CraftRecipe returns.
    local choices = {}
    selected = ns.ReadableTable(selected)
    if selected then
        for _, choice in ipairs(selected) do
            choice = ns.ReadableTable(choice)
            if choice then
                local reagent = ns.ReadableTable(choice.reagent)
                local itemID = ns.ItemID(reagent and reagent.itemID or choice.itemID)
                local slot = ns.Readable(choice.dataSlotIndex)
                local quantity = ns.ItemID(choice.quantity)
                if type(slot) == "number" and itemID and quantity then
                    choices[#choices + 1] = { dataSlotIndex = slot, itemID = itemID, quantity = quantity }
                end
            end
        end
    end
    return {
        id = id, output = output, units = units, remaining = count, started = false,
        slots = plan.reagentSlotSchematics, selected = choices,
    }
end

local function reagentCost(itemID, count)
    itemID = ns.ItemID(itemID)
    count = ns.ItemID(count)
    local price = itemID and ns.ReagentPrice(itemID)
    if price and count then return price * count end
end

local function materials(craft)
    if not craft.slots or not craft.slots[1] then return end
    local sum = 0
    for _, slot in ipairs(craft.slots) do
        local used = 0
        for _, choice in ipairs(craft.selected) do
            if choice.dataSlotIndex == slot.dataSlotIndex then
                local cost = reagentCost(choice.itemID, choice.quantity)
                if not cost then return end
                used = used + choice.quantity
                sum = sum + cost
            end
        end
        if slot.required ~= false then
            if used == 0 then
                local options = slot.reagents
                if not options or not options[1] or options[2] then return end
                local cost = reagentCost(options[1].itemID, slot.quantityRequired)
                if not cost then return end
                sum = sum + cost
            elseif used ~= slot.quantityRequired then
                return
            end
        end
    end
    if sum > 0 then return sum end
end

local function unitCost(craft)
    if not craft.units then return end
    local total = materials(craft)
    if not total then return end
    local cost = total / craft.units
    -- Vendor prices are per bundle. In Lua, 0.07 * 100 is slightly greater than 7.
    local whole = math.floor(cost)
    if cost - whole <= cost * 1e-14 then return whole end
    return math.ceil(cost)
end

function ns.AttachCrafts()
    if attached or not hooksecurefunc or type(C_TradeSkillUI) ~= "table"
        or type(C_TradeSkillUI.CraftRecipe) ~= "function" then return end
    hooksecurefunc(C_TradeSkillUI, "CraftRecipe", function(id, count, selected, level)
        activeRecipe = recipe(id, count, selected, level)
    end)
    attached = true
end

function events.TRADE_SKILL_CRAFT_BEGIN(id)
    if not activeRecipe or activeRecipe.id ~= ns.ItemID(id) then activeRecipe = recipe(id) end
    if activeRecipe then activeRecipe.started = true end
end

function events.UI_ERROR_MESSAGE()
    if activeRecipe and not activeRecipe.started then activeRecipe = nil end
end

function events.UNIT_SPELLCAST_SUCCEEDED(unit, guid, id)
    if unit ~= "player" or not ns.batches then return end
    id, guid = ns.ItemID(id), ns.Readable(guid)
    if not id or guid and guid == lastGUID then return end
    if not activeRecipe or activeRecipe.id ~= id then
        if type(C_TradeSkillUI) ~= "table" or type(C_TradeSkillUI.GetRecipeInfo) ~= "function" then return end
        if not C_TradeSkillUI.GetRecipeInfo(id) then return end
        activeRecipe = recipe(id)
    end
    if not activeRecipe then return end
    lastGUID = guid
    local cost = unitCost(activeRecipe)
    local _, class = UnitClass("player")
    ns.SaveBatch(activeRecipe.output, cost, time(), ns.Readable(GetUnitName and GetUnitName("player", true)), ns.Readable(class))
    activeRecipe.remaining = activeRecipe.remaining - 1
    activeRecipe.started = false
    if activeRecipe.remaining <= 0 then activeRecipe = nil end
    ns.ScheduleRefresh()
end

local function cancel(unit, _, id)
    if unit == "player" and activeRecipe and activeRecipe.id == ns.ItemID(id) then activeRecipe = nil end
end
events.UNIT_SPELLCAST_INTERRUPTED = cancel
events.UNIT_SPELLCAST_FAILED = cancel
events.UNIT_SPELLCAST_FAILED_QUIET = cancel

function events.UPDATE_TRADESKILL_CAST_STOPPED(isScrapping)
    if not isScrapping then activeRecipe = nil end
end
