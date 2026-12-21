local _, ns = ...
local tick, panel
local open, mine, slots, price = false, true, { 2841 }, 314
local available = 14
MAXIMUM_BID_PRICE = 1000000
local bronze = "|cffFFFFFFBronze Bar|r"
local names = { [2841] = "Bronze Bar", [2840] = "Copper Bar", [4000] = "Bronze Bar" }
local privateKey = setmetatable({}, { __index = function() error("Restricted auction key") end })
function canaccesstable(value) return value ~= privateKey end
ns.batches = { [2841] = { complete = true, cost = 248 } }
Auctionator = nil
Enum = { BagIndex = { Backpack = 0 }, AuctionStatus = { Active = 0 } }
NUM_TOTAL_EQUIPPED_BAG_SLOTS = 0
C_Container = {
    GetContainerNumSlots = function() return #slots end,
    GetContainerItemID = function(_, i) return slots[i] end,
}
C_AuctionHouse = {
    GetNumOwnedAuctions = function() return 2 end,
    GetOwnedAuctionInfo = function(i)
        if i == 2 then return { status = 0, itemKey = privateKey } end
        return { status = mine and 0 or 1, itemKey = { itemID = 2841 } }
    end,
}
C_Item = { GetItemInfoInstant = function(id) return id, nil, nil, nil, 1333 end }
C_Timer = { NewTicker = function(delay, callback)
    assert(not tick and delay > 0)
    tick = callback
    return { Cancel = function() tick = nil end }
end }
TSM_API = {
    IsUIVisible = function(key) assert(key == "AUCTION") return open end,
    GetItemName = function(item) return names[tonumber(item:match("^i:(%d+)"))] end,
    GetBagQuantity = function(item)
        assert(item == "i:2841")
        return available
    end,
    GetCustomPriceValue = function(source, item)
        assert(source == "DBMinBuyout" and item == "i:2841")
        return price
    end,
    ParseMoneyString = function(value)
        local silver, copper = value:match("^(%d+)s (%d+)c$")
        assert(silver and copper)
        return silver * 100 + copper
    end,
}
BROWSE, BUYOUT = "Browse", "Buyout"
AUCTION_HOUSE_BUYOUT_LABEL = "Buyout Price"
AUCTION_HOUSE_QUANTITY_LABEL, AUCTION_STACK_SIZE = "Quantity", "Stack Size"

local function frame(parent, kind, value)
    local node = form:CreateFontString()
    node.TSMSetDebugObject = true
    node.children, node.text = {}, value
    function node:IsForbidden() return false end
    function node:GetObjectType() return kind or "Frame" end
    function node:GetChildren() return unpack(self.children) end
    function node:GetRegions() return unpack(self.labels) end
    function node:GetText() return self.text end
    function node:GetParent() return parent end
    function node:IsVisible() return not self.hidden and (not parent or parent:IsVisible()) end
    function node:IsShown() return not self.hidden end
    function node:CreateFontString() return frame(self, "FontString") end
    if parent and kind ~= "FontString" then table.insert(parent.children, node) end
    if kind == "FontString" then table.insert(parent.labels, node) end
    return node
end
local function label(parent, text)
    return frame(frame(parent), "FontString", text)
end
local function field(parent, title, value, edit)
    local row = frame(parent)
    label(row, title .. ":")
    if edit then return frame(row, "EditBox", value) end
    return label(row, value)
end
local function listing(root, cells)
    local container = frame(root)
    frame(container).cells = cells
    local scroll = frame(container, "ScrollFrame")
    local content = frame(scroll)
    function scroll:GetScrollChild() return content end
    local row = frame(content, "Button")
    row.highlightSelected = true
    local name = frame(row, "FontString", "|T1333:0|t " .. bronze)
    return row, name
end
local function mark(row)
    local arrow = row.textures[1]
    if arrow and not arrow.hidden then return arrow.coords[3] == 1 and "+" or "-" end
end
function CreateFrame(kind, _, parent)
    assert(not panel and kind == "Frame")
    panel = frame(parent)
    panel.TSMSetDebugObject = nil
    function panel:SetSize(w, h) self.w, self.h = w, h end
    function panel:SetClampedToScreen(v) self.clamped = v end
    function panel:CreateTexture()
        return { SetPoint = function() end, SetColorTexture = function() end }
    end
    return panel
end
local root = frame()
root.resizeBtn = true
UISpecialFrames = { "OtherWindow", "TSMWindow" }
OtherWindow, TSMWindow = frame(), root
OtherWindow.resizeBtn = true
label(root, BROWSE)
local bags, bagItem = listing(root, { item = {}, selected = {}, operation = {}, group = {} })
local owned = listing(root, { item = {}, currentBid = {}, timeLeft = {}, stackSize = {} })
local log = listing(root, { item = {}, index = {}, info = {}, operation = {}, buyout = {} })
local others = listing(root, { item = {}, seller = {}, ilvl = {}, buyout = {} })
local queue = frame(root)
local title = label(frame(queue), bronze)
local content = frame(queue)
local buyout = field(content, BUYOUT, "3s 14c")
local quantity = field(content, AUCTION_HOUSE_QUANTITY_LABEL, "14")
ns.RefreshTSM()
assert(not tick and not panel)
ns.WatchTSM()
ns.WatchTSM()
tick()
assert(not panel)
open = true
tick()
local _, cost, _, profit = unpack(panel.labels)
assert(not panel.hidden and cost.text == "<248>" and profit.text:match("^%+<704>"))
assert(mark(bags) == "+" and mark(owned) == "+" and mark(log) == "+" and not mark(others))
local sold = frame(nil, "Texture")
sold.TSMSetTextureAndSize = function() end
function sold:GetPoint() return "LEFT" end
table.insert(owned.labels, sold)
tick()
assert(not mark(owned), "A sold row must stay clear even with an active auction of the same item")
sold:Hide()
local pending = frame(owned, "FontString", "...")
tick()
assert(not mark(owned))
pending:Hide()
tick()
assert(mark(owned) == "+")
quantity.text, buyout.text = "1", "2s 40c"
tick()
assert(profit.text:match("^%-<20>"))
local editor = frame(root)
local editTitle = label(frame(editor), bronze)
field(editor, "Stack count", "1", true)
local count = field(editor, AUCTION_STACK_SIZE, "2", true)
local input = field(frame(editor), AUCTION_HOUSE_BUYOUT_LABEL, "2s 62c", true)
tick()
assert(profit.text:match("^%+<1>") and input.text == "2s 62c" and count.text == "2")
for _, value in ipairs({ "", "0s 0c", "invalid" }) do
    input.text = value
    tick()
    assert(not panel.hidden and not cost.hidden and profit.hidden)
end
input.text, count.text = "3s 14c", ""
tick()
assert(profit.hidden and not cost.hidden)
editTitle.text = "|cffFFFFFFCopper Bar|r"
tick()
assert(panel.hidden)
editor.hidden = true
tick()
assert(not panel.hidden and profit.text:match("^%-<20>"))
queue.hidden = true
local manual = frame(root)
label(frame(manual), bronze)
local amount = field(manual, AUCTION_HOUSE_QUANTITY_LABEL, "14", true)
local manualPrice = field(frame(manual), AUCTION_HOUSE_BUYOUT_LABEL, "3s 14c", true)
tick()
assert(profit.text:match("^%+<704>") and #panel.labels == 4)
amount.text = "15"
tick()
assert(not cost.hidden and profit.hidden, "Manual quantity exceeds bag contents")
available, amount.text = 6000, "5001"
tick()
assert(not cost.hidden and profit.hidden, "Manual quantity exceeds TSM's limit")
amount.text, manualPrice.text = "14", "10000s 1c"
tick()
assert(not cost.hidden and profit.hidden, "Buyout exceeds the auction house limit")
manualPrice.text = "3s 14c"
price = 240
amount.text = "28"
tick()
assert(profit.text:match("^%+<1408>") and mark(bags) == "-" and mark(owned) == "-")
bagItem.text = "|T222:0|t " .. bronze
tick()
assert(not mark(bags) and mark(log) == "-")
bagItem.text = "|T1333:0|t " .. bronze
mine = false
ns.RefreshTSM()
assert(mark(bags) == "-" and not mark(owned))
assert(#bags.textures == 1 and #others.textures == 0)
slots = { 2841, 4000 }
ns.RefreshTSM()
assert(not mark(bags) and panel.hidden)
slots = { 2841 }
names[2841] = nil
ns.RefreshTSM()
assert(panel.hidden and not mark(bags))
names[2841] = "Bronze Bar"
tick()
assert(not panel.hidden and mark(bags) == "-", "Restore a visible item once TSM learns its name")
open = false
tick()
assert(panel.hidden and not mark(bags) and not mark(log))
open, manual.hidden, queue.hidden, title.text = true, true, false, "-"
tick()
assert(panel.hidden and mark(bags) == "-")
title.text = bronze
tick()
assert(not panel.hidden)
ns.CloseTSM()
assert(panel.hidden and not mark(bags) and not tick)
TSM_API.GetItemName = nil
ns.WatchTSM()
assert(not tick and ns.HasTSM(), "A price-only API must not start the UI observer")
