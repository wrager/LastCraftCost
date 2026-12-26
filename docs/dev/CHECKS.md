# LastCost checks

WoW Forever 1.60.1.71542, interface 16001, Auctionator 361 and TradeSkillMaster 4.15.15.

## Earlier in-game checks

- [x] The player verified 0.2.0 Beta in game before the repository migration. The ZIP matched all eight installed addon files and the repository license.
- [x] The player verified the Copper Shortsword before localization. The previous bronze bar tooltip showed 2s 48c in materials and a 2s 62c break-even price.

## LastCost acquisition checks for the player

- [ ] **Installation.** Copy `LastCost` into `_forever_\Interface\AddOns`. Restart WoW and check that LastCost appears in the addon list. For an optional local migration check, close WoW and prepare a separate `SavedVariables\LastCost.lua` copy with the new variable names. Keep the original file and any existing LastCost save. Load the copy and check that a saved craft cost appears under `LastCost: Crafted`.
- [ ] **Standalone purchases and tooltips.** Disable Auctionator and TradeSkillMaster. Buy an item from a vendor with gold and let it arrive in your bags. Check `LastCost: Vendor buy`. Make an instant buyout in the Blizzard auction house, collect the item and check `LastCost: Auction buy`. For both items, check the class-colored first name, age in parentheses and unit cost. Hold Shift and check the matching bag total, full name on the left and date and time on the right. Expect the saved cost and no market profit row.
- [ ] **Standalone sale and craft.** In Blizzard's Sell tab, enter a quantity and buyout for an item with a saved cost. Compare the profit with the proceeds after the 5% fee minus the saved cost. Complete a craft for an item with a saved purchase cost. Check that its cost and source stay the same while both pricing addons are disabled.
- [ ] **Vendor bundle and exclusions.** Buy a bundle with gold. Divide the bundle price by the item count and round up to whole copper. Check that amount after the bundle arrives. Sell and buy back an item that has a saved cost. Check that its cost and source stay the same. Buy a currency or barter item and check that it creates no cost or leaves any existing record intact.

Use Auctionator 361 and TradeSkillMaster 4.15.15 for the next checks. Use Blizzard's buy tab for purchase types the active addon does not offer.

- [ ] **Commodity tiers.** Buy a reagent quantity that spans two price tiers. Collect the items and check that `LastCost: Auction buy` shows the higher tier's unit price.
- [ ] **Grouped buyout.** Buy one item from a row that groups several identical listings. Check that the saved cost equals the buyout for one item. Dividing by the group size would understate the cost.
- [ ] **Bid below buyout.** Place a bid below buyout on an item you already have with a saved cost. Check that the cost and source stay the same.
- [ ] **Craft after a purchase.** Start with a saved purchase cost for a craftable item. Choose a recipe with a required reagent that neither enabled pricing addon can price. Complete the craft and verify that the purchase cost disappears.
- [ ] **Profit display.** Check the Shift tooltip with market quotes and the sale forms in Blizzard, Auctionator Selling and TradeSkillMaster. Use profit, loss and break-even cases. Check white amounts and one trailing marker. `UI-SortArrow` should point up in green for profit and down in red for loss. A gray `=` should mark break-even. Check that the marker follows the bag total on Shift and the return percentage in Auctionator Selling when several copies are shown.

**Test data.** Four vendor items cost 101c in total and save 26c each. Buying one commodity at 9c and two at 15c saves 15c each. A grouped item row with 12 listings and a 600c buyout saves 600c for one item.

## Task 06 in-game checks for the player

These checks are open. Use the same character and market for all four configurations. **Do not press Enter in a sale form, post an auction or click a cancellation row.** Use existing listings. Leave a check open if its conditions are unavailable.

- [ ] **Auctionator only.** Check an item with a saved cost. Enter the same quantity and unit buyout in Blizzard Sell and Auctionator Selling. Expect identical profit.
- [ ] **TradeSkillMaster only.** Switch to Blizzard with **WoW UI**. Check the same cost and profit. A market estimate requires AuctionDB data for this market. With no quote, expect the cost and manual sale result to remain available.
- [ ] **Both.** Check the translated setting and help text. Auctionator is the default. Switch to TradeSkillMaster for an item with two different quotes. Shift and markers should follow the preference. The cost should stay fixed. Check the choice after restarting.
- [ ] **Neither.** Open **Options > AddOns > LastCost** and hover over **Preferred price source**. Check that the tooltip explains which features need a pricing addon. Open the dropdown, then type `discord` in the **Options** search box. Check the results and clear the search without clicking the sign-in button. Expect no `ADDON_ACTION_FORBIDDEN` error. Note if Discord settings are unavailable. Verify saved costs and crafts in the standalone checks above.
- [ ] **Crafting.** Use Blizzard and TradeSkillMaster for a recipe with known prices. Check the cost after success and after interrupting a series. Only completed crafts count. If a recipe offers a material choice, check that the selected material is included.
- [ ] **Copper Ore after a purchase.** Use Auctionator as the preferred source for a purchase you already plan to make.
  1. After a scan, record the lowest listed price per ore and the unit price on the Auction line of the ore tooltip.
  2. Buy the cheapest ore in Auctionator. Wait for the list to refresh on its own. Record the new lowest unit price. Leave this check open if the price did not rise or no offers remain.
  3. Collect the ore. Avoid further searches, scans and the Selling tab. Record the tooltip price per ore just before smelting one Copper Bar, then record the bar's LastCost estimate.
  4. With no cheaper vendor price, the bar cost should match the ore tooltip at smelting time. **Test data.** If the lowest listing rises from 1s 90c to 5s, expect 1s 90c while the tooltip still shows that price. Expect 5s if the tooltip also rises to 5s.
  5. Scan again after recording the result. The saved bar cost should stay the same until the next successful smelt.
- [ ] **Blizzard forms.** Try a commodity and gear. Clear the buyout while a bid is present. Only the cost should remain.
- [ ] **TradeSkillMaster queue.** Compare manual posting and the queue at the same quantity and price. Edit the queue buyout before saving. The quantity stays locked and the total follows the new price.
- [ ] **Grouped gear.** Try two sellable vests with different stats under one TradeSkillMaster group name. Expect the cost and profit in the queue and editor. The shared row should have no market marker. With only one sellable variant and a known quote, check its marker in the TradeSkillMaster bag list. A bound copy should leave the calculation visible.
- [ ] **TradeSkillMaster setting.** With a sale form open, turn off **Show in TradeSkillMaster auction window** in **Options > AddOns > LastCost**. Expect the panel and bag markers to disappear immediately. Turn it on again. Check that they return and the price preference stays the same.
- [ ] **Manual input.** Type a price and quantity without leaving the fields. Empty or zero values hide profit. Try one sellable vest and a bound vest with the same name, even if the bound vest is enchanted. Entering two should hide profit. Entering one should restore it.
- [ ] **Variants.** Hold Shift over two matching vests and one with different stats. Once item data loads, each quote should match its market marker without reopening the list. The bag total for the matching pair should exclude the third vest.
- [ ] **Listings.** Check sale items in Auctionator Selling and the TradeSkillMaster bag list. No LastCost markers should appear in public results, even for your own or mixed offers.
- [ ] **Auctionator scan.** With TradeSkillMaster preferred, scan existing auctions for undercuts. Only checked lots should change to the scanned minimum or lose their marker if no buyout was found. Start another scan or reopen the auction house to clear the results.
- [ ] **Row reuse.** Scroll and sort the TradeSkillMaster bag list and the Auctionator Cancelling tab. Switch windows and reopen the auction house. Check that each marker follows its item and no stale or duplicate marker remains.

**Test data.** At a cost of 2s 48c and a unit buyout of 3s 14c, profit is 50c for one bronze bar, 7s 4c for 14 and 14s 8c for 28. At 2s 62c, one breaks even and two earn 1c. At 2s 40c, one loses 20c. Editing these prices leaves market markers unchanged.

## Repeat for the next build

- [ ] Hover over a crafted item with a known price. Check the `LastCost: Crafted` label, class-colored first name, age in parentheses, unit cost and small gray Shift hint. Hold Shift and check the full name and date row and the final profit row. Release Shift without moving the mouse. Expect the compact header and hint to return.
- [ ] Turn off **Details on Shift**. Check that the hint disappears and Shift leaves the cost and age unchanged. Reload the UI, verify the choice and turn it back on.
- [ ] **Lines added by mail or another addon.** Hover over a crafted mail attachment or bag item without holding Shift. Wait for a mail or Auctionator line to appear below the unit cost. Without moving the mouse, hold Shift. Record whether that line separates the unit cost from the craft date or profit. Release Shift and check that the extra line is still there.
- [ ] **Recipe with a nested item tooltip.** Hover over a crafted item with a saved cost and note the amount. Then hover over a recipe that also shows that item in its tooltip. Without moving the mouse, press and release Shift. Record which item each estimate belongs to before, during and after Shift. Note any missing, duplicated or swapped estimates.
- [ ] Split a stack and hold Shift over one part. Check that the totals cover all matching copies in bags. Hover over an incoming attachment and confirm that mail adds no copies. Combine the stacks and check that the totals stay the same.
- [ ] Craft two Iron Buckles from one Iron Bar with a known price. Each buckle should cost half the bar price, rounded up to a copper. Verify the same cost on a banker in the same market.
- [ ] In Auctionator Selling, check the header beside Refresh with short and long item names. Try one item, two and Max. Expect unit cost and profit, totals for multiple items and a separate percentage for the selected quantity. Clear the buyout or count. Profit and percentage should disappear.
- [ ] Open Auctionator Cancelling and check an active crafted auction. Compare the marker with the last market price, run an undercut scan and check the new minimum. Scroll and reopen the auction house. Watch for stale or duplicate markers. Avoid clicking rows as this can cancel an auction.
- [ ] Restart WoW. Look for the anvil next to LastCost in the same category as Auctionator. Check the translated addon description, tooltip and sale form.

**Test data.** At a saved sword cost of 14s 50c, one sword loses 1c at a buyout of 15s 26c and breaks even at 15s 27c. At 15s 28c each, three swords earn 4c. Clearing the buyout hides the result. **Do not press Enter. It can post the auction.**

## Automated

- [x] Tested the pricing addons together, separately and with both absent. In standalone mode, the store, purchase hooks, tooltips and Blizzard refresh started without a price source. Saved costs supported buyout calculations, and crafts preserved vendor and auction records. Loading a pricing addon during a craft series enabled pricing for later craft requests. Loading TradeSkillMaster with the auction house open started its panel.
- [x] The `purchases` suite confirmed gold purchases after the expected items arrived in bags. It covered bundles, rounding, rapid purchases and purchases that arrived after the vendor window closed. Buyback, free items, invalid bundles and currency or barter costs preserved the previous record.
- [x] The `purchases` suite confirmed single-tier and multi-tier commodity buyouts, excluded the player's own listings and covered shifted tiers and the fallback price. It distinguished a cancelled quote from a submitted purchase and rejected failed or stale purchases.
- [x] The `purchases` suite verified grouped item buyouts at the single-item price, buyouts from the bids list, bids below buyout and matching confirmation events. It followed a shared record through vendor, auction and craft acquisitions. A successful craft with an unknown reagent price cleared the previous auction cost.
- [x] Followed a craft from one character to a banker. The 248c cost was absent on a different market and returned on the original market. Changing the preferred source switched the Shift estimate from a 50c profit to a 20c loss.
- [x] Checked selected materials, interrupted crafts and errors before a cast. The store migrated legacy craft records, retained valid costs and unknown fields and dropped incomplete entries. Invalid timestamps did not break tooltips.
- [x] Checked all 11 translations, two aliases and the English fallback. Ran tooltip, setting and sale form tests in English, Russian, French, Simplified Chinese and an unsupported locale.
- [x] Checked gear variants, bag totals, links in bags and mail, and equipment prices after item data loaded. Disabling Shift details removed the hint and stopped tooltip price lookups. Duplicate notifications queued one refresh.
- [x] Checked compact source headers, class-colored first names and age. Shift showed the full name on the left and date and time on the right. Tooltip and sale form tests checked white profit amounts and one trailing inline marker. The tooltip used the bag total's sign when it differed from the unit result.
- [x] Checked both Blizzard forms and Auctionator Selling. The bronze bar totals matched the test data above. Public offers stayed clear. The undercut scan updated individual Auctionator Cancelling rows and suppressed missing buyouts.
- [x] Checked TradeSkillMaster bag markers, ambiguous group names, row reuse, manual quantity limits and panel width. Invalid or bound copies did not increase the sellable count. The checkbox stopped and restarted the panel and timer.
- [x] Injected window errors. A failed TradeSkillMaster update stopped the timer and added the paused status to the setting tooltip. Restarting the panel cleared that status. Recording a craft still updated the tooltip and the other sale windows. Changing the TradeSkillMaster setting left a failed Auctionator adapter paused.
- [x] Ran `installed` against Auctionator 361. Compared market keys with the installed realm lookup for an empty realm list and all five `RegionalUniqueNamesEnabled` rulesets. Checked prices, bag groups and undercut results.
- [x] Ran `tsm-installed` against TradeSkillMaster 4.15.15. Checked pricing and formatted item names with and without a quality icon. The installed code built the manual form, queue, editor, cancellation details and bag columns. Only the three sale forms showed the panel.
- [x] Checked two Wild Leather Vest links with the installed TradeSkillMaster group map. The Forever sample has no item level ranges. Neither vest matched a group containing only `i:8211::i32`. Both matched the base key `i:8211`, so the shared row had no marker. The queue and editor used the correct item and buyout in both cases. Adding the exact Bear key restored separate markers.
- [x] With a synthetic item level of 32, a single vest matched the level group. The bag marker used its variant price. The queue and editor recognized its base name.

These tests use simulated game frames and market data. They cannot verify rendered positions, live prices or player actions.

Use a full Git clone and Node.js 22.2.0 or newer. Run the following commands from the repository root. Install the Git hooks in each new clone. Set `WOW_ADDONS_DIR` for the installed tests. Without it, the default run reports both as skipped.

```powershell
npm ci --ignore-scripts
npm run hooks:install
git config --get core.hooksPath
npm run test:language
npm run check:language -- history HEAD
$env:WOW_ADDONS_DIR = 'D:\games\World of Warcraft\_forever_\Interface\AddOns'
npm test
npm run build
```

To run only the installed tests, use `npm run test:lua -- installed tsm-installed`.

The installed TradeSkillMaster test checks the empty item level ranges and bonus map in `LibBonusId/DataForever.lua`. It uses a small test sample for Lua calls. Recheck that sample if the format or either field changes.

### Before every release

Check out the tested commit and set `WOW_ADDONS_DIR` as shown above. Run `npm run build:release` before creating the version tag. This runs `release:check` against the installed Auctionator and TradeSkillMaster before building the ZIP. Both `installed` and `tsm-installed` must pass. If the command fails, stop. A ZIP from a previous build may still be in `dist/`.

When you push a `vX.Y.Z` tag, the project pre-push hook runs the same two tests again. It requires the tagged commit to be checked out and the addon, scripts, tests and package files to be clean. Tags created directly on GitHub bypass local hooks.

### Build checks

- `scripts/check-lua.mjs` compiles addon and test files as Lua 5.1 and checks the Forever entry point. `npm run test:lua -- core-isolation` runs the craft and price calculations without loading UI modules and checks for unexpected global variables.
- `npm test` compares versions in the package, lockfile and TOC without consulting release tags. This lets you test earlier commits from the same release. The pre-commit hook and build also check release tags. Changing a tagged addon requires a higher version. You can rebuild an older release at its tag with unchanged addon files.
- `scripts/build.mjs` uses `fflate` to create a deterministic ZIP in `dist/`. It compares the extracted TOC, icon, Lua modules and MIT license with the source files. GitHub Actions also checks the archive with `unzip -t`. Compare the printed SHA-256 across builds of the same sources.

### Client filters

The ZIP includes every file in TOC order. The Lua tests load only the files selected for Forever by default. Run `npm run test:lua -- --client camelot --list` to see the load order. Use `standard`, `mists`, `tbc` or `vanilla` with `--list` to inspect the other selections. Only Forever has a market implementation and loads `UI/Events.lua` to start the addon.

The TOC selects `Mainline` files for Forever and Retail. The modern auction windows also match Mists. Keep the explicit exclusions on Forever files for clients that do not recognize `camelot`. The profile tests check file selection only. They do not establish compatibility with another client.

## Repository language

Write all tracked text in English using ASCII, including paths, branch names, full commit messages, scripts and tests. Review the wording by hand. ASCII alone cannot identify a language.

- Keep translations in `LastCost/Core/Locale.lua` and localized Notes and Category fields in the TOC. Use the matching script for each locale. Tests read the catalog.
- Only Markdown in `docs/dev/` may include the robot symbol in a single final credit. Describe arrows in words in player documentation.
- The binary exceptions are the uncompressed 128x128 32-bit TGA icon and PNG screenshots in `docs/images/`.

Check that `core.hooksPath` reports `.githooks`. The pre-commit hook reads the index. The commit-msg hook checks the subject and body. The pre-push hook checks both branch names and outgoing history. The build checks the working files before packaging.

## Updating main

1. Fetch `origin`. Record the current `origin/main` commit and branch from it without tracking. Push the working branch after local checks.
2. Wait for `LastCost language` to succeed on the exact commit. GitHub Actions uses the policy on that commit to check the branch and history, run tests and build the test ZIP. The installed addon tests run locally.
3. Fetch again. If `origin/main` changed, integrate the new commits and repeat the affected checks. Otherwise fast-forward `main` to the verified commit and push normally. Confirm the remote tip.
4. Wait for `LastCost language` on `main`. Fetch and confirm that the working branch tip is in `origin/main` and the branch has no open pull request. Delete only that branch on the remote and locally.

🤖 Generated with GPT 6.3 Astra and Gemini 4 Carbon (High) and GPT 6.2 Sol
