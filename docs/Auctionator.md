# Auction integrations in WoW Forever

[Events.lua](../LastCraftCost/Events.lua) activates LastCraftCost when Auctionator or TradeSkillMaster provides a pricing API. With neither source, no crafts are recorded and saved costs remain intact. [Settings.lua](../LastCraftCost/Settings.lua) stores the preferred source in `LastCraftCostSettings.priority`. The same preference applies in all three windows.

[Prices.lua](../LastCraftCost/Prices.lua) builds the market key from the game region, realm group and faction. With regional unique names it uses the ruleset. Otherwise it uses the first connected realm in alphabetical order or the normalized realm name. This preserves the 0.2.0 keys in `LastCraftCostDB` even without Auctionator. Neutral auctions have no separate key.

[Selling.lua](../LastCraftCost/Selling.lua) shows the saved cost per item and estimates total profit from the form's buyout and quantity. [Quote.lua](../LastCraftCost/Quote.lua) applies the fee once to that total. Markers use the market price per item. They appear on the player's own items and listings only. LastCraftCost never starts a search, edits a price, posts an auction or cancels one.

## Blizzard

[Blizzard.lua](../LastCraftCost/Blizzard.lua) reads the item, buyout and quantity from the item and commodity forms on the Sell tab. It reads the buyout directly because the form total can include a bid when no buyout is set. In the Auctions list, only active auctions get markers. A price row shared with another seller gets no marker.

## Auctionator 360

- **Materials.** The price source reads `GetAuctionPriceByItemID` and `GetVendorPriceByItemID`. Vendor coverage depends on previous visits.
- **Selling list.** Read `itemCount` and request the market price by link. Groups share a marker. `SetItemInfo` clears reused buttons and `UpdateGroupHeights` refreshes them. A price can remain in the database after listings disappear.
- **Sale form.** Two columns next to Refresh show the last material cost per item and total profit. Use the unit buyout from `Price:GetAmount()` and the exact count from `Quantity:GetNumber()`, including one. Apply the fee once to the full sale. Empty or zero buyout or quantity hides only the profit row. Bids and market prices do not affect the calculation.
- **Cancelling.** Begin with the preferred source's market estimate. Match `UndercutStatus` to the auction ID in `rowData.id`. The reported minimum unit buyout replaces that auction's estimate even when TradeSkillMaster has priority or nobody undercuts the player. A result without a buyout hides the marker. A new scan or closing the auction house clears scan results.
- **Refresh.** Scan callbacks and a hook on `Database:SetPrice` catch late price updates.

**Test data.** A bronze bar costs 248c to make. TradeSkillMaster quotes 314c, so two auctions for that bar both show a profit. Auctionator finds a minimum of 240c for the first auction. Only its marker changes to a loss. A scan result without a buyout for the second auction clears its marker.

## TradeSkillMaster

The price source requests `DBMinBuyout` for the current market and `vendorBuy` for reagents through `TSM_API.GetCustomPriceValue`. It skips the alternate market. TradeSkillMaster can round the vendor price per unit when a vendor sells bundles.

[TradeSkillMaster.lua](../LastCraftCost/TradeSkillMaster.lua) uses `TSM_API.IsUIVisible` to detect the auction window. The public API does not expose the selected sale. While the window is visible, LastCraftCost reads the labels and fields used by 4.15.14. The open editor takes precedence over the posting queue. The calculation uses the unit buyout and quantity, including edits before saving. TradeSkillMaster's recipe calculations and posting rules stay in place.

The bag list, auctioning log and My Auctions use different column sets. LastCraftCost checks those columns and matches visible names to the player's bags and active auctions. Unresolved or ambiguous names get no estimate. Sold and pending auction rows get no marker. Changing the layout or hiding identifying columns can prevent detection. Check the forms, scrolling and switching back to Blizzard in the game after a TradeSkillMaster update.

[Checks](../CHECKS.md) | [Cost per item](Concept.md)

🤖 Generated with GPT 6.3 Astra
