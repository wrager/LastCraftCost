const localeFile = "LastCraftCost/Locale.lua";
const manifest = "LastCraftCost/LastCraftCost.toc";
const utf8 = new TextDecoder("utf-8", { fatal: true, ignoreBOM: true });
const nonAscii = /[^\t\r\n\x20-\x7e]/;
const latin = /\p{Script=Latin}/u;
const chinese = /[\p{Script=Han}\u3002\uff1a]/u;
const scripts = {
  deDE: latin, esES: latin, esMX: latin, frFR: latin, itIT: latin, ptBR: latin,
  ruRU: /\p{Script=Cyrillic}/u, koKR: /\p{Script=Hangul}/u, zhCN: chinese, zhTW: chinese,
};

export function checkText(text) {
  const index = text.search(nonAscii);
  if (index >= 0) {
    throw new Error("Expected ASCII on line " + text.slice(0, index).split("\n").length);
  }
}

function localized(locale, value) {
  for (const char of value) {
    if (nonAscii.test(char) && !scripts[locale]?.test(char)) return false;
  }
  return true;
}

function checkBlocks(path, text) {
  const blocks = path === "scripts/test.mjs" ? /\/\*[\s\S]*?(?:\*\/|$)/g : /\[(=*)\[[\s\S]*?(?:\]\1\]|$)/g;
  for (const match of text.matchAll(blocks)) {
    if (nonAscii.test(match[0])) {
      const line = text.slice(0, match.index).split("\n").length;
      throw new Error("Expected ASCII in block starting on line " + line);
    }
  }
}

const localeField = /(?:^|, )(lastCraft|age|unit|saleProfit|quantity|single|breakEven|profit|daySuffix|monthDay|months|pricePriority|pricePriorityHint) = ("[^"\\]*"|\{ "[^"\\]*"(?:, "[^"\\]*"){11} \}|locales\.esES\.\w+)(?=,|$)/g;

function parseLocales(text, catalog) {
  let locale;
  let inTable = false;
  return text.split("\n").map(line => {
    const code = line.split("--", 1)[0].trim();
    if (code === "local locales = {") inTable = true;
    if (code === "}") inTable = false;
    if (code === "}," || code === "}") locale = undefined;
    const key = inTable ? code.match(/^([a-z]{2}[A-Z]{2}) = \{$/) : code.match(/^locales\.(esMX) = \{$/);
    if (key) {
      locale = key[1];
      catalog[locale] = {};
    }
    if (!locale) return line;

    const fields = catalog[locale];
    const data = code.replace(localeField, (match, field, raw) => {
      if (raw.startsWith("locales.")) {
        fields[field] = catalog.esES?.[field];
      } else if (field === "months" && raw.startsWith("{")) {
        fields.months = [...raw.matchAll(/"([^"]*)"/g)].map(m => m[1]);
      } else if (field !== "months" && raw.startsWith('"')) {
        fields[field] = raw.slice(1, -1);
      } else {
        return match;
      }
      if (!localized(locale, raw)) return match;
      return ",";
    });
    if (!/^,+$/.test(data)) return line;
    return line.replace(code, "");
  }).join("\n");
}

function parseManifest(text, catalog) {
  return text.replace(/^## (Notes|Category)-([a-z]{2}[A-Z]{2}): ([^\r\n]+)$/gm, (line, field, locale, value) => {
    if (!localized(locale, value)) return line;
    if (field === "Category" && locale === "ruRU") catalog.category = value;
    return "";
  });
}

function expectedRow(table, entry) {
  const { lastCraft, age, unit, saleProfit, single, quantity, breakEven, profit, months, daySuffix, monthDay } = entry;
  if (table === "quantities") return JSON.stringify(quantity);
  if (table === "labels") {
    const one = single ?? quantity?.replace("%d", "1");
    return JSON.stringify([saleProfit, " " + one]);
  }
  const date = monthDay ? monthDay.replace("%d", "12").replace("%d", "20") : "20" + (daySuffix ?? " ") + months?.[11];
  return JSON.stringify([lastCraft, age, " " + unit, date + " 20:10", breakEven, profit]);
}

function testValues(path, text, catalog) {
  const ru = catalog.ruRU;
  if (path === "scripts/test.mjs") {
    const category = "assert.match(toc, /^## Category-ruRU: " + catalog.category + "$/m);";
    return text.split("\n").map(line => line.trim() === category ? "" : line).join("\n");
  }
  const tables = {
    "tests/selling.lua": ["labels"],
    "tests/tooltips.lua": ["translations", "quantities"],
    "tests/workflow.lua": [],
    "tests/fixtures/auctionator-selling.lua": [],
  };
  if (!Object.hasOwn(tables, path)) return text;
  let table;
  return text.split("\n").map(line => {
    const code = line.split("--", 1)[0].trim();
    if (code === "}") table = undefined;
    const start = code.match(/^local (\w+) = \{$/);
    if (start && tables[path].includes(start[1])) table = start[1];
    if (!nonAscii.test(code)) return line;
    if (table) {
      const remaining = code.replace(/(?:^|, )([a-z]{2}[A-Z]{2}) = ("[^"]*"|\{ "[^"]*"(?:, "[^"]*")* \})(?=,|$)/g, (match, locale, raw) => {
        const entry = catalog[locale === "ptPT" ? "ptBR" : locale];
        const value = raw.startsWith("{") ? [...raw.matchAll(/"([^"]*)"/g)].map(m => m[1]) : raw.slice(1, -1);
        return entry && JSON.stringify(value) === expectedRow(table, entry) ? "," : match;
      });
      if (/^,+$/.test(remaining)) return line.replace(code, "");
    }
    if (!ru || !code.startsWith("assert(") || !code.endsWith(")")) return line;
    let result = code;
    if (path === "tests/selling.lua" && code === 'assert(costLabel.text == "' + ru.lastCraft + ':")') result = "";
    if (path === "tests/workflow.lua") {
      const date = "20 " + ru.months?.[11] + " 20:10";
      result = code.replace(/tip:GetLeftLine\(([13]) \+ offset\)\.value == "([^"]*)"/g, (match, row, value) => {
        const ages = [0, 1].map(day => ru.lastCraft + ": " + ru.age?.replace("%d", day));
        return (row === "1" ? ages.includes(value) : value === date) ? "" : match;
      });
    }
    if (path === "tests/workflow.lua" || path === "tests/fixtures/auctionator-selling.lua") {
      const field = path === "tests/workflow.lua" ? /value\((?:1|[1456] \+ offset)\)/ : /form\.TitleArea\.labels\[4\]\.text/;
      const price = new RegExp(field.source + ' == "[+-]?<\\d+> ([^"]+)"', "g");
      result = result.replace(price, (match, unit) => {
        const count = unit.match(/\d+/)?.[0];
        const expected = count ? ru.quantity?.replace("%d", count) : ru.unit;
        return unit === expected ? "" : match;
      });
    }
    return line.replace(code, () => result);
  }).join("\n");
}

function documentation(path, text) {
  if (path === "README.md") {
    text = text.replace("Green `\u25b2` means profit, red `\u25bc` means loss", "");
  }
  if (/^(?:README|CHECKS|docs\/.+)\.md$/.test(path)) {
    return text.replace(/\u{1f916} Generated with [A-Za-z0-9][A-Za-z0-9 .+-]*(?:\r?\n)?$/u, (line, offset) =>
      offset === 0 || text[offset - 1] === "\n" ? "" : line);
  }
  return text;
}

function checkIcon(bytes) {
  if (bytes.length !== 18 + 128 * 128 * 4 || bytes[0] || bytes[1] || bytes[2] !== 2 ||
      bytes.readUInt16LE(12) !== 128 || bytes.readUInt16LE(14) !== 128 || bytes[16] !== 32) {
    throw new Error("Expected an uncompressed 128x128 32-bit TGA icon");
  }
}

export function checkSnapshot(files) {
  const catalog = {};
  for (const path of new Set([localeFile, manifest, ...files.keys()])) {
    if (!files.has(path)) continue;
    const bytes = files.get(path);
    try {
      checkText(path);
      if (path === "LastCraftCost/Icon.tga") {
        checkIcon(bytes);
        continue;
      }
      const text = utf8.decode(bytes);
      if (path.endsWith(".lua") || path === "scripts/test.mjs") checkBlocks(path, text);
      let remaining;
      if (path === localeFile) remaining = parseLocales(text, catalog);
      else if (path === manifest) remaining = parseManifest(text, catalog);
      else if (path.endsWith(".md")) remaining = documentation(path, text);
      else remaining = testValues(path, text, catalog);
      checkText(remaining);
    } catch (error) {
      throw new Error(path + ": " + error.message);
    }
  }
}
