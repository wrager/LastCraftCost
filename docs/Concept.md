# Cost per item

LastCraftCost needs at least one working price source. With both Auctionator and TradeSkillMaster disabled, it records no crafts and shows no estimates. Enable either addon again to see the last recorded estimates on the same market.

A successful craft replaces the entry for that item in `LastCraftCostDB`. Characters on the same account and market share the latest estimate, even for older items. A failed or cancelled attempt leaves it intact.

## Choosing prices

Under **Settings > AddOns > LastCraftCost > Preferred price source**, choose Auctionator or TradeSkillMaster. The account-wide preference defaults to Auctionator. It applies in every auction window.

For each direct reagent, LastCraftCost asks the preferred addon for its auction and vendor purchase prices. It uses the cheaper of the two or the only price available. It checks the other addon only if the first is unavailable or has neither price.

Prices can be any age. LastCraftCost saves the resulting cost per item and keeps no copy of reagent prices. A change of source affects market forecasts and future crafts. It leaves past costs intact.

**Test data.** Auctionator knows only an auction price of 100c for a reagent. TradeSkillMaster reports 60c at auction and 80c from a vendor. With Auctionator first, the reagent costs 100c. With TradeSkillMaster first, it costs 60c. The choice starts over for each reagent.

## Recording a craft

When a craft starts, LastCraftCost copies the slot, item ID and quantity of each selected reagent. TradeSkillMaster can then reuse or clear its tables. The selection lasts through the series until it ends, stops or another recipe starts. Each success uses the prices available at that moment.

1. At each successful craft, add up the cost of the direct reagents, including materials already owned. Do not expand intermediate recipes.
2. Divide the total by the midpoint of the recipe's output range. Ignore bonus output. Round the result up to a copper.
3. If the recipe output quantity, required ingredients or any reagent cost is unknown, record the identified item without a cost. This hides the old estimate. Later scans never reprice a craft.

## Profit and break-even

Profit per item is `floor(buyout * 95 / 100) - cost`. Break-even is `ceil(cost * 100 / 95)`. Both use copper. The fee is fixed at 5%. The calculation ignores deposits and postage. LastCraftCost cannot distinguish neutral auctions, so results there can be inaccurate.

One bronze smelt used 2s 20c of copper and 2s 75c of tin. Two bars cost 4s 95c together. Rounding gives 2s 48c per bar and a break-even price of 2s 62c.

The tooltip counts full 24-hour periods since the craft. Shift shows the local date and time and the full name of the crafter in their class color. Older entries show the saved name in white or leave it blank.

Shift and markers use the auction price of the finished item from the preferred addon or the other source if needed. A missing auction price hides the tooltip profit lines and market markers. [Auctionator's undercut scan](Auctionator.md#auctionator-360) can supply a price for an individual auction.

The player's auction lists show markers for active lots. Switching windows keeps pending cancellations hidden. When several lots look identical, TradeSkillMaster can show a marker only once the row's status is clear.

The saved cost is shared by item ID on the same market. When available, the item link identifies the variant for a market quote. A source can return a general price. If the link is unavailable, LastCraftCost can request a price by item ID.

Shift shows profit per item, then for the hovered stack and matching copies in the current character's bags. Only quantities above one get extra lines. Equal quantities share one line. An item link has no physical stack, so only the bag total can follow the unit profit. The bag count excludes equipped items, bank storage and mail.

Matching gear has the same suffix, gems, enchantment, bonuses and relevant level and stat modifiers. Two physical copies can have different unique IDs. If a matching item's quantity or equipment variant cannot be determined, Shift omits the bag total.

**Test data.** Each vest cost 1000c. A Bear vest priced at 1200c earns 140c after the fee. Hovering over either of two Bear vests shows 280c for both. An Eagle vest priced at 900c loses 145c and counts separately.

Sale forms use your unit buyout and selected quantity, even without a market price. Clearing either field or setting it to zero hides the profit and leaves the unit cost visible. Editing the buyout leaves market markers unchanged.

Apply the 5% fee once per quantity. With a unit buyout of 3s 14c and a cost of 2s 48c per bar, profit is 50c for one, 7s 4c for 14 and 14s 8c for 28.

## Migrating older estimates

With WoW closed, open `WTF\Account\<account>\SavedVariables`. If `LastCraftCost.lua` is absent, copy the last version's file to that name. Keep the original. Rename the table in the copy to `LastCraftCostDB`.

| Previous file | Table to rename |
| --- | --- |
| `auctionator-last-craft-price.lua` | `AuctionatorLastCraftPriceDB` |
| `GoblinRemembers.lua` | `GoblinRemembersDB` |

Older estimates may include bonus output. The next successful craft replaces them.

[Auction integrations](Auctionator.md) | [Roadmap](tasks.md)

🤖 Generated with GPT 6.3 Astra
