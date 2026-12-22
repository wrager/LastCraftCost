import { readFileSync, readdirSync } from "node:fs";
import { join, resolve } from "node:path";
import assert from "node:assert/strict";
import { Lua } from "wasmoon-lua5.1";

const addon = "LastCraftCost";
const read = file => readFileSync(file, "utf8").replace(/^\uFEFF/, "");
const toc = read(join(addon, addon + ".toc"));
const modules = toc.split(/\r?\n/).filter(file => file.endsWith(".lua"));
assert.match(toc, /^## Interface: 16001$/m);
assert.match(toc, /^## Title: LastCraftCost$/m);
assert.doesNotMatch(toc, /^## (?:RequiredDeps|Dependencies):/m);
assert.match(toc, /^## OptionalDeps: Auctionator, TradeSkillMaster$/m);
assert.match(toc, /^## SavedVariables: LastCraftCostDB, LastCraftCostSettings$/m);
assert.deepEqual(modules, [
  "Locale.lua", "Quote.lua", "Prices.lua", "Settings.lua", "Crafts.lua", "Tooltips.lua",
  "Selling.lua", "Blizzard.lua", "TradeSkillMaster.lua", "Events.lua",
]);
assert.deepEqual([...modules].sort(), readdirSync(addon).filter(file => file.endsWith(".lua")).sort());

const locales = ["enUS", "ruRU", "deDE", "esES", "esMX", "frFR", "itIT", "koKR", "ptBR", "zhCN", "zhTW"];
for (const code of locales) {
  const key = code === "enUS" ? "Notes" : "Notes-" + code;
  assert.match(toc, new RegExp("^## " + key + ": \\S", "m"));
  assert.match(toc, new RegExp("^## Category-" + code + ": \\S", "m"));
}

const auctionatorFiles = [
  "Auctionator/Data_Forever/Suffixes.lua",
  "Auctionator/Source/API/Internal.lua",
  "Auctionator/Source/API/v1/GetAuctionPrice.lua",
  "Auctionator/Source/API/v1/GetVendorPrice.lua",
  "Auctionator/Source_ModernAH/Variables/Main.lua",
  "Auctionator/Source/Database/Mixin.lua",
  "Auctionator/Source/Utilities/DBKeyFromLink.lua",
  "Auctionator/Source_ModernAH/Utilities/IsEquipment.lua",
  "Auctionator/Source/Groups/BagCache.lua",
  "Auctionator/Source/Groups/Utilities.lua",
  "Auctionator/Source/Utilities/EventBusMixin.lua",
  "Auctionator/Source/Cancelling/Events.lua",
  "Auctionator/Source/Components/ResultsListing/Mixins/AuctionatorResultsRow.lua",
  "Auctionator/Source_ModernAH/Tabs/ResultsListing/Mixins/CancellingListResultsRow.lua",
  "Auctionator/Source_ModernAH/Utilities/ItemKeyString.lua",
  "Auctionator/Source_ModernAH/Tabs/Cancelling/Mixins/UndercutScan.lua",
  "Auctionator/Source_ModernAH/API/v1/RegisterForDBUpdate.lua",
];

const localSources = new Map([
  ["installed", auctionatorFiles],
  ["tsm-installed", [
    "TradeSkillMaster/App/API.lua",
    "TradeSkillMaster/LibTSMUtil/Source/Format/MoneyFormatter.lua",
    "TradeSkillMaster/LibTSMTypes/Source/Item/BonusIds.lua",
    "TradeSkillMaster/LibTSMTypes/Source/Item/ItemString.lua",
    "TradeSkillMaster/LibTSMService/Source/Item/VendorBuy.lua",
    "TradeSkillMaster/LibTSMService/Source/AuctionDB/AuctionDB.lua",
    "TradeSkillMaster/LibTSMApp/Source/Config/AuctionDBConfig.lua",
  ]],
]);

async function run(suite, locale) {
  const lua = await Lua.create();
  try {
    const chunk = async (name, code) => {
      lua.ctx.sourceText = code;
      lua.ctx.chunkName = "@" + name;
      await lua.doString("assert(loadstring(sourceText, chunkName))(addonName, addon)");
    };
    lua.ctx.addonName = addon;
    lua.ctx.clientLocale = locale;
    await lua.doString(`
      assert(_VERSION == "Lua 5.1")
      addon = {}
      function GetLocale() return clientLocale end
    `);
    if (localSources.has(suite)) {
      assert(process.env.WOW_ADDONS_DIR, "Set WOW_ADDONS_DIR to the local AddOns directory");
      const root = resolve(process.env.WOW_ADDONS_DIR);
      if (suite === "installed") {
        const auctionator = read(join(root, "Auctionator", "Auctionator.toc"));
        for (const code of locales) {
          const field = new RegExp("^## Category-" + code + ": (.+)$", "m");
          assert.equal(toc.match(field)[1], auctionator.match(field)?.[1], code);
        }
      }
      const sources = Object.fromEntries(localSources.get(suite).map(path => [path, read(join(root, path))]));
      lua.ctx.installed = sources;
      await lua.doString(`
        function loadInstalled(path, ...)
          local code = assert(installed[path], path)
          return assert(loadstring(code, "@" .. path))(...)
        end
      `);
    }
    if (suite === "locale") {
      lua.ctx.localeCodes = [...locales, "enGB", "ptPT", "unknown"].join(" ");
      lua.ctx.localeSource = read(join(addon, "Locale.lua"));
    } else if (suite === "workflow" || suite === "auction-status") {
      const chunks = modules.map(file => "(function(...)\n" + read(join(addon, file)) + "\nend)(...);");
      lua.ctx.addonSource = chunks.join("\n");
      await lua.doString('loadAddon = assert(loadstring(addonSource, "@LastCraftCost"))');
    } else {
      for (const file of modules.slice(0, -1)) {
        await chunk(file, read(join(addon, file)));
      }
      if (suite === "events") {
        lua.ctx.eventSource = read(join(addon, "Events.lua"));
        await lua.doString('loadEvents = assert(loadstring(eventSource, "@Events.lua"))');
      }
    }
    if (["selling", "cancelling", "tsm", "auction-status"].includes(suite)) {
      const fixture = join("tests", "fixtures", "selling.lua");
      await chunk(fixture, read(fixture));
    }
    const test = join("tests", suite + ".lua");
    await chunk(test, read(test));
    if (suite === "installed") {
      for (const name of ["selling", "auctionator-selling", "auctionator-cancelling"]) {
        const file = join("tests", "fixtures", name + ".lua");
        await chunk(file, read(file));
      }
    }
    console.log("PASS", suite, suite === "locale" ? "all locales" : locale);
  } finally {
    lua.global.close();
  }
}

const suites = readdirSync("tests").filter(name => name.endsWith(".lua")).map(name => name.slice(0, -4));
const selected = process.argv.slice(2);
for (const suite of selected.length ? selected : suites) {
  assert(suites.includes(suite), "Unknown suite: " + suite);
  if (!selected.length && localSources.has(suite) && !process.env.WOW_ADDONS_DIR) {
    console.log("SKIP", suite, "(WOW_ADDONS_DIR not set)");
    continue;
  }
  const clients = ["tooltips", "selling", "settings"].includes(suite) ? ["enUS", "ruRU", "frFR", "zhCN", "unknown"] : ["ruRU"];
  for (const locale of clients) {
    try {
      await run(suite, locale);
    } catch (error) {
      console.error("FAIL", suite, locale, error.message);
      process.exitCode = 1;
    }
  }
}
