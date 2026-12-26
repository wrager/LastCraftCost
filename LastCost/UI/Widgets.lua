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
    profitLabel:SetText(title and ns.Text.profit or ns.Text.saleProfit)
    costValue:SetTextColor(1, 1, 1)
    profitValue:SetTextColor(1, 1, 1)
    local totalCost, totalProfit, percent
    if title then
        totalCost, totalProfit, percent = label(), label(), label()
        totalCost:SetTextColor(1, 1, 1)
        totalProfit:SetTextColor(1, 1, 1)
        percent:SetTextColor(1, 1, 1)
        percent:SetPoint("RIGHT", anchor, "RIGHT", titleRight, 0)
    else
        costLabel:SetPoint("TOPLEFT", anchor, "TOPLEFT", 0, -2)
        profitLabel:SetPoint("TOPLEFT", anchor, "TOPLEFT", 0, -17)
        costValue:SetPoint("TOPRIGHT", anchor, "TOPRIGHT", 0, -2)
        profitValue:SetPoint("TOPRIGHT", anchor, "TOPRIGHT", 0, -17)
    end
    displays[anchor] = { costLabel, costValue, profitLabel, profitValue, totalCost, totalProfit, percent }
    return displays[anchor]
end

local function fitName(anchor, display, left)
    local name = anchor.Text
    if not name or not name.GetUnboundedStringWidth or not name.CanWordWrap then return end
    local available = left and math.max(1, anchor:GetWidth() + left - 9)
    if available and name:GetUnboundedStringWidth() > available then
        if display.wrap == nil then display.wrap = name:CanWordWrap() or false end
        name:SetWordWrap(false)
        name:SetWidth(available)
    elseif display.wrap ~= nil then
        name:SetWidth(0)
        name:SetWordWrap(display.wrap)
        display.wrap = nil
    end
end

local function positionColumn(anchor, upper, lower, right, complete)
    upper:ClearAllPoints()
    lower:ClearAllPoints()
    upper:SetPoint("TOPRIGHT", anchor, "TOPRIGHT", right, 1)
    lower:SetPoint("TOPRIGHT", anchor, "TOPRIGHT", right, -11)
    local width = math.max(upper:GetStringWidth(), complete and lower:GetStringWidth() or 0)
    return right - math.ceil(width) - 8
end

local function showProfit(label, amount, mark, quantity)
    label:SetText(ns.WithUnit(ns.FormatProfit(amount, mark, money), quantity))
end

function ns.ShowAuctionatorSale(anchor, itemID, buyout, quantity)
    local display = displays[anchor] or makeDisplay(anchor, true)
    local costLabel, unitCost, profitLabel, unitProfit, totalCost, totalProfit, percent = unpack(display)
    local record, cost = ns.GetRecord(itemID)
    if not cost then
        for _, label in ipairs(display) do label:Hide() end
        fitName(anchor, display)
        return
    end
    quantity = ns.ItemID(quantity)
    buyout = ns.WholeCopper(buyout)
    local materials = quantity and ns.ValidPrice(cost * quantity)
    local multiple = materials ~= nil and quantity > 1
    local amount, mark
    if materials and buyout then amount, mark = ns.SaleResult(buyout, cost, quantity) end
    local complete = amount ~= nil
    costLabel:SetText(ns.SourceLabel(record.source))
    costLabel:Show()
    unitCost:Show()
    unitCost:SetText(ns.WithUnit(money(cost), 1))
    totalCost:SetShown(multiple)
    profitLabel:SetShown(complete)
    unitProfit:SetShown(complete)
    totalProfit:SetShown(multiple and complete)
    percent:SetShown(complete)
    local right = titleRight
    if complete then
        local profit, unitMark = amount, mark
        if multiple then
            profit, unitMark = ns.SaleResult(buyout, cost, 1)
            showProfit(totalProfit, amount, mark, quantity)
        end
        showProfit(unitProfit, profit, unitMark, 1)
        percent:SetText(ns.FormatPercent(amount, materials) .. " " .. ns.InlineMarker(mark))
        right = right - math.ceil(percent:GetStringWidth()) - 12
    end
    if multiple then
        totalCost:SetText(ns.WithUnit(money(materials), quantity))
        right = positionColumn(anchor, totalCost, totalProfit, right, complete)
    end
    right = positionColumn(anchor, unitCost, unitProfit, right, complete)
    local left = positionColumn(anchor, costLabel, profitLabel, right, complete)
    fitName(anchor, display, left)
end

function ns.ShowSale(anchor, itemID, buyout, quantity)
    local costLabel, costValue, profitLabel, profitValue = unpack(displays[anchor] or makeDisplay(anchor))
    local record, cost = ns.GetRecord(itemID)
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
    costLabel:SetText(ns.SaleSourceLabel(record.source))
    costValue:SetText(money(cost))
    if complete then
        local count = quantity == 1 and ns.Text.single or string.format(ns.Text.quantity, quantity)
        profitValue:SetText(ns.FormatProfit(amount, mark, money, count) .. " " .. ns.InlineMarker(mark))
    end

    if anchor.autoWidth then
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
