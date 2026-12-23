import assert from "node:assert/strict";

const families = new Map([
  ["camelot", "mainline"], ["standard", "mainline"],
  ["vanilla", "classic"], ["tbc", "classic"], ["mists", "classic"],
]);

function gameTypes(list) {
  if (!list) return [];
  const types = list.split(",").map(type => type.trim());
  for (const type of types) {
    assert.ok(families.has(type) || type === "mainline" || type === "classic", "Unknown TOC game type: " + type);
  }
  return types;
}

export function parseToc(text) {
  const entries = [];
  for (const line of text.split(/\r?\n/).map(line => line.trim())) {
    if (!line || line.startsWith("#")) continue;
    const match = line.match(/^([\w\\/-]+\.lua)(?:\s+\[AllowLoadGameType ([a-z, ]+)\])?(?:\s*\[ExcludeLoadGameType ([a-z, ]+)\])?$/);
    assert.ok(match, "Invalid Lua entry in TOC: " + line);
    entries.push({ path: match[1].replaceAll("\\", "/"), allow: gameTypes(match[2]), exclude: gameTypes(match[3]) });
  }
  assert.ok(entries.length, "Expected Lua modules in TOC");
  return entries;
}

export function modulesFor(entries, client) {
  const family = families.get(client);
  assert.ok(family, "Unknown WoW client: " + client);
  const matches = type => type === client || type === family;
  return entries.filter(({ allow, exclude }) => (!allow.length || allow.some(matches)) && !exclude.some(matches))
    .map(entry => entry.path);
}
