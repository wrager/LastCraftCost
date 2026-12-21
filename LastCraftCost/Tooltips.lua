local _, ns = ...

local attached = false
local windows = setmetatable({}, { __mode = "k" })

local function itemFromLink(link)
    link = ns.Readable(link)
    if type(link) == "string" then
        return ns.ItemID(tonumber(link:match("item:(%d+)")))
    end
end

local function displayedItem(tip, data)
    local id
    data = ns.Readable(data)
    if type(data) == "table" then
        if canaccesstable and not canaccesstable(data) then return end
        local kind = ns.Readable(data.type)
        if kind and kind ~= Enum.TooltipDataType.Item then return end
        local linked = itemFromLink(data.hyperlink)
        id = ns.ItemID(data.id) or linked
        if linked and linked == id then return id, data.hyperlink end
    end
    if tip.GetItem then
        local _, link, tipID = tip:GetItem()
        local linked = itemFromLink(link)
        id = id or ns.ItemID(tipID) or linked
        if linked and linked == id then return id, link end
    end
    return id
end

local function readableTable(value)
    value = ns.Readable(value)
    if type(value) == "table" and (not canaccesstable or canaccesstable(value)) then return value end
end

local function bagStack(bag, slot, itemID)
    local info = readableTable(C_Container.GetContainerItemInfo(bag, slot))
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

local function linkedStack(itemID, link, count)
    if itemFromLink(link) == itemID then return ns.ItemID(count), link end
end

local function hoveredStack(tip, itemID)
    local info = tip.GetProcessingTooltipInfo and readableTable(tip:GetProcessingTooltipInfo())
    if not info and tip.GetPrimaryTooltipInfo then info = readableTable(tip:GetPrimaryTooltipInfo()) end
    local args = info and readableTable(info.getterArgs)
    if not args then return end
    local getter = ns.Readable(info.getterName)
    local first, second = ns.Readable(args[1]), ns.Readable(args[2])
    if getter == "GetBagItem" and type(first) == "number" and ns.ItemID(second) then
        return bagStack(first, second, itemID)
    elseif getter == "GetHyperlink" then
        return linkedStack(itemID, first)
    elseif getter == "GetInboxItem" and ns.ItemID(first) then
        local _, id, _, count = GetInboxItem(first, second or 1)
        if ns.ItemID(id) == itemID then
            return ns.ItemID(count), GetInboxItemLink and ns.Readable(GetInboxItemLink(first, second or 1))
        end
    elseif getter == "GetSendMailItem" and ns.ItemID(first) then
        local _, id, _, count = GetSendMailItem(first)
        if ns.ItemID(id) == itemID then
            return ns.ItemID(count), GetSendMailItemLink and ns.Readable(GetSendMailItemLink(first))
        end
    elseif getter == "GetItemByGUID" and type(first) == "string" then
        local location = C_Item.GetItemLocation(first)
        if location and C_Item.DoesItemExist(location) and ns.ItemID(C_Item.GetItemID(location)) == itemID then
            return ns.ItemID(C_Item.GetStackCount(location)), C_Item.GetItemLink and ns.Readable(C_Item.GetItemLink(location))
        end
    elseif getter == "GetInventoryItem" and first and second then
        return linkedStack(itemID, GetInventoryItemLink(first, second), GetInventoryItemCount(first, second))
    elseif getter == "GetGuildBankItem" and first and second then
        return linkedStack(itemID, GetGuildBankItemLink(first, second), select(2, GetGuildBankItemInfo(first, second)))
    elseif getter == "GetTradePlayerItem" and first then
        return linkedStack(itemID, GetTradePlayerItemLink(first), select(3, GetTradePlayerItemInfo(first)))
    elseif getter == "GetTradeTargetItem" and first then
        return linkedStack(itemID, GetTradeTargetItemLink(first), select(3, GetTradeTargetItemInfo(first)))
    elseif getter == "GetLootItem" and first then
        return linkedStack(itemID, GetLootSlotLink(first), select(3, GetLootSlotInfo(first)))
    end
end

local function writeRow(tip, rows, index, label, value, r, g, b)
    r, g, b = r or 1, g or 1, b or 1
    local green, blue = 1, 1
    if index == 1 then green, blue = 0.82, 0 end
    local row = rows[index]
    if not row then
        tip:AddDoubleLine(label, value, 1, green, blue, r, g, b)
        local line = tip:NumLines()
        rows[index] = { left = tip:GetLeftLine(line), right = tip:GetRightLine(line) }
    else
        row.left:SetText(label)
        row.left:SetTextColor(1, green, blue)
        row.right:SetText(value)
        row.right:SetTextColor(r, g, b)
        row.left:Show()
        row.right:Show()
    end
end

local function money(amount)
    return GetMoneyString(amount, true) .. " " .. ns.Text.unit
end

local function writeProfit(tip, rows, index, quote, quantity)
    local label, suffix = ns.Text.profit, ns.Text.unit
    local profit, mark = quote.profit, quote.mark
    if quantity then
        label, suffix = " ", string.format(ns.Text.quantity, quantity)
        profit, mark = ns.SaleResult(quote.price, quote.cost, quantity)
    end
    local sign = mark == "=" and "= " or mark
    local value = sign .. GetMoneyString(math.abs(profit), true) .. " " .. suffix
    writeRow(tip, rows, index, label, value, ns.MarkColor(mark))
end

local function showCraft(tip, rows)
    local cost, threshold = ns.CostAndThreshold(rows.itemID)
    if not cost then return 0 end
    if #rows == 0 and tip:NumLines() > 0 and tip.AddLine then
        tip:AddLine(" ")
        rows.spacer = tip:GetLeftLine(tip:NumLines())
    end
    local craft = ns.batches[rows.itemID]
    local label = ns.CraftAge(craft.date)
    writeRow(tip, rows, 1, label or ns.Text.lastCraft, money(cost))
    if not IsShiftKeyDown() then return 1 end

    local count = 1
    if label then
        count = count + 1
        writeRow(tip, rows, count, ns.CraftDate(craft.date), craft.crafter or "", GetClassColor(craft.crafterClass))
        rows[count].left:SetTextColor(0.65, 0.65, 0.65)
    end
    count = count + 1
    writeRow(tip, rows, count, ns.Text.breakEven, money(threshold))
    local stack, stackLink = hoveredStack(tip, rows.itemID)
    local link = rows.itemLink or stackLink
    local quote = ns.GetQuote(rows.itemID, link)
    if not quote then return count end
    count = count + 1
    writeProfit(tip, rows, count, quote)
    if stack and stack > 1 and stackLink and stackLink ~= link then
        local variant = ns.VariantKey(rows.itemID, stackLink)
        if not variant or variant ~= ns.VariantKey(rows.itemID, link) then stack = nil end
    end
    if stack and stack > 1 then
        count = count + 1
        writeProfit(tip, rows, count, quote, stack)
    end
    local total = bagTotal(rows.itemID, link)
    if total and total > 1 and total ~= stack then
        count = count + 1
        writeProfit(tip, rows, count, quote, total)
    end
    return count
end

local function render(tip, rows)
    local count = showCraft(tip, rows)
    if rows.spacer then
        rows.spacer:SetText(count > 0 and " " or "")
        if count > 0 then rows.spacer:Show() else rows.spacer:Hide() end
    end
    -- Rebuilding the tooltip can remove manually added auction or mail details.
    for index = count + 1, #rows do
        local row = rows[index]
        row.left:SetText("")
        row.right:SetText("")
        row.left:Hide()
        row.right:Hide()
    end
    if #rows > 0 then tip:Show() end
end

local function clearRows(tip)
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
    TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, onItem)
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
