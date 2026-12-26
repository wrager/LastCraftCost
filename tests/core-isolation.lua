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
expectLeak(compileAddon("LastCostSettings = {}", "@settings"), "LastCostSettings")
expectLeak(checkAddonGlobals, "LastCostSettings")
local rawWrite = compileAddon("return function(value) rawset(_G, 'unexpectedRaw', value) end", "@raw")()
rawWrite(true)
expectLeak(checkAddonGlobals, "unexpectedRaw")
rawWrite(nil)

local item = 2841
local prices = { [2840] = 220, [3576] = 275 }
ns.OpenMarket("3:Alpha Alliance")
rawset(_G, "UnitClass", function() return "Mage", "MAGE" end)
rawset(_G, "Auctionator", { API = { v1 = {
    GetAuctionPriceByItemID = function(_, id) return prices[id] end,
} } })
rawset(_G, "C_TradeSkillUI", { GetRecipeSchematic = function(recipe)
    assert(recipe == 2659)
    return { outputItemID = item, quantityMin = 2, quantityMax = 2, reagentSlotSchematics = {
        { quantityRequired = 1, reagents = { { itemID = 2840 } } },
        { quantityRequired = 1, reagents = { { itemID = 3576 } } },
    } }
end })
assert(ns.HasPrices() and ns.ReagentPrice(2840) == 220 and ns.ReagentPrice(3576) == 275)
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
local batch = ns.GetRecord(item)
assert(ns.AgeBadge(batch.date) == "(" .. string.format(ns.Text.age, 0) .. ")")
assert(ns.SourceLabel(batch.source) == ns.Text.sourceCraft and ns.InlineMarker(mark):sub(1, 2) == "|T")
assert(ns.CraftDate(batch.date):match(" 08:05$"))
