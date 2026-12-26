local _, ns = ...
assert(Auctionator.DatabaseMixin and Auctionator.Database == Auctionator.DatabaseMixin, "Lost the installed price database")
Auctionator.Groups = { CallbackRegistry = { TriggerEvent = function() end } }
ITEM_LEVEL = "Item Level %d"
loadInstalled("Auctionator/Source/Groups/BagCache.lua")
loadInstalled("Auctionator/Source/Groups/Utilities.lua")

local cache = AuctionatorBagCacheMixin
local link = "|cnIQ2:|Hitem:2847::::::::32:1490:::::::::|h[Copper Shortsword]|h|r"
C_TooltipInfo = { GetHyperlink = function(itemLink)
    assert(itemLink == link)
    return { lines = { { leftText = "Item Level 11" } } }
end }
local class = select(6, C_Item.GetItemInfoInstant(link))
assert(class and Auctionator.Utilities.IsEquipment(class), "Auctionator must price the sword as equipment")
local function entry()
    return {
        key = "sword", itemID = 2847, itemName = "Copper Shortsword", itemLink = link,
        itemCount = 1, itemLevel = Auctionator.Groups.Utilities.ExtractItemLevel(link),
        quality = 2, auctionable = true, location = {},
    }
end
cache:PostUpdate({ entry(), entry() })
local info = cache:GetByKey("sword")
assert(info.itemCount == 2 and #info.locations == 2)
first:SetItemInfo(info)
form.itemInfo = Auctionator.Groups.Utilities.ToPostingItem(info)
assert(form.itemInfo.location == info.locations[1] and form.itemInfo.count == 2)
assert(form.itemInfo.itemLevel == 11)
ns.SaveRecord(2847, 1450, "vendor")
Auctionator.Database:SetPrice("2847", 2000)
AuctionatorSellingFrame = tab
ns.WatchSelling()
form:UpdateSalesPrice(1450)
local arrow = assert(first.textures[1])
assert(not arrow.hidden and arrow.coords[3] == 1 and arrow.color[2] == 1 and first.labels[1].hidden)
local labels = form.TitleArea.labels
assert(labels[1].text == ns.Text.sourceVendor and labels[4].text == ns.WithUnit("-<73>", 1))
assert(labels[7].text == ns.FormatPercent(-73, 1450) .. " " .. ns.InlineMarker("-"))
form.Price:input("SilverBox", 2000)
assert(labels[4].text == ns.WithUnit("+<450>", 1))
assert(ns.AuctionPrice(2847, link) == 2000)
Auctionator.Database:SetPrice("2847", 1200)
assert(arrow.coords[3] == 0, "The bag marker must follow installed database updates")
form.Quantity:input(2)
assert(labels[2].text == ns.WithUnit("<1450>", 1) and #form.Price.labels == 0)
assert(labels[4].text == ns.WithUnit("+<450>", 1))
assert(labels[5].text == ns.WithUnit("<2900>", 2) and labels[6].text == ns.WithUnit("+<900>", 2))
assert(labels[7].text == ns.FormatPercent(900, 2900) .. " " .. ns.InlineMarker("+"))
for _, index in ipairs({ 4, 6, 7 }) do
    assert(table.concat(labels[index].color, ",") == "1,1,1")
end
