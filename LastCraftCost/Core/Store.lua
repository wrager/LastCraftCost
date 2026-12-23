local _, ns = ...
local SCHEMA_VERSION = 1

function ns.InitStore()
    if type(LastCraftCostDB) ~= "table" then
        LastCraftCostDB = { version = SCHEMA_VERSION }
    elseif not ns.ItemID(LastCraftCostDB.version) then
        LastCraftCostDB.version = SCHEMA_VERSION
    end
end

local function batchCost(batch)
    if type(batch) == "table" and batch.complete ~= false then return ns.WholeCopper(batch.cost) end
end

local function name(value)
    if type(value) == "string" and value ~= "" then return value end
end

function ns.OpenMarket(market)
    ns.InitStore()
    if type(market) ~= "string" or market == "" or market == "version" then
        ns.batches = nil
        return
    end
    if type(LastCraftCostDB[market]) ~= "table" then LastCraftCostDB[market] = {} end
    local batches = LastCraftCostDB[market]
    if batches == ns.batches then return end
    for key, batch in pairs(batches) do
        if ns.ItemID(key) and batchCost(batch) then
            batch.complete = nil
            batch.crafter = name(batch.crafter)
            batch.crafterClass = name(batch.crafterClass)
        else
            batches[key] = nil
        end
    end
    ns.batches = batches
end

function ns.GetBatch(itemID)
    itemID = ns.ItemID(itemID)
    local batch = itemID and type(ns.batches) == "table" and ns.batches[itemID]
    local cost = batchCost(batch)
    if cost then return batch, cost end
    return nil
end

function ns.SaveBatch(itemID, cost, timestamp, crafter, crafterClass)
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
        date = type(timestamp) == "number" and timestamp > 0 and timestamp < math.huge and timestamp or nil,
        crafter = name(crafter),
        crafterClass = name(crafterClass),
    }
end
