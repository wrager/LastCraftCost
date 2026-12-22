# Auction integrations in WoW Forever

[Events.lua](../LastCraftCost/Events.lua) activates LastCraftCost when Auctionator or TradeSkillMaster provides a pricing API. With neither source, no crafts are recorded and saved costs remain intact. [Settings.lua](../LastCraftCost/Settings.lua) stores the preferred source in `LastCraftCostSettings.priority`. The same preference applies in all three windows.

[Prices.lua](../LastCraftCost/Prices.lua) builds the market key from the game region, realm group and faction. With regional unique names it uses the ruleset. Otherwise it uses the first connected realm in alphabetical order or the normalized realm name. This preserves the 0.2.0 keys in `LastCraftCostDB` even without Auctionator. Neutral auctions have no separate key.

[Selling.lua](../LastCraftCost/Selling.lua) shows the saved cost per item and estimates total profit from the form's buyout and quantity. [Quote.lua](../LastCraftCost/Quote.lua) applies the fee once to that total. Markers use the market price per item. LastCraftCost never starts a search, edits a price, posts an auction or cancels one.

All three interfaces leave public offers unmarked. This includes the player's own offers, other sellers' offers and mixed price rows. Blizzard search results, Auctionator's `CurrentPricesListing` and TradeSkillMaster's `AuctionScrollTable` keep their native indicators.

**Cancellations.** All three windows share pending and confirmed cancellations by auction ID. A failed request restores the active marker. Each request has its own five-second timeout. At that point LastCraftCost checks active auctions again even without a list update. A reply without an ID can resolve only a single outstanding request. A confirmed cancellation stays hidden even if an old row remains on screen. Closing the auction house clears this history.

For links without a color prefix, LastCraftCost passes the full item string to the price source. This preserves the variant. Auctionator can return a base price while item data loads. A successful `ITEM_DATA_LOAD_RESULT` for an item with a saved cost refreshes the visible tooltips and markers together.

## Blizzard

[Blizzard.lua](../LastCraftCost/Blizzard.lua) reads the item, buyout and quantity from the item and commodity forms on the Sell tab. It reads the buyout directly because the form total can include a bid when no buyout is set. Only active rows in the player's Auctions list get markers. The item link supplies the variant when available. Releasing a row or switching to bids clears its marker.

## Auctionator 360

- **Materials.** The price source reads `GetAuctionPriceByItemID` and `GetVendorPriceByItemID`. Vendor coverage depends on previous visits.
- **Selling list.** Read `itemCount` and request the market price by link. Groups share a marker. `SetItemInfo` clears reused buttons and `UpdateGroupHeights` refreshes them. A price can remain in the database after listings disappear.
- **Sale form.** Two columns next to Refresh show the last material cost per item and total profit. Use the unit buyout from `Price:GetAmount()` and the exact count from `Quantity:GetNumber()`, including one. Apply the fee once to the full sale. Empty or zero buyout or quantity hides only the profit row. Bids and market prices do not affect the calculation.
- **Cancelling.** Begin with the preferred source's market estimate. Match `UndercutStatus` to the auction ID in `rowData.id`. The reported minimum unit buyout replaces that auction's estimate even when TradeSkillMaster has priority or nobody undercuts the player. A result without a buyout hides the marker. Rows flagged as cancelled stay clear even after a scan. A new scan or closing the auction house clears scan results.
- **Refresh.** Scan callbacks and a hook on `Database:SetPrice` catch late price updates. Auctionator can learn the localized suffixes from a separate item after the gear has loaded. While both suffix tables are empty, successful item loads trigger a check on the next frame. Once the tables contain data, LastCraftCost refreshes the markers and tooltips together and stops checking.

**Test data.** A bronze bar costs 248c to make. TradeSkillMaster quotes 314c, so two auctions for that bar both show a profit. Auctionator finds a minimum of 240c for the first auction. Only its marker changes to a loss. A scan result without a buyout for the second auction clears its marker.

## TradeSkillMaster

The price source requests `DBMinBuyout` for the current market and `vendorBuy` for reagents through `TSM_API.GetCustomPriceValue`. It skips the alternate market. The core addon alone does not guarantee AuctionDB data. Vendor prices can still be available without auction data. TradeSkillMaster can round the vendor price per unit when a vendor sells bundles. Pricing works independently of auction window support.

[TradeSkillMaster.lua](../LastCraftCost/TradeSkillMaster.lua) uses `TSM_API.IsUIVisible` to detect the auction window. The public API does not expose the selected sale. While the window is visible, LastCraftCost reads the labels and fields used by 4.15.14. The open editor takes precedence over the posting queue. The calculation uses the unit buyout and quantity, including edits before saving. TradeSkillMaster's recipe calculations and posting rules stay in place.

**Manual quantity.** The bag total by item ID can include bound gear and other variants. LastCraftCost counts matching unbound stacks at valid bag locations accepted by `C_AuctionHouse.IsSellItemValid`. Bag updates invalidate the count. The limit is the smaller of the sellable count and 5000. Exceeding it leaves only the unit cost. The calculation does not depend on the Post button. The queue uses its own displayed quantity. Its editor keeps the stack size locked.

**Item matching.** The bag list, auctioning log and My Auctions use different column sets. Their labels contain names and icons. LastCraftCost matches them to bag and active auction links using `TSM_API.ToItemString` and `GetItemName`. If variants of one item share a name, the manual form shows profit only when exactly one variant can be sold from the bags. Otherwise it shows the shared cost.

**Grouped gear.** For posting, LastCraftCost checks `GetGroupPathByItem` and `GetGroupItems`. A variant listed explicitly keeps its own name even when its base item belongs to the same group. Changes to group membership invalidate the stored matches. The queue and editor use the displayed buyout and quantity whenever the name identifies one item ID. A market marker also requires a single matching variant. Its original link supplies the price.

**Logs.** Both logs use the same columns. LastCraftCost identifies posting by the separate quantity and buyout rows in the details panel. The cancellation log always stays clear.

The posting log can keep a group name after an item leaves the bags. LastCraftCost observes the link at posting and remembers variants seen under each name until the log clears or the auction house closes. A posted Eagle vest cannot take the price of a remaining Bear vest before the auction appears or after it sells. The bag list and My Auctions keep their separate estimates.

**My Auctions.** Sold rows and rows awaiting cancellation stay clear. TradeSkillMaster does not expose a row's auction ID. The time column can still show normal time during a cancellation from another window. LastCraftCost compares the variant, visible quantity, buyout and bid. A zero buyout identifies a bid-only lot. A restricted value gives no information.

The owned list can change before TradeSkillMaster redraws its rows. LastCraftCost checks the number of matching active lots and uses the vertical scroll range to detect a stale list when a matching lot is offscreen. Ambiguous rows stay clear until their status is known.

Releasing a row clears its marker immediately. Closing the auction house stops the timer and clears pending cancellations. Changes to TradeSkillMaster's layout can prevent detection. Check the forms, scrolling and switching back to Blizzard in the game after an update.

[Checks](../CHECKS.md) | [Cost per item](Concept.md)

🤖 Generated with GPT 6.3 Astra
