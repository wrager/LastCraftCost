local _, ns = ...
local tick, panel
local open, mine, slots, price = false, true, { 2841 }, 314
local available = 14
local links = {}
local bound, invalid, rejected
local checks = 0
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
    GetContainerItemLink = function(_, i) return links[i] or "item:" .. slots[i] end,
    GetContainerItemInfo = function(bag, i)
        return {
            itemID = slots[i], hyperlink = C_Container.GetContainerItemLink(bag, i),
            stackCount = links[i] and 1 or available, isBound = i == bound,
        }
    end,
}
ItemLocation = { CreateEmpty = function()
    return {
        SetBagAndSlot = function(self, bag, slot) assert(bag == 0) self.slot = slot end,
        IsValid = function(self) return self.slot ~= invalid end,
    }
end }
local firstLot = { auctionID = 9812244701, itemKey = { itemID = 2841 }, quantity = 6, buyoutAmount = 314 }
local secondLot = { auctionID = 9812244702, itemKey = firstLot.itemKey, quantity = 4, buyoutAmount = 314, status = 0 }
local bothLots = false
local now = 1000
function GetTime() return now end
C_AuctionHouse = {
    PostItem = function(location) assert(location:IsValid()) end,
    IsSellItemValid = function(location, showError)
        assert(showError == false and location:IsValid() and location.slot ~= bound)
        checks = checks + 1
        return location.slot ~= rejected
    end,
    CancelAuction = function(id) assert(id == firstLot.auctionID or id == secondLot.auctionID) end,
    GetNumOwnedAuctions = function() return 2 end,
    GetOwnedAuctionInfo = function(i)
        if i == 2 then return bothLots and secondLot or { status = 0, itemKey = privateKey } end
        firstLot.status = mine and 0 or 1
        return firstLot
    end,
}
C_Item = { GetItemInfoInstant = function(id) return id, nil, nil, nil, 1333 end }
function C_Item.GetItemLink(location) return links[location.slot] end
C_Timer = { NewTicker = function(delay, callback)
    assert(not tick and delay > 0)
    tick = callback
    return { Cancel = function() tick = nil end }
end }
TSM_API = {
    IsUIVisible = function(key) assert(key == "AUCTION") return open end,
    GetItemName = function(item) return names[item] or names[tonumber(item:match("^i:(%d+)$"))] end,
    GetBagQuantity = function(item) return item == "i:2841" and available or #slots end,
    GetCustomPriceValue = function(source, item)
        assert(source == "DBMinBuyout" and item == "i:2841")
        return price
    end,
    ParseMoneyString = function(value)
        if value == "0c" then return 0 end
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
    function node:GetLeft() return self.left end
    function node:GetHeight() return self.height or 20 end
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
    local container = frame(frame(frame(root), "ScrollFrame"))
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
local auctionCells = { item = {}, currentBid = frame(), timeLeft = frame(), stackSize = frame(), buyout = frame() }
auctionCells.stackSize.left, auctionCells.buyout.left, auctionCells.currentBid.left = 260, 300, 410
local owned, ownedItem = listing(root, auctionCells)
local log, logItem = listing(root, { item = {}, index = {}, info = {}, operation = {}, buyout = {} })
local publicOffer = listing(root, {
    item = {}, ilvl = {}, qty = {}, timeLeft = {}, seller = {}, itemBuyout = {}, buyout = {},
})
local seller = frame(publicOffer, "FontString", "")
local offerCount = frame(publicOffer, "FontString", "10")
local unitBuyout = frame(publicOffer, "FontString", "3s 14c")
local publicLabelCount = #publicOffer.labels
local queue = frame(root)
local title = label(frame(queue), bronze)
local content = frame(queue)
local buyout = field(content, BUYOUT, "3s 14c")
local quantity = field(content, AUCTION_HOUSE_QUANTITY_LABEL, "14")
ns.RefreshTSM()
assert(not tick and not panel)
ns.WatchAuctions()
ns.WatchAuctions()
tick()
assert(not panel)
open = true
tick()
local _, cost, _, profit = unpack(panel.labels)
assert(not panel.hidden and cost.text == "<248>" and profit.text:match("^%+<704>"))
assert(mark(bags) == "+" and mark(owned) == "+" and mark(log) == "+" and not mark(publicOffer))

local cancelDetails = frame(frame(root))
label(cancelDetails, bronze)
label(cancelDetails, BUYOUT .. ":")
label(cancelDetails, "3s 14c")
label(cancelDetails, AUCTION_HOUSE_QUANTITY_LABEL .. ":")
label(cancelDetails, "6")
queue:Hide()
tick()
assert(not mark(log) and mark(owned) == "+" and panel.hidden,
    "The cancellation log must stay clear even before the first cancellation")
C_AuctionHouse.CancelAuction(firstLot.auctionID)
tick()
assert(not mark(log) and not mark(owned) and mark(bags) == "+")
ns.AuctionCancelled(firstLot.auctionID)
mine = false
ns.RefreshTSM()
assert(not mark(log) and not mark(owned), "Bag copies must not restore a cancelled log entry")
cancelDetails:Hide()
mine = true
firstLot.auctionID = 9812244711
queue:Show()
ns.RefreshTSM()
assert(mark(log) == "+" and mark(owned) == "+", "A reused posting log and active auctions keep their markers")

local function checkPublicOffer(description, sellerText, count, buyoutText)
    seller.text, offerCount.text, unitBuyout.text = sellerText, count, buyoutText
    tick()
    assert(mark(owned) == "+", description .. ": the same item in My Auctions must stay marked")
    assert(#publicOffer.textures == 0 and #publicOffer.labels == publicLabelCount,
        description .. ": no arrow or break-even label in public results")
    assert(seller:IsShown() and seller:GetText() == sellerText, description .. ": preserve TSM's seller highlighting")
end
checkPublicOffer("Own offer", "|cffffcc00Aerin|r", "6", "3s 14c")
checkPublicOffer("Other seller", "Borin", "4", "3s 0c")
checkPublicOffer("Mixed offer", "|cffffcc00Aerin,Borin|r", "10", "3s 14c")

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
local twin = frame(owned:GetParent(), "Button")
twin.highlightSelected = true
local twinItem = frame(twin, "FontString", "|T1333:0|t " .. bronze)
local firstCount = frame(owned, "FontString", "6")
local secondCount = frame(twin, "FontString", "4")
firstCount.left, secondCount.left = 260, 260
local firstPrice = frame(owned, "FontString", "3s 14c")
local secondPrice = frame(twin, "FontString", "3s 14c")
firstPrice.left, secondPrice.left = 300, 300
auctionCells.timeLeft.left, pending.left = 520, 520
local timeLeft = frame(twin, "FontString", "2h")
local firstTime = frame(owned, "FontString", "2h")
timeLeft.left, firstTime.left = 520, 520
bothLots = true
ns.RefreshTSM()
assert(mark(owned) == "+" and mark(twin) == "+")
open = false
tick()
C_AuctionHouse.CancelAuction(secondLot.auctionID)
open = true
tick()
assert(mark(owned) == "+" and not mark(twin),
    "An external cancellation can leave normal time text on the pending lot")
firstCount:Hide()
secondCount:Hide()
auctionCells.stackSize:Hide()
tick()
assert(not mark(owned) and not mark(twin), "Normal time text cannot distinguish identical external offers")
firstCount:Show()
secondCount:Show()
auctionCells.stackSize:Show()
firstTime:Hide()
timeLeft:Hide()
auctionCells.timeLeft:Hide()
tick()
assert(mark(owned) == "+" and not mark(twin), "With time hidden clear only the auction being cancelled")
firstCount.text, secondCount.text = "4", "6"
tick()
assert(not mark(owned) and mark(twin) == "+", "Cancellation must follow the auction after sorting")
auctionCells.stackSize:Hide()
firstCount:Hide()
secondCount:Hide()
tick()
assert(not mark(owned) and not mark(twin), "Both rows are ambiguous when counts are hidden")
auctionCells.timeLeft:Show()
pending:Show()
timeLeft:Show()
tick()
assert(not mark(owned) and mark(twin) == "+", "The visible pending status distinguishes otherwise identical rows")
auctionCells.timeLeft:Hide()
pending:Hide()
timeLeft:Hide()
secondLot.bidAmount = 301
local firstBid = frame(owned, "FontString", "3s 1c")
local secondBid = frame(twin, "FontString", "3s 14c")
firstBid.left, secondBid.left = 410, 410
ns.RefreshTSM()
assert(not mark(owned) and mark(twin) == "+", "A visible bid distinguishes auctions with the same buyout")
firstBid:Hide()
secondBid:Hide()
secondLot.bidAmount = nil
ERR_AUCTION_DATABASE_ERROR = "Auction database error"
ns.CancelError(0, "Unrelated error")
tick()
assert(not mark(owned) and not mark(twin))
ns.CancelError(0, ERR_AUCTION_DATABASE_ERROR)
tick()
assert(mark(owned) == "+" and mark(twin) == "+", "Failed cancellation must restore the marker")
C_AuctionHouse.CancelAuction(secondLot.auctionID)
now = now + 4
ns.RefreshTSM()
tick()
assert(not mark(owned) and not mark(twin), "Refreshing early must not end a pending cancellation")
now = now + 1
tick()
assert(mark(owned) == "+" and mark(twin) == "+", "The timer must restore active markers without a refresh")
C_AuctionHouse.CancelAuction(secondLot.auctionID)
ns.CloseAuctions()
assert(not tick and not mark(owned) and not mark(twin))
ns.WatchAuctions()
tick()
assert(mark(owned) == "+" and mark(twin) == "+", "Opening the auction house must discard old cancellations")
secondLot.buyoutAmount, firstPrice.text = 350, "3s 50c"
local function overlapCancels()
    open = false
    tick()
    C_AuctionHouse.CancelAuction(firstLot.auctionID)
    now = now + 1
    C_AuctionHouse.CancelAuction(secondLot.auctionID)
    open = true
    tick()
    assert(not mark(owned) and not mark(twin))
end
overlapCancels()
now = now + 4
tick()
assert(not mark(owned) and mark(twin) == "+", "The first timeout must run while the second request is pending")
now = now + 1
tick()
assert(mark(owned) == "+" and mark(twin) == "+", "Both active lots must recover after switching back to TSM")
overlapCancels()
ns.AuctionCancelled(0)
ns.CancelError(0, ERR_AUCTION_DATABASE_ERROR)
assert(not mark(owned) and not mark(twin), "Replies without an ID cannot identify one of two requests")
ns.AuctionCancelled(firstLot.auctionID)
now = now + 5
tick()
assert(mark(owned) == "+" and not mark(twin), "Only the unconfirmed cancellation may time out")
ns.CloseAuctions()
ns.WatchAuctions()
tick()
C_AuctionHouse.CancelAuction(firstLot.auctionID)
assert(mark(owned) == "+" and not mark(twin))
now = now + 5
C_AuctionHouse.CancelAuction(secondLot.auctionID)
tick()
assert(not mark(owned) and mark(twin) == "+", "A new request before the next tick must release the expired lot")
ns.AuctionCancelled(0)
tick()
assert(not mark(owned), "A confirmed cancellation can precede the owned list update")
now = now + 6
tick()
ns.RefreshTSM()
assert(not mark(owned) and mark(twin) == "+", "A confirmed cancellation must not time out")
bothLots = false
ns.RefreshTSM()
assert(not mark(owned) and mark(twin) == "+",
    "The cancelled row can outlive its auction in the owned list")
firstPrice:Hide()
secondPrice:Hide()
auctionCells.buyout:Hide()
tick()
assert(not mark(owned) and not mark(twin), "Two indistinguishable rows cannot share one active auction")
do
    local scroll = owned:GetParent():GetParent()
    local slider = frame(scroll:GetParent():GetParent():GetParent(), "Slider")
    function slider:GetOrientation() return "VERTICAL" end
    function slider:GetMinMaxValues() return 0, self.maximum end
    function scroll:GetHeight() return 20 end
    function owned:GetHeight() return 20 end
    local count = C_AuctionHouse.GetNumOwnedAuctions
    slider.maximum = 20
    twin:Hide()
    auctionCells.timeLeft:Show()
    firstTime:Show()
    C_AuctionHouse.GetNumOwnedAuctions = function() return 1 end
    ns.RefreshTSM()
    assert(not mark(owned), "The first visible page can still contain more rows than the whole owned list")
    C_AuctionHouse.GetNumOwnedAuctions = count
    bothLots = true
    ns.RefreshTSM()
    assert(not mark(owned))
    bothLots = false
    ns.RefreshTSM()
    assert(not mark(owned), "The active twin can be offscreen while the cancelled row still shows normal time")
    tick()
    assert(not mark(owned), "A timer tick does not mean the scrolled list has caught up")
    slider.maximum = 0
    slider:Hide()
    tick()
    assert(mark(owned) == "+", "The same row can show the active lot after the scroll range shrinks")
    twin:Show()
    firstTime:Hide()
    auctionCells.timeLeft:Hide()
end
owned:Hide()
tick()
assert(mark(twin) == "+", "The active lot must recover as soon as TSM removes the stale row")
owned:Show()
auctionCells.buyout:Show()
firstPrice:Show()
secondPrice:Show()
firstPrice.text = "3s 14c"
twin:Hide()
ns.RefreshTSM()
assert(mark(owned) == "+" and not mark(twin))
bags:Hide()
if bags.scripts.OnHide then bags.scripts.OnHide(bags) end
bags:Show()
bagItem.text = "|T1333:0|t |cffFFFFFFCopper Bar|r"
assert(not mark(bags), "A pooled row must lose its marker before the next ticker update")
bagItem.text = "|T1333:0|t " .. bronze
tick()
assert(mark(bags) == "+" and #bags.textures == 1)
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
assert(mark(log) == "+", "The posting log stays marked while the queue editor is open")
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
assert(checks == 0, "Queue prices use the displayed quantity")
local manual = frame(root)
local manualTitle = label(frame(manual), bronze)
local amount = field(manual, AUCTION_HOUSE_QUANTITY_LABEL, "14", true)
local manualPrice = field(frame(manual), AUCTION_HOUSE_BUYOUT_LABEL, "3s 14c", true)
local post = frame(manual, "Button")
function post:IsEnabled() return false end
tick()
assert(profit.text:match("^%+<704>") and #panel.labels == 4)
price = nil
tick()
assert(not mark(bags) and not profit.hidden and profit.text:match("^%+<704>"), "A manual sale needs no market price")
for _, value in ipairs({ "", "0", "1.5", "-1" }) do
    amount.text = value
    tick()
    assert(not cost.hidden and profit.hidden and amount.text == value)
end
amount.text = "15"
tick()
assert(not cost.hidden and profit.hidden, "Manual quantity exceeds bag contents")
available, amount.text = 6000, "5001"
ns.RefreshTSM()
assert(not cost.hidden and profit.hidden, "Manual quantity exceeds TSM's limit")
amount.text = "5000"
tick()
assert(not profit.hidden and profit.text:match("^%+<251500>") and not post:IsEnabled())
amount.text, manualPrice.text = "14", "10000s 1c"
tick()
assert(not cost.hidden and profit.hidden, "Buyout exceeds the auction house limit")
manualPrice.text = "3s 14c"
price = 240
amount.text = "28"
tick()
assert(profit.text:match("^%+<1408>") and mark(bags) == "-" and mark(owned) == "-")
bagItem.text = "|T222:0|t " .. bronze
manual:Hide()
queue:Show()
tick()
assert(not mark(bags) and mark(log) == "-")
queue:Hide()
manual:Show()
bagItem.text = "|T1333:0|t " .. bronze
mine = false
ns.RefreshTSM()
assert(mark(bags) == "-" and not mark(owned))
assert(#bags.textures == 1 and #publicOffer.textures == 0)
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

local bear = "item:8211::::::519:101:14:1485:::::::::"
local eagle = "item:8211::::::854:102:14:1485:::::::::"
local bearName, eagleName = "Wild Leather Vest of the Bear", "Wild Leather Vest of the Eagle"
local variants = { [bear] = "i:8211:519", [eagle] = "i:8211:854" }
names[8211], names[variants[eagle]] = "Wild Leather Vest", eagleName
TSM_API.ToItemString = function(link) return variants[link] end
ns.batches[8211] = { complete = true, cost = 1000 }
Auctionator = { API = { v1 = {
    GetAuctionPriceByItemLink = function(_, link) return ({ [bear] = 1200, [eagle] = 900 })[link] end,
    GetAuctionPriceByItemID = function() return 900 end,
} } }
local function vestRow(name) return "|T1333:0|t |cffFFFFFF" .. name .. "|r" end
slots, links = { 8211, 8211 }, { bear, eagle }
local oldKey = firstLot.itemKey
mine, firstLot.itemKey, firstLot.itemLink = true, { itemID = 8211 }, eagle
bagItem.text, ownedItem.text = vestRow(names[8211]), vestRow(eagleName)
ns.RefreshTSM()
assert(not mark(bags) and mark(owned) == "-", "A grouped base name cannot identify the missing variant")
names[variants[bear]] = bearName
tick()
assert(not mark(bags), "Do not assign either variant price to the shared bag row")
bagItem.text = vestRow(bearName)
tick()
assert(mark(bags) == "+" and mark(owned) == "-", "Use each vest's link for TSM rows and cache quotes separately")
secondLot.auctionID, secondLot.itemKey, secondLot.itemLink = 9812244703, firstLot.itemKey, bear
secondLot.buyoutAmount, secondLot.quantity, firstLot.quantity = 314, 1, 1
bothLots = true
twinItem.text = vestRow(bearName)
twin:Show()
C_AuctionHouse.CancelAuction(secondLot.auctionID)
tick()
assert(mark(owned) == "-" and not mark(twin), "Identical prices and quantities must not merge vest variants")
twin:Hide()
ownedItem.text = vestRow(bearName)
tick()
assert(not mark(owned))
bothLots = false
ns.CancelError(0, ERR_AUCTION_DATABASE_ERROR)

bothLots, secondLot.itemLink = true, eagle
secondLot.bidAmount, secondLot.buyoutAmount = 240, nil
ownedItem.text, twinItem.text, secondPrice.text = vestRow(eagleName), vestRow(eagleName), "0c"
twin:Show()
auctionCells.currentBid:Hide()
ns.RefreshTSM()
assert(mark(owned) == "-" and mark(twin) == "-")
C_AuctionHouse.CancelAuction(secondLot.auctionID)
tick()
assert(mark(owned) == "-" and not mark(twin), "Cancelling a bid-only vest must leave the buyout vest marked")
firstPrice.text, secondPrice.text = "0c", "3s 14c"
tick()
assert(not mark(owned) and mark(twin) == "-", "The bid-only cancellation follows the row after sorting")
local secret, inaccessible = {}, {}
function issecretvalue(value) return value == secret end
function canaccessvalue(value) return value ~= inaccessible end
secondLot.buyoutAmount = secret
ns.RefreshTSM()
assert(not mark(owned) and not mark(twin), "A restricted buyout cannot distinguish the lots")
secondLot.buyoutAmount, secondLot.bidAmount = 314, inaccessible
firstPrice.text = "3s 14c"
auctionCells.currentBid:Show()
firstBid:Show()
secondBid:Show()
ns.RefreshTSM()
assert(not mark(owned) and not mark(twin), "A restricted bid cannot identify the pending lot by its buyout")
bothLots = false
twin:Hide()
firstBid:Hide()
secondBid:Hide()
ns.CancelError(0, ERR_AUCTION_DATABASE_ERROR)
bagItem.text, ownedItem.text = vestRow(eagleName), vestRow(bearName)
tick()
assert(mark(bags) == "-" and not mark(owned), "Another vest in the bags is not an active auction")
manualTitle.text = "|cffFFFFFF" .. bearName .. "|r"
manualPrice.text, amount.text = "12s 0c", "2"
local otherBear = "item:8211::::::519:103:14:1485:::::::::"
variants[otherBear] = variants[bear]
links[2], bound = otherBear, 2
ns.RefreshTSM()
assert(not panel.hidden and not cost.hidden and profit.hidden, "One of two matching vests is bound")
amount.text = "1"
tick()
assert(not profit.hidden and profit.text:match("^%+<140>") and amount.text == "1")
amount.text, bound, rejected = "2", nil, 2
ns.RefreshTSM()
assert(not cost.hidden and profit.hidden, "The auction house rejected the second vest")
rejected, invalid = nil, 2
ns.RefreshTSM()
assert(not cost.hidden and profit.hidden, "An invalid bag location does not increase the limit")
invalid = nil
ns.RefreshTSM()
assert(not profit.hidden and profit.text:match("^%+<280>"), "Both vests can be sold")
local before = checks
tick()
assert(checks > 0 and checks == before, "Avoid validating the same bag slots on every tick")
local enchantedBear = "item:8211:100:::::519:102:14:1485:::::::::"
variants[enchantedBear] = variants[bear]
links[1], links[2], bound, amount.text = enchantedBear, bear, 1, "1"
ns.RefreshTSM()
assert(not panel.hidden and not profit.hidden and profit.text:match("^%+<140>"),
    "A bound enchanted vest must not hide the sellable vest with the same name")
manual:Hide()
queue:Show()
title.text, buyout.text, quantity.text = manualTitle.text, "12s 0c", "1"
tick()
local queueProfit = not panel.hidden and not profit.hidden and profit.text:match("^%+<140>")
editor:Show()
editTitle.text, input.text, count.text = title.text, "12s 0c", "1"
tick()
local editorProfit = not panel.hidden and not profit.hidden and profit.text:match("^%+<140>")
assert(queueProfit and editorProfit, "A bound variant must not hide profit in the posting queue or its editor")
input.text = "9s 0c"
tick()
assert(not profit.hidden and profit.text:match("^%-<145>") and buyout.text == "12s 0c")
editor:Hide()
tick()
assert(not profit.hidden and profit.text:match("^%+<140>"), "Closing the editor restores the queue price")
queue:Hide()
manual:Show()
amount.text = "2"
tick()
assert(not cost.hidden and profit.hidden, "The enchanted vest cannot increase the sellable quantity")
amount.text = "1"
tick()
assert(not profit.hidden and profit.text:match("^%+<140>"), "Correcting the quantity must restore profit")
bound, rejected = nil, 1
ns.RefreshTSM()
assert(not profit.hidden and profit.text:match("^%+<140>"), "A rejected variant cannot make the sale ambiguous")
rejected, invalid = nil, 1
ns.RefreshTSM()
assert(not profit.hidden and profit.text:match("^%+<140>"), "An invalid location cannot make the sale ambiguous")
invalid = nil
ns.RefreshTSM()
assert(not panel.hidden and not cost.hidden and profit.hidden, "Two sellable variants share the same name")
links[1], links[2], amount.text = bear, eagle, "2"
ns.RefreshTSM()
assert(not cost.hidden and profit.hidden, "The Eagle vest cannot increase the Bear limit")
amount.text = "1"
tick()
assert(not profit.hidden and profit.text:match("^%+<140>") and manualPrice.text == "12s 0c")
names[variants[eagle]] = bearName
ns.RefreshTSM()
assert(not mark(owned), "Do not guess a variant from a shared display name")
assert(not panel.hidden and not cost.hidden and profit.hidden)
slots[2], links[2] = nil, nil
ns.RefreshTSM()
assert(not mark(owned) and not profit.hidden and profit.text:match("^%+<140>"),
    "An auction with the same name is not a second sellable bag variant")

do
    ns.CloseAuctions()
    local base, exact, changed, reads = "i:8211", false, nil, 0
    function TSM_API.RegisterGroupItemCallback(tag, callback)
        assert(tag == "LastCraftCost" and not changed)
        changed = callback
    end
    function TSM_API.GetGroupPathByItem(item)
        if item == variants[bear] or item == variants[eagle] then return "Armor" end
    end
    function TSM_API.GetGroupItems(path, nested, result)
        assert(path == "Armor" and not nested and not next(result))
        reads = reads + 1
        result[1] = base
        if exact then result[2] = variants[bear] end
        return result
    end
    names[variants[eagle]] = eagleName
    local vest = names[8211]
    local journal = log:GetParent()
    local function newScan(betweenTicks)
        journal.height = 0
        log:Hide()
        if journal.scripts.OnSizeChanged then journal.scripts.OnSizeChanged(journal, 300, 0) end
        if not betweenTicks then tick() end
        log:Show()
        journal.height = 20
    end
    manual:Hide()
    queue:Show()
    title.text, buyout.text, quantity.text = "|cffFFFFFF" .. vest .. "|r", "12s 0c", "1"
    bagItem.text, logItem.text, ownedItem.text = vestRow(vest), vestRow(vest), vestRow(eagleName)
    mine = false
    ns.WatchAuctions()
    tick()
    assert(not panel.hidden and cost.text == "<1000>" and not profit.hidden and profit.text:match("^%+<140>"),
        "The posting queue can show the base name instead of the sellable vest's name")
    assert(mark(bags) == "+" and mark(log) == "+", "Use the sellable Bear link for posting")
    newScan()
    slots[2], links[2] = 8211, eagle
    local location = ItemLocation:CreateEmpty()
    location:SetBagAndSlot(0, 2)
    C_AuctionHouse.PostItem(location, 1, 1, nil, 900)
    slots[2], links[2] = nil, nil
    ns.RefreshTSM()
    assert(mark(bags) == "+" and not mark(log),
        "The first log read can follow the bag update while the posted Eagle is missing from My Auctions")
    newScan()
    tick()
    assert(mark(log) == "+", "A new scan must discard the previous posting request")
    names[8211] = nil
    ns.RefreshTSM()
    assert(panel.hidden and not mark(bags))
    names[8211] = vest
    tick()
    assert(not panel.hidden and mark(bags) == "+", "Retry a missing group name without rebuilding the inventory")
    slots[2], links[2] = 8211, eagle
    ns.RefreshTSM()
    assert(not mark(bags) and not mark(log))
    assert(not panel.hidden and not cost.hidden and not profit.hidden and profit.text:match("^%+<140>"),
        "Two sellable variants share a cost and a queue price but have different market prices")
    editor:Show()
    editTitle.text, input.text, count.text = title.text, "9s 0c", "1"
    tick()
    assert(not panel.hidden and not cost.hidden and not profit.hidden and profit.text:match("^%-<145>"))
    assert(not mark(bags) and not mark(log) and buyout.text == "12s 0c")
    editor:Hide()
    local queued = title.text
    title.text = "-"
    slots[2], links[2] = nil, nil
    ns.RefreshTSM()
    local beforeOwned = mark(log)
    mine = true
    ns.RefreshTSM()
    assert(mark(bags) == "+" and mark(owned) == "-" and not mark(log),
        "After posting the Eagle, its grouped log row must not inherit the remaining Bear's price")
    mine = false
    ns.RefreshTSM()
    local afterSold = mark(log)
    assert(not beforeOwned and not afterSold and mark(bags) == "+" and not mark(owned),
        "A posted Eagle cannot inherit the Bear price before the auction appears or after it sells")
    logItem.text = "|T1333:0|t " .. bronze
    tick()
    open = false
    tick()
    open = true
    logItem.text = vestRow(vest)
    tick()
    assert(not mark(log), "Scrolling and switching windows must preserve the posting history")
    mine = true
    slots[1], links[1] = nil, nil
    ns.RefreshTSM()
    assert(not mark(bags) and mark(owned) == "-" and mark(log) == "-" and panel.hidden,
        "The posting log can still identify a single active variant after the bags empty")
    newScan(true)
    title.text = queued
    slots, links, mine = { 8211, 8211 }, { bear, eagle }, false
    bound = 2
    ns.RefreshTSM()
    assert(mark(bags) == "+" and mark(log) == "+" and profit.text:match("^%+<140>"),
        "A new scan can clear and refill the log between timer ticks")
    bound, rejected = nil, 2
    ns.RefreshTSM()
    assert(mark(bags) == "+", "A rejected variant cannot supply a market price")
    rejected = nil
    ns.RefreshTSM()
    assert(not mark(bags))
    local previous = reads
    newScan()
    exact = true
    changed()
    tick()
    assert(mark(bags) == "-" and mark(log) == "-", "Only the Eagle now uses the base name")
    bagItem.text = vestRow(bearName)
    tick()
    assert(mark(bags) == "+" and reads == previous + 1, "Read a shared group once per inventory")
    slots[3], names[4000] = 4000, vest
    ns.RefreshTSM()
    assert(panel.hidden and not mark(log), "A shared name across different item IDs has no shared cost")
    queue:Hide()
    manual:Show()
    ns.CloseAuctions()
    ns.WatchAuctions()
end
manualTitle.text = bronze
mine, firstLot.itemKey, firstLot.itemLink = false, oldKey, nil
Auctionator, slots, links = nil, { 2841 }, {}
bagItem.text, ownedItem.text = "|T1333:0|t " .. bronze, "|T1333:0|t " .. bronze
ns.RefreshTSM()
open = false
tick()
assert(panel.hidden and not mark(bags) and not mark(log))
open, manual.hidden, queue.hidden, title.text = true, true, false, "-"
tick()
assert(panel.hidden and mark(bags) == "-")
title.text = bronze
tick()
assert(not panel.hidden)
ns.CloseAuctions()
assert(panel.hidden and not mark(bags) and not tick)
TSM_API.GetItemName = nil
ns.WatchAuctions()
assert(not tick and ns.HasTSM(), "A price-only API must not start the UI observer")
