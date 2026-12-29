// A radif on this machine, for a trial with no real data: `pnpm dev:local`. Its data is in .data/radif, and
// each sign-in code is on this terminal. RADIF_ORIGINS has more addresses
// of the app, with spaces.
import { spawn } from "node:child_process";
import { mkdirSync } from "node:fs";
import { fileURLToPath } from "node:url";

const root = fileURLToPath(new URL("..", import.meta.url));
const port = process.env.PORT ?? 5250;
const origins = [
  `http://localhost:${port}`,
  `http://127.0.0.1:${port}`,
  ...(process.env.RADIF_ORIGINS ?? "").split(" ").filter(origin => origin !== ""),
];
mkdirSync(`${root}.data/radif`, { recursive: true });
const child = spawn(
  process.execPath,
  [
    `${root}node_modules/@radif/server/bin/radif.mjs`, "dev", `${root}radif/morse.yaml`,
    "--types", `${root}src/service`, "--data", `${root}.data/radif`, "--port", "3498",
    ...origins.flatMap(origin => ["--origin", origin]),
  ],
  { stdio: "inherit" },
);
for (const signal of ["SIGINT", "SIGTERM"]) process.on(signal, () => child.kill(signal));
child.on("exit", code => process.exit(code ?? 0));
