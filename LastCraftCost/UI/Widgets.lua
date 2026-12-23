local _, ns = ...
local displays = {}
-- Auctionator 360 anchors Refresh 110 pixels past TitleArea. Leave 8 pixels before the 32-pixel button.
local titleRight = 110 - 32 - 8
local markers = setmetatable({}, { __mode = "k" })

local function money(value)
    local coins = C_CurrencyInfo and C_CurrencyInfo.GetCoinTextureString or GetCoinTextureString
    return coins and coins(value, 10) or GetMoneyString(value, true)
end

local function makeDisplay(anchor, title)
    local function label()
        local text = anchor:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        if text.SetWordWrap then text:SetWordWrap(false) end
        return text
    end
    local costLabel, costValue, profitLabel, profitValue = label(), label(), label(), label()
    costLabel:SetText(ns.Text.saleCost)
    profitLabel:SetText(ns.Text.saleProfit)
    costValue:SetTextColor(1, 1, 1)
    if title then
        costLabel:SetPoint("RIGHT", costValue, "LEFT", -8, 0)
        profitLabel:SetPoint("RIGHT", profitValue, "LEFT", -8, 0)
    else
        costLabel:SetPoint("TOPLEFT", anchor, "TOPLEFT", 0, -2)
        profitLabel:SetPoint("TOPLEFT", anchor, "TOPLEFT", 0, -17)
        costValue:SetPoint("TOPRIGHT", anchor, "TOPRIGHT", 0, -2)
        profitValue:SetPoint("TOPRIGHT", anchor, "TOPRIGHT", 0, -17)
    end
    displays[anchor] = { costLabel, costValue, profitLabel, profitValue }
    return displays[anchor]
end

function ns.ShowSale(anchor, itemID, buyout, quantity, title)
    local costLabel, costValue, profitLabel, profitValue = unpack(displays[anchor] or makeDisplay(anchor, title))
    local cost = ns.CostAndThreshold(itemID)
    quantity = ns.ItemID(quantity)
    buyout = ns.WholeCopper(buyout)
    local amount, mark
    if cost and quantity and buyout then amount, mark = ns.SaleResult(buyout, cost, quantity) end
    local complete = amount ~= nil
    costLabel:SetShown(cost ~= nil)
    costValue:SetShown(cost ~= nil)
    profitLabel:SetShown(complete)
    profitValue:SetShown(complete)
    if not cost then return end
    costValue:SetText(money(cost))
    if complete then
        local count = quantity == 1 and ns.Text.single or string.format(ns.Text.quantity, quantity)
        profitValue:SetText(ns.FormatProfit(amount, mark, money, count))
        profitValue:SetTextColor(ns.MarkColor(mark))
    end

    if title then
        local width = math.max(costValue:GetStringWidth(), complete and profitValue:GetStringWidth() or 0)
        local left = titleRight - math.ceil(width)
        costValue:ClearAllPoints()
        profitValue:ClearAllPoints()
        costValue:SetPoint("TOPLEFT", anchor, "TOPRIGHT", left, 1)
        profitValue:SetPoint("TOPLEFT", anchor, "TOPRIGHT", left, -11)
    elseif anchor.autoWidth then
        local costWidth = costLabel:GetStringWidth() + costValue:GetStringWidth()
        local profitWidth = complete and (profitLabel:GetStringWidth() + profitValue:GetStringWidth()) or 0
        anchor:SetWidth(math.max(320, math.ceil(math.max(costWidth, profitWidth) + 24)))
    end
end

local function createMarker(button, inRow)
    local arrow = button:CreateTexture(nil, "OVERLAY")
    arrow:SetTexture("Interface\\Buttons\\UI-SortArrow")
    if inRow then
        arrow:SetSize(10, 9)
        arrow:SetPoint("LEFT", button, "LEFT", 0, 0)
    else
        arrow:SetSize(12, 10)
        arrow:SetPoint("TOPRIGHT", button, "TOPRIGHT", -2, -2)
    end
    local equal = button:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    equal:SetPoint("CENTER", arrow, "CENTER")
    equal:SetText("=")
    equal:SetTextColor(ns.MarkColor("="))
    local function hide()
        arrow:Hide()
        equal:Hide()
    end
    if hooksecurefunc and type(button.SetItemInfo) == "function" then hooksecurefunc(button, "SetItemInfo", hide) end
    local marker = { arrow = arrow, equal = equal, hide = hide }
    markers[button] = marker
    return marker
end

function ns.ShowMarker(button, quote, inRow)
    local marker = markers[button]
    if not quote then
        if marker then marker.hide() end
        return
    end
    if not marker then
        if not button.CreateTexture or not button.CreateFontString then return end
        marker = createMarker(button, inRow)
    end
    if quote.mark == "=" then
        marker.arrow:Hide()
        marker.equal:Show()
    else
        local up = quote.mark == "+"
        marker.equal:Hide()
        marker.arrow:SetTexCoord(0, 0.5625, up and 1 or 0, up and 0 or 1)
        marker.arrow:SetVertexColor(ns.MarkColor(quote.mark))
        marker.arrow:Show()
    end
end
