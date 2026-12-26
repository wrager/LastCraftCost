# Auction integrations in WoW Forever

LastCost observes purchases and reads prices and sale forms. It never starts a search, edits a price, posts an auction or cancels one. All three interfaces leave public offers unmarked, including the player's own offers and mixed price rows.

## Architecture

The [TOC](../../LastCost/LastCost.toc) starts the addon only on WoW Forever. It loads 18 modules in four layers.

1. **Data access.** [Guard.lua](../../LastCost/Core/Guard.lua) validates readable values and item links. [Variants.lua](../../LastCost/Core/Mainline/Variants.lua) identifies matching copies. [Market.lua](../../LastCost/Core/Forever/Market.lua) selects the market. [Store.lua](../../LastCost/Core/Store.lua) keeps the last acquisition per market and base item ID. [Prices.lua](../../LastCost/Core/Prices.lua) queries the pricing addons.
2. **Acquisition and estimates.** [Crafts.lua](../../LastCost/Core/Mainline/Crafts.lua) records craft costs. [Merchant.lua](../../LastCost/Core/Mainline/Merchant.lua) confirms vendor purchases. [Purchases.lua](../../LastCost/Core/ModernAH/Purchases.lua) confirms auction buyouts. [Quote.lua](../../LastCost/Core/Quote.lua) calculates the break-even price and applies the 5% fee once to the entire sale.
3. **Presentation.** [Locale.lua](../../LastCost/Core/Locale.lua) supplies labels, percentages and dates. [Widgets.lua](../../LastCost/UI/Widgets.lua) renders sale calculations and market markers. [Tooltips.lua](../../LastCost/UI/Mainline/Tooltips.lua) shows cost and profit for one item and matching copies in the bags. Profit amounts are white. The last profit line ends with one marker for the total when shown.
4. **Integration.** [Events.lua](../../LastCost/UI/Events.lua) routes craft and purchase events and combines refresh requests for the next frame. [Settings.lua](../../LastCost/UI/Settings.lua) registers preferences at login. [Blizzard.lua](../../LastCost/UI/ModernAH/Blizzard.lua), [Auctionator.lua](../../LastCost/UI/ModernAH/Auctionator.lua) and [TradeSkillMaster.lua](../../LastCost/UI/TradeSkillMaster.lua) connect the auction windows. [TradeSkillMasterBags.lua](../../LastCost/UI/TradeSkillMasterBags.lua) matches bag items to TradeSkillMaster rows.

## Saved estimates and prices

At login, `Events.lua` initializes the store and attaches craft, merchant, auction purchase and tooltip hooks even without a pricing addon. Entering the world opens the market and queues a refresh. Vendor and auction records, saved tooltips and the Blizzard Sell tab calculation work in standalone mode. The **Preferred price source** tooltip explains which features need a pricing addon. Loading one enables craft pricing and market quotes and connects its auction window integration when available.

New stores use `LastCostDB.version = 1`. Each record at `LastCostDB[market][itemID]` holds a positive unit `cost` in copper, a `source` of `craft`, `vendor` or `auction`, and optional `date`, `player` and `class` fields.

`OpenMarket` removes incomplete or invalid records. It defaults missing or unknown sources to `"craft"`. It uses `crafter` and `crafterClass` when `player` and `class` are missing or invalid. It removes `complete`, `crafter` and `crafterClass` and retains other fields on valid records. A successful craft with a pricing addon can replace or clear a record from any source. Without a pricing addon, crafts preserve saved records.

Market keys combine region, realm group and faction. With regional unique names and the game rules API, the ruleset replaces the realm group. Otherwise the first connected realm in alphabetical order or the normalized realm name supplies the group. This preserves the 0.2.0 keys even without Auctionator. Neutral auctions share the same key.

`LastCostSettings.priority` defaults to `Auctionator`. For each reagent LastCost takes the cheaper available auction or vendor price from the preferred source. Finished items use auction prices. The other source fills gaps. Changing priority leaves recorded costs intact.

`LastCostSettings.shiftDetails` defaults to `true`. Only the expanded tooltip queries the auction price and counts bag copies. Disabling the setting hides the hint and prevents expansion. Sale forms and markers remain active.

For links with no color or a color name that Auctionator cannot parse, LastCost passes the full item string to the price source. This preserves the variant. Auctionator can return a base price while item data loads. A successful `ITEM_DATA_LOAD_RESULT` for an item with a saved cost refreshes the visible tooltips and markers together.

## Purchase confirmation

**Vendor purchases.** `Merchant.lua` hooks `BuyMerchantItem` and queues valid gold-only purchases by item ID. It rounds the bundle price divided by `stackCount` up to whole copper. On `BAG_UPDATE_DELAYED`, it checks for the expected increase over the bag count at purchase time. Each confirmed entry advances that count and saves a `vendor` record. Entries expire after five seconds. The `BuybackItem` hook discards the queue for that item ID so a buyback cannot confirm a pending purchase.

**Commodities.** `Purchases.lua` captures the requested quantity and price tiers in `quoteAttempt` on `StartCommoditiesPurchase`. It subtracts `numOwnerItems` and sorts tiers by price. `COMMODITY_PRICE_UPDATED` matches the server total to a window of the requested quantity within those tiers. The matching window's highest unit price becomes the cost. If no window matches, it uses the greater of the server unit price and the rounded-up average from the server total.

`ConfirmCommoditiesPurchase` moves the priced attempt to `confirmedCommodity` when the item and quantity match. A quote or confirmation is current for ten seconds from its own start. `CancelCommoditiesPurchase` and `COMMODITY_PRICE_UNAVAILABLE` clear only `quoteAttempt`. This lets a submitted purchase survive the confirmation dialog closing. `COMMODITY_PURCHASE_SUCCEEDED` saves a current confirmed purchase as `auction`. Failure or closing the auction house clears both states.

**Item buyouts.** Item search results and the Bids tab populate an index by `auctionID`. The `PlaceBid` hook falls back to `GetAuctionInfoByID`. It queues a buyout when the amount reaches a positive `buyoutAmount`. It stores that unit amount even for a grouped row. A matching `AUCTION_HOUSE_PURCHASE_COMPLETED` or an `AuctionWon` notification confirms the pending buyout within ten seconds. `BidPlaced`, auction errors, UI errors and auction house closure clear it. Closure also resets the index.

**Example from tests.** An item search row has a quantity of 12 and a `buyoutAmount` of 600c. After the matching completion event, LastCost saves 600c per item.

## Adapter failures and recovery

`SafeCallAdapter` uses `pcall` as a circuit breaker. On error it records the failure by adapter name, calls the adapter's close method if present and skips subsequent calls. The **Preferred price source** tooltip says that auction window estimates were paused after an interface error. It asks the player to reload the UI after updating addons. Recording, tooltip updates and the other adapters continue to work. Reloading the UI resets all failures.

`LastCostSettings.tsmUI` defaults to `true`. The TradeSkillMaster timer runs every 0.15 seconds while the auction house is open and the adapter is available. Closing the auction house, disabling the panel and markers or a TradeSkillMaster adapter failure stops this timer. Toggling **Show in TradeSkillMaster auction window** resets only the TradeSkillMaster failure. Enabling it with the auction house open retries the adapter immediately. The setting has no effect on pricing.

## Blizzard

[Blizzard.lua](../../LastCost/UI/ModernAH/Blizzard.lua) reads the item, buyout and quantity from the item and commodity forms on the Sell tab. It reads the buyout directly because the form total can include a bid when no buyout is set. Combat lockdown defers creation of new anchors.

## Auctionator 361

[Auctionator.lua](../../LastCost/UI/ModernAH/Auctionator.lua) watches the Selling and Cancelling tabs. Database callbacks and a hook on `Database:SetPrice` catch late price updates.

On Forever, Auctionator 361 builds its list of localized gear suffixes when sample item `10259` loads. Until then a vest can show the base price. Building the list does not trigger a price database update. LastCost waits for the same item with `ContinueOnItemLoad` and refreshes open tooltips and markers on the next frame. If the subscription fails, the adapter remains active and prices refresh on the next regular update. If Auctionator changes the sample in `Data_Forever/Suffixes.lua`, check this subscription and [the installed addon test](../../tests/installed.lua).

**Test data.** A vest costs 1000c to craft. At the base price of 900c the tooltip shows a 145c loss. When the suffixes load, the Bear vest at 1200c shows a 140c profit without reopening the tooltip. The Eagle vest stays at a 145c loss.

- **Materials.** The price source reads `GetAuctionPriceByItemID` and `GetVendorPriceByItemID`. Vendor coverage depends on previous visits.
- **Selling list.** Eligible buttons with a positive `itemCount` use the item link for pricing. `SetItemInfo` clears reused buttons and `UpdateGroupHeights` refreshes them.
- **Sale form.** The header beside Refresh shows cost and profit per item and for the selected quantity. The percentage uses total profit and material cost. The inputs are the unit buyout from `Price:GetAmount()` and the count from `Quantity:GetNumber()`. Clearing either hides profit and percentage. Clearing the quantity also hides total cost.
- **Cancelling.** Each row starts with the preferred source's estimate. The minimum unit buyout from `UndercutStatus` overrides it for the matching `rowData.id`, even when nobody undercuts the player. A missing buyout or a row flagged as cancelled hides the marker. A new scan or closing the auction house clears scan results.

**Test data.** A bronze bar costs 248c to make. TradeSkillMaster quotes 314c, so two auctions for that bar both show a profit. Auctionator finds a minimum of 240c for the first auction. Only its marker changes to a loss. A scan result without a buyout for the second auction clears its marker.

## TradeSkillMaster 4.15.15

The price source requests `DBMinBuyout` for the current market and `vendorBuy` for reagents through `TSM_API.GetCustomPriceValue`. It skips the alternate market. Vendor prices can remain available without auction data. TradeSkillMaster can round the vendor price per unit when a vendor sells bundles.

[TradeSkillMaster.lua](../../LastCost/UI/TradeSkillMaster.lua) checks `TSM_API.IsUIVisible` before reading visible frames. The adapter recognizes three forms by their labels and input fields. The queue editor takes precedence over posting details. Buyout and quantity must occupy separate rows, which excludes the single-row cancellation panel.

| Form | Quantity used for profit |
| --- | --- |
| `ShoppingPostDialogPriceView` | Entered quantity up to 5000 and within the sellable count of every matching item key |
| `AuctioningPostDetails` | Displayed queue quantity |
| `AuctioningEditDialog` | Locked stack size with the edited buyout |

[TradeSkillMasterBags.lua](../../LastCost/UI/TradeSkillMasterBags.lua) matches colored names to unbound bag items through `TSM_API.ToItemString` and `GetItemName`. It sums sellable copies with the same confirmed key. A failed conversion keeps variants separate. Only locations accepted by `C_AuctionHouse.IsSellItemValid` contribute to the count or marker. When the same name matches several sellable keys of one item, the manual form uses the smallest available count. The queue and editor can use the displayed quantity as long as the item ID is clear.

For grouped gear, `GetGroupPathByItem` and `GetGroupItems` identify the posting name. An explicitly listed variant keeps its own name. Items grouped by level or base item use the base name.

Only `AuctioningBagScrollTable` rows use icons to distinguish items with the same name. All matching names must have known icons and the row icon must identify one item ID. The marker requires one sellable key. All sellable variants of that key must have a quote with the same sign. Hiding a row clears its marker. Bag updates and group membership changes invalidate cached matches.

[Checks](CHECKS.md) | [Roadmap](tasks.md) | [Cost per item](../Concept.md)

🤖 Generated with GPT 6.3 Astra and Gemini 4 Carbon (High) and GPT 6.2 Sol
