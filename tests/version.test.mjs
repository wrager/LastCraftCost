import assert from "node:assert/strict";
import { execFileSync, spawnSync } from "node:child_process";
import { copyFileSync, mkdirSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import test from "node:test";
import { fileURLToPath } from "node:url";

const checker = fileURLToPath(new URL("../scripts/check-version.mjs", import.meta.url));
const frozen = /Version 0\.3\.0 is already frozen at v0\.3\.0, but files in LastCost\/ changed\. Bump version in package\.json, package-lock\.json and LastCost\/LastCost\.toc\./;

function repository(t, version = "0.3.0", addon = "LastCost") {
  const cwd = mkdtempSync(join(tmpdir(), "lastcost-version-"));
  t.after(() => rmSync(cwd, { recursive: true, force: true }));
  const env = Object.fromEntries(Object.entries(process.env).filter(([key]) => !/^git_/i.test(key)));
  env.GIT_CONFIG_NOSYSTEM = "1";
  env.GIT_CONFIG_GLOBAL = join(cwd, ".git", "empty-config");
  const options = { cwd, env, encoding: "utf8", windowsHide: true };
  const git = (...args) => execFileSync("git", args, options).trim();
  const write = (path, content) => writeFileSync(join(cwd, path), content);

  function setVersion(pkg, toc = pkg) {
    write("package.json", JSON.stringify({ version: pkg }));
    write("package-lock.json", JSON.stringify({ version: pkg, packages: { "": { version: pkg } } }));
    write(`${addon}/${addon}.toc`, "## Version: " + toc + "\n");
  }

  function snapshot() {
    git("add", ".");
    let parents = [];
    try {
      parents = ["-p", git("rev-parse", "--quiet", "--verify", "HEAD")];
    } catch {}
    const commit = git("commit-tree", git("write-tree"), ...parents, "-m", "Version test");
    git("update-ref", "HEAD", commit);
  }

  function check(expectedError, ...args) {
    const result = spawnSync(process.execPath, [checker, ...args], options);
    if (result.error) throw result.error;
    assert.equal(result.status, expectedError ? 1 : 0, result.stderr);
    assert.doesNotMatch(result.stderr, /fatal:/);
    if (expectedError) assert.match(result.stderr, expectedError);
  }

  git("init", "--quiet", "--initial-branch=main", "--template=");
  git("config", "user.name", "Test");
  git("config", "user.email", "test@example.com");
  mkdirSync(join(cwd, addon));
  mkdirSync(join(cwd, "tests"));
  setVersion(version);
  write(`${addon}/Main.lua`, "return 1\n");
  snapshot();
  return { git, write, setVersion, snapshot, check, options };
}

test("release builds fail before packaging if the installed suites cannot run", () => {
  const env = { ...process.env };
  delete env.WOW_ADDONS_DIR;
  const result = spawnSync(process.execPath, [process.env.npm_execpath, "run", "build:release"],
    { env, encoding: "utf8", windowsHide: true });
  assert.equal(result.status, 1, result.stderr);
  assert.match(result.stderr, /FAIL installed .*WOW_ADDONS_DIR/);
  assert.match(result.stderr, /FAIL tsm-installed .*WOW_ADDONS_DIR/);
  assert.doesNotMatch(result.stdout, /SKIP|SHA256/);
});

test("pushing a version tag requires the installed suites on the tagged commit", t => {
  const { git, write, snapshot, options } = repository(t);
  const { cwd, env } = options;
  mkdirSync(join(cwd, "scripts"));
  for (const file of ["check-language.mjs", "language-policy.mjs"]) {
    copyFileSync(join("scripts", file), join(cwd, "scripts", file));
  }
  const { scripts } = JSON.parse(readFileSync("package.json", "utf8"));
  write("package.json", JSON.stringify({ version: "0.3.0", scripts }));
  write("scripts/test.mjs", `
    console.log("Testing", ...process.argv.slice(2));
    if (!process.env.WOW_ADDONS_DIR) process.exitCode = 1;
  `);
  snapshot();
  git("config", "core.hooksPath", fileURLToPath(new URL("../.githooks", import.meta.url)));
  const push = (...refs) => spawnSync("git", ["push", "--dry-run", ".", ...refs], options);
  delete env.WOW_ADDONS_DIR;
  const tag = "HEAD:refs/tags/v0.3.0";
  const blocked = push("HEAD:refs/heads/test", tag);
  assert.equal(blocked.status, 1, blocked.stderr);
  assert.match(blocked.stdout + blocked.stderr, /Testing installed tsm-installed/);
  const other = push("HEAD:refs/heads/test", "HEAD:refs/tags/preview");
  assert.equal(other.status, 0, other.stderr);
  env.WOW_ADDONS_DIR = "fixture";
  git("tag", "-a", "candidate", "-m", "Candidate");
  const allowed = push("candidate:refs/tags/v0.3.0");
  assert.equal(allowed.status, 0, allowed.stderr);
  assert.match(allowed.stdout + allowed.stderr, /Testing installed tsm-installed/);
  assert.match(push("HEAD~1:refs/tags/v0.3.0").stderr, /Check out the tagged commit/);
  write("LastCost/Main.lua", "return 2\n");
  assert.match(push(tag).stderr, /uncommitted changes/);
});

test("package and TOC versions must match and have three canonical numeric components", t => {
  const { check, setVersion } = repository(t);
  setVersion("0.3.1", "0.3.0");
  check(/do not match/);
  for (const value of ["0.3", "v0.3.0", "0.03.0"]) {
    setVersion(value);
    check(/Invalid version/);
    setVersion("0.3.0", value);
    check(/Invalid version/);
  }
});

test("both package-lock versions must match the package", t => {
  const { check, write } = repository(t);
  for (const [version, root] of [["0.2.0", "0.3.0"], ["0.3.0", "0.2.0"]]) {
    write("package-lock.json", JSON.stringify({ version, packages: { "": { version: root } } }));
    check(/package-lock\.json/);
  }
});

test("the version check rejects unknown arguments", t => {
  const { check } = repository(t);
  check(/Usage/, "staged");
  check(/Usage/, "--staged", "other");
});

test("an untagged version passes before the addon rename is committed", t => {
  const { git, check } = repository(t, "0.3.0", "LastCraftCost");
  git("mv", "LastCraftCost", "LastCost");
  git("mv", "LastCost/LastCraftCost.toc", "LastCost/LastCost.toc");
  check();
  check(null, "--staged");
});

test("a frozen version reports an addon change when HEAD lacks the renamed directory", t => {
  const { git, check } = repository(t, "0.3.0", "LastCraftCost");
  git("tag", "v0.3.0");
  git("mv", "LastCraftCost", "LastCost");
  git("mv", "LastCost/LastCraftCost.toc", "LastCost/LastCost.toc");
  check(frozen);
  check(frozen, "--staged");
});

test("a tag with the historical addon directory freezes the addon tree", t => {
  const { git, check, snapshot, write } = repository(t);
  git("mv", "LastCost", "LastCraftCost");
  snapshot();
  git("tag", "v0.3.0");
  git("mv", "LastCraftCost", "LastCost");
  snapshot();
  check();
  check(null, "--staged");
  write("LastCost/Main.lua", "return 2\n");
  snapshot();
  check(frozen);
  check(frozen, "--staged");
});

test("metadata checks allow earlier work on a tagged version and still reject mismatched files", t => {
  const { git, check, snapshot, setVersion, write } = repository(t);
  write("LastCost/Main.lua", "return 2\n");
  snapshot();
  git("tag", "v0.3.0");
  git("switch", "--quiet", "--detach", "HEAD~1");
  check(frozen);
  check(frozen, "--staged");
  check(null, "--metadata");
  setVersion("0.3.0", "0.2.0");
  check(/do not match/, "--metadata");
});

test("an older release and its untagged doc commits stay valid without permitting addon changes", t => {
  const { git, check, snapshot, setVersion, write } = repository(t);
  git("tag", "-a", "v0.3.0", "-m", "Earlier release");
  write("README.md", "Documentation update");
  snapshot();
  const docsCommit = git("rev-parse", "HEAD");
  setVersion("0.4.0");
  snapshot();
  git("tag", "v0.4.0");
  git("switch", "--quiet", "--detach", docsCommit);
  check();
  check(null, "--staged");
  git("switch", "--quiet", "--detach", "v0.3.0");
  check();
  write("LastCost/Main.lua", "return 2\n");
  check(frozen);
  git("add", "LastCost/Main.lua");
  check(frozen, "--staged");
  snapshot();
  check(frozen);
  setVersion("0.4.0");
  check(/frozen at v0\.4\.0/);
  setVersion("0.3.1");
  check();
});

test("a release freezes only addon files, including new and committed files", t => {
  const { git, check, write, snapshot, setVersion, options: { cwd } } = repository(t);
  git("tag", "-a", "v0.3.0", "-m", "Release");
  check();
  write("README.md", "Read me");
  write("tests/example.lua", "return true");
  check();
  write("LastCraftCost", "Old addon path\n");
  check(frozen);
  check(null, "--staged");
  rmSync(join(cwd, "LastCraftCost"));
  write("LastCost/New.lua", "return 2\n");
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
  write("LastCost/Main.lua", "return 2\n");
  check(frozen);
  check(null, "--staged");
  git("add", "LastCost/Main.lua");
  setVersion("0.3.1");
  check(frozen, "--staged");
  git("add", "package.json");
  check(/do not match/, "--staged");
  git("add", "LastCost/LastCost.toc");
  check(/package-lock\.json/, "--staged");
  git("add", "package-lock.json");
  setVersion("broken");
  check(null, "--staged");
});

test("the original release stays frozen without tags", t => {
  const { check, setVersion } = repository(t, "0.2.0");
  check(/frozen at aeaf1743/);
  setVersion("0.1.9");
  check(/older than v0\.2\.0/);
});

test("tags are compared numerically and prerelease or non-canonical tags are ignored", t => {
  const { git, check, setVersion } = repository(t);
  git("tag", "v0.10.0");
  git("tag", "v0.9.0");
  git("tag", "v0.99.0-beta");
  git("tag", "v0.099.0");
  setVersion("0.9.1");
  check(/older than v0\.10\.0/);
  setVersion("0.10.1");
  check();
});
