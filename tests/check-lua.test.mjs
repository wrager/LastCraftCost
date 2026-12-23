import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { mkdirSync, mkdtempSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { dirname, join } from "node:path";
import test from "node:test";
import { fileURLToPath } from "node:url";

const script = fileURLToPath(new URL("../scripts/check-lua.mjs", import.meta.url));
const toc = "LastCraftCost/LastCraftCost.toc";

function check(t, files, error) {
  const cwd = mkdtempSync(join(tmpdir(), "lastcraftcost-lua-"));
  t.after(() => rmSync(cwd, { recursive: true, force: true }));
  mkdirSync(join(cwd, "tests"));
  for (const [path, text] of Object.entries({ [toc]: "UI/Events.lua", ...files })) {
    const file = join(cwd, path);
    mkdirSync(dirname(file), { recursive: true });
    writeFileSync(file, text);
  }
  const result = spawnSync(process.execPath, [script], { cwd, encoding: "utf8", windowsHide: true });
  if (result.error) throw result.error;
  assert.equal(result.status, error ? 1 : 0, result.stderr);
  if (error) assert.match(result.stderr, error);
}

test("Lua 5.1 compiles addon and test files without executing them or restricting names and length", t => {
  check(t, {
    "LastCraftCost/Core/Service.lua": 'local _, ns = ...\nns.Helper = { Item = 2841, label = "Generated with 3 bars" }',
    "LastCraftCost/UI/TradeSkillMaster.lua": "\n".repeat(300) + 'error("do not run")',
    "tests/nested/sample.lua": "return CreateFrame()",
  });
});

test("Lua syntax errors identify the addon or test file and line", t => {
  check(t, { "LastCraftCost/UI/Widgets.lua": "local x =" }, /Widgets\.lua:1/);
  check(t, { "tests/nested/sample.lua": "return 1 // 2" }, /sample\.lua:1/);
});

test("Forever must load the entry point last", t => {
  check(t, { [toc]: "Core/Quote.lua\nUI/Events.lua [ExcludeLoadGameType camelot]" },
    /Forever must load UI\/Events.lua last/);
});
