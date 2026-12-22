# Goblin Remembers 0.2.0

Historical requirements for WoW Forever 1.60.1. See [LastCraftCost](../../Concept.md) for current behavior.

- Require Auctionator. Support Blizzard bags and optional Bagnon. Show profit, loss, break-even or missing data on bag slots without blocking clicks. Omit items with no record.
- Show market price, batch cost, break-even price and profit per item in tooltips. Refresh on events.
- Record successful attempts in `GoblinRemembersDB` by market and item. Keep completed attempts when a series stops. Count each result once, including extra output. Prefer result events and use chat only when it covers the whole batch.
- Price direct reagents at the cheaper known vendor or auction price at craft time. Divide batch cost by actual output and round up to a copper. Leave incomplete batches unpriced.
- Use a 5% fee. Ignore deposits and postage. Never scan, post auctions or modify other addons.

In a test case, two crafts costing 29c each produced three items in total. The batch cost was 20c per item after rounding. A 21c buyout lost 1c. Break-even was 22c.

🤖 Generated with GPT 6.3 Astra
