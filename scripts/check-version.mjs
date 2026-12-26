import { execFileSync } from "node:child_process";
import { readFileSync } from "node:fs";

const baseline = {
  "0.2.0": {
    commit: "aeaf1743f35bd3c04930f11f278df4f932ad387c",
    tree: "42e07ba91088cf86ec9527dbb575bab71b10fbc2",
  },
};
const toc = "LastCost/LastCost.toc";
const staged = process.argv[2] === "--staged";
const git = (...args) => execFileSync("git", ["--no-replace-objects", ...args], { encoding: "utf8" });
const read = path => staged ? git("show", ":" + path) : readFileSync(path, "utf8");

const validVersion = /^(?:0|[1-9]\d*)(?:\.(?:0|[1-9]\d*)){2}$/;

function readVersion() {
  const { version } = JSON.parse(read("package.json"));
  const fields = read(toc).split(/\r?\n/).filter(line => line.startsWith("## Version:"));
  const manifest = fields.length === 1 && fields[0].match(/^## Version: (\S+)$/)?.[1];
  if (typeof version !== "string" || !validVersion.test(version) || !validVersion.test(manifest)) {
    throw new Error("Invalid version in package.json or " + toc + ". Expected X.Y.Z.");
  }
  if (version !== manifest) throw new Error("Versions in package.json and " + toc + " do not match.");
  const lock = JSON.parse(read("package-lock.json"));
  if (lock.version !== version || lock.packages?.[""]?.version !== version) {
    throw new Error("Versions in package.json and package-lock.json do not match.");
  }
  return version;
}

function compareVersions(a, b) {
  const left = a.split(".").map(BigInt);
  const right = b.split(".").map(BigInt);
  for (let i = 0; i < left.length; i++) {
    if (left[i] !== right[i]) return left[i] > right[i] ? 1 : -1;
  }
  return 0;
}

function releaseTags(...args) {
  return git("tag", ...args).split(/\r?\n/).filter(tag => tag.startsWith("v") && validVersion.test(tag.slice(1)));
}

function resolveTree(ref, addon = "LastCost") {
  try {
    return git("rev-parse", "--verify", "--quiet", ref + ":" + addon).trim();
  } catch (error) {
    if (error.status !== 1) throw error;
  }
}

function checkVersion() {
  const metadata = process.argv[2] === "--metadata";
  if (process.argv.length !== (staged || metadata ? 3 : 2)) {
    throw new Error("Usage: check-version.mjs [--staged | --metadata]");
  }
  const version = readVersion();
  if (metadata) return;
  const merged = releaseTags("--merged", "HEAD");
  const releases = [...Object.keys(baseline), ...merged.map(tag => tag.slice(1))].sort(compareVersions);
  const latest = releases.at(-1);
  const order = compareVersions(version, latest);
  if (order < 0) throw new Error("Version " + version + " is older than v" + latest + ".");

  function requireTree(ref, expected) {
    const tree = staged ? git("write-tree", "--prefix=LastCost/").trim() : resolveTree("HEAD");
    const dirty = !staged && git("status", "--porcelain", "--untracked-files=all", "--", "LastCost", "LastCraftCost");
    if (!tree || dirty || tree !== expected) {
      throw new Error("Version " + version + " is already frozen at " + ref +
        ", but files in LastCost/ changed. Bump version in package.json, package-lock.json and " + toc + ".");
    }
  }
  const original = baseline[version];
  if (original) requireTree(original.commit, original.tree);
  for (const tag of releaseTags("--list")) {
    if (compareVersions(version, tag.slice(1)) === 0) {
      const ref = "refs/tags/" + tag;
      requireTree(tag, resolveTree(ref) ?? resolveTree(ref, "LastCraftCost"));
    }
  }
}

try {
  checkVersion();
} catch (error) {
  console.error("Version check failed:", error.message);
  process.exitCode = 1;
}
