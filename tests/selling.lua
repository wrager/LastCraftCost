local _, ns = ...
local offers, offersBox = cancellingTab()
tab.CurrentPricesListing = offers.ResultsListing
local offer = offersBox.rows[1]
offer.rowData = { itemLink = sword.itemLink, itemID = sword.itemID }
ns.WatchSelling()
ns.RefreshSelling({})
AuctionatorSellingTabMixin.OnLoad(tab)
assert(tab.loaded)
AuctionatorSellingFrame = tab
ns.RefreshSelling()
ns.RefreshSelling()
local title = form.TitleArea
assert(#form.Price.labels == 0 and #title.labels == 7, "Expected unit and sale amounts and a separate percentage")
local costLabel, cost, profitLabel, profit, totalCost, totalProfit, percent = unpack(title.labels)
local one = ns.WithUnit("", 1)
function title:GetWidth() return 600 end
function title.Text:SetWidth(width) self.width = width end
function title.Text:CanWordWrap() return self.wrapped ~= false end
function title.Text:GetUnboundedStringWidth() return self:GetStringWidth() end
function percent:GetStringWidth()
    local text = (self.text or ""):gsub("|T.-|t", "  "):gsub("|cff%x%x%x%x%x%x(.-)|r", "%1")
    return #text * 5
end
for _, label in ipairs(title.labels) do
    assert(label.font == "GameFontNormalSmall" and label.wrapped == false)
end
local function checkColumns()
    assert(percent.point[1] == "RIGHT" and percent.point[2] == title and percent.point[3] == "RIGHT")
    assert(percent.point[4] <= 70, "Keep the percentage clear of Refresh")
    local right = percent.point[4] - percent:GetStringWidth()
    for _, pair in ipairs({ {totalCost, totalProfit}, {cost, profit}, {costLabel, profitLabel} }) do
        local upper, lower = unpack(pair)
        if not upper.hidden then
            for _, value in ipairs(pair) do
                assert(value.point[1] == "TOPRIGHT" and value.point[2] == title and value.point[3] == "TOPRIGHT")
                assert(value.point[4] < right)
            end
            assert(upper.point[4] == lower.point[4] and upper.point[5] > lower.point[5])
            right = upper.point[4] - math.max(upper:GetStringWidth(), lower:GetStringWidth())
        end
    end
    if title.Text.width and title.Text.width > 0 then
        assert(title.Text.width + 9 < title:GetWidth() + right and not title.Text.wrapped)
    end
end
local function checkPercent(amount, materials, mark)
    assert(percent.text == ns.FormatPercent(amount, materials) .. " " .. ns.InlineMarker(mark), percent.text)
    assert(table.concat(percent.color, ",") == "1,1,1")
    assert(table.concat(profit.color, ",") == "1,1,1")
    if not totalProfit.hidden then assert(table.concat(totalProfit.color, ",") == "1,1,1") end
end
local list = assert(first.textures[1], "Missing triangle texture for the indicator")
for _, owners in ipairs({ 1, 2, 0 }) do
    offer.rowData.totalNumberOfOwners = math.max(1, owners)
    offer.rowData.containsOwnerItem = owners > 0
    tab.CurrentPricesListing:UpdateTable()
    ns.RefreshSelling()
    assert(#offer.textures == 0 and #offer.labels == 0, "Leave the public price list unmarked")
end
local equal = first.labels[1]
assert(list.path == "Interface\\Buttons\\UI-SortArrow" and list.width > 0 and list.height > 0)
local function greenUp()
    return not list.hidden and equal.hidden and list.coords[3] == 1 and list.coords[4] == 0
        and list.color[2] == 1 and list.color[1] < 0.5
end
local function redDown()
    return not list.hidden and equal.hidden and list.coords[3] == 0 and list.coords[4] == 1
        and list.color[1] == 1 and list.color[2] < 0.5
end
assert(costLabel.hidden and cost.hidden and profitLabel.hidden and profit.hidden and greenUp())
assert(totalCost.hidden and totalProfit.hidden and percent.hidden)
assert(#title.labels == 7 and #first.labels == 1 and #first.textures == 1)
assert(first:OnClick() == sword and first:OnEnter() == sword.itemLink)
Auctionator.Database:SetPrice(sword.itemLink, 900000)
assert(redDown(), "The indicator missed a delayed price update from Auctionator")
Auctionator.Database:SetPrice(sword.itemLink, 1100000)
local slot = {}
local copper = {
    itemID = 2847, itemName = "Copper Shortsword", quality = 2, auctionable = true,
    itemLink = "|cnIQ2:|Hitem:2847::::::::32:1490:::::::::|h[Copper Shortsword]|h|r",
    itemCount = 2, locations = { slot, {} },
}
ns.SaveRecord(2847, 1450, "vendor")
prices[copper.itemLink] = 2000
first:SetItemInfo(copper)
form.itemInfo = { itemID = copper.itemID, itemLink = copper.itemLink, location = slot, count = 2 }
form:UpdateSalesPrice(2000)
view:UpdateGroupHeights()
assert(not list.hidden and not profit.hidden, "Expected indicators for a sword with a known price and no auction key")
assert(greenUp() and profit.text == "+<450>" .. one)
assert(not cost.hidden and cost.text == "<1450>" .. one and not costLabel.hidden)
assert(not profitLabel.hidden and profitLabel.text == ns.Text.profit)
assert(totalCost.hidden and totalProfit.hidden and not percent.hidden)
assert(costLabel.text == ns.Text.sourceVendor)
checkPercent(450, 1450, "+")
checkColumns()
ns.ShowAuctionatorSale(title, 2847, 2^53 - 1, 2)
assert(profit.hidden and profitLabel.hidden and not cost.hidden, "Hide unsafe totals but keep the unit cost")
assert(totalProfit.hidden and percent.hidden)
local name = title.Text
title.Text = nil
form:UpdateSalesPrice(2000)
assert(not ns.IsAdapterDegraded() and not profit.hidden and not percent.hidden)
title.Text = name
form:UpdateSalesPrice(1076.5)
assert(profit.hidden and not cost.hidden, "Buyouts must use whole copper")
form:UpdateSalesPrice(1076)
assert(profit.text == "-<428>" .. one and profit.color[1] == 1)
form.Price:input("SilverBox", 2076)
assert(profit.text == "+<522>" .. one and profit.color[2] == 1)
GetCoinTextureString, C_CurrencyInfo = C_CurrencyInfo.GetCoinTextureString, nil
form:Update()
assert(profit.text == "+<522>" .. one)
C_CurrencyInfo, GetCoinTextureString = { GetCoinTextureString = GetCoinTextureString }, nil
Auctionator.Database:SetPrice(copper.itemLink, 1200)
assert(redDown() and profit.text:sub(1, 1) == "+", "The indicator missed a delayed price update from Auctionator")
first:SetItemInfo(sword)
view:UpdateGroupHeights()
form.itemInfo = sword
form:UpdateSalesPrice(1100000)
assert(not profit.hidden and profit.text == "+<45000>" .. one)
form.Price:input("GoldBox", 1000000)
assert(profit.text == "-<50000>" .. one)
assert(greenUp() and prices[sword.itemLink] == 1100000)
form.Price:input("SilverBox", 1052700)
assert(profit.text:sub(1, 1) == "+")
form.Price:input("CopperBox", 1052631)
assert(profit.text == "-<1>" .. one)
form.Price:input("GoldBox", 0)
assert(profit.hidden and greenUp())
form:UnlockItem()
assert(profit.hidden)
form.itemInfo = potion
form:UpdateSalesPrice(20000)
assert(profit.text == "+<9000>" .. one)
form.Quantity:input(30)
assert(profit.text == "+<9000>" .. one and totalProfit.text == ns.WithUnit("+<270000>", 30))
assert(totalCost.text == ns.WithUnit("<300000>", 30))
form.Quantity:SetNumber(1)
assert(profit.text == "+<9000>" .. one and totalProfit.hidden and totalCost.hidden)
form.itemInfo = sword
form:UpdateSalesPrice(1000000)
assert(profit.text == "-<50000>" .. one)

first:SetItemInfo(potion)
assert(list.hidden and equal.hidden)
prices[potion.itemLink] = 9900
view:UpdateGroupHeights()
assert(redDown() and first:OnEnter() == potion.itemLink)
first:Hide()
view:UpdateGroupHeights()
first:Show()
assert(redDown())
first:SetItemInfo({ itemID = 25, auctionable = true, locations = {} })
view:UpdateGroupHeights()
assert(list.hidden and equal.hidden)
first:SetItemInfo(nil)
view:UpdateGroupHeights()
assert(list.hidden and equal.hidden)
first:SetItemInfo(copper)
form.itemInfo = { itemID = 2847, itemLink = copper.itemLink, count = 1 }
form:UpdateSalesPrice(2000, 1000)
ns.RefreshSelling()
assert(redDown() and profit.text == "+<450>" .. one)
assert(form.Price:GetAmount() == 2000 and form.BidPrice:GetAmount() == 1000)
local secret = {}
function issecretvalue(value) return value == secret end
for _, count in ipairs({ 0, secret }) do
    copper.itemCount, form.itemInfo.count = count, count
    view:UpdateGroupHeights()
    form:Update()
    assert(not ns.IsAdapterDegraded(), "Unreadable counts must not pause the sale form")
    assert(list.hidden and equal.hidden and profit.hidden and cost.hidden)
end
copper.itemCount, form.itemInfo.count = 2, 2
prices[copper.itemLink] = nil
ns.RefreshSelling()
assert(list.hidden and equal.hidden and not profit.hidden)
prices[copper.itemLink] = 2000
ns.SaveRecord(2847, nil)
ns.RefreshSelling()
assert(list.hidden and equal.hidden and profit.hidden)
ns.SaveRecord(2847, 100000)
prices[copper.itemLink] = 110000
form.Price:input("GoldBox", 100000)
ns.RefreshSelling()
assert(greenUp() and profit.text == "-<5000>" .. one)
assert(profit.color[1] == 1 and form.Price:GetAmount() == 100000)
ns.SaveRecord(2847, 95000)
prices[copper.itemLink] = 100000
ns.RefreshSelling()
assert(profit.text == "<0>" .. one)
checkPercent(0, 95000, "=")
assert(list.hidden and not equal.hidden and equal.text == "=")
assert(equal.color[1] == equal.color[2] and equal.color[2] == equal.color[3])
first:SetItemInfo(sword)
assert(list.hidden and equal.hidden)
view:UpdateGroupHeights()
assert(greenUp())
assert(#first.textures == 1 and #first.labels == 1)
local currency = C_CurrencyInfo
C_CurrencyInfo = nil
form.Price:input("CopperBox", 100001)
assert(profit.text == "<fallback:0>" .. one)
ns.SaveRecord(2847, 10000000)
form:Update()
assert(cost.text == "<fallback:10000000>" .. one)
C_CurrencyInfo = currency
ns.SaveRecord(2847, 95000)
ns.SaveRecord(118, nil)
ns.RefreshSelling()
assert(second.labels[1].hidden and second.textures[1].hidden)
ns.RefreshSelling({ SaleItemFrame = { Price = {} }, BagListing = { View = {} } })

ns.SaveRecord(2841, 248, "auction", 1800000000)
form.itemInfo = { itemID = 2841, itemLink = "item:2841", count = 95 }
form:UpdateSalesPrice(314, 10)
assert(cost.text == "<248>" .. one and profit.text == "+<50>" .. one)
assert(costLabel.text == ns.Text.sourceAuction)
checkPercent(50, 248, "+")
ns.SaveRecord(2841, 248, "craft", 1800000000)
ns.RefreshSelling()
assert(costLabel.text == ns.Text.sourceCraft)
title.Text:SetText(string.rep("W", 110))
form.Quantity:input(95)
assert(totalProfit.text == ns.WithUnit("+<4778>", 95))
assert(title.Text.width and title.Text.width > 0, "Long item names must not overlap the estimates")
checkColumns()
title.Text:SetText("Bronze Bar")
form.Quantity:input(14)
assert(title.Text.width == 0 and title.Text.wrapped, "Restore Auctionator's natural name width")
assert(totalProfit.text == ns.WithUnit("+<704>", 14) and not totalProfit.hidden)
assert(totalCost.text == ns.WithUnit("<3472>", 14) and not totalCost.hidden)
checkPercent(704, 3472, "+")
form.Quantity:SetNumber(28)
assert(totalProfit.text == ns.WithUnit("+<1408>", 28) and profit.text == "+<50>" .. one)
assert(totalCost.text == ns.WithUnit("<6944>", 28))
checkPercent(1408, 6944, "+")
form.Price:input("CopperBox", 262)
assert(profit.text == "<0>" .. one and totalProfit.text == ns.WithUnit("+<25>", 28))
checkPercent(25, 6944, "+")
form.Price:input("CopperBox", 261)
assert(totalProfit.text == ns.WithUnit("-<2>", 28))
checkPercent(-2, 6944, "-")
assert(cost.text == "<248>" .. one and form.Price:GetAmount() == 261 and form.BidPrice:GetAmount() == 10)
assert(form.Quantity:GetNumber() == 28)
form.Quantity:input(0)
assert(not cost.hidden and not costLabel.hidden and profit.hidden and profitLabel.hidden)
assert(totalCost.hidden and totalProfit.hidden and percent.hidden)
form.Quantity:input(14)
form.Price:input("CopperBox", 0)
assert(not cost.hidden and not costLabel.hidden and profit.hidden and profitLabel.hidden)
assert(not totalCost.hidden and totalProfit.hidden and percent.hidden)
form:UpdateSalesPrice(314)
assert(not profitLabel.hidden and not profit.hidden)
form:UnlockItem()
assert(cost.hidden and costLabel.hidden and profit.hidden and profitLabel.hidden)
assert(totalCost.hidden and totalProfit.hidden and percent.hidden)
form.itemInfo = sword
form:UpdateSalesPrice(1000000)
assert(cost.text == "<1000000>" .. one and not profit.hidden)
ns.SaveRecord(sword.itemID, nil)
ns.RefreshSelling()
assert(cost.hidden and costLabel.hidden and profit.hidden and profitLabel.hidden)

ns.SaveRecord(sword.itemID, 1000000)
title.Text:SetText(string.rep("W", 110))
ns.RefreshSelling()
assert(not profit.hidden and greenUp())
assert(title.Text.width > 0 and not percent.hidden)
form.TitleArea = nil
local attempts = 0
function form.Price:GetAmount()
    attempts = attempts + 1
    error("DOM layout changed")
end
form:Update()
form:Update()
assert(attempts == 1 and ns.IsAdapterDegraded())
assert(cost.hidden and costLabel.hidden and profit.hidden and profitLabel.hidden, "A sale failure left the price visible")
assert(totalCost.hidden and totalProfit.hidden and percent.hidden and title.Text.width == 0 and title.Text.wrapped)
assert(list.hidden and equal.hidden, "A sale failure left a bag marker visible")
