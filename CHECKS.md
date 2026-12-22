# LastCraftCost checks

WoW Forever 1.60.1.71542, interface 16001, Auctionator 360 and TradeSkillMaster 4.15.14.

## Earlier in-game checks

- [x] The player verified 0.2.0 Beta in game before the repository migration. The ZIP matched all eight installed addon files and the repository license.
- [x] The player verified the Copper Shortsword before localization. The previous bronze bar tooltip showed 2s 48c in materials and a 2s 62c break-even price.

## Task 06 in-game checks for the player

These checks are open. Use the same character and market for all four configurations. **Do not press Enter in a sale form, post an auction or click a cancellation row.** Use existing listings. Leave a check open if its conditions are unavailable.

- [ ] **Auctionator only.** Check a cost saved by 0.2.0. Enter the same quantity and unit buyout in Blizzard Sell and Auctionator Selling. Expect identical profit.
- [ ] **TradeSkillMaster only.** Switch to Blizzard with WOW UI. Check the same cost and profit. A market estimate requires AuctionDB data for this market. With no quote, expect the cost and manual sale result to remain available.
- [ ] **Both.** Check the translated setting and help text. Auctionator is the default. Switch to TradeSkillMaster for an item with two different quotes. Shift and markers should follow the preference. The cost should stay fixed. Check the choice after restarting.
- [ ] **Neither.** Expect no LastCraftCost activity, even during a craft. Re-enable one source and check the previous cost.
- [ ] **Crafting.** Use Blizzard and TradeSkillMaster for a recipe with known prices. Check the cost after success and after interrupting a series. Only completed crafts count. If a recipe offers a material choice, check that the selected material is included.
- [ ] **Copper Ore after a purchase.** Use Auctionator as the preferred source for a purchase you already plan to make.
  1. After a scan, record the lowest listed price per ore and the unit price on the Auction line of the ore tooltip.
  2. Buy the cheapest ore in Auctionator. Wait for the list to refresh on its own. Record the new lowest unit price. Leave this check open if the price did not rise or no offers remain.
  3. Collect the ore. Avoid further searches, scans and the Selling tab. Record the tooltip price per ore just before smelting one Copper Bar, then record the bar's LastCraftCost estimate.
  4. With no cheaper vendor price, the bar cost should match the ore tooltip at smelting time. **Test data.** If the lowest listing rises from 1s 90c to 5s, expect 1s 90c while the tooltip still shows that price. Expect 5s if the tooltip also rises to 5s.
  5. Scan again after recording the result. The saved bar cost should stay the same until the next successful smelt.
- [ ] **Blizzard forms.** Try a commodity and gear. Clear the buyout while a bid is present. Only the cost should remain.
- [ ] **TradeSkillMaster queue.** Compare manual posting and the queue at the same quantity and price. Edit the queue buyout before saving. The quantity stays locked and the total follows the new price.
- [ ] **Grouped gear.** Try two sellable vests with different stats under one TradeSkillMaster group name. Expect the cost and profit in the queue and editor. The shared row should have no market marker. With only one sellable variant and a known quote, check its marker in the posting list. A bound copy should leave the calculation visible.
- [ ] **TradeSkillMaster logs.** Switch between posting and cancellation scans without posting or cancelling. Look for markers on identifiable posting entries with known prices. The entire cancellation log should stay clear. Check active lots separately in My Auctions.
- [ ] **Manual input.** Type a price and quantity without leaving the fields. Empty or zero values hide profit. Try one sellable vest and a bound vest with the same name, even if the bound vest is enchanted. Entering two should hide profit. Entering one should restore it.
- [ ] **Variants.** Hold Shift over two matching vests and one with different stats. Once item data loads, each quote should match its market marker without reopening the list. The bag total for the matching pair should exclude the third vest.
- [ ] **Listings.** Check sale items and active auctions in the player's own lists. No LastCraftCost markers should appear in public results, even for your own or mixed offers.
- [ ] **Auctionator scan.** With TradeSkillMaster preferred, scan existing auctions for undercuts. Only checked lots should change to the scanned minimum or lose their marker if no buyout was found. Start another scan or reopen the auction house to clear the results.
- [ ] **Row reuse.** Scroll and sort My Auctions with the time column visible and hidden. If two identical lots are available, scroll one out of view. Switch between TradeSkillMaster, Blizzard and Auctionator and reopen the auction house. Expect no stale or duplicate markers. Sold or pending rows should stay clear if present.

**Test data.** At a cost of 2s 48c and a unit buyout of 3s 14c, profit is 50c for one bronze bar, 7s 4c for 14 and 14s 8c for 28. At 2s 62c, one breaks even and two earn 1c. At 2s 40c, one loses 20c. Editing these prices leaves market markers unchanged.

## Repeat for the next build

- [ ] Hover over a crafted item. Check for one blank line before the yellow craft age label and unit cost. Hold Shift. Look for a gray date and time without a prefix. The break-even and profit labels should be white. Release Shift without moving the mouse. Only the original cost line should remain. On a banker, check the full name and class color of the crafter. Older records can have a partial or missing name.
- [ ] Split a stack and hold Shift over one part. Check the stack profit and the bag total. Combine the stacks and check that the total appears only once.
- [ ] Craft two Iron Buckles from one Iron Bar with a known price. Each buckle should cost half the bar price, rounded up to a copper. Verify the same cost on a banker in the same market.
- [ ] Check the two columns beside Refresh. Try one item, two and Max. The unit cost should stay fixed. Check the total profit and quantity, including one. Clear the buyout or count. Only the cost should remain.
- [ ] Open Cancelling and check an active crafted auction. Compare the marker with the last market price, run an undercut scan and check the new minimum. Scroll and reopen the auction house. Watch for stale or duplicate markers. Avoid clicking rows as this can cancel an auction.
- [ ] Restart WoW. Look for the anvil next to LastCraftCost in the same category as Auctionator. Check the translated addon description, tooltip and sale form.

For the sword at 14s 50c cost, try 15s 26c, 15s 27c and 15s 28c. Expect a 1c loss, zero and a 1c profit. Clearing the buyout hides the result. **Do not press Enter. It can post the auction.**

## Automated

- [x] Simulated all four addon configurations, including a saved estimate across a switch from Auctionator to neither addon and then to TradeSkillMaster. Checked market separation, source priority, missing prices and successful and interrupted crafts.
- [x] Simulated Blizzard's two sale forms, Auctionator's sale and cancellation tabs and TradeSkillMaster's manual form, queue, editor and reused rows. Checked the bronze bar totals above and markers after switching or scrolling.
- [x] Checked settings, tooltips and selling in 11 locales, English and Portuguese aliases and the English fallback.
- [x] Cleared and reused selected reagent tables after the craft call. The selected material added 11c to a 29c recipe for a total of 40c. Later successes used updated prices. Interrupted series and different recipes did not inherit the selection.
- [x] Checked matching equipment, unknown links, distinct prices, ambiguous names and hidden bag totals. The test Bear vest earned 140c per item and 280c for two. The Eagle vest lost 145c separately.
- [x] Checked links with and without a color prefix. After item data loaded, the test vest's price rose from 900c to 1200c. At a cost of 1000c, Shift and the market markers changed from a 145c loss to a 140c profit. Duplicate notifications queued one refresh.
- [x] Loaded the vest before Auctionator's suffix table. Checked both orders of the load event and the suffix callback. The markers caught up with Shift without reopening the auction list. Twenty unrelated loads caused no extra redraw.
- [x] Checked TradeSkillMaster manual quantities with bound items, invalid slots, rejected sales and the 5000 limit. With a bound enchanted vest of the same name, changing the quantity from one to two hid profit. Changing it back restored the 140c profit.
- [x] Checked the queue and editor with a bound enchanted vest and with two sellable variants under one name. At 1000c cost, the queue showed a 140c profit at 1200c. Editing the price to 900c showed a 145c loss. Changing group membership restored separate market markers.
- [x] Reused the same log row for cancellation and posting. Only posting showed a marker. After posting one of two different vests, the ambiguous log entry stayed clear and the bag and active auction showed opposite estimates.
- [x] Read the posting log before and after the bag update. The Eagle entry never took the Bear price while waiting for the owned list or after the sale. Scrolling and switching windows preserved the result. A new scan cleared the history even between timer ticks.
- [x] Started a cancellation in Auctionator with two bronze bar lots. In TradeSkillMaster the six-bar lot kept its marker and the four-bar lot lost it with time visible or hidden. An old row stayed clear when the active twin was offscreen. The active marker returned after the list shrank.
- [x] Switched from TradeSkillMaster to Blizzard and Auctionator during cancellation. Both hid the pending row. Failure and timeout restored the market and scan markers. Confirmation kept the old rows clear. Also checked both windows without TradeSkillMaster.
- [x] Checked public results, sold rows, sorting and closing the window. With time, quantity and bid hidden, cancelling a bid-only auction kept the market marker on the lot with a buyout. Restricted prices could not distinguish otherwise identical rows.
- [x] Checked failed and confirmed cancellations. At four seconds the pending marker was still hidden. At five seconds the timer restored it without a list update. Starting another cancellation at that point also released the first marker. A confirmed cancellation stayed hidden.
- [x] Started two cancellations one second apart while TradeSkillMaster was hidden. Each active lot recovered five seconds after its own request. A reply without an ID resolved neither request. Confirming one by ID left the other timer running.
- [x] Ran installed Auctionator modules for pricing, grouped items and undercut results. Ran TradeSkillMaster's API, money formatter, item strings, vendor pricing, AuctionDB and price source configuration with simulated dependencies. Checked missing data, current and alternate markets and fallback to Auctionator.

The local installation had no `TradeSkillMaster_AppHelper`. Tests supplied synthetic market data and simulated game functions. No live prices or rendered windows were checked.

The build verifies the manifest, anvil icon, all ten Lua files and the MIT license in the archive.

Use a full Git clone, Node.js 22 or newer and PowerShell 7. Run these commands from the repository root. Install the Git hooks explicitly in each new clone.

```powershell
npm ci --ignore-scripts
npm run hooks:install
git config --get core.hooksPath
npm run test:language
npm run check:language -- history HEAD
npm run test
$env:WOW_ADDONS_DIR = 'D:\games\World of Warcraft\_forever_\Interface\AddOns'
npm run test -- installed tsm-installed
npm run build
```

## Repository language

Write in English. Use ASCII for file paths, branch names, complete commit messages and all tracked text, including Markdown and the checker itself. Review wording by hand. ASCII alone cannot identify a language.

- Keep translations in the locale fields in `LastCraftCost/Locale.lua` and in localized Notes and Category fields in the TOC. Use the matching script for each locale.
- Translation tests may include the exact expected values from that version of the addon. In `tests/workflow.lua`, the price includes a localized unit. The mail attachment on the same line must still use English.
- The README may show the two triangle markers in the profit and loss explanation. The robot symbol belongs only at the start of the final generation credit in developer documentation.
- The only binary file is the uncompressed 128x128 32-bit TGA icon.

Check that `core.hooksPath` reports `.githooks`. The installer leaves a different configured hook path alone. The pre-commit hook reads the index. The commit-msg hook checks the subject and body. The pre-push hook inspects branch names and every outgoing commit, including the history of a new branch. The build checks the working files before packaging.

## Updating main

1. Fetch `origin` and record the current `origin/main` commit. Start a working branch from it. Push that branch after local checks. A pull request is optional.
2. Wait for the GitHub Actions job `LastCraftCost language` to succeed on the exact commit you pushed. It checks the branch and each reachable commit with both the current and proposed policies. Stop if the result is missing, skipped or unsuccessful.
3. Fetch again. If `origin/main` changed, integrate the new work and repeat the checks. Otherwise fast-forward `main` to the verified commit with a normal push. Confirm the remote tip matches that commit.

The required check protects `main`. A push from a clone without hooks can expose a rejected change on a working branch before the check runs.

🤖 Generated with GPT 6.3 Astra
