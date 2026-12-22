local _, ns = ...
local function expectLeak(fn, key)
    local ok, message = pcall(fn)
    assert(not ok and message:find("Global leak: " .. key, 1, true), key)
    assert(_G[key] == nil)
end
expectLeak(compileAddon("unexpectedLoad = true", "@load"), "unexpectedLoad")
expectLeak(checkAddonGlobals, "unexpectedLoad")
local callback = compileAddon("return function() _G.unexpectedTick = true end", "@tick")()
expectLeak(callback, "unexpectedTick")
expectLeak(checkAddonGlobals, "unexpectedTick")
expectLeak(compileAddon("LastCraftCostSettings = {}", "@settings"), "LastCraftCostSettings")
expectLeak(checkAddonGlobals, "LastCraftCostSettings")
local rawWrite = compileAddon("return function(value) rawset(_G, 'unexpectedRaw', value) end", "@raw")()
rawWrite(true)
expectLeak(checkAddonGlobals, "unexpectedRaw")
rawWrite(nil)

local item = 2841
ns.OpenMarket("3:Alpha Alliance")
rawset(_G, "UnitClass", function() return "Mage", "MAGE" end)
rawset(_G, "Auctionator", { API = { v1 = {
    GetAuctionPriceByItemID = function(_, id) if id == 2840 then return 124 end end,
} } })
rawset(_G, "C_TradeSkillUI", { GetRecipeSchematic = function()
    return { outputItemID = item, quantityMin = 1, quantityMax = 1, reagentSlotSchematics = {
        { quantityRequired = 2, reagents = { { itemID = 2840 } } },
    } }
end })
assert(ns.HasPrices() and ns.ReagentPrice(2840) == 124)
ns.CraftEvents.TRADE_SKILL_CRAFT_BEGIN(2659)
ns.CraftEvents.UNIT_SPELLCAST_SUCCEEDED("player", "smelt", 2659)
local cost, threshold = ns.CostAndThreshold(item)
assert(cost == 248 and threshold == 262)
local profit, mark = ns.SaleResult(314, cost, 14)
assert(profit == 704 and mark == "+")
local quote = ns.QuoteAt(item, 314)
assert(quote.cost == cost and quote.profit == 50 and quote.mark == "+")
assert(ns.VariantKey(item, "item:2841") == "2841")
assert(ns.DisplayItemName("|cnIQ1:Bronze Bar|r") == "Bronze Bar")
local batch = ns.GetBatch(item)
assert(ns.CraftAge(batch.date) == ns.Text.lastCraft .. ": " .. string.format(ns.Text.age, 0))
assert(ns.CraftDate(batch.date):match(" 08:05$"))
