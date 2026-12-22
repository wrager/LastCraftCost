# LastCraftCost roadmap

## Auctionator

- [x] 01. Connect the selling list and form. Handle grouped items and reused buttons.
- [x] 02. Keep the market marker independent of the typed buyout.
- [x] 03. Refresh on Auctionator price changes.
- [x] 04. Show the last craft age and unit cost. Hold Shift for details. Leave bag slots unmarked.
- [x] 05. Verify the Copper Shortsword in WoW Forever.
- [x] Translate the tooltip, selling form and addon description for all 11 Auctionator locales.
- [x] Confirm [0.2.0 Beta in game](../CHECKS.md) and match the release archive to the tested addon.

## 06. Support Blizzard's Sell tab without Auctionator

### Implementation and automated checks

- [x] Show existing estimates on Blizzard's Sell tab with TradeSkillMaster alone. With neither price addon, stay inactive and preserve saved estimates.
- [x] Update unit cost and total profit as the item, buyout or quantity changes in Blizzard, Auctionator and TradeSkillMaster. Clear stale values without editing fields, posting or cancelling auctions.
- [x] Separate pricing, market identity and UI integration from cost storage. Keep estimates from 0.2.0 available across addons on the same market. Keep different markets separate.
- [x] Offer Auctionator by default and TradeSkillMaster as the other choice. Use one source per reagent. Consult the other source only if the preferred one has no price. Store no copies of reagent prices.
- [x] Accept prices of any age. A successful craft with an unknown reagent cost hides the previous estimate. Later price updates and priority changes leave recorded costs intact.
- [x] Copy selected reagents before TradeSkillMaster clears its tables. Price each successful craft separately and discard the selection when a series ends.
- [x] Request the hovered variant's price and count matching copies for Shift. Keep the saved unit cost by item ID. Omit an uncertain bag total.
- [x] Preserve the variant in uncolored links. Refresh market markers and Shift when item data or Auctionator's localized suffixes load.
- [x] Mark eligible sale items and active auctions in the player's own lists. Keep all public offers unmarked, including the player's own and mixed rows.
- [x] Limit manual TradeSkillMaster quantities to sellable copies of the selected variant and the form limit. Exclude bound variants with the same name. Keep the cost visible during invalid input.
- [x] Show cost and profit in the TradeSkillMaster queue and editor for grouped gear with a shared item ID. Keep bound copies out of the match. Mark identifiable posting log entries and leave the cancellation log clear.
- [x] Keep grouped posting entries from taking another variant's price when bags update before auctions or a lot sells.
- [x] Share pending cancellations across all three windows. Clear reused rows and check active lots with time visible or hidden, including identical lots beyond the visible rows.
- [x] Distinguish bid-only auctions from lots with a buyout. Restore active markers after five seconds without a cancellation response, independently for each request.
- [x] Check TradeSkillMaster pricing with and without current AuctionDB data. Keep vendor prices and manual calculations available independently.
- [x] Use Auctionator's undercut result for each checked auction even with TradeSkillMaster selected. Hide the marker when the scan finds no buyout.
- [x] Simulate Auctionator alone, TradeSkillMaster alone, both and neither. Record the results in [CHECKS.md](../CHECKS.md).

### In-game checks for the player

- [ ] Verify both Blizzard sale forms, Auctionator, TradeSkillMaster manual posting and the posting queue in WoW Forever. Check scrolling, tab changes and duplicate displays.
- [ ] Verify crafting, matching equipment, public offers and undercut results. Check the four configurations and record the player's results separately in [CHECKS.md](../CHECKS.md#task-06-in-game-checks-for-the-player).

## 07. Clean up the repository and set up releases

- [ ] Keep the README short with requirements, installation, a real screenshot and one example. Separate development notes from player docs. Archive obsolete plans and remove stale links.
- [ ] Run tests and build a test ZIP in GitHub Actions. Keep the installed Auctionator check local. Verify the ZIP contains only the installable folder, runtime files and license.
- [ ] Prepare a release from a specific commit. Match the tag, package version, TOC and ZIP. Draft short English release notes and a private GitHub release with the verified ZIP and checksum.
- [ ] Keep CurseForge publication separate and require approval. Check the channel, game version and dependencies. Retry without overwriting files or creating duplicates. Test a clean install and an upgrade that preserves saved estimates.

Use [BigWigs](https://github.com/BigWigsMods/BigWigs/blob/master/.pkgmeta) and [WeakAuras](https://github.com/WeakAuras/WeakAuras2/blob/main/.pkgmeta) as packaging references. Adapt version checks from `sbg-vanilla-plus` and release retries from `sbg-scout`. Keep the WoW ZIP workflow.

## 08. Audit the addon and repository and plan the first release

- [ ] Audit the full addon and repository against the agreed requirements, previous decisions and deferred work. Identify overlooked requirements, risks and missing checks, including gaps outside this roadmap. Deliver findings with evidence and a prioritized release plan with dependencies and acceptance criteria. Include tasks 06 and 07 before release. Schedule the author's review of all final CurseForge materials separately from approval to publish. Limit this task to the audit and plan.

🤖 Generated with GPT 6.3 Astra
