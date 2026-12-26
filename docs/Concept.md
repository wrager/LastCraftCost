# How costs and profit are calculated

LastCost keeps one acquisition record per market and base item ID. Crafts, vendor purchases and auction buyouts all write to the same record. Characters on the same account and market share it. Older copies and gear variants use the same saved cost.

Vendor and auction purchases, saved costs in tooltips and the Blizzard Sell tab calculation work on their own. Enable Auctionator or TradeSkillMaster for craft costs, market profit estimates and market markers.

## Choosing prices

Open **Options > AddOns > LastCost** and choose a **Preferred price source**. The account-wide default is Auctionator.

For each reagent, LastCost uses the cheaper of the auction and vendor prices from the preferred addon. If only one price is available, it uses that price. It checks the other addon only if the first has neither price.

**Test data.** Auctionator knows only an auction price of 100c for a reagent. TradeSkillMaster reports 60c at auction and 80c from a vendor. With Auctionator first, the reagent costs 100c. With TradeSkillMaster first, it costs 60c. The choice starts over for each reagent.

Prices can be old. TradeSkillMaster needs AuctionDB data for your market to quote auction prices. Changing the source updates market estimates and affects future crafts. It leaves saved costs intact.

## Recording acquisition costs

### Crafting

The source is `craft`. Craft recording requires an enabled pricing addon. With both pricing addons disabled, crafts leave saved records untouched. Failed and cancelled crafts also leave saved records intact.

1. LastCost remembers your selected reagents when you start a batch. Each time a craft succeeds, it adds up the current reagent prices. This includes materials you already own or made yourself.
2. It divides the total by the midpoint of the recipe's output range and rounds up to whole copper. Bonus output does not affect the cost.
3. The new unit cost replaces the previous record from any source. A successful craft clears that record if LastCost cannot read the output count, a required reagent price or the selected reagents. A later scan cannot restore the cost. Craft the item again when its materials and prices are available.

### Vendor purchases

The source is `vendor`. LastCost records purchases paid entirely in gold once the items arrive in your bags. It divides the bundle price by the number of items in one bundle, called `stackCount`, and rounds up to whole copper. Free items, items that cost currency or require a trade and purchases from the buyback tab leave previous records intact.

**Example from tests.** A vendor sells four items for 101c. After all four arrive, LastCost saves a cost of 26c per item.

### Auction buyouts

The source is `auction`. LastCost records confirmed instant buyouts. For a single item or a grouped item listing, it saves the single-item `buyoutAmount`. A bid below buyout leaves the saved cost intact.

For a batch of commodities, LastCost saves the highest price tier included in the purchase. If listings change and no matching set of tiers explains the server total, it uses the higher of the server's unit price and the average rounded up from the server total.

## Profit and break-even

The sale form uses your buyout per item and the selected quantity. You can try a price even if neither addon has a market price. Clearing the price or quantity hides the profit and leaves the unit cost visible.

Blizzard, Auctionator Selling and TradeSkillMaster show profit in white with a single marker at the end of the profit row. Auctionator also shows total cost, unit profit and a separate percentage for the entire sale. The percentage uses total profit divided by total acquisition cost. It can differ slightly from the percentage for a single item because the fee rounds once per sale. The marker follows the percentage and reflects the total profit.

Manual posting in TradeSkillMaster counts sellable copies it identifies as the same item. If those copies have conflicting market signs, the bag marker disappears. You can still see the profit at your own buyout.

LastCost applies the 5% fee once to the entire sale. It rounds the proceeds down to whole copper and subtracts the acquisition cost for all items sold. Deposits and postage are excluded. The fixed fee can make estimates inaccurate at neutral auction houses.

The break-even price is the lowest buyout that covers the cost of one item. Divide the unit cost by 0.95 and round up to whole copper.

**Test data.** Copper worth 2s 20c and tin worth 2s 75c make two Bronze Bars. Dividing 4s 95c by two and rounding up gives 2s 48c per bar. The break-even price is 2s 62c. At 3s 14c each, one bar earns 50c, 14 bars earn 7s 4c and 28 bars earn 14s 8c. Multiplying the single bar's profit by 14 would miss 4c because of rounding.

## Reading item tooltips

The compact row starts with `LastCost: Crafted`, `LastCost: Vendor buy` or `LastCost: Auction buy`. It shows the character's first name in their class color, the age in parentheses and the unit cost. Age counts full 24-hour periods since the craft or purchase. **Details on Shift** is on by default. Turning it off hides the hint and keeps the compact row visible while holding Shift.

Hold **Shift** to see the cost per item and the total cost for matching copies in your bags. Totals appear for two or more copies. They exclude equipped items, bank storage and mail. The next row shows the full character name on the left and the local date and time on the right. The name appears in white if the class is unknown.

LastCost checks the preferred addon's auction price first. If that price is missing, it checks the other addon. With a quote available, the final row shows white profit amounts after the auction fee. The percentage is profit on one item divided by its unit cost. One green up-arrow, red down-arrow or gray `=` closes the row. The marker reflects the bag total when shown. Each bag total assumes one sale of all matching copies.

Gear variants share the saved cost by base `itemID`. LastCost uses the variant link for market quotes and bag counts when available. A price source may supply a general price. Matching gear has the same suffix, gems, enchantment, bonuses and relevant level and stat modifiers. If the quantity or variant is unclear, the tooltip omits the bag total.

**Test data.** Each vest cost 1000c. A Bear vest priced at 1200c earns 140c after the fee. Hovering over either of two Bear vests shows 280c for both. An Eagle vest priced at 900c loses 145c and counts separately.

## Reading market markers

Markers in Auctionator's **Selling** tab and TradeSkillMaster's bag list use the market price per item. A green up-arrow means profit, a red down-arrow means loss and a gray `=` means break-even. Changing your buyout affects only the sale form. Without a market price, the market marker and tooltip profit row are hidden. Public listings stay unmarked.

On Auctionator's **Cancelling** tab, an undercut scan replaces the market price for each checked auction with the lowest unit buyout it finds. This also applies when you prefer TradeSkillMaster. If the scan finds no buyout, the marker disappears. Starting another scan or closing the auction house clears the results.

Clear **Show in TradeSkillMaster auction window** to hide the sale panel and bag markers there. This leaves your price preference and saved costs unchanged.
