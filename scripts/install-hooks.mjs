import { execFileSync, spawnSync } from "node:child_process";
import { accessSync, constants } from "node:fs";

const path = ".githooks";
const current = spawnSync("git", ["config", "--get", "core.hooksPath"], { encoding: "utf8" });
if (current.status !== 1 && (current.status !== 0 || current.stdout.trim() !== path)) {
  throw new Error("Check the existing core.hooksPath before installing project hooks.");
}
for (const name of ["pre-commit", "commit-msg", "pre-push"]) {
  accessSync(path + "/" + name, constants.X_OK);
}
execFileSync("git", ["config", "--local", "core.hooksPath", path]);
const active = execFileSync("git", ["config", "--get", "core.hooksPath"], { encoding: "utf8" });
if (active.trim() !== path) throw new Error("Project hooks are inactive.");
console.log("Project hooks active in " + path);
