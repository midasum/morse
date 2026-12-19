import tailwindcss from "@tailwindcss/vite";
import { fileURLToPath } from "node:url";
import { defineConfig } from "vite";
import { fakeRadif } from "./src/fake/serve.mjs";

// maia serves the app at /serve/<project>/ and gives that path in MAIA_BASE.
const base = process.env.MAIA_BASE ?? "/";
const data = new URL(process.env.RADIF_FILE ?? ".data/radif.json", import.meta.url);

export default defineConfig({
  base,
  plugins: [tailwindcss(), fakeRadif({ base, file: fileURLToPath(data) })],
  server: {
    // maia gives HOST in a container: its published port reaches no loopback.
    host: process.env.HOST ?? "127.0.0.1",
    port: Number(process.env.PORT ?? 5250),
    strictPort: true,
    allowedHosts: [".ts.net"],
    watch: { ignored: ["**/.data/**"] },
  },
});
