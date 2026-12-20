# Auctionator 360 integration

- **Market.** [Events.lua](../LastCraftCost/Events.lua) combines the region with Auctionator's connected realm key. In Forever this key includes faction. It does not identify neutral auctions.
- **Materials.** [Quote.lua](../LastCraftCost/Quote.lua) reads `GetAuctionPriceByItemID` and `GetVendorPriceByItemID`. Vendor coverage depends on previous visits.
- **Selling list.** [Selling.lua](../LastCraftCost/Selling.lua) reads `itemCount` and the auction price by link. Groups share a marker. `SetItemInfo` clears reused buttons and `UpdateGroupHeights` refreshes them. A price can remain in the database after listings disappear.
- **Sale form.** Two columns next to Refresh show the last material cost per item and total profit. Use the unit buyout from `Price:GetAmount()` and the exact count from `Quantity:GetNumber()`, including one. Apply the fee once to the full sale. Empty or zero buyout or quantity hides only the profit row. Bids and market prices do not affect the calculation.
- **Cancelling.** Read the item from `rowData.itemKey.itemID` and use the last market price by link or item ID. Match `UndercutStatus` to the auction ID in `rowData.id`. Use the reported unit minimum even if no one undercut the player. A result without a buyout hides the marker. Reset on a new scan or when the auction house closes.
- **Refresh.** Scan callbacks and a hook on `Database:SetPrice` catch late price updates. LastCraftCost never starts a search, edits a price or posts an auction.

[Checks](../CHECKS.md) | [Cost per item](Concept.md)

🤖 Generated with GPT 6.3 Astra
