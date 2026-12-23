import assert from "node:assert/strict";
import { createHash } from "node:crypto";
import { lstatSync, mkdirSync, readdirSync, readFileSync, writeFileSync } from "node:fs";
import { join } from "node:path";
import { unzipSync, zipSync } from "fflate";
import { checkIcon } from "./language-policy.mjs";
import { parseToc } from "./toc.mjs";

const addon = "LastCraftCost";
const { version } = JSON.parse(readFileSync("package.json", "utf8"));
const sha256 = bytes => createHash("sha256").update(bytes).digest("hex");

function listFiles(path, files) {
  const stat = lstatSync(path);
  if (stat.isSymbolicLink()) throw new Error("Symbolic link: " + path);
  if (stat.isDirectory()) {
    for (const child of readdirSync(path)) listFiles(path + "/" + child, files);
  } else if (stat.isFile()) {
    files.add(path);
  } else {
    throw new Error("Expected regular file: " + path);
  }
}

function archiveFiles() {
  assert.match(version, /^\d+\.\d+\.\d+$/);
  const files = new Set();
  listFiles(addon, files);
  const toc = addon + ".toc";
  const manifest = readFileSync(join(addon, toc), "utf8");
  const lines = manifest.split(/\r?\n/);
  const fields = {
    Version: version, Interface: "16001", "X-License": "MIT",
    IconTexture: "Interface\\AddOns\\LastCraftCost\\Icon",
  };
  for (const [key, value] of Object.entries(fields)) {
    const prefix = "## " + key + ":";
    assert.deepEqual(lines.filter(line => line.startsWith(prefix)), [prefix + " " + value], "Invalid TOC " + key);
  }
  checkIcon(readFileSync(join(addon, "Icon.tga")));
  const modules = parseToc(manifest).map(entry => entry.path);
  const paths = [toc, "Icon.tga", ...modules].map(name => addon + "/" + name);
  assert.ok(paths.every(path => files.delete(path)) && !files.size, "Unexpected addon contents");
  const entries = new Map(paths.map(path => [path, path]));
  entries.set(addon + "/LICENSE", "LICENSE");
  return entries;
}

const files = {};
for (const [path, source] of archiveFiles()) {
  const bytes = readFileSync(source);
  if (path !== addon + "/Icon.tga" && bytes.includes(0x0d)) {
    throw new Error("Unexpected carriage return in " + source + ". Use LF instead of CRLF or CR.");
  }
  files[path] = bytes;
}

// ZIP timestamps use local time, so a fixed UTC instant would vary across time zones.
const zip = zipSync(files, { level: 9, mtime: new Date(2000, 0, 1) });
const extracted = unzipSync(zip);
assert.deepEqual(Object.keys(extracted), Object.keys(files));
for (const [path, bytes] of Object.entries(files)) {
  assert.ok(bytes.equals(extracted[path]), path);
  console.log("PASS", path);
}

mkdirSync("dist", { recursive: true });
const output = "dist/" + addon + "-" + version + ".zip";
writeFileSync(output, zip);
console.log("SHA256", sha256(zip), output);
