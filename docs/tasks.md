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

- [ ] Start with the default Sell tab in WoW Forever. The addon must load and show existing estimates with Auctionator disabled or absent.
- [ ] Update material cost per item and total profit for the selected quantity when the item, unit buyout or quantity changes. Clear stale values without editing fields or posting auctions.
- [ ] Separate pricing, market identity and UI integration from cost storage. Keep estimates accessible across addons on the same market. Keep different markets separate.
- [ ] Establish price sources for materials and listings without Auctionator. Leave unknown values missing. Preserve past estimates when prices change.
- [ ] Keep the tooltip and Shift details. Show markers where a priced list exists. Avoid duplicate displays when Auctionator is enabled.
- [ ] Follow up with other auction addons after confirming compatibility with WoW Forever.
- [ ] Test with no auction addons, Auctionator alone, each alternative alone and several enabled together. Record automated and in-game results separately.

## 07. Clean up the repository and set up releases

- [ ] Keep the README short with requirements, installation, a real screenshot and one example. Separate development notes from player docs. Archive obsolete plans and remove stale links.
- [ ] Run tests and build a test ZIP in GitHub Actions. Keep the installed Auctionator check local. Verify the ZIP contains only the installable folder, runtime files and license.
- [ ] Prepare a release from a specific commit. Match the tag, package version, TOC and ZIP. Draft short English release notes and a private GitHub release with the verified ZIP and checksum.
- [ ] Keep CurseForge publication separate and require approval. Check the channel, game version and dependencies. Retry without overwriting files or creating duplicates. Test a clean install and an upgrade that preserves saved estimates.

Use [BigWigs](https://github.com/BigWigsMods/BigWigs/blob/master/.pkgmeta) and [WeakAuras](https://github.com/WeakAuras/WeakAuras2/blob/main/.pkgmeta) as packaging references. Adapt version checks from `sbg-vanilla-plus` and release retries from `sbg-scout`. Keep the WoW ZIP workflow.

## 08. Audit the addon and repository and plan the first release

- [ ] Audit the full addon and repository against the agreed requirements, previous decisions and deferred work. Identify overlooked requirements, risks and missing checks, including gaps outside this roadmap. Deliver findings with evidence and a prioritized release plan with dependencies and acceptance criteria. Include tasks 06 and 07 before release. Schedule the author's review of all final CurseForge materials separately from approval to publish. Limit this task to the audit and plan.

🤖 Generated with GPT 6.3 Astra
