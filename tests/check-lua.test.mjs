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
