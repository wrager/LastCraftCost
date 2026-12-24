# LastCraftCost

LastCraftCost shows the material cost of your last craft in WoW Forever 1.60.1 and estimates your profit after the 5% auction fee.

## Setup

Install and enable **Auctionator** or **TradeSkillMaster**. Copy the `LastCraftCost` folder into `_forever_\Interface\AddOns` and restart WoW.

Open **Options > AddOns > LastCraftCost**. **Preferred price source** defaults to Auctionator. If a price is missing, LastCraftCost checks the other addon. With both disabled, LastCraftCost stays inactive and keeps your saved costs. Hover over **Preferred price source** to see the status when no price source is available or an auction window pauses estimates after an error.

Clear **Show in TradeSkillMaster auction window** to hide estimates and markers there. You can still use TradeSkillMaster prices.

**Details on Shift** is on by default. Clear it to hide both the Shift hint and the extra tooltip lines. The cost and age of your last craft stay visible.

## Selling crafted items

- **Auctionator Selling** shows cost and profit per item and for the selected quantity. The separate percentage shows your return on the material cost of the whole sale at the entered buyout.
- **Blizzard and TradeSkillMaster sale forms** show cost per item and total profit for the selected quantity at your buyout. Manual posting in TradeSkillMaster counts sellable copies it identifies as the same item.
- **Item tooltips** show the cost and age of your last craft. Hold **Shift** for the date, time and crafter. The breakdown shows cost, profit, fee and auction price for one item and for all matching copies in your bags.
- **Market markers** appear on sale items in Auctionator and in TradeSkillMaster's bag list. A green up-arrow means profit, a red down-arrow means loss and a gray `=` means break-even. Auctionator's **Cancelling** tab uses undercut scan results for checked auctions. Public listings stay unmarked.

**Example from tests.** If a Bronze Bar costs 2s 48c to make, selling 14 at 3s 14c each earns **7s 4c** after materials and fees.

The fixed 5% fee can make estimates inaccurate at neutral auction houses.

LastCraftCost follows your client language. It supports 11 locales including English, Russian, German, French, Italian, Spanish for Spain and Mexico, Brazilian Portuguese, Korean, Simplified Chinese and Traditional Chinese. The European Portuguese client uses Brazilian Portuguese. Other locales use English.

[How costs and profit are calculated](docs/Concept.md)
