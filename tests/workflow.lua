function GetMoneyString(amount, withIcons)
    assert(withIcons and amount >= 0)
    return "<" .. amount .. ">"
end
local addonName = ...
local ns
local itemID, noHistory, recipe = 2841, 999, 2659
local price, material, character, now
local onEvent, onItem, onPrice, craft, nextFrame
local function fire(event, ...) onEvent(nil, event, ...) end
local function flush()
    local fn = assert(nextFrame)
    nextFrame = nil
    fn()
end
local shifted = false
function IsShiftKeyDown() return shifted end
function UnitName(unit)
    assert(unit == "player")
    return character, "Smith"
end
function GetUnitName(unit, showSurname)
    assert(showSurname)
    local first, surname = UnitName(unit)
    return surname and first .. " " .. surname or first
end
function UnitClass(unit)
    assert(unit == "player")
    return "Class", character == "crafter" and "MAGE" or "WARRIOR"
end
function GetClassColor(class)
    assert(class == "MAGE", "Expected the class color of the crafter")
    return 0.25, 0.78, 0.92
end
function date(format, timestamp)
    assert(format == "*t" and type(timestamp) == "number")
    return { day = 20, month = 12, hour = 20, min = 10 }
end
function GetTime() return now end
time = GetTime
function GetCurrentRegion() return 3 end
function UnitFactionGroup() return "Alliance" end
function GetNormalizedRealmName() return "Alpha" end
function CreateFrame()
    return {
        SetScript = function(_, _, fn) onEvent = fn end,
        RegisterEvent = function() end,
    }
end
function hooksecurefunc(_, method, fn)
    assert(method == "CraftRecipe")
    craft = fn
end
C_Timer = { After = function(_, fn)
    assert(not nextFrame)
    nextFrame = fn
end }
C_TradeSkillUI = {
    CraftRecipe = function() error("Unexpected craft") end,
    GetRecipeSchematic = function(id)
        assert(character == "crafter" and id == recipe)
        return { outputItemID = itemID, quantityMin = 1, quantityMax = 1, reagentSlotSchematics = {
            { quantityRequired = 2, reagents = { { itemID = 2840 } } },
        } }
    end,
}
Auctionator = { State = { CurrentRealm = "Alpha Alliance" }, API = { v1 = {
    RegisterForDBUpdate = function(_, fn) onPrice = fn end,
    GetAuctionPriceByItemID = function(_, id)
        if id == itemID then return price end
        assert(id == 2840)
        return material
    end,
    GetVendorPriceByItemID = function() return nil end,
} } }
local function field(text)
    return {
        value = text, visible = true,
        SetText = function(self, v) self.value = v end,
        GetText = function(self) return self.value end,
        SetTextColor = function() end,
        SetPoint = function() end,
        ClearAllPoints = function() end,
        Show = function(self) self.visible = true end,
        Hide = function(self) self.visible = false end,
    }
end
Enum = { TooltipDataType = { Item = 0 }, BagIndex = { Backpack = 0 } }
NUM_TOTAL_EQUIPPED_BAG_SLOTS = 5
local inBag
C_Container = {
    GetContainerNumSlots = function(index) return index == 0 and 1 or 0 end,
    GetContainerItemID = function() return itemID end,
    GetContainerItemInfo = function() return { itemID = itemID, stackCount = inBag } end,
}
TooltipDataProcessor = { AddTooltipPostCall = function(_, fn) onItem = fn end }
local tip = { lines = {}, data = { id = itemID } }
function tip:IsForbidden() return false end
function tip:IsShown() return true end
function tip:Show() end
function tip:HookScript(_, fn) self.clear = fn end
function tip:NumLines() return #self.lines end
function tip:GetLeftLine(n) return self.lines[n][1] end
function tip:GetRightLine(n) return self.lines[n][2] end
function tip:GetPrimaryTooltipData() return self.data end
function tip:AddLine(text)
    self.lines[#self.lines + 1] = { field(text) }
end
function tip:AddDoubleLine(left, right)
    self.lines[#self.lines + 1] = { field(left), field(right) }
end
local function value(n)
    local line = tip:GetRightLine(n)
    return line and line.visible and line.value
end

local function login(who, bagnon, other)
    character = who
    local function unexpected() error("Attempted to modify the bags") end
    Bagnon = bagnon and setmetatable({}, { __index = unexpected }) or nil
    ContainerFrameCombinedBags = setmetatable({}, { __index = unexpected })
    Subassembly = nil
    tip.lines = {}
    tip.data.id = itemID
    if other then
        Subassembly = setmetatable({}, { __index = function() error("Attempted to read data from another addon") end })
        tip:AddDoubleLine("Last crafted", "1g 50s")
    end
    ns = {}
    loadAddon(addonName, ns)
    fire("PLAYER_LOGIN")
    fire("PLAYER_ENTERING_WORLD")
    flush()
    onItem(tip, tip.data)
end

local function make()
    now = now + 4
    craft(recipe, 1, {})
    fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast" .. now, recipe)
    flush()
end

for mode = 1, 3 do
    local bagnon, other = mode >= 2, mode == 3
    local offset = other and 1 or 0
    LastCraftCostDB, now, price, material = nil, 1800000000, 14000, 7500
    login("crafter", bagnon, other)
    assert(tip:NumLines() == offset)
    make()
    if other then
        assert(tip:GetLeftLine(2).value == " ")
        offset = offset + 1
    end
    assert(tip:NumLines() == 1 + offset and value(1 + offset) == "<15000> " .. ns.Text.unit)
    assert(tip:GetLeftLine(1 + offset).value == ns.CraftAge(now))
    now = now + 86400
    login("banker", bagnon, other)
    tip:AddDoubleLine("Mail", "Attachment")
    assert(tip:GetLeftLine(1 + offset).value == ns.CraftAge(now - 86400))
    assert(value(1 + offset) == "<15000> " .. ns.Text.unit and value(2 + offset) == "Attachment")
    inBag = 1
    shifted = true
    fire("MODIFIER_STATE_CHANGED", "LSHIFT", 1)
    assert(value(3 + offset) == "crafter Smith" and tip:GetLeftLine(3 + offset).value == ns.CraftDate(now - 86400))
    assert(value(4 + offset) == "<15790> " .. ns.Text.unit and value(5 + offset) == "-<1700> " .. ns.Text.unit)
    inBag = 3
    fire("BAG_UPDATE_DELAYED")
    flush()
    assert(value(6 + offset) == "-<5100> " .. string.format(ns.Text.quantity, 3))
    material, price = 8500, nil
    onPrice()
    fire("ITEM_SEARCH_RESULTS_UPDATED")
    fire("BAG_UPDATE_DELAYED")
    flush()
    assert(value(1 + offset) == "<15000> " .. ns.Text.unit and value(4 + offset) == "<15790> " .. ns.Text.unit)
    assert(value(2 + offset) == "Attachment" and not value(5 + offset) and not value(6 + offset) and tip:NumLines() == 6 + offset)
    shifted = false
    fire("MODIFIER_STATE_CHANGED", "LSHIFT", 0)
    assert(not value(3 + offset) and not value(4 + offset) and not value(5 + offset) and value(2 + offset) == "Attachment")
    if other then assert(value(1) == "1g 50s") end
    login("crafter", bagnon, other)
    make()
    assert(value(1 + offset) == "<17000> " .. ns.Text.unit and tip:GetLeftLine(1 + offset).value == ns.CraftAge(now))
    tip.data.id = noHistory
    fire("BAG_UPDATE_DELAYED")
    flush()
    assert(not value(1 + offset) and tip:NumLines() == 1 + offset)
    login("banker", not bagnon, false)
    assert(value(1) == "<17000> " .. ns.Text.unit and tip:NumLines() == 1)
end

local saved = LastCraftCostDB["3:Alpha Alliance"]
local record = saved[itemID]
Auctionator, onItem, craft = nil, nil, nil
ns = {}
loadAddon(addonName, ns)
fire("PLAYER_LOGIN")
fire("PLAYER_ENTERING_WORLD")
fire("BAG_UPDATE_DELAYED")
fire("AUCTION_HOUSE_SHOW")
fire("TRADE_SKILL_CRAFT_BEGIN", recipe)
fire("UNIT_SPELLCAST_SUCCEEDED", "player", "disabled", recipe)
assert(not onItem and not craft and not ns.batches and not nextFrame)
assert(saved[itemID] == record)

local reagentPrice
TSM_API = { GetCustomPriceValue = function(source, item)
    if source == "DBMinBuyout" then
        if item == "i:2841" then return 20000 end
        if item == "i:2840" then return reagentPrice end
    end
end }
local tsmRefreshes = 0
function ns.RefreshTSM() tsmRefreshes = tsmRefreshes + 1 end
fire("ADDON_LOADED", "TradeSkillMaster")
flush()
assert(ns.batches == saved and onItem and craft and tsmRefreshes == 1)
assert(ns.GetQuote(itemID).profit == 2000)
character = "crafter"
craft(recipe, 1, {})
fire("UNIT_SPELLCAST_INTERRUPTED", "player", "cancelled", recipe)
assert(saved[itemID] == record)
make()
assert(saved[itemID] == nil and not ns.GetQuote(itemID))
reagentPrice = 5000
fire("ITEM_SEARCH_RESULTS_UPDATED")
flush()
assert(not ns.GetQuote(itemID))
make()
assert(saved[itemID].cost == 10000 and ns.GetQuote(itemID).profit == 9000)
login("banker", false, false)
assert(value(1) == "<10000> " .. ns.Text.unit)
