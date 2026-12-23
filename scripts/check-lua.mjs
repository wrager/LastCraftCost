import { readFileSync, readdirSync } from "node:fs";
import { basename } from "node:path";
import { Lua } from "wasmoon-lua5.1";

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
  "BlizzardAdapter", "AuctionatorAdapter", "TSMAdapter",
]);

function* sources(directory = "") {
  for (const file of readdirSync(directory || ".", { withFileTypes: true })) {
    const path = directory + file.name;
    if (file.isDirectory()) {
      if (![".git", "node_modules", "dist"].includes(file.name)) yield* sources(path + "/");
    } else if (file.isFile() && /\.(?:lua|mjs)$/.test(path)) {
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

function checkUIExports(path, text, code, words) {
  let namespace = "ns";
  let depth = 0;
  for (const [i, word] of words.entries()) {
    if (word === "function" || word === "if" || word === "do" || word === "repeat") depth++;
    if (word === "end" || word === "until") depth--;
    if (!depth && word === "local" && words[i + 2] === "," && words[i + 4] === "=" && words[i + 5] === "...") {
      namespace = words[i + 3];
    }
    if (word !== namespace || words[i - 1] === ".") continue;
    const access = words[i + 1];
    let name = words[i + 2], next = i + 3;
    if (access === "[" && words[next] === "]") {
      name = name.match(/^(?:["']|\[=*\[)([A-Za-z_]\w*)(?:["']|\]=*\])$/)?.[1];
      next++;
    } else if (access !== "." && access !== ":") continue;
    if (!name || uiNames.has(name)) continue;
    if (words[next] === ",") {
      // Before a comma, nil can replace a read but cannot be an assignment target.
      lua.ctx.assignmentProbe = text.slice(0, code[i].start) + " nil " + text.slice(code[next].start);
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
  for (const [i, token] of words.entries()) {
    if (removedNames.has(token)) throw new Error(path + ": removed identifier " + token);
    if (core && uiNames.has(token)) throw new Error(path + ": Core cannot use " + token);
    if (words[i - 2] === "ns" && words[i - 1] === "." && vagueName.test(token)) {
      throw new Error(path + ": vague name ns." + token);
    }
  }
  if (path.startsWith("LastCraftCost/UI/")) checkUIExports(path, text, code, words);
}

const lua = await Lua.create();
try {
  for (const path of sources()) {
    const text = readFileSync(path, "utf8");
    if (text.includes("Generated\x20with")) throw new Error(path + ": documentation signature in code");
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
