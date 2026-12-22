local _, ns = ...
local displays = {}
-- In Auctionator 360 the Refresh button extends 110 pixels beyond the right edge of TitleArea.
local titleRight = 110 - 40
local markers = setmetatable({}, { __mode = "k" })

local function money(value)
    local coins = C_CurrencyInfo and C_CurrencyInfo.GetCoinTextureString or GetCoinTextureString
    return coins and coins(value, 10) or GetMoneyString(value, true)
end

local function makeDisplay(anchor, title)
    local function label()
        return anchor:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    end
    local costLabel, costValue, profitLabel, profitValue = label(), label(), label(), label()
    costLabel:SetText(ns.Text.lastCraft .. ":")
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
    buyout = ns.ValidPrice(buyout)
    local complete = cost and quantity and buyout
    costLabel:SetShown(cost ~= nil)
    costValue:SetShown(cost ~= nil)
    profitLabel:SetShown(complete ~= nil)
    profitValue:SetShown(complete ~= nil)
    if not cost then return end
    costValue:SetText(money(cost))
    local width = costValue:GetStringWidth()
    if complete then
        local amount, mark = ns.SaleResult(buyout, cost, quantity)
        local count = quantity == 1 and ns.Text.single or string.format(ns.Text.quantity, quantity)
        local sign = mark == "=" and "= " or mark
        profitValue:SetText(sign .. money(math.abs(amount)) .. " " .. count)
        profitValue:SetTextColor(ns.MarkColor(mark))
        width = math.max(width, profitValue:GetStringWidth())
    end

    if not title then return cost end
    local left = titleRight - math.ceil(width)
    costValue:ClearAllPoints()
    profitValue:ClearAllPoints()
    costValue:SetPoint("TOPLEFT", anchor, "TOPRIGHT", left, 1)
    profitValue:SetPoint("TOPLEFT", anchor, "TOPRIGHT", left, -11)
    return cost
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

local view = {}
ns.TSMView = view

-- TSM 4.15 exposes auction visibility, but its UI callbacks only cover crafting.
-- Each application window registers its native frame in UISpecialFrames.
function view.visible(frame)
    return type(frame) == "table" and frame.TSMSetDebugObject and not frame:IsForbidden() and frame:IsVisible()
end

function view.textOf(region)
    if region:GetObjectType() == "FontString" and region:IsShown() then
        local text = ns.Readable(region:GetText())
        if text and text ~= "" then return text end
    end
end

function view.caption(frame)
    for _, region in ipairs({ frame:GetRegions() }) do
        local text = view.textOf(region)
        if text then return text end
    end
end

function view.auctionWindow()
    if not TSM_API.IsUIVisible("AUCTION") then return end
    for _, key in ipairs(UISpecialFrames) do
        local frame = _G[key]
        if view.visible(frame) and frame.resizeBtn then
            for _, child in ipairs({ frame:GetChildren() }) do
                if view.visible(child) and view.caption(child) == BROWSE then return frame end
            end
        end
    end
end

function view.columnText(row, cell)
    if not cell or not cell:IsShown() then return end
    local left = ns.Readable(cell:GetLeft())
    if not left then return end
    for _, region in ipairs({ row:GetRegions() }) do
        local text = view.textOf(region)
        local x = text and ns.Readable(region:GetLeft())
        if x and math.abs(x - left) < 1 then return text end
    end
end

function view.columnPrice(row, cell)
    local text = view.columnText(row, cell)
    if not text then return end
    local ok, price = pcall(TSM_API.ParseMoneyString, text)
    if ok then return ns.Readable(price) end
end

function view.auctionList(scroll)
    -- TSM creates rows only for the viewport. The vertical slider spans the filtered list.
    local container = scroll:GetParent():GetParent():GetParent()
    for _, child in ipairs({ container:GetChildren() }) do
        if view.visible(child) and child:GetObjectType() == "Slider" and child:GetOrientation() == "VERTICAL" then
            local _, maximum = child:GetMinMaxValues()
            if maximum > 0 then
                local height = maximum + scroll:GetHeight()
                if not view.scrolledList or view.scrolledList.scroll ~= scroll or view.scrolledList.height ~= height then
                    view.scrolledList = { scroll = scroll, height = height, matches = {} }
                end
                return view.scrolledList
            end
        end
    end
    view.scrolledList = nil
end

function view.readRow(row, label)
    local value
    for _, child in ipairs({ row:GetChildren() }) do
        if view.visible(child) then
            if child:GetObjectType() == "EditBox" then
                return ns.Readable(child:GetText()), true
            end
            local text = view.caption(child)
            if text and text ~= label then value = text end
        end
    end
    return value, false
end

local function findQuantity(buyoutRow, editing)
    local content = buyoutRow:GetParent()
    local quantityRows = editing and content:GetParent() or content
    for _, row in ipairs({ quantityRows:GetChildren() }) do
        -- The cancellation log uses the same columns as the posting log, but
        -- cancellation details put quantity and buyout on a single row.
        if row ~= buyoutRow and view.visible(row) then
            for _, child in ipairs({ row:GetChildren() }) do
                local text = view.visible(child) and view.caption(child)
                if text == AUCTION_HOUSE_QUANTITY_LABEL .. ":" or text == AUCTION_STACK_SIZE .. ":" then
                    return row, text
                end
            end
        end
    end
end

function view.scan(frame, state)
    if frame.cells then
        if frame.cells.item then table.insert(state.headers, frame) end
        return
    end
    if frame.highlightSelected then return end
    local label = view.caption(frame)
    if label == AUCTION_HOUSE_BUYOUT_LABEL .. ":" or label == BUYOUT .. ":" then
        local row = frame:GetParent()
        local price, editing = view.readRow(row, label)
        local quantityRow, quantityLabel = findQuantity(row, editing)
        if not quantityRow then return end
        if not editing then state.posting = true end
        if editing or not state.editing then
            state.form, state.price, state.editing = row:GetParent():GetParent(), price, editing
            state.quantityRow, state.quantityLabel = quantityRow, quantityLabel
        end
    end
    for _, child in ipairs({ frame:GetChildren() }) do
        if view.visible(child) then view.scan(child, state) end
    end
end
