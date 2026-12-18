// The fake radif in the dev server of Vite: a socket at `<base>radif`, and the
// numbers of the signals at `<base>radif/stats`. The rows stay in a file, so that a restart keeps them.
import { randomUUID } from "node:crypto";
import { mkdirSync, readFileSync, writeFileSync } from "node:fs";
import { dirname } from "node:path";
import { WebSocketServer } from "ws";
import * as FakeRadif from "./FakeRadif.res.mjs";

const read = file => {
  try {
    return JSON.parse(readFileSync(file, "utf8"));
  } catch (error) {
    if (error.code === "ENOENT") return undefined;
    throw error;
  }
};

export const fakeRadif = ({ base, file }) => ({
  name: "fake-radif",
  configureServer(server) {
    const radif = FakeRadif.make(read(file), randomUUID().slice(0, 8));
    let waits;
    let written = radif.clock;
    const saves = () => {
      waits = undefined;
      if (written === radif.clock) return;
      written = radif.clock;
      mkdirSync(dirname(file), { recursive: true });
      writeFileSync(file, JSON.stringify(FakeRadif.saved(radif)));
    };
    const changed = () => (waits ??= setTimeout(saves, 500));

    server.middlewares.use((request, response, next) => {
      if (request.url?.split("?")[0] !== `${base}radif/stats`) return next();
      response.writeHead(200, { "content-type": "application/json", "cache-control": "no-store" });
      response.end(JSON.stringify(radif.stats));
    });

    const sockets = new WebSocketServer({ noServer: true, maxPayload: 256 * 1024 });
    const upgrades = (request, socket, head) => {
      if (request.url?.split("?")[0] !== `${base}radif`) return;
      // A page of another site cannot open this socket.
      const { origin, host } = request.headers;
      if (origin && new URL(origin).host !== host) return socket.destroy();
      sockets.handleUpgrade(request, socket, head, joins);
    };
    const joins = socket => {
      let gate;
      const beats = setInterval(() => socket.send("beat"), 4000);
      socket.on("message", data => {
        try {
          const call = JSON.parse(String(data));
          if (gate) {
            gate.receives(call);
            changed();
          } else if (/^[\w-]{1,64}$/.test(call.hello)) {
            gate = FakeRadif.connects(radif, call.hello, news => socket.send(JSON.stringify(news)));
            socket.send("beat");
          } else {
            socket.close();
          }
        } catch (error) {
          server.config.logger.warn(`fake radif: ${error.message}`);
          socket.close();
        }
      });
      socket.on("close", () => {
        clearInterval(beats);
        gate?.leaves();
      });
      socket.on("error", () => socket.close());
    };
    server.httpServer?.on("upgrade", upgrades);
    server.httpServer?.on("close", () => {
      server.httpServer?.off("upgrade", upgrades);
      clearTimeout(waits);
      saves();
      for (const socket of sockets.clients) socket.terminate();
    });
  },
});
