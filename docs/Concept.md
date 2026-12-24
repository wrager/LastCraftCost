# How costs and profit are calculated

Characters on the same account and market share the last recorded cost for each item. Even older copies use that cost. A failed or cancelled craft leaves the previous estimate intact.

With both Auctionator and TradeSkillMaster disabled, LastCraftCost records no crafts and shows no estimates. Enable either addon again to see saved costs on the same market.

## Choosing prices

Open **Options > AddOns > LastCraftCost** and choose a **Preferred price source**. The account-wide default is Auctionator.

For each reagent, LastCraftCost uses the cheaper of the auction and vendor prices from the preferred addon. If only one price is available, it uses that price. It checks the other addon only if the first has neither price.

**Test data.** Auctionator knows only an auction price of 100c for a reagent. TradeSkillMaster reports 60c at auction and 80c from a vendor. With Auctionator first, the reagent costs 100c. With TradeSkillMaster first, it costs 60c. The choice starts over for each reagent.

Prices can be old. TradeSkillMaster needs AuctionDB data for your market to quote auction prices. Changing the source updates market estimates and affects future crafts. It leaves saved costs intact.

## Recording a craft

LastCraftCost remembers your reagent choices when you start a batch. It checks prices each time a craft succeeds.

1. LastCraftCost adds up the prices of the reagents in the recipe, including materials you already own. It uses the market or vendor price even for reagents you crafted yourself.
2. It divides the total by the midpoint of the recipe's output range and rounds up to whole copper. Bonus output does not affect the cost.
3. The new unit cost replaces the previous estimate. If the output quantity, a required ingredient or a reagent price is unknown, LastCraftCost deletes the previous estimate for that item. It also clears the estimate if the game supplies a list of selected reagents but blocks access to it. A later scan cannot restore the cost. Craft the item again when the materials and their prices are available.

## Profit and break-even

The sale form uses your buyout per item and the selected quantity. You can try a price even if neither addon has a market price. Clearing the price or quantity hides the profit and leaves the unit cost visible.

Auctionator also shows total cost, unit profit and a separate percentage for the entire sale. The percentage uses total profit divided by total material cost. It can differ slightly from the percentage for a single item because the fee rounds once per sale.

Manual posting in TradeSkillMaster counts sellable copies it identifies as the same item. If those copies have conflicting market signs, the bag marker disappears. You can still see the profit at your own buyout.

LastCraftCost applies the 5% fee once to the entire sale. It rounds the proceeds down to whole copper and subtracts the material cost for all items sold. Deposits and postage are excluded. The fixed fee can make estimates inaccurate at neutral auction houses.

The break-even price is the lowest buyout that covers the cost of one item. Divide the unit cost by 0.95 and round up to whole copper.

**Test data.** Copper worth 2s 20c and tin worth 2s 75c make two Bronze Bars. Dividing 4s 95c by two and rounding up gives 2s 48c per bar. The break-even price is 2s 62c. At 3s 14c each, one bar earns 50c, 14 bars earn 7s 4c and 28 bars earn 14s 8c. Multiplying the single bar's profit by 14 would miss 4c because of rounding.

## Reading item tooltips

The tooltip shows unit cost and counts full 24-hour periods since the craft. **Details on Shift** is on by default. Turning it off removes the hint and leaves the same cost and age visible even while holding Shift.

Hold **Shift** to see the local date and time and the crafter's name in their class color. If the class is unknown, the name appears in white. The first row shows the cost per item and the total cost for matching copies in your bags. Totals appear for two or more copies. They exclude equipped items, bank storage and mail.

LastCraftCost checks the preferred addon's auction price first. If that price is missing, it checks the other addon. With a price available, the next rows show profit, fee and auction price. The percentage is profit on one item divided by its material cost. Each bag total assumes a single sale of all matching copies.

Gear variants share the saved cost but may have different market prices. LastCraftCost requests the variant's price when it has an item link. A price source may supply a general price. Matching gear has the same suffix, gems, enchantment, bonuses and relevant level and stat modifiers. If the quantity or variant is unclear, the tooltip omits the bag total.

**Test data.** Each vest cost 1000c. A Bear vest priced at 1200c earns 140c after the fee. Hovering over either of two Bear vests shows 280c for both. An Eagle vest priced at 900c loses 145c and counts separately.

## Reading market markers

Markers in Auctionator's **Selling** tab and TradeSkillMaster's bag list use the market price per item. A green up-arrow means profit, a red down-arrow means loss and a gray `=` means break-even. Changing your buyout affects only the sale form. Without a market price, the marker and tooltip profit lines disappear. Public listings stay unmarked.

On Auctionator's **Cancelling** tab, an undercut scan replaces the market price for each checked auction with the lowest unit buyout it finds. This also applies when you prefer TradeSkillMaster. If the scan finds no buyout, the marker disappears. Starting another scan or closing the auction house clears the results.

Clear **Show in TradeSkillMaster auction window** to hide the sale panel and bag markers there. This leaves your price preference and saved costs unchanged.
