const localeFiles = new Set(["LastCraftCost/Locale.lua", "LastCraftCost/Core/Locale.lua"]);
const manifest = "LastCraftCost/LastCraftCost.toc";
const utf8 = new TextDecoder("utf-8", { fatal: true, ignoreBOM: true });
const nonAscii = /[^\t\r\n\x20-\x7e]/;
const latin = /\p{Script=Latin}/u;
const chinese = /[\p{Script=Han}\u3001\u3002\uff0c\uff1a]/u;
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

const localeField = /(?:^|, )[a-z][A-Za-z0-9]* = ("[^"\\]*"|\{ "[^"\\]*"(?:, "[^"\\]*"){11} \}|locales\.esES\.\w+)(?=,|$)/g;

function parseLocales(text) {
  for (const match of text.matchAll(/\[(=*)\[[\s\S]*?(?:\]\1\]|$)/g)) checkText(match[0]);
  let locale;
  let inTable = false;
  return text.split("\n").map(line => {
    const code = line.split("--", 1)[0].trim();
    if (code === "local locales = {") inTable = true;
    if (code === "}") inTable = false;
    if (code === "}," || code === "}") locale = undefined;
    const key = inTable ? code.match(/^([a-z]{2}[A-Z]{2}) = \{$/) : code.match(/^locales\.(esMX) = \{$/);
    if (key) locale = key[1];
    if (!locale) return line;
    const data = code.replace(localeField, (match, raw) => localized(locale, raw) ? "," : match);
    return /^,+$/.test(data) ? line.replace(code, "") : line;
  }).join("\n");
}

function parseManifest(text) {
  return text.replace(/^## (?:Notes|Category)-([a-z]{2}[A-Z]{2}): ([^\r\n]+)$/gm,
    (line, locale, value) => localized(locale, value) ? "" : line);
}

function documentation(path, text) {
  if (path === "README.md") {
    text = text.replace("Green `\u25b2` means profit, red `\u25bc` means loss", "");
  }
  if (/^(?:README|CHECKS|docs\/(?:dev\/.+|Concept|Auctionator|tasks|WoW_Forever_Loss_Protection_Spec))\.md$/.test(path)) {
    return text.replace(/\u{1f916} Generated\x20with [A-Za-z0-9][A-Za-z0-9 .+()-]*(?:\r?\n)?$/u, (line, offset) =>
      offset === 0 || text[offset - 1] === "\n" ? "" : line);
  }
  return text;
}

export function checkIcon(bytes) {
  if (bytes.length !== 18 + 128 * 128 * 4 || bytes[0] || bytes[1] || bytes[2] !== 2 ||
      bytes.readUInt16LE(12) !== 128 || bytes.readUInt16LE(14) !== 128 || bytes[16] !== 32) {
    throw new Error("Expected an uncompressed 128x128 32-bit TGA icon");
  }
}

export function checkSnapshot(files) {
  for (const [path, bytes] of files) {
    try {
      checkText(path);
      if (path === "LastCraftCost/Icon.tga") {
        checkIcon(bytes);
        continue;
      }
      if (/^docs\/images\/[A-Za-z0-9][A-Za-z0-9._-]*\.png$/.test(path)) {
        if (bytes.length < 33 || !bytes.subarray(0, 16).equals(Buffer.from("89504e470d0a1a0a0000000d49484452", "hex"))) {
          throw new Error("Expected a PNG signature and IHDR chunk");
        }
        continue;
      }
      let text = utf8.decode(bytes);
      if (localeFiles.has(path)) text = parseLocales(text);
      else if (path === manifest) text = parseManifest(text);
      else if (path.endsWith(".md")) text = documentation(path, text);
      checkText(text);
    } catch (error) {
      throw new Error(path + ": " + error.message);
    }
  }
}
