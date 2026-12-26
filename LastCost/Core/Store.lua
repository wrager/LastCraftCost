local _, ns = ...
local SCHEMA_VERSION = 1
local VALID_SOURCES = { craft = true, vendor = true, auction = true }

function ns.InitStore()
    if type(LastCostDB) ~= "table" then
        LastCostDB = { version = SCHEMA_VERSION }
    elseif not ns.ItemID(LastCostDB.version) then
        LastCostDB.version = SCHEMA_VERSION
    end
end

local function batchCost(batch)
    if type(batch) == "table" and batch.complete ~= false then return ns.WholeCopper(batch.cost) end
end

local function name(value)
    value = ns.Readable(value)
    if type(value) == "string" and value ~= "" then return value end
end

function ns.OpenMarket(market)
    ns.InitStore()
    if type(market) ~= "string" or market == "" or market == "version" then
        ns.batches = nil
        return
    end
    if type(LastCostDB[market]) ~= "table" then LastCostDB[market] = {} end
    local batches = LastCostDB[market]
    if batches == ns.batches then return end
    for key, batch in pairs(batches) do
        if ns.ItemID(key) and batchCost(batch) then
            if not VALID_SOURCES[batch.source] then batch.source = "craft" end
            batch.player = name(batch.player) or name(batch.crafter)
            batch.class = name(batch.class) or name(batch.crafterClass)
            batch.complete = nil
            batch.crafter = nil
            batch.crafterClass = nil
        else
            batches[key] = nil
        end
    end
    ns.batches = batches
end

function ns.GetRecord(itemID)
    itemID = ns.ItemID(itemID)
    local batch = itemID and type(ns.batches) == "table" and ns.batches[itemID]
    local cost = batchCost(batch)
    if cost then return batch, cost end
    return nil
end

function ns.SaveRecord(itemID, cost, source, timestamp, player, class)
    itemID = ns.ItemID(itemID)
    if not itemID or type(ns.batches) ~= "table" then return end
    cost = ns.WholeCopper(cost)
    if not cost then
        ns.batches[itemID] = nil
        return
    end
    timestamp = ns.Readable(timestamp)
    ns.batches[itemID] = {
        cost = cost,
        source = VALID_SOURCES[source] and source or "craft",
        date = type(timestamp) == "number" and timestamp > 0 and timestamp < math.huge and timestamp or nil,
        player = name(player),
        class = name(class),
    }
end
