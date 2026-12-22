import { fileURLToPath } from "node:url";

export async function deleteMergedBranch(branch, expected, env, request = fetch) {
  const { GH_TOKEN, GITHUB_API_URL, GITHUB_GRAPHQL_URL, GITHUB_REPOSITORY, GITHUB_REF, REPOSITORY_NODE_ID } = env;
  if (GITHUB_REF !== "refs/heads/main" || !GH_TOKEN || !REPOSITORY_NODE_ID) throw new Error("Expected a workflow on main");
  if (!branch || branch === "main" || !expected) throw new Error("Invalid cleanup target");
  const head = "heads/" + branch.split("/").map(encodeURIComponent).join("/");
  const endpoint = GITHUB_API_URL + "/repos/" + GITHUB_REPOSITORY + "/git/ref/" + head;
  const headers = { Authorization: "Bearer " + GH_TOKEN, "Content-Type": "application/json" };
  const name = "refs/heads/" + branch;

  async function unchanged() {
    const response = await request(endpoint, { headers, redirect: "error" });
    if (response.status === 404) return false;
    if (!response.ok) throw new Error("Cannot read " + branch + " (HTTP " + response.status + ")");
    const { ref, object } = await response.json();
    if (ref !== name || !object?.sha) throw new Error("Unexpected ref for " + branch);
    return object.sha === expected;
  }

  if (!await unchanged()) return;
  const refUpdates = [{ name, beforeOid: expected, afterOid: "0".repeat(40) }];
  const result = await request(GITHUB_GRAPHQL_URL, {
    method: "POST", headers, redirect: "error",
    body: JSON.stringify({
      query: "mutation($input: UpdateRefsInput!) { updateRefs(input: $input) { clientMutationId } }",
      variables: { input: { repositoryId: REPOSITORY_NODE_ID, refUpdates } },
    }),
  });
  const payload = result.ok ? await result.json() : {};
  if (payload.data?.updateRefs && !payload.errors?.length) return;
  if ((result.ok || [404, 422].includes(result.status)) && !await unchanged()) return;
  const reason = payload.errors?.[0]?.message || "HTTP " + result.status;
  throw new Error("Cannot delete " + branch + " (" + reason + ")");
}

if (process.argv[1] === fileURLToPath(import.meta.url)) {
  await deleteMergedBranch(process.argv[2], process.argv[3], process.env);
}
