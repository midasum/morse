import tailwindcss from "@tailwindcss/vite";
import { tiliaQuery } from "@tilia/query/vite";
import { defineConfig } from "vite";

// maia serves the app at /serve/<project>/ and gives that path in MAIA_BASE.
const base = process.env.MAIA_BASE ?? "/";

export default defineConfig({
  base,
  plugins: [
    tailwindcss(),
    // One store in a worker for all the tabs, and a service worker for the files.
    tiliaQuery({ setup: "./src/service/Setup.res.mjs", name: "morse", pwa: true }),
  ],
  server: {
    // maia gives HOST in a container: its published port reaches no loopback.
    host: process.env.HOST ?? "127.0.0.1",
    port: Number(process.env.PORT ?? 5250),
    strictPort: true,
    allowedHosts: [".ts.net"],
    watch: { ignored: ["**/.data/**"] },
  },
});
