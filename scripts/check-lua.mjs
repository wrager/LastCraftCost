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
  const lexer = /(?:--)?\[(=*)\[|--[^\r\n]*|"(?:\\[\s\S]|[^"\\])*"|'(?:\\[\s\S]|[^'\\])*'|(?:==|~=|<=|>=)|[A-Za-z_]\w*|\S/g;
  let match;
  while ((match = lexer.exec(text))) {
    const [token, equals] = match;
    if (equals !== undefined) {
      const closing = "]" + equals + "]";
      const end = text.indexOf(closing, lexer.lastIndex);
      if (end < 0) throw new Error("Unclosed Lua block");
      lexer.lastIndex = end + closing.length;
    } else if (!/^(?:--|["'])/.test(token)) {
      yield token;
    }
  }
}

function checkModule(path, text) {
  const lines = text.split(/\r\n|\n\r|[\r\n]/).length - Number(/[\r\n]$/.test(text));
  const maxLines = path === "LastCraftCost/UI/TradeSkillMaster.lua" ? 220 : 250;
  if (lines > maxLines) throw new Error(path + ": " + lines + " lines exceeds " + maxLines);
  if (vagueName.test(basename(path, ".lua"))) throw new Error(path + ": vague module name");
  const core = path.startsWith("LastCraftCost/Core/");
  const ui = path.startsWith("LastCraftCost/UI/");
  let third, second, first, previous;
  for (const token of tokens(text)) {
    if (removedNames.has(token)) throw new Error(path + ": removed identifier " + token);
    if (core && uiNames.has(token)) throw new Error(path + ": Core cannot use " + token);
    if (first === "ns" && previous === "." && vagueName.test(token)) {
      throw new Error(path + ": vague name ns." + token);
    }
    if (ui && second === "ns" && first === "." &&
        (token === "=" || (third === "function" && token === "(")) && !uiNames.has(previous)) {
      throw new Error(path + ": register UI export ns." + previous + " in uiNames");
    }
    third = second;
    second = first;
    first = previous;
    previous = token;
  }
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
