function GetMoneyString(amount, separateThousands)
    assert(separateThousands == true and amount >= 0)
    return "<" .. amount .. ">"
end
local addonName, ns = ...
assert(addonName == "LastCraftCost")

ns.AttachTooltips()
local onItem
Enum = { TooltipDataType = { Item = 0 } }
TooltipDataProcessor = {
    AddTooltipPostCall = function(kind, callback)
        assert(kind == Enum.TooltipDataType.Item and not onItem)
        onItem = callback
    end,
}
ns.AttachTooltips()
ns.AttachTooltips()
assert(onItem)

local now, shifted = 1800000000, false
function time() return now end
function date(format, timestamp)
    assert(format == "*t" and type(timestamp) == "number")
    return { day = 20, month = 12, hour = 20, min = 10 }
end
function IsShiftKeyDown() return shifted end
function GetClassColor(class)
    assert(class)
    if class == "MAGE" then return 0.25, 0.78, 0.92 end
end
C_Container = { GetContainerNumSlots = function() return 0 end }
Enum.BagIndex = { Backpack = 0 }
NUM_TOTAL_EQUIPPED_BAG_SLOTS = 5
local hidden = {}
issecretvalue = function(value) return value == hidden end
ns.OpenMarket("Test")
ns.SaveBatch(101, 100000, now, "Test Smith", "MAGE")
ns.SaveBatch(102, 20, now - 3 * 86400)
local prices, reads = { [101] = 110000, [102] = 21 }, 0
Auctionator = { API = { v1 = {
    GetAuctionPriceByItemID = function(caller, id)
        assert(shifted and caller == addonName, "Only request the market price while Shift is held")
        reads = reads + 1
        return prices[id]
    end,
} } }

local function font(text)
    local field = { text = text, shown = true }
    function field:SetText(value) self.text = value end
    function field:SetTextColor(r, g, b) self.color = { r, g, b } end
    function field:Show() self.shown = true end
    function field:Hide() self.shown = false end
    return field
end

local function checkLabelColors(tip)
    local first = tip:GetLeftLine(1).color
    assert(first[1] == 1 and first[2] == 0.82 and first[3] == 0)
    for i = 2, tip:visible() do
        local color = tip:GetLeftLine(i).color
        if i == 2 then
            assert(color[1] > 0 and color[1] < 1 and color[1] == color[2] and color[2] == color[3])
        else
            assert(color[1] == 1 and color[2] == 1 and color[3] == 1, tip:GetLeftLine(i).text)
        end
    end
end

local function tooltip(data)
    local tip = { lines = {}, hooks = {}, data = data, shown = true }
    function tip:HookScript(event, callback)
        assert(not self.hooks[event])
        self.hooks[event] = callback
    end
    function tip:NumLines() return #self.lines end
    function tip:GetLeftLine(index) return self.lines[index][1] end
    function tip:GetRightLine(index) return self.lines[index][2] end
    function tip:IsForbidden() return self.forbidden end
    function tip:IsShown() return self.shown end
    function tip:Show() self.shown = true end
    function tip:GetPrimaryTooltipData() return self.data end
    function tip:AddLine(text)
        self.lines[#self.lines + 1] = { font(text) }
    end
    function tip:AddDoubleLine(label, value, lr, lg, lb, r, g, b)
        local left, right = font(label), font(value)
        left:SetTextColor(lr, lg, lb)
        right:SetTextColor(r, g, b)
        self.lines[#self.lines + 1] = { left, right }
    end
    function tip:visible()
        local count = 0
        for _, row in ipairs(self.lines) do
            if row[2] then assert(row[1].shown == row[2].shown) end
            if row[1].shown then count = count + 1 end
        end
        return count
    end
    function tip:replace(item)
        self.hooks.OnTooltipCleared(self)
        self.lines = {}
        self.data = item
        onItem(self, item)
    end
    function tip:value(label)
        local value
        for _, row in ipairs(self.lines) do
            if row[2] and row[1].shown and row[1].text == label then
                assert(value == nil, "Duplicate line for " .. label)
                value = row[2].text
            end
        end
        return value
    end
    return tip
end

local last, unit = ns.Text.lastCraft, " " .. ns.Text.unit
local threshold, profit = ns.Text.breakEven, ns.Text.profit
local made = ns.CraftDate(now)
local function label(days)
    return ns.CraftAge(now - days * 86400)
end

local bag = tooltip({ id = 101 })
bag:AddDoubleLine(hidden, hidden)
onItem(bag, bag.data)
bag:AddDoubleLine("Seller", "Banker")
onItem(bag, bag.data)
assert(bag:GetLeftLine(2).text == " ", "Expected one blank line before the cost")
assert(bag:NumLines() == 4 and bag:value(label(0)) == "<100000>" .. unit, bag:GetLeftLine(3).text .. " " .. bag:GetRightLine(3).text)
assert(not bag:value(threshold) and not bag:value(profit) and reads == 0)
now = now + 86399
ns.RefreshTooltips()
assert(bag:value(label(0)))
now = now + 1
ns.RefreshTooltips()
assert(bag:value(label(1)) and not bag:value(label(0)))

local link = tooltip({ hyperlink = "|Hitem:102:0|h[Item]|h" })
link:AddDoubleLine("Unrelated line", "19c")
link:AddDoubleLine("Mail", "Attachment")
onItem(link, link.data)
assert(link:GetLeftLine(3).text == " ")
assert(link:NumLines() == 4 and link:value(label(4)) == "<20>" .. unit)

shifted = true
local comparison = tooltip({ id = 102 })
onItem(comparison, comparison.data)
checkLabelColors(comparison)
assert(comparison:NumLines() == 4 and comparison:value(label(4)) == "<20>" .. unit)
assert(comparison:GetLeftLine(2).text == made and comparison:value(made) == "")
assert(comparison:value(threshold) == "<22>" .. unit and comparison:value(profit) == "-<1>" .. unit)
assert(comparison:GetRightLine(4).color[1] == 1)
ns.RefreshTooltips()
assert(bag:value(made) == "Test Smith" and bag:GetLeftLine(5).text == made)
local nameColor = bag:GetRightLine(5).color
assert(nameColor[1] == 0.25 and nameColor[2] == 0.78 and nameColor[3] == 0.92)
assert(bag:visible() == 7 and bag:value(threshold) == "<105264>" .. unit)
assert(bag:value(profit) == "+<4500>" .. unit and bag:GetRightLine(7).color[2] == 1)
assert(link:value(profit) == "-<1>" .. unit and reads > 0)

ns.SaveBatch(101, 1450, now)
ns.SaveBatch(102, 19, now)
ns.RefreshTooltips()
assert(bag:NumLines() == 7 and bag:value(label(0)) == "<1450>" .. unit and bag:value(threshold) == "<1527>" .. unit)
assert(bag:value(made) == "")
nameColor = bag:GetRightLine(5).color
assert(nameColor[1] == 1 and nameColor[2] == 1 and nameColor[3] == 1)
ns.SaveBatch(101, 1450, now, "Smith", "UNKNOWN")
ns.RefreshTooltips()
nameColor = bag:GetRightLine(5).color
assert(bag:value(made) == "Smith" and nameColor[1] == 1 and nameColor[2] == 1 and nameColor[3] == 1)
GetClassColor = nil
ns.SaveBatch(101, 1450, now, "Smith", "MAGE")
ns.RefreshTooltips()
assert(bag:value(made) == "Smith" and bag:GetRightLine(5).color[1] == 1)
assert(bag:value("Seller") == "Banker" and bag:GetLeftLine(1).text == hidden)
assert(link:value("Mail") == "Attachment" and link:value("Unrelated line") == "19c")
assert(link:value(threshold) == "<20>" .. unit and comparison:value(threshold) == "<20>" .. unit)
assert(comparison:value(profit) == "= <0>" .. unit)
local color = comparison:GetRightLine(4).color
assert(color[1] == color[2] and color[2] == color[3])
prices[102] = nil
ns.RefreshTooltips()
assert(comparison:visible() == 3 and comparison:value(threshold) and not comparison:value(profit))
prices[102] = 23
ns.RefreshTooltips()
assert(comparison:value(profit) == "+<2>" .. unit and comparison:GetRightLine(4).color[2] == 1)

shifted = false
ns.RefreshTooltips()
assert(bag:visible() == 4 and not bag:value(threshold) and not bag:value(profit))
assert(bag:value("Seller") == "Banker" and bag:GetLeftLine(1).text == hidden)
assert(comparison:visible() == 1 and link:visible() == 4)
checkLabelColors(comparison)
shifted = true
ns.RefreshTooltips()
checkLabelColors(comparison)
assert(bag:NumLines() == 7 and bag:visible() == 7 and link:NumLines() == 7 and comparison:NumLines() == 4)

ns.SaveBatch(101, nil)
ns.RefreshTooltips()
assert(bag:visible() == 2 and bag:value("Seller") == "Banker")
assert(not bag:GetLeftLine(2).shown)
ns.SaveBatch(101, 1, now + 60)
ns.RefreshTooltips()
assert(bag:NumLines() == 7 and bag:value(label(0)) == "<1>" .. unit and bag:value(threshold) == "<2>" .. unit)
assert(bag:GetLeftLine(2).shown and bag:GetLeftLine(2).text == " ")
for _, dateValue in ipairs({ 1e25, 0, 0/0, "unknown", hidden }) do
    ns.batches[101].date = dateValue
    ns.RefreshTooltips()
    assert(bag:visible() == 6 and not bag:value(made) and bag:value(last) == "<1>" .. unit)
end
ns.batches[101].date = nil
ns.RefreshTooltips()
assert(bag:visible() == 6 and not bag:value(made))
local reused = bag:GetLeftLine(5)
assert(reused.text == threshold and reused.color[1] == 1 and reused.color[2] == 1 and reused.color[3] == 1)
assert(bag:value(last) == "<1>" .. unit)
ns.SaveBatch(101, 10000000)
ns.RefreshTooltips()
assert(bag:value(last) == "<10000000>" .. unit)

comparison.shown = false
ns.SaveBatch(102, nil)
ns.RefreshTooltips()
assert(link:visible() == 2 and link:value("Mail") == "Attachment")
assert(not comparison.shown and comparison:value(label(0)) == "<19>" .. unit)
ns.SaveBatch(102, 20, now)
ns.RefreshTooltips()
assert(link:NumLines() == 7 and link:value(label(0)) == "<20>" .. unit and link:value(threshold) == "<22>" .. unit)

bag:replace({ id = 103 })
assert(bag:NumLines() == 0)
ns.SaveBatch(103, 20, now)
ns.RefreshTooltips()
assert(bag:value(label(0)) == "<20>" .. unit)
bag:replace({ id = hidden, hyperlink = hidden })
assert(bag:NumLines() == 0)
bag:replace({ id = 102 })
assert(bag:value(label(0)) == "<20>" .. unit)
bag.data = nil
ns.RefreshTooltips()
assert(bag:visible() == 0, "Missing primary data must hide the previous item")
bag:replace({ id = 102 })
bag.data = { id = 104 }
ns.RefreshTooltips()
assert(bag:visible() == 0)
local forbidden = tooltip({ id = 102 })
forbidden.forbidden = true
onItem(forbidden, forbidden.data)
assert(forbidden:NumLines() == 0)
local broken = tooltip({ id = 102 })
function broken:IsForbidden() error("Tooltip replaced") end
onItem(broken, broken.data)

local contents = {
    [0] = { { itemID = 2841, stackCount = 14 }, { itemID = 2840, stackCount = 20 } },
    [5] = { { itemID = 2841, stackCount = 14 } },
    [6] = { { itemID = 2841, stackCount = 50 } },
}
C_Container = {
    GetContainerNumSlots = function(index)
        assert(shifted and index >= 0 and index <= 5)
        return contents[index] and #contents[index] or 0
    end,
    GetContainerItemID = function(index, slot) return contents[index][slot].itemID end,
    GetContainerItemInfo = function(index, slot)
        assert(shifted)
        return contents[index] and contents[index][slot]
    end,
}
local function total(value, count)
    return value .. " " .. string.format(ns.Text.quantity, count)
end

ns.SaveBatch(2841, 248, now)
prices[2841] = 314
local bars = tooltip({ id = 2841 })
local source = { getterName = "GetBagItem", getterArgs = { 0, 1 } }
function bars:GetProcessingTooltipInfo() return self.processing end
function bars:GetPrimaryTooltipInfo() return source end
local function update()
    ns.RefreshTooltips()
    return bars:visible()
end
local function expectTotal(row, value, count)
    assert(bars:GetLeftLine(row).text:match("^%s*$"))
    assert(bars:GetRightLine(row).text == total(value, count), bars:GetRightLine(row).text)
end
bars.processing = source
onItem(bars, bars.data)
bars.processing = nil
assert(bars:visible() == 6 and bars:value(profit) == "+<50>" .. unit)
expectTotal(5, "+<704>", 14)
expectTotal(6, "+<1408>", 28)
assert(update() == 6 and bars:NumLines() == 6)
bars.data.hyperlink = "|cnIQ1:|Hitem:2841|h[Bronze Bar]|h|r"
contents[0][1].hyperlink = "|cffffffff|Hitem:2841|h[Bronze Bar]|h|r"
assert(update() == 6, "Link colors must not change the hovered stack")
expectTotal(5, "+<704>", 14)
expectTotal(6, "+<1408>", 28)
contents[0][1].hyperlink = "item:2841::::::::::::1"
assert(update() == 4, "An incomplete bonus list makes both quantities uncertain")
bars.data.hyperlink, contents[0][1].hyperlink = nil, nil
ns.SaveBatch(2841, 2^53 - 1, now)
assert(update() == 3 and bars:value(profit) and not bars:value(threshold), "Omit imprecise break-even and stack totals")
ns.SaveBatch(2841, 248, now)

contents[5] = {}
assert(update() == 5)
expectTotal(5, "+<704>", 14)
contents[0][1].stackCount = 1
assert(update() == 4)
contents[5][1] = { itemID = 2841, stackCount = 1 }
prices[2841] = 262
assert(update() == 5 and bars:value(profit) == "= <0>" .. unit)
expectTotal(5, "+<1>", 2)
assert(bars:GetRightLine(5).color[2] == 1)
prices[2841] = 261
assert(update() == 5)
expectTotal(5, "-<1>", 2)
assert(bars:GetRightLine(5).color[1] == 1)

prices[2841] = 314
contents[0][1].stackCount = 14
source = { getterName = "GetHyperlink", getterArgs = { "item:2841" } }
assert(update() == 5)
expectTotal(5, "+<754>", 15)
source = { getterName = "GetBagItem", getterArgs = { 0, 2 } }
assert(update() == 5)
expectTotal(5, "+<754>", 15)
source.getterArgs = { 6, 1 }
assert(update() == 6)
expectTotal(5, "+<2515>", 50)
expectTotal(6, "+<754>", 15)
source.getterArgs = { hidden, 1 }
assert(update() == 5)
source.getterArgs = hidden
assert(update() == 5)
source = nil
assert(update() == 5)

function GetInboxItem(message, index)
    assert(message == 7 and index == 1)
    return "Bronze", 2841, 1, 3
end
function GetSendMailItem(index)
    assert(index == 2)
    return "Bronze", 2841, 1, 4
end
source = { getterName = "GetInboxItem", getterArgs = { 7 } }
assert(update() == 6)
expectTotal(5, "+<150>", 3)
local inbox, outgoing = GetInboxItem, GetSendMailItem
for _, invalid in ipairs({ "bad", false, 0, -1, 1.5 }) do
    source.getterArgs[2] = invalid
    assert(update() == 5)
end
source.getterArgs[2] = 2
function GetInboxItem(message, index)
    assert(message == 7 and index == 2)
    return "Bronze", 2841, 1, 3
end
function GetInboxItemLink(message, index)
    assert(message == 7 and index == 2)
    return "item:2841"
end
assert(update() == 6)
GetInboxItem, GetInboxItemLink = nil, nil
assert(update() == 5)
GetInboxItem = inbox
source.getterArgs[2] = hidden
assert(update() == 5, "An unreadable attachment index must not select the first attachment")
expectTotal(5, "+<754>", 15)
source = { getterName = "GetSendMailItem", getterArgs = { 2 } }
GetSendMailItem = nil
assert(update() == 5)
GetSendMailItem = outgoing
assert(update() == 6)
expectTotal(5, "+<201>", 4)
contents[0] = {}
contents[5] = {}
assert(update() == 5)
expectTotal(5, "+<201>", 4)
prices[2841] = nil
assert(update() == 3 and not bars:value(profit))
shifted = false
prices[2841] = 314
assert(update() == 1 and bars:value(label(0)) == "<248>" .. unit)

local bear = "|cnIQ2:|Hitem:8211:::::::101:14:1485::1:1:12722:1:28:5239:::::|h[Wild Leather Vest of the Bear]|h|r"
local eagle = "|cnIQ2:|Hitem:8211:::::::102:14:1485::1:1:12718:1:28:5239:::::|h[Wild Leather Vest of the Eagle]|h|r"
local anotherBear = bear:gsub("101:14", "103:21")
C_Item = {}
function C_Item.GetItemInfoInstant(id)
    return id, nil, nil, id == 8211 and "INVTYPE_CHEST" or ""
end
ns.SaveBatch(8211, 1000, now)
prices[8211], prices[bear], prices[eagle] = 900, 1200, 900
Auctionator.API.v1.GetAuctionPriceByItemLink = function(caller, itemLink)
    assert(shifted and caller == addonName)
    return prices[itemLink]
end
contents[0] = {
    { itemID = 8211, hyperlink = bear, stackCount = 1 },
    { itemID = 8211, hyperlink = eagle, stackCount = 1 },
    { itemID = 8212, hyperlink = bear:gsub("8211", "8212"), stackCount = 1 },
}
contents[5] = { { itemID = 8211, hyperlink = anotherBear, stackCount = 1 } }
source = { getterName = "GetBagItem", getterArgs = { 0, 1 } }
bars:replace({ id = 8211, hyperlink = bear })
assert(bars:visible() == 1)
shifted = true
update()
assert(bars:value(profit) == "+<140>" .. unit, "Shift used the base price instead of the vest's price")
assert(bars:visible() == 5)
expectTotal(5, "+<280>", 2)
prices[eagle] = 1200
assert(update() == 5)
expectTotal(5, "+<280>", 2)
prices[eagle] = nil
assert(update() == 5)
expectTotal(5, "+<280>", 2)
source.getterArgs[2] = 2
bars.data = { hyperlink = eagle }
assert(update() == 3 and bars:value(threshold) == "<1053>" .. unit and not bars:value(profit))
prices[eagle] = 900
assert(update() == 4 and bars:value(profit) == "-<145>" .. unit)

source.getterArgs[2] = 1
bars.data = { id = 8211 }
assert(update() == 5 and bars:value(profit) == "+<140>" .. unit)
contents[0][2].hyperlink = nil
assert(update() == 4 and bars:value(profit) == "+<140>" .. unit)
contents[0][2].hyperlink = eagle
assert(update() == 5)
source = nil
assert(update() == 4 and bars:value(profit) == "-<145>" .. unit)
function bars:GetItem() return "Wild Leather Vest", bear, 8211 end
assert(update() == 5 and bars:value(profit) == "+<140>" .. unit)
expectTotal(5, "+<280>", 2)
bars.data = { id = 8211, hyperlink = eagle }
assert(update() == 4 and bars:value(profit) == "-<145>" .. unit)
bars.data = { id = 8211, hyperlink = hidden }
bars.GetItem = nil
assert(update() == 4 and bars:value(profit) == "-<145>" .. unit)

bars.data = { id = 8211 }
function GetInboxItem() return "Wild Leather Vest", 8211, 1, 1 end
function GetSendMailItem() return "Wild Leather Vest", 8211, 1, 1 end
local function bearLink() return bear end
GetInboxItemLink, GetSendMailItemLink = bearLink, bearLink
for getter, args in pairs({
    GetHyperlink = { bear }, GetInboxItem = { 7, 1 }, GetSendMailItem = { 2 },
}) do
    source = { getterName = getter, getterArgs = args }
    update()
    assert(bars:value(profit) == "+<140>" .. unit, getter .. " lost the vest's item link")
end

source, C_Item = nil, nil
bars.data.hyperlink = bear
assert(update() == 5)
expectTotal(5, "+<280>", 2)
contents[0][2].hyperlink = nil
assert(update() == 4, "Without a slot link or item metadata the two matching vests are only a partial total")
