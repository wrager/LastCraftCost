function GetMoneyString(amount, withIcons)
    assert(withIcons and amount >= 0)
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
    if class == "MAGE" then return 0.25, 0.78, 0.92 end
    return 1, 1, 1
end
C_Container = { GetContainerNumSlots = function() return 0 end }
Enum.BagIndex = { Backpack = 0 }
NUM_TOTAL_EQUIPPED_BAG_SLOTS = 5
local hidden = {}
issecretvalue = function(value) return value == hidden end
ns.batches = {
    [101] = { complete = true, cost = 100000, date = now, crafter = "Test Smith", crafterClass = "MAGE" },
    [102] = { complete = true, cost = 20, date = now - 3 * 86400 },
}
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

local translations = {
    enUS = { "Last crafted", "%dd ago", " each", "20 Dec 20:10", "Auction: break-even", "Auction: profit" },
    ruRU = { "Последнее изготовление", "%d дн.", " / шт.", "20 дек 20:10", "Аукцион: без убытка от", "Аукцион: прибыль" },
    deDE = { "Zuletzt hergestellt", "vor %d Tg.", " / Stk.", "20. Dez. 20:10", "Auktion: Kostendeckung", "Auktion: Gewinn" },
    esES = { "Última fabricación", "hace %d d", " / ud.", "20 dic 20:10", "Subasta: precio mínimo", "Subasta: beneficio" },
    esMX = { "Última fabricación", "hace %d d", " / ud.", "20 dic 20:10", "Subasta: precio mínimo", "Subasta: ganancia" },
    frFR = { "Dernière fabrication", "il y a %d j", " / unité", "20 déc. 20:10", "Enchères : seuil de rentabilité", "Enchères : bénéfice" },
    itIT = { "Ultima creazione", "%d g fa", " / unità", "20 dic 20:10", "Asta: prezzo di pareggio", "Asta: profitto" },
    ptBR = { "Última fabricação", "há %d d", " / un.", "20 dez 20:10", "Leilão: preço de equilíbrio", "Leilão: lucro" },
    koKR = { "마지막 제작", "%d일 전", " /개", "12월 20일 20:10", "경매: 손익분기점", "경매: 이익" },
    zhCN = { "上次制作", "%d天前", " /件", "12月20日 20:10", "拍卖行：保本价", "拍卖行：利润" },
    zhTW = { "上次製作", "%d天前", " /件", "12月20日 20:10", "拍賣場：損益平衡價", "拍賣場：利潤" },
}
translations.ptPT = translations.ptBR
local last, age, unit, made, threshold, profit = unpack(translations[clientLocale] or translations.enUS)
local function label(days)
    return last .. ": " .. string.format(age, days)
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

ns.batches[101] = { complete = true, cost = 1450, date = now }
ns.batches[102] = { complete = true, cost = 19, date = now }
ns.RefreshTooltips()
assert(bag:NumLines() == 7 and bag:value(label(0)) == "<1450>" .. unit and bag:value(threshold) == "<1527>" .. unit)
assert(bag:value(made) == "")
nameColor = bag:GetRightLine(5).color
assert(nameColor[1] == 1 and nameColor[2] == 1 and nameColor[3] == 1)
ns.batches[101].crafter = "Smith"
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

ns.batches[101] = { complete = false }
ns.RefreshTooltips()
assert(bag:visible() == 2 and bag:value("Seller") == "Banker")
assert(not bag:GetLeftLine(2).shown)
ns.batches[101] = { complete = true, cost = 1, date = now + 60 }
ns.RefreshTooltips()
assert(bag:NumLines() == 7 and bag:value(label(0)) == "<1>" .. unit and bag:value(threshold) == "<2>" .. unit)
assert(bag:GetLeftLine(2).shown and bag:GetLeftLine(2).text == " ")
ns.batches[101].date = nil
ns.RefreshTooltips()
assert(bag:visible() == 6 and not bag:value(made))
local reused = bag:GetLeftLine(5)
assert(reused.text == threshold and reused.color[1] == 1 and reused.color[2] == 1 and reused.color[3] == 1)
assert(bag:value(last) == "<1>" .. unit)

comparison.shown = false
ns.batches[102] = nil
ns.RefreshTooltips()
assert(link:visible() == 2 and link:value("Mail") == "Attachment")
assert(not comparison.shown and comparison:value(label(0)) == "<19>" .. unit)
ns.batches[102] = { complete = true, cost = 20, date = now }
ns.RefreshTooltips()
assert(link:NumLines() == 7 and link:value(label(0)) == "<20>" .. unit and link:value(threshold) == "<22>" .. unit)

bag:replace({ id = 103 })
assert(bag:NumLines() == 0)
ns.batches[103] = ns.batches[102]
ns.RefreshTooltips()
assert(bag:value(label(0)) == "<20>" .. unit)
bag:replace({ id = hidden, hyperlink = hidden })
assert(bag:NumLines() == 0)
bag:replace({ id = 102 })
assert(bag:value(label(0)) == "<20>" .. unit)
bag.data = { id = 104 }
ns.RefreshTooltips()
assert(bag:visible() == 0)
local forbidden = tooltip({ id = 102 })
forbidden.forbidden = true
onItem(forbidden, forbidden.data)
assert(forbidden:NumLines() == 0)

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
local quantities = {
    ruRU = "/ %d шт.", deDE = "/ %d Stk.", frFR = "/ %d unités", itIT = "/ %d unità",
    esES = "/ %d uds.", esMX = "/ %d uds.", ptBR = "/ %d un.", ptPT = "/ %d un.",
    zhCN = "/ %d件", zhTW = "/ %d件", koKR = "/ %d개",
}
local function total(value, count)
    return value .. " " .. string.format(quantities[clientLocale] or "/ %d items", count)
end

ns.batches[2841] = { complete = true, date = now, cost = 248 }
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
source = { getterName = "GetSendMailItem", getterArgs = { 2 } }
assert(update() == 6)
expectTotal(5, "+<201>", 4)
contents[0] = {}
contents[5] = {}
assert(update() == 5)
expectTotal(5, "+<201>", 4)
local stackID = 2841
local function stackLink() return "item:" .. stackID end
local function slotInfo() return 100, "Bronze", 4 end
GetInventoryItemLink, GetGuildBankItemLink, GetLootSlotLink = stackLink, stackLink, stackLink
GetTradePlayerItemLink, GetTradeTargetItemLink = stackLink, stackLink
GetTradePlayerItemInfo, GetTradeTargetItemInfo, GetLootSlotInfo = slotInfo, slotInfo, slotInfo
function GetInventoryItemCount() return 4 end
function GetGuildBankItemInfo() return 100, 4 end
C_Item = {
    GetItemLocation = function(guid) assert(guid == "GUID"); return {} end,
    DoesItemExist = function() return true end,
    GetItemID = function() return stackID end,
    GetStackCount = function() return 4 end,
}
for getter, args in pairs({
    GetInventoryItem = { "player", 1 }, GetGuildBankItem = { 1, 2 }, GetLootItem = { 1 },
    GetTradePlayerItem = { 1 }, GetTradeTargetItem = { 2 }, GetItemByGUID = { "GUID" },
}) do
    source = { getterName = getter, getterArgs = args }
    stackID = 2841
    assert(update() == 5, getter)
    expectTotal(5, "+<201>", 4)
    stackID = 2840
    assert(update() == 4, getter)
end
prices[2841] = nil
assert(update() == 3 and not bars:value(profit))
shifted = false
prices[2841] = 314
assert(update() == 1 and bars:value(label(0)) == "<248>" .. unit)

local bear = "|cnIQ2:|Hitem:8211:::::::101:14:1485::1:1:12722:1:28:5239:::::|h[Wild Leather Vest of the Bear]|h|r"
local eagle = "|cnIQ2:|Hitem:8211:::::::102:14:1485::1:1:12718:1:28:5239:::::|h[Wild Leather Vest of the Eagle]|h|r"
local anotherBear = bear:gsub("101:14", "103:21")
function C_Item.GetItemInfoInstant(id)
    return id, nil, nil, id == 8211 and "INVTYPE_CHEST" or ""
end
ns.batches[8211] = { complete = true, cost = 1000, date = now }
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
GetInventoryItemLink, GetGuildBankItemLink, GetLootSlotLink = bearLink, bearLink, bearLink
GetTradePlayerItemLink, GetTradeTargetItemLink = bearLink, bearLink
C_Item.GetItemLink = bearLink
stackID = 8211
for getter, args in pairs({
    GetHyperlink = { bear }, GetInboxItem = { 7, 1 }, GetSendMailItem = { 2 },
    GetInventoryItem = { "player", 1 }, GetGuildBankItem = { 1, 2 }, GetLootItem = { 1 },
    GetTradePlayerItem = { 1 }, GetTradeTargetItem = { 2 }, GetItemByGUID = { "GUID" },
}) do
    source = { getterName = getter, getterArgs = args }
    update()
    assert(bars:value(profit) == "+<140>" .. unit, getter .. " lost the vest's item link")
end
