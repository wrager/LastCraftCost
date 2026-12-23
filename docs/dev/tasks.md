# LastCraftCost roadmap

## Auctionator

- [x] 01. Connect the selling list and form. Handle grouped items and reused buttons.
- [x] 02. Keep the market marker independent of the typed buyout.
- [x] 03. Refresh on Auctionator price changes.
- [x] 04. Show the last craft age and unit cost. Hold Shift for details. Leave bag slots unmarked.
- [x] 05. Verify the Copper Shortsword in WoW Forever.
- [x] Translate the tooltip, selling form and addon description for all 11 Auctionator locales.
- [x] Confirm [0.2.0 Beta in game](CHECKS.md) and match the release archive to the tested addon.

## 06. Support Blizzard's Sell tab without Auctionator

### Implementation and automated checks

- [x] Show existing estimates on Blizzard's Sell tab with TradeSkillMaster alone. With neither price addon, stay inactive and preserve saved estimates.
- [x] Update unit cost and total profit as the item, buyout or quantity changes in Blizzard, Auctionator and TradeSkillMaster. Clear stale values without editing fields, posting or cancelling auctions.
- [x] Separate pricing, market identity and UI integration from cost storage. Keep estimates from 0.2.0 available across addons on the same market. Keep different markets separate.
- [x] Offer Auctionator by default and TradeSkillMaster as the other choice. Use one source per reagent. Consult the other source only if the preferred one has no price. Store no copies of reagent prices.
- [x] Accept prices of any age. A successful craft with an unknown reagent cost removes the previous estimate. Later price updates and priority changes leave recorded costs intact.
- [x] Copy selected reagents before TradeSkillMaster clears its tables. Price each successful craft separately and discard the selection when a series ends.
- [x] Request the hovered variant's price and count matching copies for Shift. Keep the saved unit cost by item ID. Omit an uncertain bag total.
- [x] Preserve the variant in uncolored links. Refresh market markers and Shift when data for the crafted item loads.
- [x] Mark sale items in Auctionator Selling and the TradeSkillMaster bag list. Mark uncancelled rows in Auctionator Cancelling. Keep all public offers unmarked, including the player's own and mixed rows.
- [x] Sum sellable copies for each confirmed TradeSkillMaster key. Show manual profit only when the quantity is within the form limit and every matching sellable key covers it. Exclude bound copies. Keep the cost visible during invalid input.
- [x] Show cost and profit in the TradeSkillMaster queue and editor for grouped gear with a shared item ID. Keep bound copies out of the match. Hide ambiguous market markers.
- [x] Make the TradeSkillMaster panel and bag markers optional. Stop the timer when disabled or when the auction house closes. Keep pricing available.
- [x] Register settings even when inactive. Pause a failed window adapter and show its status without interrupting the other windows or craft recording.
- [x] Check TradeSkillMaster pricing with and without current AuctionDB data. Keep vendor prices and manual calculations available independently.
- [x] Use Auctionator's undercut result for each checked auction even with TradeSkillMaster selected. Hide the marker when the scan finds no buyout.
- [x] Simulate Auctionator alone, TradeSkillMaster alone, both and neither. Record the results in [CHECKS.md](CHECKS.md).

### In-game checks for the player

- [ ] Verify both Blizzard sale forms, Auctionator, TradeSkillMaster manual posting and the posting queue in WoW Forever. Check scrolling, tab changes, duplicate displays and the TradeSkillMaster checkbox.
- [ ] Verify crafting, matching equipment, public offers and undercut results. Check the inactive status and all four configurations and record the player's results separately in [CHECKS.md](CHECKS.md#task-06-in-game-checks-for-the-player).

## 07. Clean up the repository and set up releases

- [x] Separate the [player guide](../../README.md) and [cost calculations](../Concept.md) from [integration notes](Integrations.md), [checks](CHECKS.md) and the [archived specification](archive/WoW_Forever_Loss_Protection_Spec.md).
- [x] Keep `LastCraftCost/` directly loadable from the game without copying files from a source tree. Add `.pkgmeta` for packaging.
- [x] Build and verify a deterministic ZIP with `scripts/build.mjs`. Include only the installable folder, its runtime files and the license.
- [x] Configure GitHub Actions to test the branch and build the test ZIP. Run the two installed addon suites locally.
- [x] Require both installed addon tests [before every release](CHECKS.md#before-every-release) and when pushing a version tag.
- [ ] Add a real in-game screenshot to `docs/images/` and show it in the README.
- [x] Check the package, lockfile and TOC versions before commits, tests and builds.
- [ ] After player verification, prepare the release from the tested commit. Adapt retries from `sbg-scout`. Match `v0.3.0`, the package version, TOC and ZIP. Prepare short English release notes and a draft GitHub release with the verified ZIP and checksum.
- [ ] Test a clean install and an upgrade that preserves saved estimates. Check the CurseForge channel, game version and dependencies. Make retries safe against overwrites and duplicate uploads.
- [ ] Have the author review the final CurseForge description, images, release notes and files.
- [ ] Obtain separate approval before publishing on CurseForge.

## 08. Audit the addon and repository and plan the first release

- [x] Complete the pre-release audit and implementation plan. Cover tasks 06 and 07, dependencies, risks, acceptance checks and separate author review and publication approval.

🤖 Generated with GPT 6.3 Astra and Gemini 4 Carbon (High)
