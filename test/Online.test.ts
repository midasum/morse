// The built app, as GitHub serves it: files only, and no gate.
import { afterEach, describe, expect, it, vi } from 'vitest';
import { build } from 'vite';

afterEach(() => void vi.unstubAllEnvs());

/** The scripts of the app, built for a person or for the work on it. */
const scripts = async (mode: 'production' | 'development') => {
  // `vite build` sets it, but not over the one of vitest.
  vi.stubEnv('NODE_ENV', mode);
  const { output } = (await build({ mode, logLevel: 'error', build: { write: false } })) as { output: { code?: string }[] };
  return output.map(({ code }) => code ?? '').join('\n');
};

const game = ['hear it, touch it', 'Language to learn'];
/** The line to the gate, the first screen, and the settings of the chat. */
const chat = ['WebSocket', 'Who are you?', 'A message ends', 'I am another person'];

// Each test builds the app: a busy machine needs more than the 5 s of vitest.
describe('The built app', { timeout: 60000 }, () => {
  it('has the game, opens no line and asks no name', async () => {
    const app = await scripts('production');
    expect(game.filter(text => !app.includes(text))).toEqual([]);
    expect(chat.filter(text => app.includes(text))).toEqual([]);
  });

  it('keeps the chat in development', async () => {
    const app = await scripts('development');
    expect([...game, ...chat].filter(text => !app.includes(text))).toEqual([]);
  });
});
