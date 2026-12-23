import { readFileSync, readdirSync } from "node:fs";
import { join } from "node:path";
import { Lua } from "wasmoon-lua5.1";
import { modulesFor, parseToc } from "./toc.mjs";

const lua = await Lua.create();
try {
  const toc = readFileSync("LastCraftCost/LastCraftCost.toc", "utf8");
  const modules = modulesFor(parseToc(toc), "camelot");
  if (modules.at(-1) !== "UI/Events.lua") throw new Error("Forever must load UI/Events.lua last");

  for (const directory of ["LastCraftCost", "tests"]) {
    for (const file of readdirSync(directory, { recursive: true })) {
      if (!file.endsWith(".lua")) continue;
      const path = join(directory, file);
      lua.ctx.sourceText = readFileSync(path, "utf8");
      lua.ctx.chunkName = "@" + path;
      lua.doStringSync("assert(loadstring(sourceText, chunkName))");
    }
  }
  console.log("PASS Lua 5.1 syntax and Forever entry point");
} catch (error) {
  console.error(error.message);
  process.exitCode = 1;
} finally {
  lua.global.close();
}
