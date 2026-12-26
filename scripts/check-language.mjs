import { spawnSync } from "node:child_process";
import { lstatSync, readFileSync } from "node:fs";
import { join } from "node:path";
import { checkSnapshot, checkText } from "./language-policy.mjs";

const utf8 = new TextDecoder("utf-8", { fatal: true, ignoreBOM: true });
const objectId = /^(?:[0-9a-f]{40}|[0-9a-f]{64})$/;
const blobs = new Map();
const legacyBaseline = "7cb4523e5d9fe533798c2c192ee9eb049735b857";
const preRename = "ff1736f21c647a5ec9e55ead7b44456749524667";

function git(args, input) {
  const result = spawnSync("git", ["--no-replace-objects", ...args], {
    input,
    maxBuffer: 64 * 1024 * 1024,
    env: { ...process.env, GIT_NO_LAZY_FETCH: "1" },
  });
  if (result.error) throw result.error;
  if (result.status !== 0) throw new Error("git " + args[0] + " failed. Check the revision and repository history.");
  return result.stdout;
}

function withContext(label, check, separator = ": ") {
  try {
    check();
  } catch (error) {
    throw new Error(label + separator + error.message);
  }
}

function readObjects(ids, type, visit) {
  const batchSize = 128;
  for (let start = 0; start < ids.length; start += batchSize) {
    const batch = ids.slice(start, start + batchSize);
    const data = git(["cat-file", "--batch"], batch.join("\n") + "\n");
    let offset = 0;
    for (const id of batch) {
      const headerEnd = data.indexOf(10, offset);
      const [hash, kind, size] = data.toString("latin1", offset, headerEnd).split(" ");
      const end = headerEnd + 1 + Number(size);
      if (hash !== id || kind !== type || data[end] !== 10) {
        throw new Error("Cannot read Git " + type + " " + id);
      }
      visit(id, data.subarray(headerEnd + 1, end));
      offset = end + 1;
    }
  }
}

function checkGitSnapshot(listing, history) {
  const entries = new Map();
  for (const entry of utf8.decode(listing).split("\0")) {
    if (!entry) continue;
    const tab = entry.indexOf("\t");
    const [mode, typeOrId, idOrStage] = entry.slice(0, tab).split(" ");
    const path = entry.slice(tab + 1);
    const id = typeOrId === "blob" ? idOrStage : typeOrId;
    if (mode === "120000") throw new Error(path + ": Symbolic links are not supported");
    if (!["100644", "100755"].includes(mode) || (typeOrId !== "blob" && idOrStage !== "0") || !objectId.test(id)) {
      throw new Error(path + ": unmerged or unsupported entry");
    }
    entries.set(path, id);
  }

  const ids = new Set(entries.values());
  for (const id of blobs.keys()) {
    if (!ids.has(id)) blobs.delete(id);
  }
  const missing = [...ids].filter(id => !blobs.has(id));
  readObjects(missing, "blob", (id, bytes) => blobs.set(id, Buffer.from(bytes)));
  const files = new Map();
  for (const [path, id] of entries) files.set(path, blobs.get(id));
  checkSnapshot(files, history);
}

function checkWorktree() {
  const root = utf8.decode(git(["rev-parse", "--show-toplevel"])).replace(/\r?\n$/, "");
  const listing = git(["ls-files", "--cached", "--others", "--exclude-standard", "--full-name", "-z", "--", ":/"]);
  const files = new Map();
  for (const path of utf8.decode(listing).split("\0")) {
    if (!path) continue;
    withContext(path, () => {
      let file = root;
      let stat;
      for (const part of path.split("/")) {
        file = join(file, part);
        stat = lstatSync(file, { throwIfNoEntry: false });
        if (!stat) return;
        if (stat.isSymbolicLink()) throw new Error("Symbolic links are not supported");
      }
      if (!stat.isFile()) throw new Error("Expected a regular file");
      files.set(path, readFileSync(file));
    });
  }
  checkSnapshot(files);
}

function checkHistory(ref, base) {
  if (git(["rev-parse", "--is-shallow-repository"]).toString().trim() !== "false") {
    throw new Error("Cannot check shallow history. Fetch the full repository first.");
  }
  const tip = git(["rev-parse", "--verify", "--end-of-options", ref + "^{commit}"]).toString().trim();
  const revisions = [tip];
  if (base && !/^0+$/.test(base)) {
    const previous = git(["cat-file", "--batch-check=%(objectname)"], base + "^{commit}\n").toString().trim();
    if (objectId.test(previous)) revisions.push("^" + previous);
  }
  const hasCommit = id => git(["cat-file", "--batch-check=%(objecttype)"], id + "^{commit}\n").toString().trim() === "commit";
  if (hasCommit(legacyBaseline)) revisions.push("^" + legacyBaseline);
  const preRenameHistory = new Set(hasCommit(preRename) ? git(["rev-list", preRename, "--"]).toString().trim().split("\n") : []);
  const ids = git(["rev-list", ...revisions, "--"]).toString().split("\n").filter(Boolean);
  readObjects(ids, "commit", (id, bytes) => {
    withContext("commit " + id, () => {
      const separator = bytes.indexOf("\n\n");
      if (separator < 0) throw new Error("Invalid commit header");
      checkText(utf8.decode(bytes.subarray(separator + 2)));
    });
    withContext(id, () => checkGitSnapshot(git(["ls-tree", "-rz", "--full-tree", id]), {
      revision: id,
      beforeRename: preRenameHistory.has(id),
    }), " ");
  });
}

function checkPush() {
  for (const line of utf8.decode(readFileSync(0)).split(/\r?\n/)) {
    if (!line) continue;
    const [local, tip, remote, base, extra] = line.split(" ");
    if (!local || !remote || !objectId.test(tip) || !objectId.test(base) || extra !== undefined) {
      throw new Error("Invalid pre-push input");
    }
    if (/^0+$/.test(tip)) continue;
    withContext("local ref", () => checkText(local));
    withContext("remote ref", () => checkText(remote));
    checkHistory(tip, base);
  }
}

function checkMessage(path) {
  const editing = process.env.GIT_EDITOR !== ":";
  const cleanup = git(["config", "--get", "--default=default", "commit.cleanup"]).toString().trim();
  let message = utf8.decode(readFileSync(path));
  const stripComments = cleanup === "strip" || (editing && cleanup === "default");
  if (cleanup === "scissors" || stripComments) {
    const scissors = git(["stripspace", "--comment-lines"], "------------------------ >8 ------------------------");
    const lines = message.split(/\r?\n/);
    const cut = lines.indexOf(utf8.decode(scissors).trimEnd());
    if (cut >= 0) message = lines.slice(0, cut).join("\n");
  }
  if (stripComments) {
    message = utf8.decode(git(["stripspace", "--strip-comments"], message));
  }
  checkText(message);
}

function main([mode, arg, extra]) {
  if (extra === undefined) {
    if (mode === "worktree" && arg === undefined) return withContext("worktree", checkWorktree, " ");
    if (mode === "message" && arg) return withContext("commit message", () => checkMessage(arg));
    if (mode === "branch" && arg) return withContext("branch", () => checkText(arg));
    if (mode === "history") return checkHistory(arg ?? "HEAD");
    if (mode === "pre-push" && arg === undefined) return checkPush();
    if (mode === "staged" && arg === undefined) {
      return withContext("index", () => checkGitSnapshot(git(["ls-files", "--stage", "--full-name", "-z", "--", ":/"])), " ");
    }
  }
  throw new Error("Usage: check-language.mjs worktree | staged | message <file> | branch <name> | pre-push | history [ref]");
}

try {
  main(process.argv.slice(2));
} catch (error) {
  const safe = error.message.replace(/[^\x20-\x7e]/gu, char => "\\u{" + char.codePointAt(0).toString(16) + "}");
  console.error("Language check failed:", safe);
  process.exitCode = 1;
}
