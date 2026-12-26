# LastCost

LastCost tracks the last acquisition cost of each item on your market in WoW Forever 1.60.1. It records crafts, vendor purchases paid entirely in gold and instant auction buyouts. It estimates your profit after the 5% auction fee.

## Setup

Copy the `LastCost` folder into `_forever_\Interface\AddOns` and restart WoW.

- **Standalone mode.** Vendor and auction purchases, saved costs in item tooltips and profit at your entered buyout on Blizzard's **Sell** tab work without either pricing addon.
- **Full mode.** Enable **Auctionator** or **TradeSkillMaster** to record craft costs, see market profit estimates on **Shift** and add market markers to supported sale lists.

Open **Options > AddOns > LastCost**. **Preferred price source** defaults to Auctionator. If a price is missing, LastCost checks the other addon. Hover over the setting to check price source availability and see if an auction window paused estimates after an error.

Clear **Show in TradeSkillMaster auction window** to hide estimates and markers there. You can still use TradeSkillMaster prices.

**Details on Shift** is on by default. Clear it to hide both the Shift hint and the extra tooltip lines. The compact cost row stays visible.

## Item tooltips

The compact row starts with `LastCost: Crafted`, `LastCost: Vendor buy` or `LastCost: Auction buy`. It shows the character's first name in their class color, the age in parentheses and the cost per item.

Hold **Shift** to see the unit cost and the total cost for matching copies in your bags. The full character name is on the left and the date and time are on the right. When a market price is available, the final row shows profit in white. It ends with one green up-arrow for profit, red down-arrow for loss or gray `=` for break-even. With multiple matching copies, the marker follows the bag total.

## Selling items

- **Blizzard and TradeSkillMaster sale forms** show cost per item and total profit for the selected quantity at your buyout. Manual posting in TradeSkillMaster counts sellable copies it identifies as the same item.
- **Auctionator Selling** shows cost and profit per item and for the selected quantity. The separate percentage shows your return on the cost of the whole sale at your entered buyout.

All three sale forms show profit amounts in white with a single marker at the end of the profit row. In Auctionator Selling, the marker follows the return percentage.

Market markers appear on sale items in Auctionator and in TradeSkillMaster's bag list. Auctionator's **Cancelling** tab uses undercut scan results for checked auctions. Public listings stay unmarked.

**Example from tests.** If a Bronze Bar costs 2s 48c to make, selling 14 at 3s 14c each earns **7s 4c** after materials and fees.

The fixed 5% fee can make estimates inaccurate at neutral auction houses.

LastCost follows your client language. It supports 11 locales including English, Russian, German, French, Italian, Spanish for Spain and Mexico, Brazilian Portuguese, Korean, Simplified Chinese and Traditional Chinese. The European Portuguese client uses Brazilian Portuguese. Other locales use English.

[How costs and profit are calculated](docs/Concept.md)
