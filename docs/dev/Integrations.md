# Auction integrations in WoW Forever

LastCraftCost reads prices and sale forms. It never starts a search, edits a price, posts an auction or cancels one. All three interfaces leave public offers unmarked, including the player's own offers and mixed price rows.

## Architecture

The [TOC](../../LastCraftCost/LastCraftCost.toc) starts the addon only on WoW Forever. It loads 16 modules in four layers.

1. **Data access.** [Guard.lua](../../LastCraftCost/Core/Guard.lua) validates readable values and item links. [Variants.lua](../../LastCraftCost/Core/Mainline/Variants.lua) identifies matching copies. [Market.lua](../../LastCraftCost/Core/Forever/Market.lua) selects the market. [Store.lua](../../LastCraftCost/Core/Store.lua) keeps the latest craft per market and item. [Prices.lua](../../LastCraftCost/Core/Prices.lua) queries the pricing addons.
2. **Estimates.** [Crafts.lua](../../LastCraftCost/Core/Mainline/Crafts.lua) records the material cost per item after a successful craft. [Quote.lua](../../LastCraftCost/Core/Quote.lua) calculates the break-even price and applies the 5% fee once to the entire sale.
3. **Presentation.** [Locale.lua](../../LastCraftCost/Core/Locale.lua) supplies labels, percentages and dates. [Widgets.lua](../../LastCraftCost/UI/Widgets.lua) displays costs and profits on sale forms. Markers use market prices per item. [Tooltips.lua](../../LastCraftCost/UI/Mainline/Tooltips.lua) shows cost, profit, fee and auction price for one item and matching copies in the bags.
4. **Integration.** [Events.lua](../../LastCraftCost/UI/Events.lua) connects the three auction adapters, routes craft events and combines refresh requests for the next frame. [Settings.lua](../../LastCraftCost/UI/Settings.lua) registers preferences at login.

## Saved estimates and prices

Without a compatible price source, the **Preferred price source** tooltip in settings shows the inactive status. LastCraftCost leaves `LastCraftCostDB` untouched. Once a source becomes available, the addon enables recording and tooltips.

New stores use `LastCraftCostDB.version = 1`. The key `LastCraftCostDB[market][itemID]` holds a positive unit `cost` in copper and optional `date`, `crafter` and `crafterClass` fields. Opening a market removes incomplete or invalid 0.2.0 entries and drops the obsolete `complete` flag from valid entries. A successful craft with an unknown material cost removes the previous estimate for its output.

Market keys combine region, realm group and faction. With regional unique names and the game rules API, the ruleset replaces the realm group. Otherwise the first connected realm in alphabetical order or the normalized realm name supplies the group. This preserves the 0.2.0 keys even without Auctionator. Neutral auctions share the same key.

`LastCraftCostSettings.priority` defaults to `Auctionator`. For each reagent LastCraftCost takes the cheaper available auction or vendor price from the preferred source. Finished items use auction prices. The other source fills gaps. Changing priority leaves recorded costs intact.

`LastCraftCostSettings.shiftDetails` defaults to `true`. Only the expanded tooltip queries the auction price and counts bag copies. Disabling the setting hides the hint and prevents expansion. Sale forms and markers remain active.

For links with no color or a color name that Auctionator cannot parse, LastCraftCost passes the full item string to the price source. This preserves the variant. Auctionator can return a base price while item data loads. A successful `ITEM_DATA_LOAD_RESULT` for an item with a saved cost refreshes the visible tooltips and markers together.

## Adapter failures and recovery

`SafeCallAdapter` uses `pcall` as a circuit breaker. On error it records the failure by adapter name, calls the adapter's close method if present and skips subsequent calls. The **Preferred price source** tooltip says that auction window estimates were paused after an interface error. It asks the player to reload the UI after updating addons. Recording, tooltip updates and the other adapters continue to work. Reloading the UI resets all failures.

`LastCraftCostSettings.tsmUI` defaults to `true`. The TradeSkillMaster timer runs every 0.15 seconds while the auction house is open and the adapter is available. Closing the auction house, disabling the panel and markers or a TradeSkillMaster adapter failure stops this timer. Toggling **Show in TradeSkillMaster auction window** resets only the TradeSkillMaster failure. Enabling it with the auction house open retries the adapter immediately. The setting has no effect on pricing.

## Blizzard

[Blizzard.lua](../../LastCraftCost/UI/ModernAH/Blizzard.lua) reads the item, buyout and quantity from the item and commodity forms on the Sell tab. It reads the buyout directly because the form total can include a bid when no buyout is set. Combat lockdown defers creation of new anchors.

## Auctionator 360

[Auctionator.lua](../../LastCraftCost/UI/ModernAH/Auctionator.lua) watches the Selling and Cancelling tabs. Database callbacks and a hook on `Database:SetPrice` catch late price updates.

On Forever, Auctionator 360 builds its list of localized gear suffixes when sample item `10259` loads. Until then a vest can show the base price. Building the list does not trigger a price database update. LastCraftCost waits for the same item with `ContinueOnItemLoad` and refreshes open tooltips and markers on the next frame. If the subscription fails, the adapter remains active and prices refresh on the next regular update. If Auctionator changes the sample in `Data_Forever/Suffixes.lua`, check this subscription and [the installed addon test](../../tests/installed.lua).

**Test data.** A vest costs 1000c to craft. At the base price of 900c the tooltip shows a 145c loss. When the suffixes load, the Bear vest at 1200c shows a 140c profit without reopening the tooltip. The Eagle vest stays at a 145c loss.

- **Materials.** The price source reads `GetAuctionPriceByItemID` and `GetVendorPriceByItemID`. Vendor coverage depends on previous visits.
- **Selling list.** Eligible buttons with a positive `itemCount` use the item link for pricing. `SetItemInfo` clears reused buttons and `UpdateGroupHeights` refreshes them.
- **Sale form.** The header beside Refresh shows cost and profit per item and for the selected quantity. The percentage uses total profit and material cost. The inputs are the unit buyout from `Price:GetAmount()` and the count from `Quantity:GetNumber()`. Clearing either hides profit and percentage. Clearing the quantity also hides total cost.
- **Cancelling.** Each row starts with the preferred source's estimate. The minimum unit buyout from `UndercutStatus` overrides it for the matching `rowData.id`, even when nobody undercuts the player. A missing buyout or a row flagged as cancelled hides the marker. A new scan or closing the auction house clears scan results.

**Test data.** A bronze bar costs 248c to make. TradeSkillMaster quotes 314c, so two auctions for that bar both show a profit. Auctionator finds a minimum of 240c for the first auction. Only its marker changes to a loss. A scan result without a buyout for the second auction clears its marker.

## TradeSkillMaster 4.15.15

The price source requests `DBMinBuyout` for the current market and `vendorBuy` for reagents through `TSM_API.GetCustomPriceValue`. It skips the alternate market. Vendor prices can remain available without auction data. TradeSkillMaster can round the vendor price per unit when a vendor sells bundles.

[TradeSkillMaster.lua](../../LastCraftCost/UI/TradeSkillMaster.lua) checks `TSM_API.IsUIVisible` before reading visible frames. The adapter recognizes three forms by their labels and input fields. The queue editor takes precedence over posting details. Buyout and quantity must occupy separate rows, which excludes the single-row cancellation panel.

| Form | Quantity used for profit |
| --- | --- |
| `ShoppingPostDialogPriceView` | Entered quantity up to 5000 and within the sellable count of every matching item key |
| `AuctioningPostDetails` | Displayed queue quantity |
| `AuctioningEditDialog` | Locked stack size with the edited buyout |

[TradeSkillMasterBags.lua](../../LastCraftCost/UI/TradeSkillMasterBags.lua) matches colored names to unbound bag items through `TSM_API.ToItemString` and `GetItemName`. It sums sellable copies with the same confirmed key. A failed conversion keeps variants separate. Only locations accepted by `C_AuctionHouse.IsSellItemValid` contribute to the count or marker. When the same name matches several sellable keys of one item, the manual form uses the smallest available count. The queue and editor can use the displayed quantity as long as the item ID is clear.

For grouped gear, `GetGroupPathByItem` and `GetGroupItems` identify the posting name. An explicitly listed variant keeps its own name. Items grouped by level or base item use the base name.

Only `AuctioningBagScrollTable` rows use icons to distinguish items with the same name. All matching names must have known icons and the row icon must identify one item ID. The marker requires one sellable key. All sellable variants of that key must have a quote with the same sign. Hiding a row clears its marker. Bag updates and group membership changes invalidate cached matches.

[Checks](CHECKS.md) | [Roadmap](tasks.md) | [Cost per item](../Concept.md)

🤖 Generated with GPT 6.3 Astra and Gemini 4 Carbon (High)
