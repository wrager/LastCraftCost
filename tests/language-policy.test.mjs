import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import test from "node:test";
import { checkSnapshot, checkText } from "../scripts/language-policy.mjs";

const sample = "\u0442\u0435\u0441\u0442";
const locale = "LastCost/Core/Locale.lua";
const toc = "LastCost/LastCost.toc";
const read = path => readFileSync(path, "utf8");
const catalog = read(locale);
const unit = catalog.match(/ruRU = \{[^}]*?\bunit = "([^"]+)"/)[1];

function check(path, text) {
  const files = new Map([[locale, Buffer.from(catalog)], [toc, readFileSync(toc)]]);
  files.set(path, Buffer.from(text));
  checkSnapshot(files);
}

test("paths, Markdown, dotfiles, policy code and messages use ASCII", () => {
  for (const path of ["README.md", "docs/note.md", ".config", "scripts/language-policy.mjs", "file.xyz"]) {
    assert.throws(() => check(path, "English\n" + sample), /line 2/);
  }
  assert.throws(() => check(sample + ".lua", "English"), /ASCII/);
  assert.throws(() => checkText("Subject\n\n" + sample), /line 3/);
  assert.throws(() => check("code.lua", Buffer.from([0xff])), /encoded data/);
  assert.throws(() => check("asset.bin", "abc\0"), /ASCII/);
  assert.throws(() => check("code.lua", "\ufeffcode"), /ASCII/);
});

test("only developer Markdown permits a single final credit", () => {
  const signature = "\u{1f916} Generated with Test Model 1 (High)";
  const dev = "docs/dev/note.md";
  check(dev, "Text\r\n" + signature + "\r\n");
  check("docs/dev/archive/spec.md", signature);
  for (const text of [signature + "\nMore", "Prefix " + signature, signature + "\n" + signature]) {
    assert.throws(() => check(dev, text), /ASCII/);
  }
  check(dev, "Generated with npm run build.\n" + signature);
  check("README.md", "The tooltip reads `Generated with 3 bars`.");
  for (const path of ["README.md", "docs/Concept.md", "AGENTS.md", "CLAUDE.md", "CHECKS.md",
    "docs/Auctionator.md", "docs/tasks.md", "docs/WoW_Forever_Loss_Protection_Spec.md", "docs/dev/script.lua"]) {
    assert.throws(() => check(path, signature), /ASCII/);
    assert.throws(() => check(path, "Green `\u25b2` means profit, red `\u25bc` means loss"), /ASCII/);
  }
});

test("translations allow only the matching script and localization fields", () => {
  check(locale, catalog);
  const line = catalog.split("\n").find(row => row.includes(unit));
  for (const replacement of [line + " -- " + sample, line + ' Bad_key = "' + sample + '",', "-- " + line]) {
    assert.throws(() => check(locale, catalog.replace(line, replacement)), /ASCII/);
  }
  assert.throws(() => check(locale, catalog.replace("LastCost: Crafted", sample)), /ASCII/);
  assert.throws(() => check(locale, "--[[\n" + catalog + "\n]]"), /ASCII/);
  assert.throws(() => check(toc, "## Author: " + sample), /ASCII/);
  assert.throws(() => check(toc, "## Notes-frFR: " + sample), /ASCII/);
  assert.throws(() => check(toc, "## Notes-ruRU: " + sample + "\u00a0"), /ASCII/);
  check(toc, "## Notes-ruRU: " + sample);
});

test("price priority labels and hints follow the locale script", () => {
  for (const field of ["pricePriority", "pricePriorityHint", "newLabel2"]) {
    const setting = field + ' = "' + sample + '",';
    check(locale, "local locales = {\nruRU = {\n" + setting + "\n},\n}");
    assert.throws(() => check(locale, "local locales = {\nfrFR = {\n" + setting + "\n},\n}"), /ASCII/);
    assert.throws(() => check("LastCost/UI/Settings.lua", setting), /ASCII/);
  }
});

test("tests and scripts cannot contain translations, including exact locale matches", () => {
  for (const path of ["tests/selling.lua", "tests/tooltips.lua", "tests/workflow.lua", "tests/fixtures/auctionator-selling.lua", "scripts/test.mjs"]) {
    assert.throws(() => check(path, 'assert(label == "' + unit + '")'), /ASCII/);
    assert.throws(() => check(path, "-- " + sample), /ASCII/);
  }
});

test("only the Core locale path permits the catalog and Chinese punctuation", () => {
  const text = 'local locales = {\nzhCN = {\nnewHint = "\u6c49\u3001\uff0c",\n},\n}';
  check(locale, text);
  for (const content of [text, "return {}"]) {
    assert.throws(() => check("LastCost/Locale.lua", content), /Use LastCost\/Core\/Locale\.lua/);
  }
});

test("old addon paths and localization exemptions are limited to pre-rename history", () => {
  const files = new Map([
    ["LastCraftCost/Icon.tga", readFileSync("LastCost/Icon.tga")],
    ["LastCraftCost/Core/Locale.lua", Buffer.from(catalog)],
    ["LastCraftCost/LastCraftCost.toc", readFileSync(toc)],
    ["LastCraftCost/UI/Settings.lua", Buffer.from("return {}\n")],
  ]);
  checkSnapshot(files, { revision: "ff1736f21c647a5ec9e55ead7b44456749524667", beforeRename: true });
  for (const [path, bytes] of [...files, ["LastCraftCost", Buffer.from("return {}\n")]]) {
    assert.throws(() => checkSnapshot(new Map([[path, bytes]])), /Use LastCost\/ instead of LastCraftCost\//);
  }
  files.set("LastCraftCost/UI/Settings.lua", Buffer.from(sample));
  assert.throws(() => checkSnapshot(files, { beforeRename: true }), /ASCII/);
});

test("the historical flat locale is allowed only at its original commit", () => {
  const files = new Map([["LastCraftCost/Locale.lua", Buffer.from(catalog)]]);
  const revision = "7e299f9b2a1a4ca3e35f0609f431066e839c8d21";
  checkSnapshot(files, { revision, beforeRename: true });
  assert.throws(() => checkSnapshot(files, { beforeRename: true }), /Use LastCost\/Core\/Locale\.lua/);
  assert.throws(() => checkSnapshot(files, { revision }), /Use LastCost\/ instead of LastCraftCost\//);
});

test("locale errors point to the original line in comments and literals", () => {
  const prefix = "-- header\n-- ascii\n";
  for (const token of ["-- " + sample, "local s = '" + sample + "'", "[[" + sample + "]]"]) {
    assert.throws(() => check(locale, prefix + token), /line 3$/);
  }
  assert.throws(() => check(locale, prefix + "--[[\n" + sample + "]]"), /line 4$/);
});

test("locale tokens retain escaped newlines in both kinds of quotes", () => {
  for (const newline of ["\n", "\r\n"]) {
    for (const quote of ['"', "'"]) {
      const note = "local note = " + quote + "a\\" + newline + "b [[" + quote + newline;
      check(locale, note + catalog);
      assert.throws(() => check(locale, note + "-- " + sample), /line 3$/);
    }
  }
});

test("quoted text and line comments cannot open a Lua long block", () => {
  for (const value of [sample + "--" + sample, '\\"' + sample + '\\"', "[[" + sample + "]]", "[=[" + sample]) {
    const row = 'label = "' + value + '", -- ';
    const translation = "local locales = {\nruRU = {\n" + row;
    check(locale, translation + "comment\n},\n}");
    assert.throws(() => check(locale, translation + sample + "\n},\n}"), /ASCII/);
  }
  check(locale, "-- Example [[\n" + catalog);
  assert.throws(() => check(locale, "--[=[\n" + catalog + "\n]=]"), /ASCII/);
});

test("only PNG screenshots with a header are accepted in docs/images", () => {
  const path = "docs/images/demo.png";
  const bytes = Buffer.from("89504e470d0a1a0a0000000d49484452000000010000000108060000001f15c489", "hex");
  check(path, bytes);
  assert.throws(() => check("docs/demo.png", bytes));
  assert.throws(() => check(path, bytes.subarray(1)), /PNG/);
  assert.throws(() => check(path, bytes.subarray(0, 16)), /PNG/);
  bytes[12] = 0;
  assert.throws(() => check(path, bytes), /PNG/);
});

test("the image exemption requires the expected TGA layout and path", () => {
  const icon = "LastCost/Icon.tga";
  const bytes = readFileSync(icon);
  check(icon, bytes);
  assert.throws(() => check("other.tga", bytes));
  assert.throws(() => check(icon, bytes.subarray(1)), /TGA/);
  bytes[2] = 0;
  assert.throws(() => check(icon, bytes), /TGA/);
});
