# Cost per item

A successful craft replaces the entry for that item in `LastCraftCostDB`. Characters on the same account and market share the latest estimate, even for older items. A failed or cancelled attempt leaves it intact.

1. Price direct reagents at the lower available auction or vendor purchase price when the craft succeeds. Include materials already owned. Do not expand intermediate recipes.
2. Divide by the midpoint of the recipe's output range. Ignore bonus output. Round the result up to a copper.
3. If the recipe output quantity, required ingredients or a price is unknown, hide the old estimate for the identified item. Later scans never reprice a craft.

Profit per item is `floor(buyout * 95 / 100) - cost`. Break-even is `ceil(cost * 100 / 95)`. Both use copper. The fee is fixed at 5%. The calculation ignores deposits and postage.

One bronze smelt used 2s 20c of copper and 2s 75c of tin. Two bars cost 4s 95c together. Rounding gives 2s 48c per bar and a break-even price of 2s 62c.

The tooltip counts full 24-hour periods since the craft. Shift shows the local date and time and the full name of the crafter in their class color. Older entries show the saved name in white or leave it blank. Missing auction prices hide all profit lines.

Shift shows profit per item, then for the hovered stack and all copies in the current character's bags. Only quantities above one get extra lines. Equal quantities share one line. An item link has no physical stack, so only the bag total can follow the unit profit. The bag count excludes equipped items, bank storage and mail.

Apply the 5% fee once per quantity. With a unit buyout of 3s 14c and a cost of 2s 48c per bar, profit is 50c for one, 7s 4c for 14 and 14s 8c for 28.

## Migrating older estimates

With WoW closed, open `WTF\Account\<account>\SavedVariables`. If `LastCraftCost.lua` is absent, copy the last version's file to that name. Keep the original. Rename the table in the copy to `LastCraftCostDB`.

| Previous file | Table to rename |
| --- | --- |
| `auctionator-last-craft-price.lua` | `AuctionatorLastCraftPriceDB` |
| `GoblinRemembers.lua` | `GoblinRemembersDB` |

Older estimates may include bonus output. The next successful craft replaces them.

[Auctionator integration](Auctionator.md) | [Roadmap](tasks.md)

🤖 Generated with GPT 6.3 Astra
