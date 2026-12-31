// A message to each person who opens Morse, with no new version of the app:
//   pnpm notice "Morse stops. Download your drawings in the settings." 2027-06-01
//   pnpm notice --clear
// The date is optional. With --dry-run, nothing goes online.
import { execFileSync } from "node:child_process";
import { mkdtempSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { fileURLToPath } from "node:url";

const root = fileURLToPath(new URL(".", import.meta.url));
const words = process.argv.slice(2);
const dry = words.includes("--dry-run");
const clear = words.includes("--clear");
const [text, date, ...more] = words.filter(word => !word.startsWith("--"));
if (more.length || (clear ? text : !text?.trim()) || (date && (!/^\d{4}-\d\d-\d\d$/.test(date) || isNaN(new Date(date))))) {
  console.error('pnpm notice "<text>" [YYYY-MM-DD] [--dry-run], or pnpm notice --clear');
  process.exit(1);
}
const notice = JSON.stringify(clear ? {} : { text, date }, null, 2) + "\n";
const git = (cwd, ...args) => execFileSync("git", args, { cwd, encoding: "utf8" }).trim();

const out = mkdtempSync(join(tmpdir(), "morse-notice-"));
try {
  const remote = git(root, "remote", "get-url", "origin");
  git(root, "clone", "--quiet", "--depth", "1", "--branch", "gh-pages", remote, out);
  writeFileSync(join(out, "notice.json"), notice);
  for (const name of ["user.name", "user.email"]) git(out, "config", name, git(root, "config", name));
  git(out, "add", "notice.json");
  console.log(notice);
  if (!git(out, "status", "--porcelain")) console.log("It is already online.");
  else if (dry) console.log("A trial: nothing is online.");
  else {
    git(out, "commit", "--quiet", "--message", clear ? "Remove the notice" : "Publish a notice");
    // Not --force: a new version of the app that came meanwhile stays.
    git(out, "push", "--quiet", "origin", "gh-pages");
    console.log("Online in about a minute.");
  }
  // The next `pnpm deploy` publishes it again.
  if (!dry) writeFileSync(join(root, "notice.json"), notice);
} finally {
  rmSync(out, { recursive: true });
}
