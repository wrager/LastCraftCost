import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import test from "node:test";
import { modulesFor, parseToc } from "../scripts/toc.mjs";

const manifest = parseToc(readFileSync("LastCost/LastCost.toc", "utf8"));

test("Forever loads the complete addon in dependency order", () => {
  assert.deepEqual(modulesFor(manifest, "camelot"), [
    "Core/Guard.lua", "Core/Mainline/Variants.lua", "Core/Locale.lua", "Core/Store.lua",
    "Core/Quote.lua", "Core/Prices.lua", "Core/Forever/Market.lua", "Core/Mainline/Crafts.lua",
    "Core/Mainline/Merchant.lua", "Core/ModernAH/Purchases.lua",
    "UI/Widgets.lua", "UI/Mainline/Tooltips.lua", "UI/Settings.lua", "UI/ModernAH/Blizzard.lua",
    "UI/ModernAH/Auctionator.lua", "UI/TradeSkillMasterBags.lua", "UI/TradeSkillMaster.lua", "UI/Events.lua",
  ]);
});

test("other clients load only matching modules and cannot start the Forever addon", () => {
  for (const client of ["standard", "mists", "tbc", "vanilla"]) {
    const files = modulesFor(manifest, client);
    assert.ok(files.includes("Core/Prices.lua"));
    assert.ok(!files.includes("Core/Forever/Market.lua") && !files.includes("UI/Events.lua"));
    assert.equal(files.includes("Core/Mainline/Crafts.lua"), client === "standard");
    assert.equal(files.includes("Core/Mainline/Merchant.lua"), client === "standard");
    assert.equal(files.includes("Core/ModernAH/Purchases.lua"), client === "standard" || client === "mists");
    assert.equal(files.includes("UI/ModernAH/Blizzard.lua"), client === "standard" || client === "mists");
  }
});

test("exclusions override an allowed family or client", () => {
  const files = parseToc([
    "Shared.lua [ExcludeLoadGameType classic]",
    "Retail.lua [AllowLoadGameType mainline][ExcludeLoadGameType camelot]",
    "Legacy.lua [AllowLoadGameType classic][ExcludeLoadGameType mists]",
  ].join("\n"));
  assert.deepEqual(modulesFor(files, "camelot"), ["Shared.lua"]);
  assert.deepEqual(modulesFor(files, "standard"), ["Shared.lua", "Retail.lua"]);
  assert.deepEqual(modulesFor(files, "vanilla"), ["Legacy.lua"]);
  assert.deepEqual(modulesFor(files, "mists"), []);
});

test("invalid filters and unknown clients fail instead of silently losing files", () => {
  assert.throws(() => parseToc("File.lua [AllowLoadGameType camelot"), /Invalid Lua entry/);
  assert.throws(() => parseToc("File.lua [AllowLoadGameType camelott]"), /Unknown TOC game type/);
  assert.throws(() => modulesFor(manifest, "other"), /Unknown WoW client/);
});
