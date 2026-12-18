// The look of the app: light, dark or as the system, with a theme for each.
import { beforeEach, describe, expect, it } from 'vitest';
import * as Look from '../src/domain/feature/Look.res.mjs';

let kept: string | undefined;
const look = (systemDark: boolean) => Look.make(kept, (text: string) => void (kept = text), systemDark);

beforeEach(() => void (kept = undefined));

describe('The look', () => {
  it("starts in Synthwave '84, on a light system too", () => {
    expect(look(false).worn.id).toBe('synthwave');
    expect(look(true).worn.id).toBe('synthwave');
  });

  it('wears the light theme in Light, and the dark one in Dark', () => {
    const it = look(true);
    it.goes('Light');
    expect(it.worn.id).toBe('paper');
    it.goes('Dark');
    expect(it.worn.id).toBe('synthwave');
  });

  it('follows the system in System', () => {
    const it = look(false);
    it.goes('System');
    expect(it.worn.id).toBe('paper');
    it.turns(true);
    expect(it.worn.id).toBe('synthwave');
  });

  it('opens the column that it can wear, and the two in System', () => {
    const it = look(false);
    const opens = () => [it.opens(true), it.opens(false)];
    expect(opens()).toEqual([true, false]);
    it.goes('Light');
    expect(opens()).toEqual([false, true]);
    it.goes('System');
    expect(opens()).toEqual([true, true]);
  });

  it('takes a theme of an open column only', () => {
    const it = look(false);
    it.picks('night');
    it.picks('dawn');
    expect([it.dark, it.light]).toEqual(['night', 'paper']);
  });

  it('comes back as the person left it', () => {
    const before = look(false);
    before.goes('System');
    before.picks('night');
    before.picks('dawn');
    const after = look(true);
    expect([after.mode, after.dark, after.light]).toEqual(['System', 'night', 'dawn']);
  });

  it('starts again when the kept text has no meaning', () => {
    kept = 'Purple paper synthwave';
    expect([look(false).mode, look(false).dark, look(false).light]).toEqual(['Dark', 'synthwave', 'paper']);
  });
});
