import { readFileSync, readdirSync } from "node:fs";
import { basename } from "node:path";
import { Lua } from "wasmoon-lua5.1";
import { modulesFor, parseToc } from "./toc.mjs";

const vagueName = /^(?:Helpers?|Utils?|Manager|Handler|Wrapper|Common|Service)$/i;
const removedNames = new Set([
  "cancelDeadlines", "AuctionUnavailable", "CancelError", "AuctionCancelled", "pendingSuffixes",
  "SuffixesToLabel", "SuffixesExtraChecks", "rememberLogItems", "identifiesLogItem", "resetEmptyLog",
  "rememberPost", "auctionList", "GetLootSlotLink", "GetTradeTargetItemLink", "GetGuildBankItemLink",
  "GetInventoryItemLink", "CreateSettingsListSectionHeaderInitializer", "AddShownPredicate",
  "SettingsInbound", "RefreshSettingsStatus",
]);
const uiNames = new Set([
  "CreateFrame", "TooltipDataProcessor", "GameTooltip", "Settings", "AuctionHouseFrame",
  "SettingsPanel", "ItemRefTooltip", "ShoppingTooltip1", "ShoppingTooltip2", "IsShiftKeyDown",
  "GetMoneyString", "GetCoinTextureString", "C_CurrencyInfo", "GetClassColor", "C_AuctionHouse",
  "Item", "ItemLocation", "ScrollBoxListMixin", "AuctionatorSellingTabMixin", "AuctionatorCancellingFrameMixin",
  "BROWSE", "BUYOUT", "MAXIMUM_BID_PRICE", "AUCTION_HOUSE_BUYOUT_LABEL", "AUCTION_HOUSE_QUANTITY_LABEL",
  "AUCTION_STACK_SIZE",
  "CreateSecureDelegate", "AuctionatorSellingFrame", "AuctionatorCancellingFrame", "UISpecialFrames",
  "ShowSale", "ShowMarker", "WatchSelling", "RefreshBlizzard", "RefreshSelling", "InCombatLockdown",
  "CanWatchTSM", "CloseTSM", "TickTSM", "RefreshTSM", "OpenTSM", "OnTSMUISettingChanged",
  "AttachTooltips", "RefreshTooltips", "InitSettings", "RegisterSettings", "ScheduleRefresh",
  "SafeCallAdapter", "IsAdapterDegraded", "ResetAdapterBreaker", "adapterDegraded",
  "BlizzardAdapter", "AuctionatorAdapter", "TSMAdapter", "TSMBags",
]);

function* sources(directory = "") {
  for (const file of readdirSync(directory || ".", { withFileTypes: true })) {
    const path = directory + file.name;
    if (file.isDirectory()) {
      if (![".git", "node_modules", "dist"].includes(file.name)) yield* sources(path + "/");
    } else if (file.isFile() && (path === "LastCraftCost/LastCraftCost.toc" || /\.(?:lua|mjs)$/.test(path))) {
      yield path;
    }
  }
}

function* tokens(text) {
  const lexer = /(?:--)?\[(=*)\[|--[^\r\n]*|"(?:\\[\s\S]|[^"\\])*"|'(?:\\[\s\S]|[^'\\])*'|==|~=|<=|>=|\.{2,3}|[A-Za-z_]\w*|\S/g;
  let match;
  while ((match = lexer.exec(text))) {
    const [token, equals] = match;
    if (equals !== undefined) {
      const closing = "]" + equals + "]";
      const end = text.indexOf(closing, lexer.lastIndex);
      if (end < 0) throw new Error("Unclosed Lua block");
      lexer.lastIndex = end + closing.length;
    }
    if (!token.startsWith("--")) yield { value: text.slice(match.index, lexer.lastIndex), start: match.index };
  }
}

function stringKey(token) {
  if (token.startsWith("[")) return token.match(/^\[(=*)\[(?:\r\n?|\n\r?)?([A-Za-z_]\w*)\]\1\]$/)?.[2];
  if (!/^["']/.test(token)) return;
  const value = token.slice(1, -1).replace(/\\(\d{1,3}|.)/g, (_, escape) => {
    if (/^\d/.test(escape)) return String.fromCharCode(Number(escape));
    return "abfnrtv".includes(escape) ? " " : escape;
  });
  return /^[A-Za-z_]\w*$/.test(value) ? value : undefined;
}

function directField(words, i) {
  let start = i, next = i + 1;
  while (words[start - 1] === "(" && words[next] === ")") {
    start--;
    next++;
  }
  const previous = words[start - 1];
  if (previous === "." || previous === ":") return;
  // In f(ns).field the field belongs to the result of f.
  if (start < i && (/^[A-Za-z_]/.test(previous ?? "") || previous === ")" || previous === "]")
      && !/^(return|if|elseif|then|else|do|end|while|until|repeat|and|or|not|in)$/.test(previous)) return;
  const access = words[next++];
  if (access === "." || access === ":") return { start, name: words[next], next: next + 1 };
  if (access !== "[") return;
  let depth = 0;
  while (words[next] === "(") { next++; depth++; }
  const name = stringKey(words[next++]);
  while (depth-- > 0) if (words[next++] !== ")") return;
  if (name && words[next] === "]") return { start, name, next: next + 1 };
}

function checkNamespace(path, text, code, words, core) {
  let namespace = "ns";
  let depth = 0;
  for (const [i, word] of words.entries()) {
    if (word === "function" || word === "if" || word === "do" || word === "repeat") depth++;
    if (word === "end" || word === "until") depth--;
    if (!depth && word === "local" && words[i + 2] === "," && words[i + 4] === "=" && words[i + 5] === "...") {
      namespace = words[i + 3];
    }
    if (word !== namespace) continue;
    const field = directField(words, i);
    if (!field) continue;
    const { start, name, next } = field;
    if (vagueName.test(name)) throw new Error(path + ": vague name " + namespace + "." + name);
    if (core && uiNames.has(name)) throw new Error(path + ": Core cannot use " + name);
    if (core || uiNames.has(name)) continue;
    if (words[next] === ",") {
      // Before a comma, nil can replace a read but cannot be an assignment target.
      lua.ctx.assignmentProbe = text.slice(0, code[start].start) + " nil " + text.slice(code[next].start);
      if (lua.doStringSync("return loadstring(assignmentProbe) ~= nil")) continue;
    } else if (words[next] !== "=" && !(words[i - 1] === "function" && words[next] === "(")) continue;
    throw new Error(path + ": register UI export " + namespace + "." + name + " in uiNames");
  }
}

function checkModule(path, text) {
  const lines = text.split(/\r\n|\n\r|[\r\n]/).length - Number(/[\r\n]$/.test(text));
  const maxLines = path === "LastCraftCost/UI/TradeSkillMaster.lua" ? 220 : 250;
  if (lines > maxLines) throw new Error(path + ": " + lines + " lines exceeds " + maxLines);
  if (vagueName.test(basename(path, ".lua"))) throw new Error(path + ": vague module name");
  const core = path.startsWith("LastCraftCost/Core/");
  const code = [...tokens(text)];
  const words = code.map(token => token.value);
  for (const token of words) {
    if (removedNames.has(token)) throw new Error(path + ": removed identifier " + token);
    if (core && uiNames.has(token)) throw new Error(path + ": Core cannot use " + token);
  }
  checkNamespace(path, text, code, words, core);
}

const lua = await Lua.create();
try {
  for (const path of sources()) {
    const text = readFileSync(path, "utf8");
    if (text.includes("Generated\x20with")) throw new Error(path + ": documentation signature in code");
    if (path.endsWith(".toc")) {
      const modules = modulesFor(parseToc(text), "camelot");
      if (modules.at(-1) !== "UI/Events.lua") throw new Error("Forever must load UI/Events.lua last");
    }
    if (!path.endsWith(".lua")) continue;
    lua.ctx.sourceText = text;
    lua.ctx.chunkName = "@" + path;
    await lua.doString("assert(loadstring(sourceText, chunkName))");
    if (path.startsWith("LastCraftCost/")) checkModule(path, text);
  }
  console.log("PASS Lua 5.1 syntax and module boundaries");
} catch (error) {
  console.error(error.message);
  process.exitCode = 1;
} finally {
  lua.global.close();
}
