function GetMoneyString(amount, separateThousands)
    assert(separateThousands == true and amount >= 0)
    return "<" .. amount .. ">"
end
local addonName, ns = ...
assert(addonName == "LastCost")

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
    if class == "UNKNOWN" then return 0.25, nil, 0.92 end
end
C_Container = { GetContainerNumSlots = function() return 0 end }
Enum.BagIndex = { Backpack = 0 }
NUM_TOTAL_EQUIPPED_BAG_SLOTS = 5
local hidden = {}
issecretvalue = function(value) return value == hidden end
ns.OpenMarket("Test")
ns.SaveRecord(101, 100000, "craft", now, "Test Smith-Alpha", "MAGE")
ns.SaveRecord(102, 20, "craft", now - 3 * 86400)
local prices, reads = { [101] = 110000, [102] = 21 }, 0
Auctionator = { API = { v1 = {
    GetAuctionPriceByItemID = function(caller, id)
        assert(shifted and caller == addonName, "Only request the market price while Shift is held")
        reads = reads + 1
        return prices[id]
    end,
} } }

GameFontNormalSmall = {}
local normalFont = {}
local function font(text)
    local field = { text = text, shown = true, font = normalFont }
    function field:GetFontObject() return self.font end
    function field:SetFontObject(value) self.font = value end
    function field:SetText(value) self.text = value end
    function field:SetTextColor(r, g, b) self.color = { r, g, b } end
    function field:Show() self.shown = true end
    function field:Hide() self.shown = false end
    return field
end

local function checkColor(field, r, g, b)
    local color = assert(field.color, field.text)
    assert(color[1] == r and color[2] == g and color[3] == b, field.text)
end

local function checkHeader(tip, row, source, value)
    local left, right = tip:GetLeftLine(row), tip:GetRightLine(row)
    assert(left.text == ns.SourceLabel(source) and right.text == value, right.text)
    checkColor(left, 1, 0.82, 0)
    checkColor(right, 1, 1, 1)
end

local function checkDetail(tip, row, name, timestamp, r, g, b)
    local left, right = tip:GetLeftLine(row), tip:GetRightLine(row)
    assert(left.text == name and right.text == timestamp)
    assert(left.font == GameFontNormalSmall and right.font == GameFontNormalSmall)
    checkColor(left, r or 1, g or 1, b or 1)
    checkColor(right, 0.65, 0.65, 0.65)
end

local function checkProfit(tip, row, text)
    local left, right = tip:GetLeftLine(row), tip:GetRightLine(row)
    assert(left.text == ns.Text.profit and right.text == text, right.text)
    checkColor(left, 1, 1, 1)
    checkColor(right, 1, 1, 1)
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

ns.InitSettings()
local last, profit = ns.Text.sourceCraft, ns.Text.profit
local function amount(value, n)
    return ns.WithUnit("<" .. value .. ">", n)
end
local function estimate(value, cost)
    local sign = value > 0 and "+" or value < 0 and "-" or ""
    return ns.FormatPercent(value, cost) .. ", " .. sign .. amount(math.abs(value))
end
local function marked(text, mark)
    return text .. " " .. ns.InlineMarker(mark)
end
local function unitEstimate(value, cost)
    return marked(estimate(value, cost), value > 0 and "+" or value < 0 and "-" or "=")
end
local made = ns.CraftDate(now)
local function badge(days)
    return "(" .. string.format(ns.Text.age, days) .. ")"
end

local bag = tooltip({ id = 101 })
bag:AddDoubleLine(hidden, hidden)
onItem(bag, bag.data)
bag:AddDoubleLine("Seller", "Banker")
onItem(bag, bag.data)
assert(bag:GetLeftLine(2).text == " ", "Expected one blank line before the cost")
local colored = "|cff40c7ebTest|r "
assert(bag:NumLines() == 5)
checkHeader(bag, 3, "craft", colored .. badge(0) .. " " .. amount(100000))
assert(not bag:value(profit) and reads == 0)
local hint = bag:GetRightLine(4)
assert(bag:GetLeftLine(4).text == " " and hint.text == ns.Text.shiftHint and hint.font == GameFontNormalSmall)
checkColor(hint, 0.65, 0.65, 0.65)
now = now + 86399
ns.RefreshTooltips()
checkHeader(bag, 3, "craft", colored .. badge(0) .. " " .. amount(100000))
now = now + 1
ns.RefreshTooltips()
checkHeader(bag, 3, "craft", colored .. badge(1) .. " " .. amount(100000))

local link = tooltip({ hyperlink = "|Hitem:102:0|h[Item]|h" })
link:AddDoubleLine("Unrelated line", "19c")
link:AddDoubleLine("Mail", "Attachment")
onItem(link, link.data)
assert(link:GetLeftLine(3).text == " ")
assert(link:NumLines() == 5)
checkHeader(link, 4, "craft", badge(4) .. " " .. amount(20))

local purchased = tooltip({ id = 104 })
onItem(purchased, purchased.data)
for _, record in ipairs({
    { source = "vendor", player = "Test-Alpha", class = "MAGE", text = colored },
    { source = "auction", player = "Test Smith", class = "UNKNOWN", date = now, text = "Test " .. badge(0) .. " " },
    { source = "vendor", player = "Test", date = 1e25, text = "Test " },
    { source = "auction", text = "" },
}) do
    ns.SaveRecord(104, 50, record.source, record.date, record.player, record.class)
    ns.RefreshTooltips()
    checkHeader(purchased, 1, record.source, record.text .. amount(50))
end
ns.SaveRecord(104, 50, "vendor", nil, "Test-Alpha", "MAGE")

shifted = true
local comparison = tooltip({ id = 102 })
onItem(comparison, comparison.data)
assert(comparison:NumLines() == 3, "The expanded tooltip should end with profit")
checkHeader(comparison, 1, "craft", amount(20))
checkDetail(comparison, 2, " ", made)
checkProfit(comparison, 3, unitEstimate(-1, 20))
ns.RefreshTooltips()
checkDetail(bag, 4, "Test Smith-Alpha", made, 0.25, 0.78, 0.92)
assert(bag:visible() == 6)
checkHeader(bag, 3, "craft", amount(100000))
checkProfit(bag, 6, unitEstimate(4500, 100000))
assert(link:value(profit) == unitEstimate(-1, 20) and reads > 0)
assert(purchased:visible() == 2 and not purchased:value(profit))
checkHeader(purchased, 1, "vendor", amount(50))
checkDetail(purchased, 2, "Test-Alpha", "", 0.25, 0.78, 0.92)
ns.SaveRecord(104, nil)

ns.SaveRecord(101, 1450, "craft", now)
ns.SaveRecord(102, 19, "craft", now)
ns.RefreshTooltips()
assert(bag:NumLines() == 6 and bag:value(last) == amount(1450))
checkProfit(bag, 6, unitEstimate(103050, 1450))
checkDetail(bag, 4, " ", made)
ns.SaveRecord(101, 1450, "craft", now, "Smith", "UNKNOWN")
ns.RefreshTooltips()
checkDetail(bag, 4, "Smith", made)
GetClassColor = nil
ns.SaveRecord(101, 1450, "craft", now, "Smith", "MAGE")
ns.RefreshTooltips()
checkDetail(bag, 4, "Smith", made)
assert(bag:value("Seller") == "Banker" and bag:GetLeftLine(1).text == hidden)
assert(link:value("Mail") == "Attachment" and link:value("Unrelated line") == "19c")
assert(link:value(profit) == unitEstimate(0, 19))
checkProfit(comparison, 3, unitEstimate(0, 19))
prices[102] = nil
ns.RefreshTooltips()
assert(comparison:visible() == 2 and not comparison:value(profit))
prices[102] = 23
ns.RefreshTooltips()
checkProfit(comparison, 3, unitEstimate(2, 19))

shifted = false
ns.RefreshTooltips()
assert(bag:visible() == 5 and not bag:value(profit))
assert(bag:value("Seller") == "Banker" and bag:GetLeftLine(1).text == hidden)
assert(comparison:visible() == 2 and link:visible() == 5)
assert(hint.text == ns.Text.shiftHint)
checkHeader(bag, 3, "craft", "Smith " .. badge(0) .. " " .. amount(1450))
local before = reads
LastCostSettings.shiftDetails = false
ns.RefreshTooltips()
assert(not hint.shown and comparison:visible() == 1)
shifted = true
ns.RefreshTooltips()
assert(comparison:visible() == 1)
checkHeader(comparison, 1, "craft", badge(0) .. " " .. amount(19))
assert(reads == before and not hint.shown)
LastCostSettings.shiftDetails = true
ns.RefreshTooltips()
checkHeader(comparison, 1, "craft", amount(19))
assert(comparison:visible() == 3 and bag:NumLines() == 6 and bag:visible() == 6)
assert(link:NumLines() == 6 and comparison:NumLines() == 3)

ns.SaveRecord(101, nil)
ns.RefreshTooltips()
assert(bag:visible() == 2 and bag:value("Seller") == "Banker")
assert(not bag:GetLeftLine(2).shown)
ns.SaveRecord(101, 1, "craft", now + 60)
ns.RefreshTooltips()
assert(bag:NumLines() == 6 and bag:value(last) == amount(1))
assert(bag:GetLeftLine(2).shown and bag:GetLeftLine(2).text == " ")
for _, dateValue in ipairs({ 1e25, 0, 0/0, "unknown", hidden }) do
    ns.batches[101].date = dateValue
    ns.RefreshTooltips()
    assert(bag:visible() == 5 and bag:value(last) == amount(1))
end
ns.batches[101].date = nil
ns.RefreshTooltips()
assert(bag:visible() == 5)
local reused = bag:GetLeftLine(4)
assert(reused.text == profit and reused.color[1] == 1 and reused.color[2] == 1 and reused.color[3] == 1)
assert(reused.font == normalFont and hint.font == normalFont)
ns.SaveRecord(101, 10000000)
ns.RefreshTooltips()
assert(bag:value(last) == amount(10000000))

comparison.shown = false
ns.SaveRecord(102, nil)
ns.RefreshTooltips()
assert(link:visible() == 2 and link:value("Mail") == "Attachment")
assert(not comparison.shown and comparison:value(last) == amount(19))
ns.SaveRecord(102, 20, "craft", now)
ns.RefreshTooltips()
assert(link:NumLines() == 6 and link:value(last) == amount(20))

bag:replace({ id = 103 })
assert(bag:NumLines() == 0)
ns.SaveRecord(103, 20, "craft", now)
ns.RefreshTooltips()
assert(bag:value(last) == amount(20))
bag:replace({ id = hidden, hyperlink = hidden })
assert(bag:NumLines() == 0)
bag:replace({ id = 102 })
assert(bag:value(last) == amount(20))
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
local function both(unit, sum, count)
    return unit .. "    " .. ns.WithUnit(sum, count)
end

ns.SaveRecord(2841, 248, "craft", now)
prices[2841] = 314
local bars = tooltip({ id = 2841 })
local source = { getterName = "GetBagItem", getterArgs = { 0, 1 } }
function bars:GetProcessingTooltipInfo() return self.processing end
function bars:GetPrimaryTooltipInfo() return source end
local function update()
    ns.RefreshTooltips()
    return bars:visible()
end
local function expectTotal(value, count)
    checkProfit(bars, 3, marked(both(estimate(50, 248), value, count), "+"))
end
bars.processing = source
onItem(bars, bars.data)
bars.processing = nil
assert(bars:visible() == 3)
assert(bars:value(last) == both(amount(248), "<6944>", 28))
expectTotal("+<1408>", 28)
assert(update() == 3 and bars:NumLines() == 3)
bars.data.hyperlink = "|cnIQ1:|Hitem:2841|h[Bronze Bar]|h|r"
contents[0][1].hyperlink = "|cffffffff|Hitem:2841|h[Bronze Bar]|h|r"
assert(update() == 3, "Link colors must not change the bag total")
expectTotal("+<1408>", 28)
contents[0][1].hyperlink = "item:2841::::::::::::1"
assert(update() == 3 and bars:value(last) == amount(248) and bars:value(profit) == unitEstimate(50, 248))
bars.data.hyperlink, contents[0][1].hyperlink = nil, nil
local maxCost = 2^53 - 1
ns.SaveRecord(2841, maxCost, "craft", now)
assert(update() == 3 and bars:value(last) == amount(maxCost), "Omit imprecise totals")
assert(bars:value(profit) == unitEstimate(298 - maxCost, maxCost))
ns.SaveRecord(2841, 248, "craft", now)

contents[5] = {}
assert(update() == 3)
expectTotal("+<704>", 14)
contents[0][1].stackCount = 1
assert(update() == 3 and bars:value(profit) == unitEstimate(50, 248))
contents[5][1] = { itemID = 2841, stackCount = 1 }
prices[2841] = 262
assert(update() == 3)
checkProfit(bars, 3, marked(both(estimate(0, 248), "+<1>", 2), "+"))
prices[2841] = 261
assert(update() == 3)
checkProfit(bars, 3, marked(both(estimate(-1, 248), "-<1>", 2), "-"))
prices[2841] = maxCost
assert(update() == 3 and bars:value(last) == both(amount(248), "<496>", 2))
assert(bars:value(profit) == unitEstimate(ns.SaleResult(maxCost, 248, 1), 248))

prices[2841] = 314
contents[0][1].stackCount = 14
for _, info in ipairs({
    { getterName = "GetHyperlink", getterArgs = { "item:2841" } },
    { getterName = "GetBagItem", getterArgs = { 0, 2 } },
    { getterName = "GetBagItem", getterArgs = { 6, 1 } },
    { getterName = "GetBagItem", getterArgs = { hidden, 1 } },
    { getterName = "GetBagItem", getterArgs = hidden },
    { getterName = "GetInboxItem", getterArgs = { 7 } },
    { getterName = "GetSendMailItem", getterArgs = { 2 } },
}) do
    source = info
    assert(update() == 3)
    expectTotal("+<754>", 15)
end
contents[0], contents[5] = {}, {}
assert(update() == 3 and bars:value(profit) == unitEstimate(50, 248))
prices[2841] = nil
assert(update() == 2 and not bars:value(profit) and bars:value(last) == amount(248))
shifted = false
prices[2841] = 314
assert(update() == 2 and bars:value(last) == badge(0) .. " " .. amount(248))

local bear = "|cnIQ2:|Hitem:8211:::::::101:14:1485::1:1:12722:1:28:5239:::::|h[Wild Leather Vest of the Bear]|h|r"
local eagle = "|cnIQ2:|Hitem:8211:::::::102:14:1485::1:1:12718:1:28:5239:::::|h[Wild Leather Vest of the Eagle]|h|r"
local anotherBear = bear:gsub("101:14", "103:21")
C_Item = {}
function C_Item.GetItemInfoInstant(id)
    return id, nil, nil, id == 8211 and "INVTYPE_CHEST" or ""
end
ns.SaveRecord(8211, 1000, "craft", now)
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
local bearUnit = unitEstimate(140, 1000)
local bearTotal = marked(both(estimate(140, 1000), "+<280>", 2), "+")
local eagleUnit = unitEstimate(-145, 1000)
bars:replace({ id = 8211, hyperlink = bear })
assert(bars:visible() == 2)
shifted = true
assert(update() == 3 and bars:value(profit) == bearTotal, "Shift lost the vest's variant price or count")
prices[eagle] = 1200
assert(update() == 3 and bars:value(profit) == bearTotal)
prices[eagle] = nil
assert(update() == 3 and bars:value(profit) == bearTotal)
source.getterArgs[2] = 2
bars.data = { hyperlink = eagle }
assert(update() == 2 and not bars:value(profit))
prices[eagle] = 900
assert(update() == 3 and bars:value(profit) == eagleUnit)

source.getterArgs[2] = 1
bars.data = { id = 8211 }
assert(update() == 3 and bars:value(profit) == bearTotal)
contents[0][2].hyperlink = nil
assert(update() == 3 and bars:value(profit) == bearUnit)
contents[0][2].hyperlink = eagle
assert(update() == 3 and bars:value(profit) == bearTotal)
source = nil
assert(update() == 3 and bars:value(profit) == eagleUnit)
function bars:GetItem() return "Wild Leather Vest", bear, 8211 end
assert(update() == 3 and bars:value(profit) == bearTotal)
bars.data = { id = 8211, hyperlink = eagle }
assert(update() == 3 and bars:value(profit) == eagleUnit)
bars.data = { id = 8211, hyperlink = hidden }
bars.GetItem = nil
assert(update() == 3 and bars:value(profit) == eagleUnit)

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
    assert(bars:value(profit) == bearTotal, getter .. " lost the vest's item link")
end

for _, bad in ipairs({ hidden, -1, "bad", false, 0, 1.5 }) do
    source = { getterName = "GetInboxItem", getterArgs = { 7, bad } }
    assert(update() == 3 and bars:value(profit) == eagleUnit, "Do not substitute the first attachment")
end
source, C_Item = nil, nil
bars.data.hyperlink = bear
assert(update() == 3 and bars:value(profit) == bearTotal)
contents[0][2].hyperlink = nil
assert(update() == 3 and bars:value(profit) == bearUnit, "Do not show a partial bag total")
