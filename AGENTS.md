# LastCraftCost

- Target WoW Forever 1.60.1, interface 16001. Use the WoW client locale for player-facing text. Fall back to English for unsupported locales. Sources are in `LastCraftCost/`. LastCraftCost requires at least one enabled, compatible pricing addon. Without one, keep LastCraftCost inactive and preserve saved estimates. Bagnon is optional. Keep the addon independent of Subassembly.
- [README](README.md) and [Concept](docs/Concept.md) describe current behavior. The [0.2.0 specification](docs/WoW_Forever_Loss_Protection_Spec.md) covers the former Goblin Remembers addon. Distinguish requirements from assumptions and open questions.
- Run relevant suites from the repository root, for example `npm run test -- crafts quote`. Set `WOW_ADDONS_DIR` and run `npm run test -- installed` to check the installed Auctionator modules.
- Run `npm run build` to build and verify the archive. Files in `dist/` are generated. Keep automated results separate from in-game checks in [CHECKS.md](CHECKS.md). Never launch or control WoW or Battle.net. Only the player performs in-game checks.
