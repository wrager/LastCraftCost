import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import test from "node:test";

const workflow = readFileSync(".github/workflows/language.yml", "utf8").replaceAll("\r\n", "\n");

test("the workflow keeps the required check name and pins every action", () => {
  assert.match(workflow, /^\s*name:\s*LastCraftCost language\s*$/m);
  const actions = workflow.match(/^ *(?:- )?uses:.*$/gm);
  assert.ok(actions?.length);
  for (const action of actions) assert.match(action, /uses: [^@ ]+@[0-9a-f]{40}$/i);
});
