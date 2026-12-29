// The built app, as GitHub serves it: files only.
import { mkdtemp, readFile, readdir, rm } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { afterAll, beforeAll, describe, expect, it, vi } from 'vitest';
import { build } from 'vite';

let out: string;
let files: string[];
const reads = (name: string) => readFile(join(out, name), 'utf8');

beforeAll(async () => {
  out = await mkdtemp(join(tmpdir(), 'morse-'));
  // `vite build` sets it, but not over the one of vitest.
  vi.stubEnv('NODE_ENV', 'production');
  await build({ mode: 'production', logLevel: 'error', build: { outDir: out, emptyOutDir: true } });
  vi.unstubAllEnvs();
  files = (await readdir(out, { recursive: true })).map(String);
}, 120000);
afterAll(() => rm(out, { recursive: true }));

describe('The built app', () => {
  it('has the game and the chat, and speaks with the radif of morse only', async () => {
    const scripts = (await Promise.all(files.filter(name => name.endsWith('.js')).map(reads))).join('\n');
    const wanted = ['hear it, touch it', 'Language to learn', 'What is your email?', 'your@email', 'Some Name', 'A message ends', 'https://db.midasum.com'];
    expect(wanted.filter(text => !scripts.includes(text))).toEqual([]);
    expect(scripts).not.toContain('127.0.0.1');
  });

  it('keeps its files on the device, at the address of the old service worker', async () => {
    const worker = await reads('sw.js');
    expect(files.filter(name => /\.(js|css|html|woff2)$/.test(name) && name !== 'sw.js' && !worker.includes(name))).toEqual([]);
    // The physics of the pen is for its games, and morse starts none.
    expect(files.filter(name => /rapier/i.test(name))).toEqual([]);
  });

  it('has no code of the server of radif', async () => {
    const scripts = (await Promise.all(files.filter(name => name.endsWith('.js')).map(reads))).join('\n');
    expect(['rocksdb', 'node:fs', 'nodemailer'].filter(text => scripts.includes(text))).toEqual([]);
  });
});
