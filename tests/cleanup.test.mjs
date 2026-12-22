import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import test from "node:test";
import { deleteMergedBranch } from "../scripts/cleanup-branches.mjs";

const workflow = readFileSync(".github/workflows/language.yml", "utf8");
const job = workflow.slice(workflow.indexOf("  cleanup-merged-branches:"));

test("cleanup is serialized and time limited with pinned Node setup", () => {
  assert.match(job, /timeout-minutes: 5/);
  assert.match(job, /concurrency:/);
  assert.match(job, /actions\/setup-node@[a-f0-9]{40}\b/);
  assert.doesNotMatch(workflow, /actions\/setup-node@(?![a-f0-9]{40}\b)/);
  assert.match(job, /REPOSITORY_NODE_ID: .*github\.event\.repository\.node_id/);
  assert.match(job, /node scripts\/cleanup-branches\.mjs "\$branch" "\$sha"/);
});

const env = {
  GH_TOKEN: "test", GITHUB_REF: "refs/heads/main", REPOSITORY_NODE_ID: "repo",
  GITHUB_API_URL: "https://example.org", GITHUB_GRAPHQL_URL: "https://example.org/graphql",
  GITHUB_REPOSITORY: "test/project",
};
const base = env.GITHUB_API_URL + "/repos/test/project/git/ref/heads/";
const success = { data: { updateRefs: { clientMutationId: null } } };
const changed = { errors: [{ message: "Changed" }] };

async function simulate(branch, ...replies) {
  const calls = [];
  await deleteMergedBranch(branch, "abc", env, (url, options) => {
    calls.push(url);
    if (options.method) {
      assert.equal(options.method, "POST");
      assert.equal(url, env.GITHUB_GRAPHQL_URL);
      const { query, variables } = JSON.parse(options.body);
      assert.match(query, /updateRefs\(input: \$input\)/);
      assert.deepEqual(variables.input, {
        repositoryId: "repo",
        refUpdates: [{ name: "refs/heads/" + branch, beforeOid: "abc", afterOid: "0".repeat(40) }],
      });
    }
    const reply = replies.shift();
    assert.notEqual(reply, undefined, "Unexpected call to " + url);
    if (typeof reply === "number") return new Response(null, { status: reply });
    if (typeof reply === "object") return Response.json(reply);
    return Response.json({ ref: "refs/heads/" + branch, object: { sha: reply } });
  });
  assert.equal(replies.length, 0);
  return calls;
}

test("cleanup treats hashes and percent signs literally in nested branch names", async () => {
  assert.deepEqual(await simulate("main#1/test%2Fname", "abc", success),
    [base + "main%231/test%252Fname", env.GITHUB_GRAPHQL_URL]);
});

test("cleanup refuses main and mismatched ref names even at the expected commit", async () => {
  await assert.rejects(simulate("main"), /Invalid cleanup target/);
  await assert.rejects(simulate("foo#1", { ref: "refs/heads/foo", object: { sha: "abc" } }), /Unexpected ref/);
});

test("a branch removed or changed before the final read does not fail cleanup", async () => {
  for (const reply of [404, "updated"]) {
    assert.deepEqual(await simulate("merged", reply), [base + "merged"]);
  }
});

test("a push between the final read and deletion must survive", async () => {
  let tip = "abc";
  await deleteMergedBranch("merged", tip, env, (url, options) => {
    if (url === env.GITHUB_GRAPHQL_URL) {
      const [update] = JSON.parse(options.body).variables.input.refUpdates;
      if (update.beforeOid !== tip) return Response.json(changed);
      tip = null;
      return Response.json(success);
    }
    const result = Response.json({ ref: "refs/heads/merged", object: { sha: tip } });
    tip = "new";
    return result;
  });
  assert.equal(tip, "new");
});

test("deletion errors are ignored only after confirming the branch disappeared or changed", async () => {
  for (const failure of [404, 422, changed]) {
    for (const reply of [404, "updated"]) {
      assert.deepEqual(await simulate("merged", "abc", failure, reply),
        [base + "merged", env.GITHUB_GRAPHQL_URL, base + "merged"]);
    }
    await assert.rejects(simulate("merged", "abc", failure, "abc"), failure === changed ? /Changed/ : new RegExp(failure));
  }
  await assert.rejects(simulate("merged", 403), /HTTP 403/);
  await assert.rejects(simulate("merged", "abc", 500), /HTTP 500/);
  await assert.rejects(simulate("merged", "abc", 422, 503), /HTTP 503/);
});
