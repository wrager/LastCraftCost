import assert from "node:assert/strict";
import { execFileSync, spawnSync } from "node:child_process";
import { cpSync, mkdtempSync, rmSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import test from "node:test";
import { fileURLToPath } from "node:url";

const installer = fileURLToPath(new URL("../scripts/install-hooks.mjs", import.meta.url));

test("hook installation respects worktree overrides and can be repeated", t => {
  const cwd = mkdtempSync(join(tmpdir(), "lastcraftcost-hooks-"));
  t.after(() => rmSync(cwd, { recursive: true, force: true }));
  const env = Object.fromEntries(Object.entries(process.env).filter(([key]) => !/^git_/i.test(key)));
  env.GIT_CONFIG_NOSYSTEM = "1";
  env.GIT_CONFIG_GLOBAL = join(cwd, ".git", "empty-config");
  const options = { cwd, env, encoding: "utf8", windowsHide: true };
  const git = (...args) => execFileSync("git", args, options).trim();
  const install = () => spawnSync(process.execPath, [installer], options);
  git("init", "--quiet", "--template=");
  cpSync(".githooks", join(cwd, ".githooks"), { recursive: true });
  git("add", "--chmod=+x", ".githooks");
  git("config", "extensions.worktreeConfig", "true");
  git("config", "--worktree", "core.hooksPath", "custom-hooks");
  const result = install();
  assert.equal(result.status, 1, result.stdout);
  assert.match(result.stderr, /core\.hooksPath/);
  assert.equal(git("config", "--get", "core.hooksPath"), "custom-hooks");
  git("config", "--worktree", "--unset", "core.hooksPath");
  assert.equal(git("config", "--local", "--get", "--default=unset", "core.hooksPath"), "unset");
  for (let i = 0; i < 2; i++) {
    const installed = install();
    assert.equal(installed.status, 0, installed.stderr);
    assert.equal(git("config", "--get", "core.hooksPath"), ".githooks");
  }
});
