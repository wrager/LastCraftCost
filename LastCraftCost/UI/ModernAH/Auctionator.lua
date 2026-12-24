local addonName, ns = ...
local adapter = { name = "Auctionator", isAvailable = ns.HasAuctionator }
ns.AuctionatorAdapter = adapter
local view, form, titleArea, database
local marked = setmetatable({}, { __mode = "k" })

local function guarded(method)
    return function(...) ns.SafeCallAdapter(adapter, method, ...) end
end

local function hook(owner, method, fn)
    if hooksecurefunc and owner and type(owner[method]) == "function" then
        hooksecurefunc(owner, method, fn)
    end
end

local function product(info, count)
    if not info or not ns.ItemID(count) then return end
    local itemID = ns.ItemID(info.itemID)
    local link = ns.MatchingLink(itemID, info.itemLink)
    if link and ns.CostAndThreshold(itemID) then return itemID, link end
end

function adapter.showPrice()
    if not form then return end
    local info = form.itemInfo
    local id = info and product(info, info.count)
    ns.ShowAuctionatorSale(titleArea, id, form.Price:GetAmount(), form.Quantity:GetNumber())
end

local function attachForm(frame)
    if not frame or form == frame then return end
    local price, title, quantity = frame.Price, frame.TitleArea, frame.Quantity
    if not (price and price.GetAmount and price.MoneyInput and title and title.CreateFontString
        and quantity and quantity.GetNumber and quantity.InputBox) then return end
    form, titleArea = frame, title
    local showPrice = guarded("showPrice")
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

local function mark(target, quote, inRow)
    marked[target] = quote and true or nil
    ns.ShowMarker(target, quote, inRow)
end

function adapter.showList()
    if not view then return end
    for _, group in ipairs(view.groups or {}) do
        for _, button in ipairs(group.buttons or {}) do
            local info = button.itemInfo
            local quote
            if info and info.auctionable then quote = ns.GetQuote(product(info, info.itemCount)) end
            mark(button, quote)
        end
    end
end

local cancelling
local scanPrices = {}
local scanListener = {}

local function auctionQuote(data)
    if not data or data.cancelled then return end
    local id = data.itemKey and ns.ItemID(data.itemKey.itemID)
    if not id or not ns.CostAndThreshold(id) then return end
    local scanned = scanPrices[data.id]
    if scanned ~= nil then return ns.QuoteAt(id, scanned) end
    local link = ns.MatchingLink(id, data.itemLink)
    if ns.Readable(data.itemLink) and not link then return end
    return ns.GetQuote(id, link)
end

local function showAuction(row)
    mark(row, auctionQuote(row.rowData), true)
end

function adapter.showAuctions()
    if cancelling and ns.Readable(cancelling:IsVisible()) then
        cancelling.ScrollArea.ScrollBox:ForEachFrame(showAuction)
    end
end

function adapter.close()
    scanPrices = {}
    if titleArea then pcall(ns.ShowAuctionatorSale, titleArea, nil) end
    for target in pairs(marked) do
        pcall(ns.ShowMarker, target, nil)
        marked[target] = nil
    end
end

function adapter.receiveScan(_, event, auctionID, _, minimum)
    if event == Auctionator.Cancelling.Events.UndercutScanStart then
        scanPrices = {}
    else
        auctionID = ns.Readable(auctionID)
        if type(auctionID) ~= "number" or auctionID <= 0 or auctionID % 1 ~= 0 then return end
        -- A scanned listing without a buyout must not reuse a stale database price.
        scanPrices[auctionID] = ns.WholeCopper(minimum) or false
    end
    adapter.showAuctions()
end
scanListener.ReceiveEvent = guarded("receiveScan")

function adapter.attachCancelling(frame)
    local listing = frame and frame.ResultsListing
    if not listing or listing == cancelling then return end
    local box = listing.ScrollArea and listing.ScrollArea.ScrollBox
    if not box or not box.ForEachFrame then return end
    if not cancelling then
        local events = Auctionator.Cancelling.Events
        Auctionator.EventBus:Register(scanListener, { events.UndercutScanStart, events.UndercutStatus })
    end
    cancelling = listing
    local showAuctions = guarded("showAuctions")
    hook(listing, "UpdateTable", showAuctions)
    box:RegisterCallback(ScrollBoxListMixin.Event.OnDataRangeChanged, showAuctions, scanListener)
end

function adapter.priceChanged()
    if view and view.IsVisible and ns.Readable(view:IsVisible()) or cancelling and ns.Readable(cancelling:IsVisible()) then
        ns.ScheduleRefresh()
    end
end

function ns.RefreshSelling(tab)
    adapter.attachCancelling(AuctionatorCancellingFrame)
    adapter.showAuctions()
    tab = tab or AuctionatorSellingFrame
    local listing = tab and tab.BagListing
    if (cancelling or listing) and Auctionator.Database and database ~= Auctionator.Database then
        database = Auctionator.Database
        hook(database, "SetPrice", guarded("priceChanged"))
    end
    if not tab then return end
    if listing and listing.View and listing.View ~= view then
        view = listing.View
        hook(view, "UpdateGroupHeights", guarded("showList"))
    end
    attachForm(tab.SaleItemFrame)
    adapter.showList()
    adapter.showPrice()
end

function ns.WatchSelling()
    local register = Auctionator.API.v1.RegisterForDBUpdate
    if register then register(addonName, ns.ScheduleRefresh) end
    if Auctionator.Constants and Auctionator.Constants.IsForever then
        -- Auctionator 360 builds its localized gear suffix index when this sample loads.
        pcall(function() Item:CreateFromItemID(10259):ContinueOnItemLoad(ns.ScheduleRefresh) end)
    end
    hook(AuctionatorSellingTabMixin, "OnLoad", guarded("refresh"))
    hook(AuctionatorCancellingFrameMixin, "OnLoad", guarded("attachCancelling"))
    ns.RefreshSelling()
end

adapter.attach = ns.WatchSelling
adapter.refresh = ns.RefreshSelling
