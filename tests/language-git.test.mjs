import assert from "node:assert/strict";
import { execFileSync, spawnSync } from "node:child_process";
import { mkdirSync, mkdtempSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import test from "node:test";
import { fileURLToPath } from "node:url";

const checker = fileURLToPath(new URL("../scripts/check-language.mjs", import.meta.url));
const russian = "\u0442\u0435\u0441\u0442";
const branch = "refs/heads/main";
const originalObjects = execFileSync("git",
  ["rev-parse", "--path-format=absolute", "--git-path", "objects"], { encoding: "utf8" }).trim();
const preRename = "ff1736f21c647a5ec9e55ead7b44456749524667";
const oldPathError = "Use LastCost/ instead of LastCraftCost/";

function repository(t) {
  const cwd = mkdtempSync(join(tmpdir(), "lastcost-language-"));
  t.after(() => rmSync(cwd, { recursive: true, force: true }));
  const env = Object.fromEntries(Object.entries(process.env).filter(([key]) => !/^git_/i.test(key)));
  env.GIT_CONFIG_NOSYSTEM = "1";
  env.GIT_CONFIG_GLOBAL = join(cwd, ".git", "empty-config");
  const options = { cwd, env, encoding: "utf8", windowsHide: true };
  const git = (args, input) => execFileSync("git", args, { ...options, input }).trim();
  git(["init", "--quiet", "--initial-branch=main", "--template="]);

  function check(args, expectedError, input = "") {
    const result = spawnSync(process.execPath, [checker, ...args], { ...options, input });
    if (result.error) throw result.error;
    assert.equal(result.status, expectedError ? 1 : 0, result.stderr);
    assert.doesNotMatch(result.stderr, /[^\x00-\x7f]/);
    if (expectedError) assert.ok(result.stderr.includes(expectedError), result.stderr);
  }

  function stage(text) {
    writeFileSync(join(cwd, "notes.md"), text);
    git(["add", "--", "notes.md"]);
  }

  function commitObject({ parent, text = "English", message = "Update notes", path = "notes.md" } = {}) {
    const blob = git(["hash-object", "-w", "--stdin"], text);
    const parts = path.split("/");
    let tree = git(["mktree"], "100644 blob " + blob + "\t" + parts.pop() + "\n");
    for (const directory of parts.reverse()) {
      tree = git(["mktree"], "040000 tree " + tree + "\t" + directory + "\n");
    }
    const identity = "Test <test@example.com> 1700000000 +0000";
    const lines = ["tree " + tree];
    if (parent) lines.push("parent " + parent);
    lines.push("author " + identity, "committer " + identity, "", message, "");
    return git(["hash-object", "-w", "-t", "commit", "--stdin"], lines.join("\n"));
  }

  function push(tip, { base = "0".repeat(tip.length), local = branch, remote = branch } = {}, expectedError) {
    check(["pre-push"], expectedError, [local, tip, remote, base].join(" ") + "\n");
  }

  return { cwd, env, git, check, stage, commitObject, push };
}

test("staged reads the index and worktree reads the current file", t => {
  const { cwd, stage, check } = repository(t);
  stage(russian);
  writeFileSync(join(cwd, "notes.md"), "English");
  check(["staged"], "index notes.md");
  check(["worktree"]);
  stage("English");
  writeFileSync(join(cwd, "notes.md"), russian);
  check(["staged"]);
  check(["worktree"], "worktree notes.md");
});

test("worktree and staged reject an old addon directory or a file with its name", t => {
  const { cwd, git, check } = repository(t);
  for (const path of ["LastCraftCost", "LastCraftCost/Main.lua"]) {
    if (path.includes("/")) mkdirSync(join(cwd, "LastCraftCost"));
    writeFileSync(join(cwd, path), "return {}\n");
    check(["worktree"], "worktree " + path + ": " + oldPathError);
    check(["staged"]);
    git(["add", "--", path]);
    check(["staged"], "index " + path + ": " + oldPathError);
    git(["rm", "--force", "--", path]);
  }
});

test("message checks the body even when the subject is English", t => {
  const { cwd, check } = repository(t);
  writeFileSync(join(cwd, "message.txt"), "Update notes\n\n" + russian + "\n");
  check(["message", "message.txt"], "commit message");
});

test("message ignores editor hints and the verbose diff but checks retained comments", t => {
  const { cwd, env, git, check } = repository(t);
  const path = join(cwd, "COMMIT_EDITMSG");
  for (const prefix of ["#", ";"]) {
    git(["config", "core.commentChar", prefix]);
    const hints = prefix + " " + russian + "\r\n";
    const scissors = prefix + " ------------------------ >8 ------------------------\r\n";
    writeFileSync(path, "Update translations\r\n\r\n" + hints + scissors + "diff --git a/x b/x\r\n+" + russian);
    check(["message", path]);
    writeFileSync(path, "Update translations\n\n" + russian + "\n" + scissors);
    check(["message", path], "commit message");
  }
  const scissors = "; ------------------------ >8 ------------------------\n";
  writeFileSync(path, "Update translations\n\n; " + russian + "\n");
  git(["config", "commit.cleanup", "whitespace"]);
  check(["message", path], "commit message");
  writeFileSync(path, "Update translations\n\n" + scissors + russian + "\n");
  check(["message", path], "commit message");
  git(["config", "commit.cleanup", "verbatim"]);
  check(["message", path], "commit message");
  git(["config", "commit.cleanup", "scissors"]);
  env.GIT_EDITOR = ":";
  check(["message", path]);
  writeFileSync(path, "Update translations\n\n; " + russian + "\n" + scissors + "ASCII\n");
  check(["message", path], "commit message");
  git(["config", "--unset", "commit.cleanup"]);
  writeFileSync(path, "Update translations\n\n; " + russian + "\n");
  check(["message", path], "commit message");
});

test("pre-push checks both branch names and accepts a clean new branch", t => {
  const { commitObject, push } = repository(t);
  const tip = commitObject();
  const invalid = "refs/heads/" + russian;
  push(tip, { local: invalid }, "local ref");
  push(tip, { remote: invalid }, "remote ref");
  push(tip);
});

test("history finds a bad intermediate file even after a clean replacement", t => {
  const { commitObject, check } = repository(t);
  const root = commitObject();
  const bad = commitObject({ parent: root, text: russian });
  const tip = commitObject({ parent: bad });
  check(["history", tip], bad + " notes.md");
});

test("history rejects a non-English path with English content", t => {
  const { commitObject, check } = repository(t);
  const tip = commitObject({ path: "notes-" + russian + ".md" });
  check(["history", tip], tip + " notes-");
});

test("history accepts the pre-rename addon paths through the final pre-rename commit", t => {
  const { env, check } = repository(t);
  env.GIT_ALTERNATE_OBJECT_DIRECTORIES = originalObjects;
  check(["history", preRename]);
  check(["history", "7e299f9b2a1a4ca3e35f0609f431066e839c8d21"]);
});

test("history and pre-push reject old addon paths outside the pre-rename ancestry", t => {
  const { env, git, commitObject, check, push } = repository(t);
  env.GIT_ALTERNATE_OBJECT_DIRECTORIES = originalObjects;
  const intermediate = commitObject({ parent: preRename, path: "LastCraftCost" });
  const cleanTip = commitObject({ parent: intermediate });
  check(["history", cleanTip], intermediate + " LastCraftCost: " + oldPathError);
  push(cleanTip, { base: preRename }, intermediate + " LastCraftCost: " + oldPathError);

  const parent = git(["rev-parse", preRename + "^"]);
  const sideBranch = commitObject({ parent, path: "LastCraftCost/Settings.lua", message: "Earlier timestamp" });
  check(["history", sideBranch], sideBranch + " LastCraftCost/Settings.lua: " + oldPathError);
});

test("pre-push checks all new commits and skips history already on the remote branch", t => {
  const { commitObject, push } = repository(t);
  const root = commitObject();
  const bad = commitObject({ parent: root, message: "Update notes\n\n" + russian });
  const tip = commitObject({ parent: bad });
  push(tip, {}, "commit " + bad);
  push(tip, { base: root }, "commit " + bad);
  push(tip, { base: bad });
});

test("pre-push keeps the language baseline when the remote commit is missing locally", t => {
  const { env, commitObject, push } = repository(t);
  env.GIT_ALTERNATE_OBJECT_DIRECTORIES = originalObjects;
  const parent = "7cb4523e5d9fe533798c2c192ee9eb049735b857";
  const base = "f".repeat(40);
  push(commitObject({ parent }), { base });
  const bad = commitObject({ parent, message: russian });
  push(bad, { base }, "commit " + bad);
});
