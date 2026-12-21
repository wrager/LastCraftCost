# LastCraftCost

LastCraftCost shows whether a sale covers the material cost of your last craft in WoW Forever.

Install and enable **Auctionator** or **TradeSkillMaster** in WoW Forever 1.60.1. Copy the `LastCraftCost` folder into `_forever_\Interface\AddOns` and restart WoW. With both price addons disabled, LastCraftCost stays inactive and keeps your saved estimates.

With both enabled, choose **Settings > AddOns > LastCraftCost > Preferred price source**. Auctionator is the default. LastCraftCost checks the other addon only when the first has no price for that item. Changing this setting keeps your saved costs intact.

- **Selling** in Blizzard, Auctionator or TradeSkillMaster shows your last material cost per item and total profit for the selected quantity. Change the buyout to try another price. You control posting and cancellation.
- **Item tooltips** show the age and cost of the last craft. Hold Shift for its date, time, crafter, break-even price and estimated auction profit per item, per stack and for all copies in your bags.
- **Market estimates** appear on your own sale items and auctions. Green `▲` means profit, red `▼` means loss and gray `=` means break-even. Markers stay hidden on other sellers' listings and when data is missing.
- **Auctionator's Cancelling tab** uses the lowest unit buyout found by the undercut scan for each checked auction, even when you prefer TradeSkillMaster.

**Example from tests.** A bronze bar cost 2s 48c to make. Selling 14 bars at 3s 14c each would earn 7s 4c after the 5% fee and material costs.

The addon follows your client language. Translations cover English, Russian, German, French, Italian, Spanish for Spain and Mexico, Brazilian Portuguese, Korean, Simplified Chinese and Traditional Chinese. Other locales use English.

The fee is always 5%. Results may be wrong at neutral auction houses.

[Cost and saved data](docs/Concept.md) | [Checks](CHECKS.md) | [Git hooks and language rules](CHECKS.md#repository-language)

🤖 Generated with GPT 6.3 Astra
