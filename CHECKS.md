# LastCraftCost checks

WoW Forever 1.60.1.71542, interface 16001, Auctionator 360.

## Earlier in-game checks

- [x] The player verified 0.2.0 Beta in game before the repository migration. The ZIP matched all eight installed addon files and the repository license.
- [x] The player verified the Copper Shortsword before localization. The previous bronze bar tooltip showed 2s 48c in materials and a 2s 62c break-even price.

## Repeat for the next build

- [ ] Hover over a crafted item. Check for one blank line before the yellow craft age label and unit cost. Hold Shift. Look for a gray date and time without a prefix. The break-even and profit labels should be white. Release Shift without moving the mouse. Only the original cost line should remain. On a banker, check the full name and class color of the crafter. Older records can have a partial or missing name.
- [ ] Split a stack and hold Shift over one part. Check the stack profit and the bag total. Combine the stacks and check that the total appears only once.
- [ ] Craft two Iron Buckles from one Iron Bar with a known price. Each buckle should cost half the bar price, rounded up to a copper. Verify the same cost on a banker in the same market.
- [ ] Check the two columns beside Refresh. Try one item, two and Max. The unit cost should stay fixed. Check the total profit and quantity, including one. Clear the buyout or count. Only the cost should remain.
- [ ] Open Cancelling and check an active crafted auction. Compare the marker with the last market price, run an undercut scan and check the new minimum. Scroll and reopen the auction house. Watch for stale or duplicate markers. Avoid clicking rows as this can cancel an auction.
- [ ] Restart WoW. Look for the anvil next to LastCraftCost in the same category as Auctionator. Check the translated addon description, tooltip and sale form.

For the sword at 14s 50c cost, try 15s 26c, 15s 27c and 15s 28c. Expect a 1c loss, zero and a 1c profit. Clearing the buyout hides the result. **Do not press Enter. It can post the auction.**

## Automated

The installed suite runs Auctionator code for pricing, grouped items and undercut results. Tooltip and selling tests cover 11 locales, English and Portuguese aliases and the English fallback. Tests simulate the game UI. The build verifies the manifest, anvil icon, all six Lua files and the MIT license in the archive.

Use a full Git clone, Node.js 22 or newer and PowerShell 7. Run these commands from the repository root. Install the Git hooks explicitly in each new clone.

```powershell
npm ci --ignore-scripts
npm run hooks:install
git config --get core.hooksPath
npm run test:language
npm run check:language -- history HEAD
npm run test
$env:WOW_ADDONS_DIR = 'D:\games\World of Warcraft\_forever_\Interface\AddOns'
npm run test -- installed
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
