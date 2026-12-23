local addonName, ns = ...

local function auctionatorAPI()
    if type(Auctionator) ~= "table" or type(Auctionator.API) ~= "table" then return end
    local api = Auctionator.API.v1
    if type(api) ~= "table" then return end
    if type(api.GetAuctionPriceByItemID) == "function" or type(api.GetAuctionPriceByItemLink) == "function" then
        return api
    end
end

function ns.HasAuctionator()
    return auctionatorAPI() ~= nil
end

function ns.HasTSM()
    return type(TSM_API) == "table" and type(TSM_API.GetCustomPriceValue) == "function"
end

function ns.HasPrices()
    return ns.HasAuctionator() or ns.HasTSM()
end

local function readPrice(validate, fn, ...)
    if type(fn) ~= "function" then return end
    local ok, value = pcall(fn, ...)
    if ok then return validate(value) end
end

local function cheaper(auction, vendor)
    if auction and vendor then return math.min(auction, vendor) end
    return auction or vendor
end

local function auctionatorPrice(id, link, reagent)
    local api = auctionatorAPI()
    if not api then return end
    if link and api.GetAuctionPriceByItemLink then
        return readPrice(ns.WholeCopper, api.GetAuctionPriceByItemLink, addonName, link)
    end
    local auction = readPrice(ns.WholeCopper, api.GetAuctionPriceByItemID, addonName, id)
    if not reagent then return auction end
    return cheaper(auction, readPrice(ns.ValidPrice, api.GetVendorPriceByItemID, addonName, id))
end

function ns.TSMItemString(id, link)
    if link and type(TSM_API) == "table" and type(TSM_API.ToItemString) == "function" then
        local ok, variant = pcall(TSM_API.ToItemString, link)
        variant = ok and ns.Readable(variant)
        if type(variant) == "string" and tonumber(variant:match("^i:(%d+)")) == id then return variant, true end
    end
    return "i:" .. id, false
end

local function tsmPrice(id, link, reagent)
    if not ns.HasTSM() then return end
    local item = ns.TSMItemString(id, link)
    local auction = readPrice(ns.WholeCopper, TSM_API.GetCustomPriceValue, "DBMinBuyout", item)
    if not reagent then return auction end
    return cheaper(auction, readPrice(ns.ValidPrice, TSM_API.GetCustomPriceValue, "vendorBuy", item))
end

local function price(id, link, reagent)
    if not ns.ItemID(id) then return end
    if link and not ns.MatchingLink(id, link) then return end
    -- Auctionator only recognizes hyperlink colors with alphanumeric names.
    if link and not link:match("^|c%w+:?|H") then link = link:match("|H(item:[^|]+)|h") or link end
    local first, second = auctionatorPrice, tsmPrice
    if LastCraftCostSettings and LastCraftCostSettings.priority == "TradeSkillMaster" then
        first, second = second, first
    end
    return first(id, link, reagent) or second(id, link, reagent)
end

function ns.AuctionPrice(itemID, itemLink)
    return price(itemID, ns.Readable(itemLink), false)
end

function ns.ReagentPrice(itemID)
    return price(itemID, nil, true)
end
