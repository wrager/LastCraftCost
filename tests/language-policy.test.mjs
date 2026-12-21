import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import test from "node:test";
import { checkSnapshot, checkText } from "../scripts/language-policy.mjs";

const sample = "\u0442\u0435\u0441\u0442";
const locale = "LastCraftCost/Locale.lua";
const toc = "LastCraftCost/LastCraftCost.toc";
const read = path => readFileSync(path, "utf8");
const catalog = read(locale);
const unit = catalog.match(/ruRU = \{\s+.*unit = "([^"]+)"/)[1];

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

test("only the documented markers and the final credit may use symbols", () => {
  const signature = "\u{1f916} Generated with Test Model 1";
  check("README.md", read("README.md"));
  check("docs/note.md", "Text\r\n" + signature + "\r\n");
  assert.throws(() => check("README.md", "Other \u25b2"), /ASCII/);
  assert.throws(() => check("CHECKS.md", signature + "\nMore"), /ASCII/);
  assert.throws(() => check("CHECKS.md", "Prefix " + signature), /ASCII/);
  assert.throws(() => check("script.lua", signature), /ASCII/);
  assert.throws(() => check("README.md", read("README.md") + signature), /ASCII/);
});

test("translations allow only the matching script and localization fields", () => {
  check(locale, catalog);
  const line = catalog.split("\n").find(row => row.includes(unit));
  for (const replacement of [line + " -- " + sample, line + ' other = "' + sample + '",', "-- " + line]) {
    assert.throws(() => check(locale, catalog.replace(line, replacement)), /ASCII/);
  }
  assert.throws(() => check(locale, catalog.replace("Last crafted", sample)), /ASCII/);
  assert.throws(() => check(locale, "--[[\n" + catalog + "\n]]"), /ASCII/);
  assert.throws(() => check(toc, "## Author: " + sample), /ASCII/);
  assert.throws(() => check(toc, "## Notes-frFR: " + sample), /ASCII/);
  assert.throws(() => check(toc, "## Notes-ruRU: " + sample + "\u00a0"), /ASCII/);
  check(toc, "## Notes-ruRU: " + sample);
});

test("price priority labels and hints follow the locale script", () => {
  for (const field of ["pricePriority", "pricePriorityHint"]) {
    const setting = field + ' = "' + sample + '",';
    check(locale, "local locales = {\nruRU = {\n" + setting + "\n},\n}");
    assert.throws(() => check(locale, "local locales = {\nfrFR = {\n" + setting + "\n},\n}"), /ASCII/);
    assert.throws(() => check("LastCraftCost/Settings.lua", setting), /ASCII/);
  }
});

test("an expected price does not exempt an attachment on the same line", () => {
  const path = "tests/workflow.lua";
  const row = read(path).split("\n").find(line => line.includes(unit) && line.includes("Attachment"));
  assert.ok(row);
  check(path, row.replace("Attachment", "Letter"));
  assert.throws(() => check(path, row.replace("Attachment", sample)), /ASCII/);
  assert.throws(() => check(path, row.replace(unit, sample)), /ASCII/);
  assert.throws(() => check(path, row + " -- " + sample), /ASCII/);
  assert.throws(() => check(path, "--[=[\n" + row + "\n]=]"), /ASCII/);
  assert.throws(() => check(path, "error(" + JSON.stringify(unit) + ")"), /ASCII/);
});

test("only matching values from this snapshot are allowed in translation tests", () => {
  for (const path of ["tests/selling.lua", "tests/tooltips.lua", "tests/fixtures/auctionator-selling.lua", "scripts/test.mjs"]) {
    const text = read(path);
    check(path, text);
    const changed = text.replace(/[^\x00-\x7f]+/, sample);
    assert.notEqual(text, changed);
    assert.throws(() => check(path, changed), /ASCII/);
    assert.throws(() => check(path, text + "\n-- " + sample), /ASCII/);
    if (path === "scripts/test.mjs") assert.throws(() => check(path, "/*\n" + text + "\n*/"), /ASCII/);
  }
});

test("the image exemption requires the expected TGA layout and path", () => {
  const icon = "LastCraftCost/Icon.tga";
  const bytes = readFileSync(icon);
  check(icon, bytes);
  assert.throws(() => check("other.tga", bytes));
  assert.throws(() => check(icon, bytes.subarray(1)), /TGA/);
  bytes[2] = 0;
  assert.throws(() => check(icon, bytes), /TGA/);
});
