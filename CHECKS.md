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

Run from the repository root with Node.js and PowerShell 7.

```powershell
npm ci --ignore-scripts
npm run test
$env:WOW_ADDONS_DIR = 'D:\games\World of Warcraft\_forever_\Interface\AddOns'
npm run test -- installed
npm run build
```

🤖 Generated with GPT 6.3 Astra
