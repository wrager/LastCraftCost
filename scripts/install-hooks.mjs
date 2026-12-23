import { execFileSync, spawnSync } from "node:child_process";
import { accessSync, constants } from "node:fs";

const path = ".githooks";
for (const scope of ["--local", "--worktree"]) {
  const current = spawnSync("git", ["config", scope, "--get", "core.hooksPath"], { encoding: "utf8" });
  if (current.status !== 1 && (current.status !== 0 || current.stdout.trim() !== path)) {
    throw new Error("Check git config " + scope + " core.hooksPath before installing project hooks.");
  }
}
const modes = execFileSync("git", ["ls-files", "--stage", path], { encoding: "utf8" }).split(/\r?\n/);
for (const name of ["pre-commit", "commit-msg", "pre-push"]) {
  const file = path + "/" + name;
  accessSync(file, process.platform === "win32" ? constants.R_OK : constants.X_OK);
  if (!modes.some(line => line.startsWith("100755 ") && line.endsWith(" 0\t" + file))) {
    throw new Error("Expected an executable Git hook: " + file);
  }
}
execFileSync("git", ["config", "--local", "core.hooksPath", path]);
const active = execFileSync("git", ["config", "--get", "core.hooksPath"], { encoding: "utf8" });
if (active.trim() !== path) throw new Error("Project hooks are inactive.");
console.log("Project hooks active in " + path);
