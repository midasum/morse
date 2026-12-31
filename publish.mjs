// Publish the built page: GitHub cannot install the private packages of radif, so
// this machine tests and builds, and the branch gh-pages gets only `dist`.
// `pnpm deploy` publishes. `node publish.mjs --dry-run` does all of it but the push.
import { execFileSync } from "node:child_process";
import { cpSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { fileURLToPath } from "node:url";

const root = fileURLToPath(new URL(".", import.meta.url));
const dry = process.argv.includes("--dry-run");
const runs = (cwd, command, ...args) => execFileSync(command, args, { cwd, stdio: "inherit" });
const asks = (...args) => execFileSync("git", args, { cwd: root, encoding: "utf8" }).trim();

const remote = asks("remote", "get-url", "origin");
// The page must be at the root of its domain, and speak with the radif of morse.
for (const name of ["MAIA_BASE", "VITE_RADIF"]) delete process.env[name];
runs(root, "pnpm", "test");
runs(root, "pnpm", "build");

const out = mkdtempSync(join(tmpdir(), "morse-pages-"));
try {
  cpSync(join(root, "dist"), out, { recursive: true });
  writeFileSync(join(out, "CNAME"), "morse.midasum.com\n");
  // The visits of morse.midasum.com, counted by counter.dev with no cookie. Only
  // this page has it: a dev server, maia and the tests count nothing.
  const page = join(out, "index.html");
  const counter = `<script src="https://cdn.counter.dev/script.js" data-id="f097e0de-b96d-4cc9-89e4-79a468b272d0" data-utcoffset="1"></script>`;
  writeFileSync(page, readFileSync(page, "utf8").replace("</head>", `  ${counter}\n  </head>`));
  // The message of `pnpm notice` stays. It is not in dist: the service worker keeps
  // each file of dist.
  cpSync(join(root, "notice.json"), join(out, "notice.json"));
  // Without it, GitHub drops the files whose name starts with "_".
  writeFileSync(join(out, ".nojekyll"), "");
  runs(out, "git", "init", "--quiet", "--initial-branch", "gh-pages");
  for (const name of ["user.name", "user.email"]) runs(out, "git", "config", name, asks("config", name));
  runs(out, "git", "add", "--all");
  runs(out, "git", "commit", "--quiet", "--message", "Publish the built page");
  runs(out, "git", "ls-files");
  // The branch has the last page only: its history is in main.
  if (!dry) runs(out, "git", "push", "--force", remote, "gh-pages");
} finally {
  rmSync(out, { recursive: true });
}
