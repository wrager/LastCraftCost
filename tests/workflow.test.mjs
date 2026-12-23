import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import test from "node:test";

const workflow = readFileSync(".github/workflows/language.yml", "utf8").replaceAll("\r\n", "\n");
const [language, cleanup] = workflow.split("\n  cleanup-merged-branches:\n");

test("the workflow keeps the required check name and pins every action", () => {
  assert.match(language, /^  language:\n    name: LastCraftCost language$/m);
  const actions = workflow.match(/^ *(?:- )?uses:.*$/gm);
  assert.ok(actions?.length);
  for (const action of actions) assert.match(action, /uses: [^@ ]+@[0-9a-f]{40}$/i);
});

test("the workflow grants write access only to cleanup after a successful main push check", () => {
  assert.deepEqual(workflow.match(/^ *permissions:.*(?:\n      .*)*/gm), [
    "    permissions:\n      contents: read",
    "    permissions:\n      contents: write\n      pull-requests: read",
  ]);
  assert.match(cleanup, /^    if: github\.event_name == 'push' && github\.ref == 'refs\/heads\/main'$/m);
  assert.match(cleanup, /^    needs: \[language\]$/m);
});

test("workflow cleanup verifies the merged revision and checks open PRs just before deletion", () => {
  assert.match(cleanup, /beforeOid: \$sha, afterOid: "0{40}"/);
  const steps = [
    'select(.name != "main" and .protected == false)',
    "read -r branch sha; do",
    'git rev-parse --quiet --verify "refs/remotes/origin/$branch"',
    '[[ "$local_sha" == "$sha" ]] || continue',
    'git merge-base --is-ancestor "$sha" HEAD || { [[ $? == 1 ]] || exit 1; continue; }',
    'ref="refs/heads/$branch"',
    `no_pr=$(gh api -X GET "$repo/pulls" -f state=open -f head="$owner:$branch" -f per_page=1 --jq '. == []') || exit 1`,
    '[[ "$no_pr" == true ]] || continue',
    'gh api graphql -f query="$mutation" -f repo="$REPOSITORY_NODE_ID" -f ref="$ref" -f sha="$sha"',
    "done <",
  ];
  let previous = -1;
  for (const step of steps) {
    const index = cleanup.indexOf(step);
    assert.ok(index > previous, "Missing or out of order: " + step);
    previous = index;
  }
});
