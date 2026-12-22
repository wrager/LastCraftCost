import assert from "node:assert/strict";
import { execFileSync, spawnSync } from "node:child_process";
import { mkdirSync, mkdtempSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import test from "node:test";
import { fileURLToPath } from "node:url";

const checker = fileURLToPath(new URL("../scripts/check-version.mjs", import.meta.url));
const frozen = /Version 0\.3\.0 is already frozen at v0\.3\.0, but files in LastCraftCost\/ changed\. Bump version in package\.json and LastCraftCost\/LastCraftCost\.toc\./;

function repository(t, version = "0.3.0") {
  const cwd = mkdtempSync(join(tmpdir(), "lastcraftcost-version-"));
  t.after(() => rmSync(cwd, { recursive: true, force: true }));
  const env = Object.fromEntries(Object.entries(process.env).filter(([key]) => !/^git_/i.test(key)));
  env.GIT_CONFIG_NOSYSTEM = "1";
  env.GIT_CONFIG_GLOBAL = join(cwd, ".git", "empty-config");
  const options = { cwd, env, encoding: "utf8", windowsHide: true };
  const git = (...args) => execFileSync("git", args, options).trim();
  const write = (path, content) => writeFileSync(join(cwd, path), content);

  function setVersion(pkg, toc = pkg) {
    write("package.json", JSON.stringify({ version: pkg }));
    write("LastCraftCost/LastCraftCost.toc", "## Version: " + toc + "\n");
  }

  function snapshot() {
    git("add", ".");
    const commit = git("commit-tree", git("write-tree"), "-m", "Version test");
    git("update-ref", "HEAD", commit);
  }

  function check(expectedError, ...args) {
    const result = spawnSync(process.execPath, [checker, ...args], options);
    if (result.error) throw result.error;
    assert.equal(result.status, expectedError ? 1 : 0, result.stderr);
    if (expectedError) assert.match(result.stderr, expectedError);
  }

  git("init", "--quiet", "--initial-branch=main", "--template=");
  git("config", "user.name", "Test");
  git("config", "user.email", "test@example.com");
  mkdirSync(join(cwd, "LastCraftCost"));
  mkdirSync(join(cwd, "tests"));
  setVersion(version);
  write("LastCraftCost/Main.lua", "return 1\n");
  snapshot();
  return { git, write, setVersion, snapshot, check };
}

test("both versions must match and have three numeric components", t => {
  const { check, setVersion } = repository(t);
  setVersion("0.3.1", "0.3.0");
  check(/do not match/);
  for (const value of ["0.3", "v0.3.0"]) {
    setVersion(value);
    check(/Invalid version/);
    setVersion("0.3.0", value);
    check(/Invalid version/);
  }
});

test("a release freezes only addon files, including new and committed files", t => {
  const { git, check, write, snapshot, setVersion } = repository(t);
  git("tag", "-a", "v0.3.0", "-m", "Release");
  check();
  write("README.md", "Read me");
  write("tests/example.lua", "return true");
  check();
  write("LastCraftCost/New.lua", "return 2\n");
  check(frozen);
  snapshot();
  check(frozen);
  setVersion("0.3.1");
  check();
  setVersion("0.4.0");
  check();
  setVersion("0.2.5");
  check(/older than v0\.3\.0/);
});

test("pre-commit compares only the staged tree and staged versions", t => {
  const { git, check, write, setVersion } = repository(t);
  git("tag", "v0.3.0");
  write("LastCraftCost/Main.lua", "return 2\n");
  check(frozen);
  check(null, "--staged");
  git("add", "LastCraftCost/Main.lua");
  setVersion("0.3.1");
  check(frozen, "--staged");
  git("add", "package.json");
  check(/do not match/, "--staged");
  git("add", "LastCraftCost/LastCraftCost.toc");
  setVersion("broken");
  check(null, "--staged");
});

test("the original release stays frozen without tags", t => {
  const { check, setVersion } = repository(t, "0.2.0");
  check(/frozen at aeaf1743/);
  setVersion("0.1.9");
  check(/older than v0\.2\.0/);
});

test("tags are compared numerically and prerelease tags are ignored", t => {
  const { git, check, setVersion } = repository(t);
  git("tag", "v0.10.0");
  git("tag", "v0.9.0");
  git("tag", "v1.0.0-beta");
  setVersion("0.9.1");
  check(/older than v0\.10\.0/);
  setVersion("0.10.1");
  check();
});
