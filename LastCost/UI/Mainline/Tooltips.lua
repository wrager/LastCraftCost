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

local function classColor(class)
    if not class or not GetClassColor then return end
    local r, g, b = GetClassColor(class)
    if type(r) == "number" and type(g) == "number" and type(b) == "number" then return r, g, b end
end

local function compactCost(record, cost)
    local parts = {}
    local short = ns.ShortName(record.player)
    if short then
        local r, g, b = classColor(record.class)
        if r then
            short = string.format("|cff%02x%02x%02x%s|r",
                math.floor(r * 255 + 0.5), math.floor(g * 255 + 0.5), math.floor(b * 255 + 0.5), short)
        end
        parts[#parts + 1] = short
    end
    local age = ns.AgeBadge(record.date)
    if age then parts[#parts + 1] = age end
    parts[#parts + 1] = ns.WithUnit(money(cost))
    return table.concat(parts, " ")
end

local function showRecord(tip, rows)
    local record, cost = ns.GetRecord(rows.itemID)
    if not record then return 0 end
    if #rows == 0 and tip:NumLines() > 0 and tip.AddLine then
        tip:AddLine(" ")
        rows.spacer = tip:GetLeftLine(tip:NumLines())
    end
    local source = ns.SourceLabel(record.source)
    local enabled = not LastCostSettings or LastCostSettings.shiftDetails ~= false
    if not enabled or not IsShiftKeyDown() then
        writeRow(tip, rows, 1, source, compactCost(record, cost))
        if not enabled then return 1 end
        local hint = writeRow(tip, rows, 2, " ", ns.Text.shiftHint)
        smallFont(hint)
        hint.right:SetTextColor(0.65, 0.65, 0.65)
        return 2
    end

    local link = rows.itemLink or hoveredLink(tip, rows.itemID)
    local total = bagTotal(rows.itemID, link)
    local materials = total and total > 1 and ns.ValidPrice(cost * total)
    writeRow(tip, rows, 1, source, amounts(money(cost), materials and money(materials), total))
    local count = 1
    local dateText = ns.CraftDate(record.date)
    if record.player or dateText then
        count = count + 1
        local detail = writeRow(tip, rows, count, record.player or " ", dateText or "")
        smallFont(detail)
        local r, g, b = classColor(record.player and record.class)
        detail.left:SetTextColor(r or 1, g or 1, b or 1)
        detail.right:SetTextColor(0.65, 0.65, 0.65)
    end
    local quote = ns.GetQuote(rows.itemID, link)
    if not quote then return count end

    local profit, mark
    if materials then profit, mark = ns.SaleResult(quote.price, cost, total) end
    local unit = ns.FormatPercent(quote.profit, cost) .. ", " .. ns.FormatProfit(quote.profit, quote.mark, money)
    local result = amounts(unit, profit and ns.FormatProfit(profit, mark, money), total)
    writeRow(tip, rows, count + 1, ns.Text.profit, result .. " " .. ns.InlineMarker(profit and mark or quote.mark))
    return count + 1
end

local function render(tip, rows)
    local count = showRecord(tip, rows)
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
    end
    windows[tip] = {}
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
