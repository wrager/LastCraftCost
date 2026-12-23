import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { mkdirSync, mkdtempSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { dirname, join } from "node:path";
import test from "node:test";
import { fileURLToPath } from "node:url";

const script = fileURLToPath(new URL("../scripts/check-lua.mjs", import.meta.url));
const core = "LastCraftCost/Core/Quote.lua";
const ui = "LastCraftCost/UI/Widgets.lua";

function check(t, files, error) {
  const cwd = mkdtempSync(join(tmpdir(), "lastcraftcost-lua-"));
  t.after(() => rmSync(cwd, { recursive: true, force: true }));
  for (const [path, text] of Object.entries(files)) {
    const file = join(cwd, path);
    mkdirSync(dirname(file), { recursive: true });
    writeFileSync(file, text);
  }
  const result = spawnSync(process.execPath, [script], { cwd, encoding: "utf8", windowsHide: true });
  if (result.error) throw result.error;
  assert.equal(result.status, error ? 1 : 0, result.stderr);
  if (error) assert.match(result.stderr, error);
}

test("Lua 5.1 compiles addon and test chunks without executing them", t => {
  check(t, { [core]: 'error("do not run")', "tests/nested/sample.lua": "return CreateFrame()" });
  check(t, { [ui]: "local x =" }, /Widgets\.lua:1/);
  check(t, { "tests/nested/sample.lua": "return 1 // 2" }, /sample\.lua:1/);
});

test("the 250 line limit includes UI modules and excludes tests", t => {
  const line = "print(1)\r\n";
  check(t, { [core]: line.repeat(250), "tests/sample.lua": line.repeat(251) });
  check(t, { [ui]: line.repeat(250) + "return" }, /Widgets\.lua.*251 lines/);
});

test("the TradeSkillMaster adapter has a 220 line limit", t => {
  const path = "LastCraftCost/UI/TradeSkillMaster.lua";
  check(t, { [path]: "\n".repeat(220) });
  check(t, { [path]: "\n".repeat(220) + "return" }, /TradeSkillMaster\.lua.*221 lines exceeds 220/);
});

test("Forever must load the entry point last and keep client-specific Core modules independent of UI", t => {
  const toc = "LastCraftCost/LastCraftCost.toc";
  check(t, { [toc]: "UI\\Events.lua [ExcludeLoadGameType camelot]" }, /Forever must load UI\/Events.lua last/);
  check(t, { "LastCraftCost/Core/Forever/Market.lua": "return CreateFrame()" }, /Core cannot use CreateFrame/);
});

test("module and namespace names must describe their role", t => {
  check(t, { [core]: "ns.SaveBatch = function() end" });
  check(t, { "LastCraftCost/UI/Helpers.lua": "return 1" }, /Helpers\.lua.*name/);
  check(t, { [core]: "ns --[[note]]\n . Manager = {}" }, /ns\.Manager/);
});

test("only UI code can refer to UI identifiers outside strings and comments", t => {
  check(t, {
    [ui]: "ns.ShowMarker = CreateFrame()",
    [core]: [
      'local a = "escaped \\" CreateFrame" -- ns.Helpers',
      "local b = 'escaped \\' ns.Util'",
      "local c = [==[GetText ]] Settings ]==]",
      "--[=[ -- ]]",
      "GameTooltip ]=]",
      "return ns.MySettings",
    ].join("\n"),
  });
  check(t, { [core]: "local a = '--' --[[abc]] return ns.ShowSale" }, /Quote\.lua.*ShowSale/);
  for (const name of ["ScheduleRefresh", "RefreshTooltips", "SafeCallAdapter", "BlizzardAdapter",
    "AuctionatorAdapter", "TSMAdapter", "RegisterSettings", "CreateSecureDelegate"]) {
    check(t, { [core]: "return ns." + name }, new RegExp("Core cannot use " + name));
  }
  check(t, { [core]: "local x = [=[ignored]=]\nreturn CreateFrame()" }, /Quote\.lua.*CreateFrame/);
  check(t, { [ui]: "return ns.GetQuote == nil and ns.HasPrices ~= false" });
  check(t, { [ui]: "function ns.UntrackedOverlay() end" }, /Widgets\.lua.*UntrackedOverlay.*uiNames/);
  check(t, { [ui]: "ns.untrackedState = true" }, /Widgets\.lua.*untrackedState.*uiNames/);
});

test("Lua UI boundaries cover client and auction addon identifiers", t => {
  for (const name of [
    "SettingsPanel", "ItemRefTooltip", "ShoppingTooltip1", "ShoppingTooltip2", "IsShiftKeyDown",
    "GetMoneyString", "GetCoinTextureString", "C_CurrencyInfo", "GetClassColor", "C_AuctionHouse",
    "Item", "ItemLocation", "ScrollBoxListMixin", "AuctionatorSellingTabMixin", "AuctionatorCancellingFrameMixin",
    "BROWSE", "BUYOUT", "MAXIMUM_BID_PRICE", "AUCTION_HOUSE_BUYOUT_LABEL", "AUCTION_HOUSE_QUANTITY_LABEL",
    "AUCTION_STACK_SIZE",
  ]) {
    check(t, { [core]: "return " + name }, new RegExp("Core cannot use " + name));
  }
});

for (const [syntax, source] of [
  ["first target", "ns.Overlay, ns.ShowMarker = 1, 2"],
  ["middle target", "a, ns.Overlay, frame[slot(i, j)] = 1, 2, 3"],
  ["method", "function ns:Overlay() end"],
  ["quoted key", 'ns["Overlay"] = 1'],
  ["parenthesized table", "(ns).Overlay = 1"],
  ["parenthesized string", 'ns[("Overlay")] = 1'],
  ["long string", "ns[ [=[\nOverlay]=] ] = 1"],
  ["decimal escape", 'ns["\\79verlay"] = 1'],
  ["parenthesized target", "local _, ui = ...; (ui).Overlay, ui.ShowSale = 1, 2"],
  ["renamed namespace", "local _, addon = ...; function addon.Overlay() end"],
  ["renamed target", "local name, ui = ...; ui['Overlay'], value = true, false"],
]) {
  test("Lua UI boundaries catch an unregistered export via " + syntax, t => {
    check(t, { [ui]: source }, /Widgets\.lua.*Overlay.*uiNames/);
  });
}

test("direct namespace fields use the same names in both layers", t => {
  for (const path of [core, ui]) {
    for (const field of ["addon.Helpers", "(addon).Helpers", "addon['Helpers']", "addon[ [[Helpers]] ]"]) {
      check(t, { [path]: "local _, addon = ...; " + field + " = {}" }, /vague name addon\.Helpers/);
    }
  }
  check(t, { [core]: 'return ns["ShowSale"]' }, /Core cannot use ShowSale/);
  check(t, { [ui]: 'ns["\\x4fverlay"] = 1' }, /ns\.x4fverlay/);
  check(t, { [ui]: 'ns[[Helpers]]; ns[=[Helpers]=]; ns["\\83howSale"] = 1; f(ns).Overlay = 1' });
});

test("Lua UI boundaries accept reads, registered exports and unrelated fields", t => {
  check(t, {
    [core]: 'return "SettingsPanel" -- ItemRefTooltip',
    [ui]: [
      "local panel = SettingsPanel",
      "local _, addon = ...",
      "function addon:ShowMarker() end",
      'addon["ShowSale"], addon.adapterDegraded = nil, false',
      "local a, b = addon.GetQuote, addon['HasPrices']",
      "local values = { addon.GetQuote, label = 'addon.Overlay = 1' }",
      "addon:GetQuote(addon.CraftEvents, values)",
      "addon[key] = true",
      "frame.addon.Overlay = panel",
      "return addon['GetQuote'] == a, addon.HasPrices ~= b",
    ].join("\n"),
  });
  check(t, { [ui]: "return { ns.GetQuote, value = ns['HasPrices'] }" });
});

test("Lua UI boundaries keep the module namespace across variadic callbacks", t => {
  const callback = "local _, addon = ...; local function callback(...) local _, row = ...; row.label = 1 end";
  check(t, { [ui]: callback });
  check(t, { [ui]: callback + "; addon.Overlay = 1" }, /Widgets\.lua.*Overlay.*uiNames/);
});

test("removed auction and tooltip APIs cannot return in either addon layer", t => {
  check(t, { [ui]: "return 'auctionList' -- CancelError", "tests/sample.lua": "return GetLootSlotLink()" });
  check(t, { [core]: "return ns.AuctionUnavailable(42)" }, /Quote\.lua.*AuctionUnavailable/);
  check(t, { [ui]: "local pendingSuffixes = {}" }, /Widgets\.lua.*pendingSuffixes/);
  check(t, { [ui]: "return GetTradeTargetItemLink(1)" }, /Widgets\.lua.*GetTradeTargetItemLink/);
  check(t, { [ui]: "return rememberLogItems()" }, /Widgets\.lua.*rememberLogItems/);
  for (const name of ["CreateSettingsListSectionHeaderInitializer", "AddShownPredicate", "SettingsInbound",
    "RefreshSettingsStatus"]) {
    check(t, { [ui]: "return " + name }, new RegExp("Widgets\\.lua.*" + name));
  }
});

test("source files cannot carry documentation signatures even in comments", t => {
  const signature = "Generated\x20with Test";
  check(t, { "scripts/demo.mjs": "// " + signature }, /demo\.mjs.*signature/);
  check(t, { "tests/fixture.lua": "-- " + signature }, /fixture\.lua.*signature/);
});
