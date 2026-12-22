# LastCraftCost

LastCraftCost shows whether a sale covers the material cost of your last craft in WoW Forever.

Install and enable **Auctionator** or **TradeSkillMaster** in WoW Forever 1.60.1. Copy the `LastCraftCost` folder into `_forever_\Interface\AddOns` and restart WoW. With both price addons disabled, LastCraftCost stays inactive and keeps your saved estimates.

With both enabled, choose **Settings > AddOns > LastCraftCost > Preferred price source**. Auctionator is the default. LastCraftCost checks the other addon only when the first has no price for that item. Changing this setting keeps your saved costs intact.

TradeSkillMaster needs AuctionDB data for your market to quote auction prices. Without a quote from either addon, you can still see saved costs and try a buyout in the sale form.

- **Selling** in Blizzard, Auctionator or TradeSkillMaster shows your last material cost per item and total profit for the selected quantity. Change the buyout to try another price. You control posting and cancellation.
- **Item tooltips** show the age and cost of the last craft. Hold Shift for its date, time, crafter, break-even price and estimated auction profit per item, per stack and for matching copies in your bags. Gear uses its own price when available. Only copies with the same traits count toward the bag total.
- **Market estimates** appear on your sale items and in your own auction list. Green `▲` means profit, red `▼` means loss and gray `=` means break-even. Your entered price affects only the sale form. Public lists of sellers never show these markers, even on your offers.
- **Auctionator's Cancelling tab** uses the lowest unit buyout found by the undercut scan for each checked auction, even when you prefer TradeSkillMaster.
- **Pending cancellations** hide the marker across all three auction windows. If cancellation fails or five seconds pass without a reply, active auctions regain their markers.
- **TradeSkillMaster** can group gear with different stats under one name. The queue and its editor still show the shared cost and profit at your buyout. The posting log shows a market marker only when the variant is clear. The cancellation log stays unmarked.

**Example from tests.** A bronze bar cost 2s 48c to make. Selling 14 bars at 3s 14c each would earn 7s 4c after the 5% fee and material costs.

The addon follows your client language. Translations cover English, Russian, German, French, Italian, Spanish for Spain and Mexico, Brazilian Portuguese, Korean, Simplified Chinese and Traditional Chinese. Other locales use English.

The fee is always 5%. Results may be wrong at neutral auction houses.

[Cost and saved data](docs/Concept.md) | [Checks](CHECKS.md) | [Git hooks and language rules](CHECKS.md#repository-language)

🤖 Generated with GPT 6.3 Astra
