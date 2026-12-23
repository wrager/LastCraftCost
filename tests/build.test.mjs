import assert from "node:assert/strict";
import { execFileSync, spawnSync } from "node:child_process";
import { createHash } from "node:crypto";
import { cpSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import test from "node:test";
import { fileURLToPath } from "node:url";
import { unzipSync } from "fflate";

const script = fileURLToPath(new URL("../scripts/build.mjs", import.meta.url));
const addon = "LastCraftCost";
const toc = addon + "/" + addon + ".toc";

test("the packager keeps the repository license and excludes unrelated root files", () => {
  const metadata = readFileSync(".pkgmeta", "utf8");
  const roots = execFileSync("git", ["ls-files", "-z"], { encoding: "utf8" })
    .split("\0").filter(Boolean).map(path => path.split("/")[0]);
  const ignored = new Set([...metadata.split(/^ignore:\s*$/m)[1].matchAll(/^  - (\S+)$/gm)].map(match => match[1]));
  assert.deepEqual(ignored, new Set([...roots.filter(path => path !== addon && path !== "LICENSE"), "dist", "node_modules"]));
  assert.match(metadata, /^  LastCraftCost\/LastCraftCost: LastCraftCost$/m);
  assert.doesNotMatch(metadata, /^license-output:/m);
});

function project(t) {
  const root = mkdtempSync(join(tmpdir(), "lastcraftcost-build-"));
  t.after(() => rmSync(root, { recursive: true, force: true }));
  for (const path of [addon, "package.json", "LICENSE"]) {
    cpSync(path, join(root, path), { recursive: true });
  }
  const { version } = JSON.parse(readFileSync(join(root, "package.json"), "utf8"));
  const archive = "dist/" + addon + "-" + version + ".zip";
  function build(error, timeZone = "UTC") {
    const result = spawnSync(process.execPath, [script], {
      cwd: root, encoding: "utf8", windowsHide: true, env: { ...process.env, TZ: timeZone },
    });
    if (result.error) throw result.error;
    assert.equal(result.status, error ? 1 : 0, result.stderr);
    if (error) return assert.match(result.stderr, error);
    const zip = readFileSync(join(root, archive));
    const hash = createHash("sha256").update(zip).digest("hex");
    assert.ok(result.stdout.includes("SHA256 " + hash + " " + archive));
    return { zip, hash };
  }
  return { root, build };
}

test("builds in different time zones produce identical archives with the TOC load order and exact source bytes", t => {
  const { root, build } = project(t);
  const manifest = join(root, toc);
  writeFileSync(join(root, addon, "Retail.lua"), "return\n");
  writeFileSync(manifest, "\nRetail.lua [AllowLoadGameType standard]\n", { flag: "a" });
  const { zip, hash } = build();
  assert.equal(build(null, "America/Los_Angeles").hash, hash);
  const modules = readFileSync(manifest, "utf8").replaceAll("\\", "/").split(/\r?\n/)
    .map(line => line.split(/\s/)[0]).filter(line => line.endsWith(".lua"));
  const files = unzipSync(zip);
  const names = [addon + ".toc", "Icon.tga", ...modules, "LICENSE"];
  assert.deepEqual(Object.keys(files), names.map(name => addon + "/" + name));
  for (const name of names) {
    const path = addon + "/" + name;
    const source = readFileSync(join(root, name === "LICENSE" ? name : path));
    assert.ok(source.equals(files[path]), path);
  }
});

test("a file outside the manifest prevents packaging", t => {
  const { root, build } = project(t);
  writeFileSync(join(root, addon, "Stray.lua"), "");
  build(/Unexpected addon contents/);
});

for (const source of [toc, addon + "/Core/Guard.lua", "LICENSE"]) {
  test("the archive rejects CRLF in " + source, t => {
    const { root, build } = project(t);
    const file = join(root, source);
    writeFileSync(file, readFileSync(file, "utf8").replace("\n", "\r\n"));
    build(/CRLF/);
  });
}

test("the archive rejects a lone carriage return in text", t => {
  const { root, build } = project(t);
  const file = join(root, "LICENSE");
  writeFileSync(file, "First\rSecond\n");
  build(/carriage return/i);
});

test("CRLF in the binary icon or a file outside the archive is allowed", t => {
  const { root, build } = project(t);
  const icon = join(root, addon, "Icon.tga");
  const bytes = readFileSync(icon);
  bytes.write("\r\n", 18);
  writeFileSync(icon, bytes);
  const pkg = join(root, "package.json");
  writeFileSync(pkg, readFileSync(pkg, "utf8").replace("\n", "\r\n"));
  build();
});

test("duplicate modules and conflicting metadata prevent packaging", t => {
  const { root, build } = project(t);
  const file = join(root, toc);
  const manifest = readFileSync(file, "utf8");
  writeFileSync(file, manifest + "\n" + manifest.match(/^.+\.lua$/m)[0] + "\n");
  build(/Unexpected addon contents/);
  writeFileSync(file, manifest + "\n## X-License: Unknown\n");
  build(/X-License/);
});
