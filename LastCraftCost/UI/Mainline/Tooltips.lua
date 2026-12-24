local _, ns = ...

local attached = false
local windows = setmetatable({}, { __mode = "k" })

local function displayedItem(tip, data)
    local id
    data = ns.Readable(data)
    if type(data) == "table" then
        if not ns.ReadableTable(data) then return end
        local kind = ns.Readable(data.type)
        if kind and kind ~= Enum.TooltipDataType.Item then return end
        local linked = ns.LinkItemID(data.hyperlink)
        id = ns.ItemID(data.id) or linked
        if linked and linked == id then return id, data.hyperlink end
    end
    if tip.GetItem then
        local _, link, tipID = tip:GetItem()
        local linked = ns.LinkItemID(link)
        id = id or ns.ItemID(tipID) or linked
        if linked and linked == id then return id, link end
    end
    return id
end

local function bagStack(bag, slot, itemID)
    local info = ns.ReadableTable(C_Container.GetContainerItemInfo(bag, slot))
    if info and ns.ItemID(info.itemID) == itemID then
        return ns.ItemID(info.stackCount), ns.Readable(info.hyperlink)
    end
end

local function bagVariant(itemID, link)
    if link then return ns.VariantKey(itemID, link) end
    if C_Item and C_Item.GetItemInfoInstant then
        local equipSlot = ns.Readable(select(4, C_Item.GetItemInfoInstant(itemID)))
        if equipSlot ~= "" then return end
    end
    return tostring(itemID)
end

local function bagTotal(itemID, link)
    local variant = bagVariant(itemID, link)
    if not variant then return end
    local total = 0
    for bag = Enum.BagIndex.Backpack, NUM_TOTAL_EQUIPPED_BAG_SLOTS do
        for slot = 1, C_Container.GetContainerNumSlots(bag) do
            if ns.ItemID(C_Container.GetContainerItemID(bag, slot)) == itemID then
                local count, slotLink = bagStack(bag, slot, itemID)
                local other = bagVariant(itemID, slotLink)
                if not count or not other then return end
                if variant == other then
                    total = total + count
                elseif not link or not slotLink then
                    return
                end
            end
        end
    end
    return total
end

local function hoveredLink(tip, itemID)
    local info = tip.GetProcessingTooltipInfo and ns.ReadableTable(tip:GetProcessingTooltipInfo())
    if not info and tip.GetPrimaryTooltipInfo then info = ns.ReadableTable(tip:GetPrimaryTooltipInfo()) end
    local args = info and ns.ReadableTable(info.getterArgs)
    if not args then return end
    local getter = ns.Readable(info.getterName)
    local first, second = ns.Readable(args[1]), ns.Readable(args[2])
    if getter == "GetBagItem" and type(first) == "number" and ns.ItemID(second) then
        local _, link = bagStack(first, second, itemID)
        return ns.MatchingLink(itemID, link)
    elseif getter == "GetHyperlink" then
        return ns.MatchingLink(itemID, first)
    elseif getter == "GetInboxItem" and GetInboxItemLink and ns.ItemID(first) then
        if not ns.IsReadable(args[2]) then return end
        local index = second == nil and 1 or ns.ItemID(second)
        if index then return ns.MatchingLink(itemID, GetInboxItemLink(first, index)) end
    elseif getter == "GetSendMailItem" and GetSendMailItemLink and ns.ItemID(first) then
        return ns.MatchingLink(itemID, GetSendMailItemLink(first))
    end
end

local function restoreFont(row)
    if row.leftFont then row.left:SetFontObject(row.leftFont) end
    if row.rightFont then row.right:SetFontObject(row.rightFont) end
    row.leftFont, row.rightFont = nil, nil
end

local function smallFont(row)
    if not GameFontNormalSmall or not row.left.GetFontObject or not row.right.GetFontObject then return end
    row.leftFont, row.rightFont = row.left:GetFontObject(), row.right:GetFontObject()
    if row.leftFont then row.left:SetFontObject(GameFontNormalSmall) end
    if row.rightFont then row.right:SetFontObject(GameFontNormalSmall) end
end

local function writeRow(tip, rows, index, label, value, r, g, b)
    r, g, b = r or 1, g or 1, b or 1
    local green, blue = 1, 1
    if index == 1 then green, blue = 0.82, 0 end
    local row = rows[index]
    if not row then
        tip:AddDoubleLine(label, value, 1, green, blue, r, g, b)
        local line = tip:NumLines()
        row = { left = tip:GetLeftLine(line), right = tip:GetRightLine(line) }
        rows[index] = row
    else
        restoreFont(row)
        row.left:SetText(label)
        row.left:SetTextColor(1, green, blue)
        row.right:SetText(value)
        row.right:SetTextColor(r, g, b)
        row.left:Show()
        row.right:Show()
    end
    return row
end

local function money(amount)
    return GetMoneyString(amount, true)
end

local function amounts(unit, total, quantity)
    local value = ns.WithUnit(unit)
    if total then value = value .. "    " .. ns.WithUnit(total, quantity) end
    return value
end

local function signed(amount, mark)
    if amount == 0 then return money(0) end
    return ns.FormatProfit(amount, mark, money)
end

local function separator(tip, rows, index)
    local row = writeRow(tip, rows, index, " ", " ")
    if not tip.CreateTexture then return end
    if not rows.divider then
        rows.divider = tip:CreateTexture(nil, "ARTWORK")
        rows.divider:SetHeight(1)
        rows.divider:SetColorTexture(0.65, 0.65, 0.65, 0.65)
    end
    rows.divider:ClearAllPoints()
    rows.divider:SetPoint("LEFT", row.left, "LEFT")
    rows.divider:SetPoint("RIGHT", row.right, "RIGHT")
    rows.divider:Show()
end

local function showCraft(tip, rows)
    local craft, cost = ns.GetBatch(rows.itemID)
    if not craft then return 0 end
    if #rows == 0 and tip:NumLines() > 0 and tip.AddLine then
        tip:AddLine(" ")
        rows.spacer = tip:GetLeftLine(tip:NumLines())
    end
    local enabled = not LastCraftCostSettings or LastCraftCostSettings.shiftDetails ~= false
    if not enabled or not IsShiftKeyDown() then
        writeRow(tip, rows, 1, ns.CraftAge(craft.date) or ns.Text.lastCraft, ns.WithUnit(money(cost)))
        if not enabled then return 1 end
        local hint = writeRow(tip, rows, 2, " ", ns.Text.shiftHint)
        smallFont(hint)
        hint.right:SetTextColor(0.65, 0.65, 0.65)
        return 2
    end

    local link = rows.itemLink or hoveredLink(tip, rows.itemID)
    local total = bagTotal(rows.itemID, link)
    local quote = ns.GetQuote(rows.itemID, link)
    local materials = total and total > 1 and ns.ValidPrice(cost * total)
    local profit, mark, fee
    if materials and quote then
        profit, mark, fee = ns.SaleResult(quote.price, cost, total)
        if not profit then materials = nil end
    end
    writeRow(tip, rows, 1, ns.Text.lastCraft, amounts(money(cost), materials and money(materials), total))
    local count = 1
    local dateText = ns.CraftDate(craft.date)
    if dateText then
        count = count + 1
        local r, g, b
        if craft.crafterClass and GetClassColor then r, g, b = GetClassColor(craft.crafterClass) end
        local detail = writeRow(tip, rows, count, dateText, craft.crafter or "", r, g, b)
        smallFont(detail)
        detail.left:SetTextColor(0.65, 0.65, 0.65)
        if detail.rightFont then detail.right:SetTextColor(r or 1, g or 1, b or 1) end
    end
    if not quote then return count end

    local unit = ns.FormatPercent(quote.profit, cost) .. ", " .. signed(quote.profit, quote.mark)
    local result = amounts(unit, profit and signed(profit, mark), total)
    if mark and mark ~= quote.mark then
        local r, g, b = ns.MarkColor(mark)
        local color = string.format("|cff%02x%02x%02x", r * 255, g * 255, b * 255)
        result = amounts(unit, color .. signed(profit, mark), total) .. "|r"
    end
    writeRow(tip, rows, count + 1, ns.Text.profit, result, ns.MarkColor(quote.mark))
    writeRow(tip, rows, count + 2, ns.Text.fee, amounts(money(quote.fee), fee and money(fee), total))
    separator(tip, rows, count + 3)
    local price = amounts(money(quote.price), profit and money(quote.price * total), total)
    writeRow(tip, rows, count + 4, ns.Text.auctionPrice, price)
    return count + 4
end

local function render(tip, rows)
    if rows.divider then rows.divider:Hide() end
    local count = showCraft(tip, rows)
    if rows.spacer then
        rows.spacer:SetText(count > 0 and " " or "")
        if count > 0 then rows.spacer:Show() else rows.spacer:Hide() end
    end
    -- Rebuilding the tooltip can remove manually added auction or mail details.
    for index = count + 1, #rows do
        local row = rows[index]
        restoreFont(row)
        row.left:SetText("")
        row.right:SetText("")
        row.left:Hide()
        row.right:Hide()
    end
    if #rows > 0 then tip:Show() end
end

local function clearRows(tip)
    local rows = windows[tip]
    if rows then
        for _, row in ipairs(rows) do restoreFont(row) end
        if rows.divider then rows.divider:Hide() end
    end
    windows[tip] = { divider = rows and rows.divider }
end

local function onItem(tip, data)
    if tip:IsForbidden() or not tip.GetLeftLine or not tip.GetRightLine or not tip.AddDoubleLine then
        return
    end
    if not windows[tip] then
        tip:HookScript("OnTooltipCleared", clearRows)
        clearRows(tip)
    end
    local rows = windows[tip]
    rows.itemID, rows.itemLink = displayedItem(tip, data)
    render(tip, rows)
end

function ns.AttachTooltips()
    if attached or not TooltipDataProcessor or not TooltipDataProcessor.AddTooltipPostCall then return end
    if not Enum or not Enum.TooltipDataType or not Enum.TooltipDataType.Item then return end
    TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, function(tip, data)
        pcall(onItem, tip, data)
    end)
    attached = true
end

function ns.RefreshTooltips()
    for tip, rows in pairs(windows) do
        if rows.itemID and not tip:IsForbidden() and ns.Readable(tip:IsShown()) then
            if tip.GetPrimaryTooltipData then
                local data = ns.Readable(tip:GetPrimaryTooltipData())
                if data then
                    rows.itemID, rows.itemLink = displayedItem(tip, data)
                else
                    rows.itemID, rows.itemLink = nil, nil
                end
            end
            render(tip, rows)
        end
    end
end
