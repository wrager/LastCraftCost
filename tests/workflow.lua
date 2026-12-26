local addonName, ns = ...
local character, realm, shifted = "Smith", "Alpha", false
local onEvent, onItem, craft, pending
function GetCurrentRegion() return 3 end
function UnitFactionGroup() return "Alliance" end
function GetNormalizedRealmName() return realm end
function GetUnitName() return character end
function UnitClass() return "Mage", "MAGE" end
function time() return 1800000000 end
function date() return { day = 20, month = 12, hour = 20, min = 10 } end
function IsShiftKeyDown() return shifted end
function GetMoneyString(value) return tostring(value) end
function CreateFrame()
    return {
        SetScript = function(_, _, fn) onEvent = fn end,
        RegisterEvent = function(_, name) assert(name) end,
    }
end
function hooksecurefunc(_, method, fn) assert(method == "CraftRecipe") craft = fn end
C_Timer = { After = function(_, fn) pending = fn end }
local function fire(event, ...)
    onEvent(nil, event, ...)
    if pending then pending() pending = nil end
end
C_TradeSkillUI = {
    CraftRecipe = function() error("Unexpected craft") end,
    GetRecipeSchematic = function(recipe)
        assert(recipe == 2659)
        return { outputItemID = 2841, quantityMin = 2, quantityMax = 2, reagentSlotSchematics = {
            { quantityRequired = 1, reagents = { { itemID = 2840 } } },
            { quantityRequired = 1, reagents = { { itemID = 3576 } } },
        } }
    end,
}
local prices = { [2840] = 220, [3576] = 275, [2841] = 314 }
Auctionator = { API = { v1 = { GetAuctionPriceByItemID = function(_, id) return prices[id] end } } }
TSM_API = { GetCustomPriceValue = function() return 240 end }
Enum = { TooltipDataType = { Item = 0 }, BagIndex = { Backpack = 0 } }
NUM_TOTAL_EQUIPPED_BAG_SLOTS = 0
C_Container = { GetContainerNumSlots = function() return 0 end }
TooltipDataProcessor = { AddTooltipPostCall = function(_, fn) onItem = fn end }
local function tooltipProfit()
    local rows = {}
    local tip = {}
    function tip:IsForbidden() return false end
    function tip:HookScript(event) assert(event == "OnTooltipCleared") end
    function tip:NumLines() return #rows end
    function tip:AddDoubleLine(label, value) table.insert(rows, { label, value }) end
    function tip:GetLeftLine() return { SetTextColor = function() end } end
    function tip:GetRightLine() return { SetTextColor = function() end } end
    function tip:Show() self.shown = true end
    onItem(tip, { id = 2841 })
    assert(tip.shown and rows[1][1] == ns.Text.sourceCraft and rows[1][2] == ns.WithUnit("248"))
    assert(rows[2][1] == "Smith" and rows[2][2] == ns.CraftDate(time()))
    assert(#rows == 3 and rows[3][1] == ns.Text.profit, "The Shift tooltip ends after the profit row")
    return rows[3][2]
end

loadAddon(addonName, ns)
fire("PLAYER_LOGIN")
fire("PLAYER_ENTERING_WORLD")
craft(2659, 1, {})
fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast", 2659)
assert(ns.GetRecord(2841).cost == 248)
character, realm = "Banker", "Beta"
fire("PLAYER_ENTERING_WORLD")
assert(not ns.GetRecord(2841))
realm, shifted = "Alpha", true
fire("PLAYER_ENTERING_WORLD")
assert(tooltipProfit() == ns.FormatPercent(50, 248) .. ", " .. ns.WithUnit("+50") .. " " .. ns.InlineMarker("+"))
LastCostSettings.priority = "TradeSkillMaster"
assert(tooltipProfit() == ns.FormatPercent(-20, 248) .. ", " .. ns.WithUnit("-20") .. " " .. ns.InlineMarker("-"))
assert(ns.GetRecord(2841).cost == 248)
