import { defineConfig } from "vitest/config";

// Some tests build the app, or open many devices: a busy machine needs more than
// the 5 s of vitest.
export default defineConfig({
  test: { include: ["test/**/*.test.ts", "packages/*/test/**/*.test.ts"], testTimeout: 30000, hookTimeout: 30000 },
});
