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

local function checkLabelColors(tip)
    local first = tip:GetLeftLine(1).color
    assert(first[1] == 1 and first[2] == 0.82 and first[3] == 0)
    for i = 2, tip:visible() do
        local color = tip:GetLeftLine(i).color
        if i == 2 and tip:GetLeftLine(i).font == GameFontNormalSmall then
            assert(color[1] > 0 and color[1] < 1 and color[1] == color[2] and color[2] == color[3])
        else
            assert(color[1] == 1 and color[2] == 1 and color[3] == 1, tip:GetLeftLine(i).text)
        end
    end
end

local function tooltip(data)
    local tip = { lines = {}, hooks = {}, data = data, shown = true }
    function tip:CreateTexture()
        assert(not self.divider)
        local texture = font()
        function texture:SetColorTexture(r, g, b) assert(r == g and g == b) end
        function texture:SetHeight(height) assert(height == 1) end
        function texture:ClearAllPoints() self.left, self.right = nil, nil end
        function texture:SetPoint(point, anchor)
            if point == "LEFT" then self.left = anchor else self.right = anchor end
        end
        self.divider = texture
        return texture
    end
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
local last, profit = ns.Text.lastCraft, ns.Text.profit
local fee, auction = ns.Text.fee, ns.Text.auctionPrice
local function amount(value, n)
    return ns.WithUnit("<" .. value .. ">", n)
end
local function estimate(value, cost)
    local sign = value > 0 and "+" or value < 0 and "-" or ""
    return ns.FormatPercent(value, cost) .. ", " .. sign .. amount(math.abs(value))
end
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
assert(bag:NumLines() == 5 and bag:value(label(0)) == amount(100000))
assert(not bag:value(profit) and not bag:value(auction) and reads == 0)
local hint = bag:GetRightLine(4)
assert(hint.text == ns.Text.shiftHint and hint.font == GameFontNormalSmall)
assert(hint.color[1] < 1 and hint.color[1] == hint.color[2] and hint.color[1] == hint.color[3])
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
assert(link:NumLines() == 5 and link:value(label(4)) == amount(20))

shifted = true
local comparison = tooltip({ id = 102 })
onItem(comparison, comparison.data)
checkLabelColors(comparison)
assert(comparison:NumLines() == 6 and comparison:value(last) == amount(20))
assert(comparison:GetLeftLine(2).text == made and comparison:value(made) == "")
assert(comparison:GetLeftLine(3).text == profit and comparison:value(profit) == estimate(-1, 20))
assert(comparison:GetLeftLine(4).text == fee and comparison:value(fee) == amount(2))
assert(comparison.divider.left == comparison:GetLeftLine(5) and comparison.divider.right == comparison:GetRightLine(5))
assert(comparison:GetLeftLine(6).text == auction and comparison:value(auction) == amount(21))
assert(comparison:GetRightLine(3).color[1] == 1)
ns.RefreshTooltips()
assert(bag:value(made) == "Test Smith" and bag:GetLeftLine(4).text == made)
assert(bag:GetLeftLine(4).font == GameFontNormalSmall and hint.font == GameFontNormalSmall)
local nameColor = hint.color
assert(nameColor[1] == 0.25 and nameColor[2] == 0.78 and nameColor[3] == 0.92)
assert(bag:visible() == 9 and bag:value(auction) == amount(110000))
assert(bag:value(profit) == estimate(4500, 100000) and bag:GetRightLine(6).color[2] == 1)
assert(link:value(profit) == estimate(-1, 20) and reads > 0)

ns.SaveBatch(101, 1450, now)
ns.SaveBatch(102, 19, now)
ns.RefreshTooltips()
assert(bag:NumLines() == 9 and bag:value(last) == amount(1450) and bag:value(fee) == amount(5500))
assert(bag:value(made) == "")
nameColor = hint.color
assert(nameColor[1] == 1 and nameColor[2] == 1 and nameColor[3] == 1)
ns.SaveBatch(101, 1450, now, "Smith", "UNKNOWN")
ns.RefreshTooltips()
nameColor = hint.color
assert(bag:value(made) == "Smith" and nameColor[1] == 1 and nameColor[2] == 1 and nameColor[3] == 1)
GetClassColor = nil
ns.SaveBatch(101, 1450, now, "Smith", "MAGE")
ns.RefreshTooltips()
assert(bag:value(made) == "Smith" and hint.color[1] == 1)
assert(bag:value("Seller") == "Banker" and bag:GetLeftLine(1).text == hidden)
assert(link:value("Mail") == "Attachment" and link:value("Unrelated line") == "19c")
assert(link:value(auction) == amount(21) and comparison:value(fee) == amount(2))
assert(comparison:value(profit) == estimate(0, 19))
local color = comparison:GetRightLine(3).color
assert(color[1] == color[2] and color[2] == color[3])
prices[102] = nil
ns.RefreshTooltips()
assert(comparison:visible() == 2 and not comparison:value(profit) and not comparison.divider.shown)
prices[102] = 23
ns.RefreshTooltips()
assert(comparison:value(profit) == estimate(2, 19) and comparison:GetRightLine(3).color[2] == 1)

shifted = false
ns.RefreshTooltips()
assert(bag:visible() == 5 and not bag:value(fee) and not bag:value(profit))
assert(bag:value("Seller") == "Banker" and bag:GetLeftLine(1).text == hidden)
assert(comparison:visible() == 2 and link:visible() == 5 and not comparison.divider.shown)
assert(hint.text == ns.Text.shiftHint)
local before = reads
LastCraftCostSettings.shiftDetails = false
ns.RefreshTooltips()
assert(not hint.shown and comparison:visible() == 1)
shifted = true
ns.RefreshTooltips()
assert(comparison:visible() == 1 and comparison:value(label(0)) == amount(19))
assert(reads == before and not comparison.divider.shown and not hint.shown)
LastCraftCostSettings.shiftDetails = true
ns.RefreshTooltips()
checkLabelColors(comparison)
assert(comparison.divider.shown and bag:NumLines() == 9 and bag:visible() == 9)
assert(link:NumLines() == 9 and comparison:NumLines() == 6)

ns.SaveBatch(101, nil)
ns.RefreshTooltips()
assert(bag:visible() == 2 and bag:value("Seller") == "Banker")
assert(not bag:GetLeftLine(2).shown and not bag.divider.shown)
ns.SaveBatch(101, 1, now + 60)
ns.RefreshTooltips()
assert(bag:NumLines() == 9 and bag:value(last) == amount(1))
assert(bag:GetLeftLine(2).shown and bag:GetLeftLine(2).text == " ")
for _, dateValue in ipairs({ 1e25, 0, 0/0, "unknown", hidden }) do
    ns.batches[101].date = dateValue
    ns.RefreshTooltips()
    assert(bag:visible() == 8 and not bag:value(made) and bag:value(last) == amount(1))
end
ns.batches[101].date = nil
ns.RefreshTooltips()
assert(bag:visible() == 8 and not bag:value(made))
local reused = bag:GetLeftLine(4)
assert(reused.text == profit and reused.color[1] == 1 and reused.color[2] == 1 and reused.color[3] == 1)
assert(reused.font == normalFont and hint.font == normalFont)
ns.SaveBatch(101, 10000000)
ns.RefreshTooltips()
assert(bag:value(last) == amount(10000000))

comparison.shown = false
ns.SaveBatch(102, nil)
ns.RefreshTooltips()
assert(link:visible() == 2 and link:value("Mail") == "Attachment")
assert(not comparison.shown and comparison:value(last) == amount(19))
ns.SaveBatch(102, 20, now)
ns.RefreshTooltips()
assert(link:NumLines() == 9 and link:value(last) == amount(20))

bag:replace({ id = 103 })
assert(not bag.divider.shown)
assert(bag:NumLines() == 0)
ns.SaveBatch(103, 20, now)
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
local function expectTotal(value, count)
    assert(bars:value(profit) == both(estimate(50, 248), value, count), bars:value(profit))
end
bars.processing = source
onItem(bars, bars.data)
bars.processing = nil
assert(bars:visible() == 6)
assert(bars:value(last) == both(amount(248), "<6944>", 28))
expectTotal("+<1408>", 28)
assert(bars:value(fee) == both(amount(16), "<440>", 28))
assert(bars:value(auction) == both(amount(314), "<8792>", 28))
assert(update() == 6 and bars:NumLines() == 6)
bars.data.hyperlink = "|cnIQ1:|Hitem:2841|h[Bronze Bar]|h|r"
contents[0][1].hyperlink = "|cffffffff|Hitem:2841|h[Bronze Bar]|h|r"
assert(update() == 6, "Link colors must not change the bag total")
expectTotal("+<1408>", 28)
contents[0][1].hyperlink = "item:2841::::::::::::1"
assert(update() == 6 and bars:value(last) == amount(248) and bars:value(profit) == estimate(50, 248))
bars.data.hyperlink, contents[0][1].hyperlink = nil, nil
ns.SaveBatch(2841, 2^53 - 1, now)
assert(update() == 6 and bars:value(profit) and bars:value(auction) == amount(314), "Omit imprecise totals")
ns.SaveBatch(2841, 248, now)

contents[5] = {}
assert(update() == 6)
expectTotal("+<704>", 14)
contents[0][1].stackCount = 1
assert(update() == 6 and bars:value(profit) == estimate(50, 248))
contents[5][1] = { itemID = 2841, stackCount = 1 }
prices[2841] = 262
assert(update() == 6 and bars:value(profit):find(estimate(0, 248), 1, true))
assert(bars:value(profit):find(ns.WithUnit("+<1>", 2), 1, true))
assert(bars:value(profit):match("|cff%x%xff%x%x%+<1>") and bars:value(profit):sub(-2) == "|r")
local neutral = bars:GetRightLine(3).color
assert(neutral[1] == neutral[2] and neutral[2] == neutral[3])
assert(bars:value(fee) == both(amount(14), "<27>", 2))
prices[2841] = 261
assert(update() == 6 and bars:value(profit) == both(estimate(-1, 248), "-<1>", 2))
assert(bars:GetRightLine(3).color[1] == 1)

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
    assert(update() == 6)
    expectTotal("+<754>", 15)
end
contents[0], contents[5] = {}, {}
assert(update() == 6 and bars:value(profit) == estimate(50, 248))
prices[2841] = nil
assert(update() == 2 and not bars:value(profit) and not bars:value(fee) and not bars:value(auction))
shifted = false
prices[2841] = 314
assert(update() == 2 and bars:value(label(0)) == amount(248))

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
local bearUnit = estimate(140, 1000)
local bearTotal = both(bearUnit, "+<280>", 2)
local eagleUnit = estimate(-145, 1000)
bars:replace({ id = 8211, hyperlink = bear })
assert(bars:visible() == 2)
shifted = true
assert(update() == 6 and bars:value(profit) == bearTotal, "Shift lost the vest's variant price or count")
prices[eagle] = 1200
assert(update() == 6 and bars:value(profit) == bearTotal)
prices[eagle] = nil
assert(update() == 6 and bars:value(profit) == bearTotal)
source.getterArgs[2] = 2
bars.data = { hyperlink = eagle }
assert(update() == 2 and not bars:value(profit))
prices[eagle] = 900
assert(update() == 6 and bars:value(profit) == eagleUnit)

source.getterArgs[2] = 1
bars.data = { id = 8211 }
assert(update() == 6 and bars:value(profit) == bearTotal)
contents[0][2].hyperlink = nil
assert(update() == 6 and bars:value(profit) == bearUnit)
contents[0][2].hyperlink = eagle
assert(update() == 6 and bars:value(profit) == bearTotal)
source = nil
assert(update() == 6 and bars:value(profit) == eagleUnit)
function bars:GetItem() return "Wild Leather Vest", bear, 8211 end
assert(update() == 6 and bars:value(profit) == bearTotal)
bars.data = { id = 8211, hyperlink = eagle }
assert(update() == 6 and bars:value(profit) == eagleUnit)
bars.data = { id = 8211, hyperlink = hidden }
bars.GetItem = nil
assert(update() == 6 and bars:value(profit) == eagleUnit)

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
    assert(update() == 6 and bars:value(profit) == eagleUnit, "Do not substitute the first attachment")
end
source, C_Item = nil, nil
bars.data.hyperlink = bear
assert(update() == 6 and bars:value(profit) == bearTotal)
contents[0][2].hyperlink = nil
assert(update() == 6 and bars:value(profit) == bearUnit, "Do not show a partial bag total")
