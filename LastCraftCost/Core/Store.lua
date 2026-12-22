local _, ns = ...
local SCHEMA_VERSION = 1

function ns.InitStore()
    if type(LastCraftCostDB) ~= "table" then
        LastCraftCostDB = { version = SCHEMA_VERSION }
    elseif type(LastCraftCostDB.version) ~= "number" then
        LastCraftCostDB.version = SCHEMA_VERSION
    end
end

local function batchCost(batch)
    if type(batch) == "table" and batch.complete ~= false then return ns.ValidPrice(batch.cost) end
end

function ns.OpenMarket(market)
    ns.InitStore()
    if type(market) ~= "string" or market == "" then
        ns.batches = nil
        return
    end
    if type(LastCraftCostDB[market]) ~= "table" then LastCraftCostDB[market] = {} end
    local batches = LastCraftCostDB[market]
    for key, batch in pairs(batches) do
        if batchCost(batch) then
            batch.complete = nil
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
    cost = ns.ValidPrice(cost)
    if not cost then
        ns.batches[itemID] = nil
        return
    end
    ns.batches[itemID] = {
        cost = cost,
        date = type(timestamp) == "number" and timestamp or nil,
        crafter = type(crafter) == "string" and crafter ~= "" and crafter or nil,
        crafterClass = type(crafterClass) == "string" and crafterClass ~= "" and crafterClass or nil,
    }
end
