// The real radif on this machine: a server with its data in memory, for one test
// file. Each sign-in code is on its terminal.
import { spawn } from 'node:child_process';
import { mkdtempSync, rmSync } from 'node:fs';
import { createServer } from 'node:net';
import { tmpdir } from 'node:os';
import { join } from 'node:path';

const bin = 'node_modules/@radif/server/bin/radif.mjs';

const freePort = () =>
  new Promise<number>(done => {
    const server = createServer();
    server.listen(0, '127.0.0.1', () => {
      const { port } = server.address() as { port: number };
      server.close(() => done(port));
    });
  });

/** Wait for an answer of the network. */
export const until = async (done: () => unknown, says: () => unknown = () => done.toString(), ms = 8000) => {
  const end = Date.now() + ms;
  while (!done()) {
    if (Date.now() > end) throw new Error(`it did not come: ${says()}`);
    await new Promise(next => setTimeout(next, 10));
  }
};

export const serves = async () => {
  const port = await freePort();
  // A server with no folder has no bucket, and refuses each file.
  const data = mkdtempSync(join(tmpdir(), 'morse-radif-'));
  const child = spawn(process.execPath, [bin, 'dev', 'radif/morse.yaml', '--data', data, '--port', String(port)]);
  let said = '';
  child.stdout.on('data', data => void (said += data));
  child.stderr.on('data', data => void (said += data));
  await until(() => said.includes('dev on'), () => said);
  return {
    address: `http://127.0.0.1:${port}`,
    /** The last code of an email. The answer of the server can come before it. */
    code: async (email: string) => {
      const find = () => said.match(new RegExp(`sign-in code for ${email}: (\\d+)\\s(?![\\s\\S]*for ${email}:)`))?.[1];
      await until(find, () => `the code of ${email}`);
      return find()!;
    },
    closes: () => {
      child.once('exit', () => rmSync(data, { recursive: true, force: true }));
      child.kill();
    },
  };
};
export type Server = Awaited<ReturnType<typeof serves>>;
