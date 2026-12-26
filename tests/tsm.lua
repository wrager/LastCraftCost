local _, ns = ...
local adapter = ns.TSMAdapter
local panel, combat, changed
local bronze = "|cffFFFFFFBronze Bar|r"
local names = { ["i:2841"] = "Bronze Bar", ["i:4000"] = "Bronze Bar" }
local prices = { ["i:2841"] = 314 }
local slots, checks = {}, 0
local function stack(link, count)
    return { itemID = ns.LinkItemID(link), hyperlink = link, stackCount = count, isBound = false }
end
Enum = { BagIndex = { Backpack = 0 } }
NUM_TOTAL_EQUIPPED_BAG_SLOTS, MAXIMUM_BID_PRICE = 0, 1000000
BROWSE, BUYOUT = "Browse", "Buyout"
AUCTION_HOUSE_BUYOUT_LABEL = "Buyout Price"
AUCTION_HOUSE_QUANTITY_LABEL, AUCTION_STACK_SIZE = "Quantity", "Stack Size"
LastCostSettings = { tsmUI = true }
ns.OpenMarket("Test")
ns.SaveRecord(2841, 248)
ns.SaveRecord(8211, 1000)
function InCombatLockdown() return combat end
function canaccesstable(value) return not value.private end
C_Container = {
    GetContainerNumSlots = function(bag) assert(bag == 0) return #slots end,
    GetContainerItemInfo = function(_, slot) return slots[slot] end,
}
ItemLocation = { CreateEmpty = function()
    return {
        SetBagAndSlot = function(self, bag, slot) assert(bag == 0) self.slot = slot end,
        IsValid = function(self) return not slots[self.slot].invalid end,
    }
end }
C_AuctionHouse = { IsSellItemValid = function(location, showError)
    assert(showError == false and location:IsValid() and not slots[location.slot].isBound)
    checks = checks + 1
    return not slots[location.slot].rejected
end }
local icons = { [2841] = 1333, [4000] = 1334, [8211] = 1333 }
C_Item = { GetItemInfoInstant = function(id) return id, nil, nil, nil, icons[id] end }
TSM_API = {
    IsUIVisible = function(key) assert(key == "AUCTION") return true end,
    GetItemName = function(item) return names[item] end,
    GetCustomPriceValue = function(source, item) assert(source == "DBMinBuyout") return prices[item] end,
    RegisterGroupItemCallback = function(tag, fn) assert(tag == "LastCost" and not changed) changed = fn end,
    ParseMoneyString = function(value)
        local silver, copper = value:match("^(%d+)s (%d+)c$")
        assert(silver and copper)
        return silver * 100 + copper
    end,
}

local function frame(parent, kind, value)
    local node = createRegion()
    node.TSMSetDebugObject, node.parent = true, parent
    node.children, node.text = {}, value
    function node:IsForbidden() return false end
    function node:GetObjectType() return kind or "Frame" end
    function node:GetChildren() return unpack(self.children) end
    function node:GetRegions() return unpack(self.labels) end
    function node:GetText() return self.text end
    function node:GetParent() return self.parent end
    function node:IsVisible() return not self.hidden and (not parent or parent:IsVisible()) end
    function node:IsShown() return not self.hidden end
    function node:CreateFontString() return frame(self, "FontString") end
    if parent and kind ~= "FontString" then table.insert(parent.children, node) end
    if kind == "FontString" then table.insert(parent.labels, node) end
    return node
end
local function label(parent, text)
    return frame(frame(parent), "FontString", text)
end
local function field(parent, title, value, edit)
    local row = frame(parent)
    label(row, title .. ":")
    if edit and title == AUCTION_HOUSE_QUANTITY_LABEL then label(row, "Max") end
    if edit then return frame(row, "EditBox", value) end
    return label(row, value)
end
local function listing(root, cells)
    local container = frame(root)
    frame(container).cells = cells
    local scroll = frame(container, "ScrollFrame")
    local content = frame(scroll)
    function scroll:GetScrollChild() return content end
    local row = frame(content, "Button")
    row.highlightSelected = true
    frame(row, "FontString", "Operation")
    return row, frame(row, "FontString", "|T1333:0|t " .. bronze)
end
local function mark(row)
    for _, label in ipairs(row.labels) do
        if label.text == "=" and not label.hidden then return "=" end
    end
    local arrow = row.textures[1]
    if arrow and not arrow.hidden then return arrow.coords[3] == 1 and "+" or "-" end
end
function CreateFrame(kind, _, parent)
    assert(not panel and not combat and kind == "Frame")
    panel = frame(parent)
    panel.TSMSetDebugObject = nil
    function panel:SetSize(w, h) self.w, self.h = w, h end
    function panel:SetWidth(w) self.w = w end
    function panel:SetParent(value) self.parent = value end
    function panel:SetClampedToScreen(v) self.clamped = v end
    function panel:CreateTexture()
        return { SetPoint = function() end, SetColorTexture = function() end }
    end
    return panel
end
local function window()
    adapter.close()
    slots = { stack("item:2841", 14) }
    TSMWindow = frame()
    TSMWindow.resizeBtn = true
    UISpecialFrames = { "TSMWindow" }
    label(TSMWindow, BROWSE)
    return TSMWindow
end

assert(adapter.isAvailable())
do
    local root = window()
    local queue = frame(root)
    label(frame(queue), bronze)
    local details = frame(queue)
    local buyout = field(details, BUYOUT, "3s 14c")
    field(details, AUCTION_HOUSE_QUANTITY_LABEL, "14")
    combat = true
    adapter.open()
    assert(not panel)
    combat = false
    adapter.tick()
    local costLabel, cost, profitLabel, profit = unpack(panel.labels)
    local function checkSale(source, amount, quantity, mark)
        local suffix = quantity == 1 and ns.Text.single or string.format(ns.Text.quantity, quantity)
        assert(not panel.hidden and cost.text == "<248>" and costLabel.text == ns.SaleSourceLabel(source))
        assert(profitLabel.text == ns.Text.saleProfit and profit.text == amount .. " " .. suffix .. " " .. ns.InlineMarker(mark))
        assert(table.concat(cost.color, ",") == "1,1,1" and table.concat(profit.color, ",") == "1,1,1")
    end
    checkSale("craft", "+<704>", 14, "+")
    local editor = frame(root)
    local title = label(frame(editor), bronze)
    local count = field(editor, AUCTION_STACK_SIZE, "2", true)
    local input = field(frame(editor), AUCTION_HOUSE_BUYOUT_LABEL, "2s 62c", true)
    ns.SaveRecord(2841, 248, "vendor")
    adapter.tick()
    checkSale("vendor", "+<1>", 2, "+")
    assert(input.text == "2s 62c" and buyout.text == "3s 14c")
    ns.SaveRecord(2841, 248, "auction")
    input.text = "2s 61c"
    adapter.tick()
    checkSale("auction", "-<1>", 2, "-")
    input.text, count.text = "2s 62c", "1"
    adapter.tick()
    checkSale("auction", "<0>", 1, "=")
    for _, value in ipairs({ "", "0s 0c", "invalid", "10000s 1c" }) do
        input.text = value
        adapter.tick()
        assert(not panel.hidden and not cost.hidden and profit.hidden)
    end
    title.text = "|cffFFFFFFCopper Bar|r"
    adapter.tick()
    assert(panel.hidden)
    editor:Hide()
    adapter.tick()
    checkSale("auction", "+<704>", 14, "+")
    queue:Hide()
    local cancel = frame(frame(root))
    label(cancel, bronze)
    label(cancel, BUYOUT .. ":")
    label(cancel, "3s 14c")
    label(cancel, AUCTION_HOUSE_QUANTITY_LABEL .. ":")
    label(cancel, "6")
    adapter.tick()
    assert(panel.hidden)
end

do
    local root = window()
    local manual = frame(root)
    label(frame(manual), "|cffff0000Not Enough Money|r")
    label(frame(manual), "|cnIQ2:Bronze Bar |A:Professions-ChatIcon-Quality-Tier3:17:15::1|a|r")
    local count = field(manual, AUCTION_HOUSE_QUANTITY_LABEL, "14", true)
    local input = field(frame(manual), AUCTION_HOUSE_BUYOUT_LABEL, "3s 14c", true)
    adapter.open()
    local costLabel, cost, _, profit = unpack(panel.labels)
    assert(panel:GetParent() == root and not panel.hidden and profit.text:match("^%+<704>"))
    slots[2] = stack("item:4000", 14)
    adapter.refresh()
    assert(panel.hidden, "A quality badge alone cannot identify which Bronze Bar is being posted")
    slots[2] = nil
    adapter.refresh()
    assert(not panel.hidden and profit.text:match("^%+<704>"))
    local sourceAuction = ns.Text.sourceAuction
    ns.Text.sourceAuction = string.rep("Long label", 12)
    adapter.tick()
    assert(costLabel.text == ns.SaleSourceLabel("auction"))
    assert(panel.w >= costLabel:GetStringWidth() + cost:GetStringWidth() + 24)
    ns.Text.sourceAuction = sourceAuction
    for _, value in ipairs({ "", "0", "1.5", "-1", "15" }) do
        count.text = value
        adapter.tick()
        assert(not cost.hidden and profit.hidden and count.text == value)
    end
    slots[2] = stack("item:2841", 6000)
    for _, flag in ipairs({ "private", "isBound", "invalid", "rejected" }) do
        slots[2][flag] = true
        adapter.refresh()
        assert(not panel.hidden and profit.hidden, flag)
        slots[2][flag] = false
    end
    count.text = "5001"
    adapter.refresh()
    assert(profit.hidden)
    count.text = "5000"
    adapter.tick()
    assert(not profit.hidden and profit.text:match("^%+<251500>"))
    local before = checks
    adapter.tick()
    assert(checks == before)
    local row = input:GetParent()
    for _, node in ipairs({ row.children[1], row, row:GetParent() }) do
        local previous = node.parent
        node.parent = nil
        adapter.tick()
        assert(panel.hidden)
        node.parent = previous
    end
end

do
    local root = window()
    local bag, name = listing(root, { item = {}, selected = {}, operation = {}, group = {} })
    local bear = "item:8211::::::::14:1485::1:1:12722:1:28:5239:::::"
    local extra = "item:8211::::::::14:1485::1:2:12722:999999:1:28:5239:::::"
    local key = "i:8211::1:12722"
    function TSM_API.ToItemString() return key end
    names[key], prices[key] = "Bear", 1200
    name.text = "|T1333:0|t |cffFFFFFFBear|r"
    local manual = frame(root)
    label(frame(manual), "|cffFFFFFFBear|r")
    local count = field(manual, AUCTION_HOUSE_QUANTITY_LABEL, "2", true)
    field(frame(manual), AUCTION_HOUSE_BUYOUT_LABEL, "12s 0c", true)
    slots = { stack(bear, 1), stack(extra, 1) }
    adapter.open()
    local _, cost, _, profit = unpack(panel.labels)
    assert(mark(bag) == "+", "Both sellable links have a positive quote for the same TSM key")
    assert(not panel.hidden and cost.text == "<1000>" and not profit.hidden and profit.text:match("^%+<280>"))
    local quotes = { [bear] = 1200, [extra] = 900 }
    Auctionator = { API = { v1 = { GetAuctionPriceByItemLink = function(_, link) return quotes[link] end } } }
    prices[key] = nil
    for _ = 1, 2 do
        slots[1], slots[2] = slots[2], slots[1]
        adapter.refresh()
        assert(not mark(bag) and not profit.hidden, "Conflicting signs hide only the market marker")
    end
    quotes[extra] = nil
    adapter.tick()
    assert(not mark(bag), "Every sellable variant requires a quote")
    quotes[extra] = 1300
    adapter.tick()
    assert(mark(bag) == "+", "Different prices can still agree on the sign")
    quotes[extra] = 900
    slots[2].rejected = true
    adapter.refresh()
    assert(mark(bag) == "+" and profit.hidden, "An unsellable variant contributes neither its quote nor its count")
    slots[2].rejected = false
    names["i:8211"] = "Bear"
    function TSM_API.ToItemString() return "i:8211" end
    adapter.refresh()
    assert(not mark(bag) and not profit.hidden, "A confirmed base key combines counts despite different signs")
    function TSM_API.ToItemString() error("Unavailable") end
    for _ = 1, 2 do
        slots[1], slots[2] = slots[2], slots[1]
        adapter.refresh()
        assert(not mark(bag) and profit.hidden, "A fallback key cannot combine variants")
    end
    Auctionator, names["i:8211"], prices[key] = nil, nil, 1200
    function TSM_API.ToItemString() return key end
    adapter.refresh()
    count.text = "1"
    adapter.tick()
    assert(not profit.hidden and profit.text:match("^%+<140>"))
    slots[2], count.text = stack(bear, 1), "2"
    adapter.refresh()
    assert(mark(bag) == "+" and not profit.hidden and profit.text:match("^%+<280>"), "Identical copies add up")
    TSM_API.ToItemString = nil
end

do
    local root = window()
    local bag, name = listing(root, { item = {}, selected = {}, operation = {}, group = {} })
    local offers = listing(root, { item = {}, seller = {}, buyout = {} })
    adapter.open()
    assert(mark(bag) == "+" and #offers.textures == 0)
    name.text = "|T1333:14|t " .. bronze
    adapter.tick()
    assert(mark(bag) == "+", "Match the explicit icon height in TradeSkillMaster 4.15.15")
    name.text = "|T1333:bad|t " .. bronze
    adapter.tick()
    assert(not mark(bag))
    name.text = "|T1333:0|t " .. bronze
    local hidden = {}
    function issecretvalue(value) return value == hidden end
    for _, target in ipairs({ bag, name }) do
        local method = target == bag and "IsVisible" or "IsShown"
        local visible = target[method]
        target[method] = function() return hidden end
        adapter.tick()
        assert(not mark(bag), "Skip an unreadable " .. method)
        target[method] = visible
        adapter.tick()
        assert(mark(bag) == "+")
    end
    bag.scripts.OnHide(bag)
    assert(not mark(bag))
    name.text = "|T1333:0|t |cnIQ2:Bronze Bar|r |A:Professions-ChatIcon-Quality-Tier3:17:15::1|a"
    prices["i:2841"] = 262
    adapter.tick()
    assert(mark(bag) == "=" and bag.textures[1].hidden, "A break-even price replaces the arrow with an equal sign")
    prices["i:2841"] = 240
    adapter.tick()
    assert(mark(bag) == "-" and #bag.textures == 1)
    slots[2] = stack("item:4000", 1)
    adapter.refresh()
    assert(mark(bag) == "-", "The icon identifies Bronze Bar 2841 among namesakes")
    name.text = "|T1334:0|t " .. bronze
    adapter.tick()
    assert(not mark(bag), "The other Bronze Bar has no saved cost")
    name.text = "|T1333:0|t " .. bronze
    icons[4000] = nil
    adapter.refresh()
    assert(not mark(bag), "An unknown icon cannot rule out a namesake")
    icons[4000] = 1334
    adapter.tick()
    assert(mark(bag) == "-", "A late icon resolves the bag row")
    icons[4000] = 1333
    adapter.refresh()
    assert(not mark(bag), "Equal icons leave the name ambiguous")
    slots[2].rejected = true
    adapter.refresh()
    assert(not mark(bag), "A rejected listing cannot disambiguate an item name")
    slots, names["i:2841"] = { slots[1] }, nil
    adapter.refresh()
    assert(not mark(bag))
    names["i:2841"] = "Bronze Bar"
    adapter.tick()
    assert(mark(bag) == "-")
    slots = { stack("item:8211::::::519", 1), stack("item:8211::::::854", 1) }
    function TSM_API.ToItemString(link) return "i:8211:" .. link:match("(%d+)$") end
    function TSM_API.GetGroupPathByItem() return "Armor" end
    local exact = false
    function TSM_API.GetGroupItems(path, nested, result)
        assert(path == "Armor" and not nested)
        result[1] = "i:8211"
        if exact then result[2] = "i:8211:519" end
        return result
    end
    names["i:8211"], names["i:8211:519"], names["i:8211:854"] = "Vest", "Bear", "Eagle"
    prices["i:8211:519"], prices["i:8211:854"] = 1200, 900
    name.text = "|T1333:0|t |cffFFFFFFVest|r"
    adapter.refresh()
    assert(not mark(bag), "Two variants share a group name")
    local manual = frame(root)
    label(frame(manual), "|cffFFFFFFVest|r")
    local count = field(manual, AUCTION_HOUSE_QUANTITY_LABEL, "2", true)
    field(frame(manual), AUCTION_HOUSE_BUYOUT_LABEL, "12s 0c", true)
    slots[1].stackCount = 2
    names["i:8211:519"], names["i:8211:854"] = "Vest", "Vest"
    adapter.refresh()
    local _, cost, _, profit = unpack(panel.labels)
    assert(not panel.hidden and not cost.hidden and cost.text == "<1000>" and profit.hidden,
        "Manual posting must require every matching sellable variant to cover the typed quantity")
    count.text = "1"
    adapter.tick()
    assert(not cost.hidden and not profit.hidden and profit.text:match("^%+<140>"),
        "One vest has the same cost and typed buyout across both sellable variants")
    count.text = "2"
    slots[2].isBound = true
    adapter.refresh()
    assert(not profit.hidden and profit.text:match("^%+<280>"), "Only the two-copy sellable variant remains")
    slots[1].isBound = true
    adapter.refresh()
    assert(panel.hidden, "Soulbound copies are excluded from manual posting")
    manual:Hide()
    slots[1].stackCount, slots[1].isBound, slots[2].isBound = 1, false, false
    names["i:8211:519"], names["i:8211:854"] = "Bear", "Eagle"
    exact = true
    changed()
    adapter.tick()
    assert(mark(bag) == "-", "Only the Eagle now uses the base name")
    function TSM_API.GetGroupItems() error("Group unavailable") end
    name.text = "|T1333:0|t |cffFFFFFFBear|r"
    adapter.refresh()
    assert(mark(bag) == "+")
    local queue = frame(root)
    label(frame(queue), "|cffFFFFFFBear|r")
    local details = frame(queue)
    field(details, BUYOUT, "12s 0c")
    field(details, AUCTION_HOUSE_QUANTITY_LABEL, "1")
    adapter.tick()
    assert(not panel.hidden and mark(bag) == "+")
    LastCostSettings.tsmUI = false
    adapter.tick()
    assert(not adapter.isAvailable() and panel.hidden and not mark(bag))
end
LastCostSettings.tsmUI = true
TSM_API.GetItemName = nil
assert(not adapter.isAvailable() and ns.HasTSM(), "A price-only API must not start the UI observer")
