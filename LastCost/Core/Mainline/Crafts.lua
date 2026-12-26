local _, ns = ...
local events = {}
ns.CraftEvents = events

local activeRecipe, lastGUID, failure
local attached
local function clock() return GetTime and GetTime() or time and time() end
local function recipe(id, count, selected, level, hooked, guid)
    id = ns.ItemID(id)
    if not id or type(C_TradeSkillUI) ~= "table" then return end
    count = ns.ItemID(count) or 1
    local ok, plan = pcall(C_TradeSkillUI.GetRecipeSchematic, id, false, ns.ItemID(level))
    plan = ok and ns.ReadableTable(plan)
    if not plan then return end
    local output = ns.ItemID(plan.outputItemID)
    if not output then return end
    local minimum, maximum = ns.ItemID(plan.quantityMin), ns.ItemID(plan.quantityMax)
    local units
    if minimum and maximum and minimum <= maximum then units = (minimum + maximum) / 2 end
    -- TradeSkillMaster releases the reagent entries and clears the list as soon as CraftRecipe returns.
    local choices = {}
    local selection = ns.ReadableTable(selected)
    if selection then
        for _, choice in ipairs(selection) do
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
    elseif not ns.IsReadable(selected) or type(selected) == "table" then
        choices = nil
    end
    return {
        id = id, output = output, units = units, remaining = count,
        slots = plan.reagentSlotSchematics, selected = choices, hooked = hooked, guid = guid,
    }
end

local function reagentCost(itemID, count)
    itemID = ns.ItemID(itemID)
    count = ns.ItemID(count)
    local price = itemID and ns.ReagentPrice(itemID)
    if price and count then return price * count end
end

local function materials(craft)
    if not craft.selected then return end
    local slots = ns.ReadableTable(craft.slots)
    if not slots or not ns.ReadableTable(slots[1]) then return end
    local sum = 0
    for _, slot in ipairs(slots) do
        slot = ns.ReadableTable(slot)
        if not slot or not ns.IsReadable(slot.required) or not ns.IsReadable(slot.dataSlotIndex) then return end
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
                local options = ns.ReadableTable(slot.reagents)
                local first = options and ns.ReadableTable(options[1])
                if not first or not ns.IsReadable(options[2]) or options[2] then return end
                local cost = reagentCost(first.itemID, slot.quantityRequired)
                if not cost then return end
                sum = sum + cost
            elseif used ~= slot.quantityRequired then
                return
            end
        end
    end
    return ns.ValidPrice(sum)
end

local function unitCost(craft)
    if not craft.units then return end
    local total = materials(craft)
    if not total then return end
    local cost = total / craft.units
    -- Vendor prices are per bundle. In Lua, 0.07 * 100 is slightly greater than 7.
    local whole = math.floor(cost)
    if cost - whole <= math.min(cost * 1e-14, 1e-9) then return whole end
    return math.ceil(cost)
end

local function capture(id, count, selected, level)
    local recipeID = ns.ItemID(id)
    -- A synchronous rejection precedes the CraftRecipe hook in the same frame.
    local rejected = failure
    failure = nil
    if rejected and rejected.id == recipeID and rejected.at == clock() then
        if rejected.series then activeRecipe = rejected.series end
        return
    end
    if activeRecipe and activeRecipe.guid then
        if not activeRecipe.hooked and activeRecipe.id == recipeID then
            activeRecipe = recipe(id, count, selected, level, true, activeRecipe.guid)
        end
        return
    end
    activeRecipe = recipe(id, count, selected, level, true)
end

function ns.AttachCrafts()
    if attached or not hooksecurefunc or type(C_TradeSkillUI) ~= "table" then return end
    if type(C_TradeSkillUI.CraftRecipe) ~= "function" then return end
    hooksecurefunc(C_TradeSkillUI, "CraftRecipe", capture)
    attached = true
end

function events.TRADE_SKILL_CRAFT_BEGIN(id)
    if activeRecipe and activeRecipe.guid then return end
    failure = nil
    if not activeRecipe or activeRecipe.id ~= ns.ItemID(id) then activeRecipe = recipe(id) end
end

function events.UNIT_SPELLCAST_START(unit, guid, id)
    if unit ~= "player" then return end
    id = ns.ItemID(id)
    if failure and failure.id == id then failure = nil end
    if activeRecipe and not activeRecipe.guid and activeRecipe.id == id then
        activeRecipe.guid = ns.Readable(guid)
    end
end

function events.UNIT_SPELLCAST_SUCCEEDED(unit, guid, id)
    if unit ~= "player" then return end
    id, guid = ns.ItemID(id), ns.Readable(guid)
    if not id or guid and guid == lastGUID then return end
    if failure and failure.id == id then failure = nil end
    if activeRecipe and activeRecipe.guid and guid and activeRecipe.guid ~= guid then return end
    if not activeRecipe or activeRecipe.id ~= id then
        if type(C_TradeSkillUI) ~= "table" or type(C_TradeSkillUI.GetRecipeInfo) ~= "function" then return end
        if not C_TradeSkillUI.GetRecipeInfo(id) then return end
        activeRecipe = recipe(id)
    end
    if not activeRecipe then return end
    local craft = activeRecipe
    lastGUID = guid
    craft.guid = nil
    craft.remaining = craft.remaining - 1
    if craft.remaining > 0 then
        craft.inSeries = true
    else
        activeRecipe = nil
    end
    if not ns.HasPrices() then return end
    local cost = unitCost(craft)
    if cost then
        local player, class = ns.CurrentPlayer()
        ns.SaveRecord(craft.output, cost, "craft", time(), player, class)
    else
        ns.SaveRecord(craft.output, nil)
    end
    return true
end

local function cancel(unit, guid, id, interrupted)
    if unit ~= "player" then return end
    id, guid = ns.ItemID(id), ns.Readable(guid)
    if activeRecipe and activeRecipe.guid then
        if activeRecipe.id == id and activeRecipe.guid == guid then activeRecipe = nil end
        return
    end
    local series
    if activeRecipe and activeRecipe.id == id then
        if activeRecipe.inSeries then series = activeRecipe end
        activeRecipe = nil
    end
    if interrupted then
        if failure and failure.id == id then failure = nil end
    elseif id then
        local at = clock()
        if at and not (failure and failure.series and failure.at == at) then
            failure = { id = id, at = at, series = series }
        end
    end
end
function events.UNIT_SPELLCAST_INTERRUPTED(unit, guid, id)
    cancel(unit, guid, id, true)
end
events.UNIT_SPELLCAST_FAILED = cancel
events.UNIT_SPELLCAST_FAILED_QUIET = cancel

function events.TRADE_SKILL_CLOSE()
    failure = nil
    if activeRecipe and not activeRecipe.guid then activeRecipe = nil end
end

function events.UPDATE_TRADESKILL_CAST_STOPPED(isScrapping)
    if not isScrapping then activeRecipe, failure = nil, nil end
end
