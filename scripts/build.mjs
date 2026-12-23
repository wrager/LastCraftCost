import assert from "node:assert/strict";
import { createHash } from "node:crypto";
import { lstatSync, mkdirSync, readdirSync, readFileSync, writeFileSync } from "node:fs";
import { join } from "node:path";
import { crc32, deflateRawSync, inflateRawSync } from "node:zlib";
import { checkIcon } from "./language-policy.mjs";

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
  const lines = readFileSync(join(addon, toc), "utf8").split(/\r?\n/);
  const fields = {
    Version: version, Interface: "16001", "X-License": "MIT",
    IconTexture: "Interface\\AddOns\\LastCraftCost\\Icon",
  };
  for (const [key, value] of Object.entries(fields)) {
    const prefix = "## " + key + ":";
    assert.deepEqual(lines.filter(line => line.startsWith(prefix)), [prefix + " " + value], "Invalid TOC " + key);
  }
  checkIcon(readFileSync(join(addon, "Icon.tga")));
  const modules = lines.map(line => line.trim()).filter(line => line && !line.startsWith("#"));
  assert.ok(modules.length && modules.every(name => name.endsWith(".lua")), "Expected Lua modules in TOC");
  const paths = [toc, "Icon.tga", ...modules].map(name => addon + "/" + name.replaceAll("\\", "/"));
  assert.ok(paths.every(path => files.delete(path)) && !files.size, "Unexpected addon contents");
  const entries = new Map(paths.map(path => [path, path]));
  entries.set(addon + "/LICENSE", "LICENSE");
  return entries;
}

function createZip(entries) {
  const records = [], directory = [];
  let offset = 0;
  for (const [path, source] of entries) {
    const name = Buffer.from(path);
    const bytes = readFileSync(source);
    if (path !== addon + "/Icon.tga" && bytes.includes(0x0d)) {
      throw new Error("Unexpected carriage return in " + source + ". Use LF instead of CRLF or CR.");
    }
    const data = deflateRawSync(bytes, { level: 9 });
    const local = Buffer.alloc(30);
    local.writeUInt32LE(0x04034b50);
    local.writeUInt16LE(20, 4);
    local.writeUInt16LE(8, 8);
    local.writeUInt16LE(0x2821, 12);
    local.writeUInt32LE(crc32(bytes), 14);
    local.writeUInt32LE(data.length, 18);
    local.writeUInt32LE(bytes.length, 22);
    local.writeUInt16LE(name.length, 26);
    records.push(local, name, data);

    const central = Buffer.alloc(46);
    central.writeUInt32LE(0x02014b50);
    central.writeUInt16LE(20, 4);
    local.copy(central, 6, 4);
    central.writeUInt32LE(offset, 42);
    directory.push(central, name);
    offset += local.length + name.length + data.length;
  }
  const index = Buffer.concat(directory);
  const end = Buffer.alloc(22);
  end.writeUInt32LE(0x06054b50);
  end.writeUInt16LE(entries.size, 8);
  end.writeUInt16LE(entries.size, 10);
  end.writeUInt32LE(index.length, 12);
  end.writeUInt32LE(offset, 16);
  return Buffer.concat([...records, index, end]);
}

function verifyZip(zip, entries) {
  const end = zip.subarray(-22);
  assert.equal(end.readUInt32LE(), 0x06054b50);
  assert.equal(end.readUInt16LE(8), entries.size);
  assert.equal(end.readUInt16LE(10), entries.size);
  const index = end.readUInt32LE(16);
  assert.equal(index + end.readUInt32LE(12), zip.length - end.length);
  let central = index, local = 0;
  for (const [path, source] of entries) {
    assert.equal(zip.readUInt32LE(central), 0x02014b50);
    assert.equal(zip.readUInt32LE(central + 42), local);
    assert.equal(zip.readUInt32LE(local), 0x04034b50);
    assert.deepEqual(zip.subarray(central + 6, central + 32), zip.subarray(local + 4, local + 30));
    assert.equal(zip.readUInt16LE(central + 10), 8);
    const nameSize = zip.readUInt16LE(central + 28);
    const extraSize = zip.readUInt16LE(central + 30);
    assert.equal(zip.toString("utf8", central + 46, central + 46 + nameSize), path);
    assert.equal(zip.toString("utf8", local + 30, local + 30 + nameSize), path);
    const start = local + 30 + nameSize + extraSize;
    local = start + zip.readUInt32LE(central + 20);
    const bytes = inflateRawSync(zip.subarray(start, local));
    assert.equal(bytes.length, zip.readUInt32LE(central + 24), path);
    assert.equal(crc32(bytes), zip.readUInt32LE(central + 16), path);
    assert.equal(sha256(bytes), sha256(readFileSync(source)), path);
    central += 46 + nameSize + extraSize + zip.readUInt16LE(central + 32);
    console.log("PASS", path);
  }
  assert.equal(local, index);
  assert.equal(central, zip.length - end.length);
}

const entries = archiveFiles();
const zip = createZip(entries);
verifyZip(zip, entries);
mkdirSync("dist", { recursive: true });
const output = "dist/" + addon + "-" + version + ".zip";
writeFileSync(output, zip);
console.log("SHA256", sha256(zip), output);
