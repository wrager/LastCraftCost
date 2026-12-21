local _, ns = ...
local anchors, lists = {}, {}

local function showSale(form)
    local item = form:IsVisible() and ns.Readable(form:GetItem())
    local id = item and item:IsValid() and ns.ItemID(C_Item.GetItemID(item))
    if not id then
        ns.ShowSale(anchors[form], nil)
        return
    end
    -- GetTotalPrice can fall back to the bid when the buyout is empty.
    ns.ShowSale(anchors[form], id, form.PriceInput:GetAmount(), form:GetQuantity())
end

local function watchSale(form)
    if not form or not form.GetItem or not form.GetQuantity or not form.UpdateTotalPrice
        or not form.PriceInput or not form.PriceInput.GetAmount then return end
    if not anchors[form] then
        local anchor = CreateFrame("Frame", nil, form)
        anchor:SetSize(320, 32)
        -- The space below Post shrinks when both quantity and bid are shown.
        anchor:SetPoint("TOPLEFT", form, "TOPLEFT", 246, 39)
        anchors[form] = anchor
        form:HookScript("OnShow", showSale)
        form:HookScript("OnHide", showSale)
        -- Commodities apply the stack count after the initial post state update.
        hooksecurefunc(form, "UpdateTotalPrice", showSale)
    end
    showSale(form)
end

local function rowQuote(data, ownedList)
    data = ns.Readable(data)
    if type(data) ~= "table" or (canaccesstable and not canaccesstable(data)) then return end
    if ownedList then
        if ns.Readable(data.status) ~= Enum.AuctionStatus.Active then return end
    elseif not ns.Readable(data.containsOwnerItem) or ns.Readable(data.totalNumberOfOwners) ~= 1 then
        -- A single price level can combine our auctions with another seller's.
        return
    end
    local key = ns.Readable(data.itemKey)
    if key and canaccesstable and not canaccesstable(key) then return end
    local id = key and ns.ItemID(key.itemID) or ns.ItemID(data.itemID)
    if id then return ns.GetQuote(id, data.itemLink) end
end

local function clearMarker(_, row)
    ns.ShowMarker(row, nil, true)
end

local function watchList(list, auctions)
    local box = list and list.ScrollBox
    if not box or not box.ForEachFrame or not box.HasView or not box.RegisterCallback then return end
    if not lists[box] then
        local ownedList = auctions and list == auctions.AllAuctionsList
        local function refresh()
            if not box:HasView() then return end
            local visible = list:IsVisible() and not (auctions and auctions:IsDisplayingBids())
            box:ForEachFrame(function(row)
                local quote = visible and rowQuote(row:GetRowData(), ownedList) or nil
                ns.ShowMarker(row, quote, true)
            end)
        end
        lists[box] = refresh
        list:HookScript("OnShow", refresh)
        list:HookScript("OnHide", refresh)
        box:RegisterCallback(ScrollBoxListMixin.Event.OnReleasedFrame, clearMarker, lists)
        box:RegisterCallback(ScrollBoxListMixin.Event.OnDataRangeChanged, refresh, lists)
    end
    if list:IsVisible() then lists[box]() end
end

function ns.RefreshBlizzard()
    local frame = AuctionHouseFrame
    if not frame then return end
    watchSale(frame.ItemSellFrame)
    watchSale(frame.CommoditiesSellFrame)
    watchList(frame.ItemSellList)
    watchList(frame.CommoditiesSellList)
    local auctions = frame.AuctionsFrame
    if auctions then
        watchList(auctions.AllAuctionsList, auctions)
        watchList(auctions.ItemList, auctions)
        watchList(auctions.CommoditiesList, auctions)
    end
end
