// The secret of an invitation leaves the address, and the tab keeps it.
import { afterEach, beforeEach, expect, it, vi } from 'vitest';

const kept = new Map<string, string>();
const location = { hash: '' };
const loads = async () => {
  vi.resetModules();
  return import('../src/view/Link.res.mjs');
};

beforeEach(() => {
  kept.clear();
  location.hash = '';
  vi.stubGlobal('location', location);
  vi.stubGlobal('history', { state: null, replaceState: (_: unknown, __: string, to: string) => void (location.hash = to) });
  vi.stubGlobal('sessionStorage', {
    getItem: (key: string) => kept.get(key) ?? null,
    setItem: (key: string, text: string) => void kept.set(key, text),
    removeItem: (key: string) => void kept.delete(key),
  });
});
afterEach(() => vi.unstubAllGlobals());

it('takes the secret out of the address, and still opens the link', async () => {
  location.hash = '#with/a%2Fsecret';
  const link = await loads();
  expect(link.address()).toBe('with/a%2Fsecret');
  expect(location.hash).toBe('#with');
});

it('has the link again when the telephone loads the page again', async () => {
  location.hash = '#with/secret';
  (await loads()).address();
  expect((await loads()).address()).toBe('with/secret');
});

it('forgets a used link, and gives it to no other screen', async () => {
  location.hash = '#with/secret';
  const link = await loads();
  link.address();
  location.hash = '#chat';
  expect(link.address()).toBe('chat');
  link.forgets();
  location.hash = '#with';
  expect((await loads()).address()).toBe('with');
});

it('opens the link when the browser refuses its storage', async () => {
  const refuses = () => { throw new Error('no storage'); };
  vi.stubGlobal('sessionStorage', { getItem: refuses, setItem: refuses, removeItem: refuses });
  location.hash = '#with/secret';
  const link = await loads();
  expect(link.address()).toBe('with/secret');
  expect(link.address()).toBe('with/secret');
});
