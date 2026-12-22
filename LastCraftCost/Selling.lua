local _, ns = ...
local view, form, database
local displays = {}
-- In Auctionator 360 the Refresh button extends 110 pixels beyond the right edge of TitleArea.
local titleRight = 110 - 40
local markers = setmetatable({}, { __mode = "k" })

local function hook(owner, method, fn)
    if hooksecurefunc and owner and type(owner[method]) == "function" then
        hooksecurefunc(owner, method, fn)
    end
end

local function product(info, count)
    if not info or not count or count <= 0 then return end
    local itemID = ns.ItemID(info.itemID)
    local link = ns.Readable(info.itemLink)
    if type(link) ~= "string" or tonumber(link:match("item:(%d+)")) ~= itemID then return end
    if itemID and ns.CostAndThreshold(itemID) then return itemID, link end
end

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

local function showPrice()
    if not form then return end
    local info = form.itemInfo
    local id = info and product(info, info.count)
    ns.ShowSale(form.TitleArea, id, form.Price:GetAmount(), form.Quantity:GetNumber(), true)
end

local function attachForm(frame)
    if not frame or form == frame then return end
    local price, title, quantity = frame.Price, frame.TitleArea, frame.Quantity
    if not (price and price.GetAmount and price.MoneyInput and title and title.CreateFontString
        and quantity and quantity.GetNumber and quantity.InputBox) then return end
    form = frame
    quantity.InputBox:HookScript("OnTextChanged", showPrice)
    hook(quantity, "SetNumber", showPrice)
    for _, name in ipairs({ "GoldBox", "SilverBox", "CopperBox" }) do
        local box = price.MoneyInput[name]
        if box and box.HookScript then box:HookScript("OnTextChanged", showPrice) end
    end
    hook(form, "UpdateSalesPrice", showPrice)
    hook(form, "Update", showPrice)
    hook(form, "UnlockItem", showPrice)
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
    hook(button, "SetItemInfo", hide)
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

local function showList()
    if not view then return end
    for _, group in ipairs(view.groups or {}) do
        for _, button in ipairs(group.buttons or {}) do
            local info = button.itemInfo
            local quote
            if info and info.auctionable then quote = ns.GetQuote(product(info, info.itemCount)) end
            ns.ShowMarker(button, quote)
        end
    end
end

local cancelling
local scanPrices = {}
local scanListener = {}
local cancelDeadlines, cancelled = {}, {}
local auctionOpen, cancelHooked, ticker, updateTSM

function ns.AuctionUnavailable(auctionID)
    auctionID = ns.Readable(auctionID)
    return cancelDeadlines[auctionID] or cancelled[auctionID]
end

local function auctionQuote(data)
    if not data or data.cancelled or ns.AuctionUnavailable(data.id) then return end
    local id = data.itemKey and ns.ItemID(data.itemKey.itemID)
    if not id or not ns.CostAndThreshold(id) then return end
    local scanned = scanPrices[data.id]
    if scanned ~= nil then return ns.QuoteAt(id, scanned) end
    local link = ns.Readable(data.itemLink)
    if link and (type(link) ~= "string" or tonumber(link:match("item:(%d+)")) ~= id) then return end
    return ns.GetQuote(id, link)
end

local function showAuction(row)
    ns.ShowMarker(row, auctionQuote(row.rowData), true)
end

local function showAuctions()
    if cancelling and cancelling:IsVisible() then
        cancelling.ScrollArea.ScrollBox:ForEachFrame(showAuction)
    end
end

function ns.RefreshTSM()
    if updateTSM then updateTSM(true) end
end

local function refreshListings()
    showAuctions()
    ns.RefreshBlizzard()
    ns.RefreshTSM()
end

local function expireCancels()
    if not next(cancelDeadlines) then return end
    local now, changed = GetTime(), false
    for id, deadline in pairs(cancelDeadlines) do
        if now >= deadline then
            cancelDeadlines[id] = nil
            changed = true
        end
    end
    return changed
end

local function updateListings()
    if expireCancels() then
        refreshListings()
    elseif updateTSM then
        updateTSM()
    end
    if not updateTSM and not next(cancelDeadlines) then
        ticker:Cancel()
        ticker = nil
    end
end

local function cancelStarted(auctionID)
    auctionID = ns.Readable(auctionID)
    if not auctionOpen or type(auctionID) ~= "number" or auctionID <= 0 then return end
    expireCancels()
    cancelDeadlines[auctionID] = GetTime() + 5
    if not ticker then ticker = C_Timer.NewTicker(0.15, updateListings) end
    refreshListings()
end

local function onlyPendingCancel()
    local id = next(cancelDeadlines)
    if id and not next(cancelDeadlines, id) then return id end
end

function ns.CancelError(_, message)
    local id = onlyPendingCancel()
    if not id then return end
    message = ns.Readable(message)
    if message and (message == ERR_ITEM_NOT_FOUND or message == ERR_NOT_ENOUGH_MONEY or message == ERR_AUCTION_DATABASE_ERROR) then
        cancelDeadlines[id] = nil
        refreshListings()
    end
end

function ns.AuctionCancelled(auctionID)
    auctionID = ns.Readable(auctionID)
    if auctionID == 0 then auctionID = onlyPendingCancel() end
    if cancelDeadlines[auctionID] then
        cancelDeadlines[auctionID] = nil
        -- Both native and addon rows can outlive their entry in the owned list.
        cancelled[auctionID] = true
        refreshListings()
    end
end

function ns.WatchAuctions()
    if auctionOpen then return end
    auctionOpen = true
    if not cancelHooked and C_AuctionHouse and type(C_AuctionHouse.CancelAuction) == "function" then
        hooksecurefunc(C_AuctionHouse, "CancelAuction", cancelStarted)
        cancelHooked = true
    end
    if ns.HasTSM() then updateTSM = ns.WatchTSM() end
    -- TSM reuses fields without a sale callback. Other windows need a timer only during cancellation.
    if updateTSM then ticker = C_Timer.NewTicker(0.15, updateListings) end
end

function ns.CloseAuctions()
    if ticker then ticker:Cancel() end
    if updateTSM then ns.CloseTSM() end
    ticker, updateTSM, auctionOpen = nil, nil, false
    cancelDeadlines, cancelled = {}, {}
end

function ns.ResetScanPrices()
    scanPrices = {}
end

function scanListener:ReceiveEvent(event, auctionID, _, minimum)
    if event == Auctionator.Cancelling.Events.UndercutScanStart then
        scanPrices = {}
    else
        -- A scanned listing without a buyout must not reuse a stale database price.
        scanPrices[auctionID] = minimum or false
    end
    showAuctions()
end

local function attachCancelling(frame)
    local listing = frame and frame.ResultsListing
    if not listing or listing == cancelling then return end
    local box = listing.ScrollArea and listing.ScrollArea.ScrollBox
    if not box or not box.ForEachFrame then return end
    if not cancelling then
        local events = Auctionator.Cancelling.Events
        Auctionator.EventBus:Register(scanListener, { events.UndercutScanStart, events.UndercutStatus })
    end
    cancelling = listing
    hook(listing, "UpdateTable", showAuctions)
    box:RegisterCallback(ScrollBoxListMixin.Event.OnDataRangeChanged, showAuctions, scanListener)
end

function ns.RefreshSelling(tab)
    attachCancelling(AuctionatorCancellingFrame)
    showAuctions()
    tab = tab or AuctionatorSellingFrame
    local listing = tab and tab.BagListing
    if (cancelling or listing) and Auctionator.Database and database ~= Auctionator.Database then
        database = Auctionator.Database
        -- Equipment prices may reach the database after search results without a scan event.
        hook(database, "SetPrice", function()
            if view and view.IsVisible and view:IsVisible() or cancelling and cancelling:IsVisible() then
                ns.ScheduleRefresh()
            end
        end)
    end
    if not tab then return end
    if listing and listing.View and listing.View ~= view then
        view = listing.View
        hook(view, "UpdateGroupHeights", showList)
    end
    attachForm(tab.SaleItemFrame)
    showList()
    showPrice()
end

function ns.WatchSelling()
    -- The default tab may reselect the last item as soon as the frame is created.
    hook(AuctionatorSellingTabMixin, "OnLoad", ns.RefreshSelling)
    hook(AuctionatorCancellingFrameMixin, "OnLoad", attachCancelling)
    ns.RefreshSelling()
end
