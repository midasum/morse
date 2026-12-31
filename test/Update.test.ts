// A new version of the app, while a person plays, draws or does nothing.
import { tilia } from 'tilia';
import { beforeEach, expect, it, vi } from 'vitest';
import * as Update from '../src/domain/feature/Update.res.mjs';

let timers: (() => void)[];
const clock = { now: () => 0, after: (_: number, run: () => void) => (timers.push(run), () => void (timers = timers.filter(one => one !== run))) };
const later = () => timers.splice(0).forEach(run => run());
const reloads = vi.fn();
let person: { works: boolean };
const make = () => Update.make(clock, () => !person.works, reloads);

beforeEach(() => {
  timers = [];
  reloads.mockClear();
  person = tilia({ works: false });
});

it('loads by itself when the person does nothing', () => {
  const update = make();
  later();
  expect(reloads).not.toHaveBeenCalled();
  update.comes();
  expect(update.waits).toBe(false);
  later();
  expect(reloads).toHaveBeenCalledTimes(1);
});

it('waits for the end of the work, and says that it waits', () => {
  person.works = true;
  const update = make();
  expect(update.waits).toBe(false);
  update.comes();
  later();
  expect(update.waits).toBe(true);
  expect(reloads).not.toHaveBeenCalled();
  person.works = false;
  expect(update.waits).toBe(false);
  later();
  expect(reloads).toHaveBeenCalledTimes(1);
});

it('does not load between a message and its write', () => {
  person.works = true;
  const update = make();
  update.comes();
  person.works = false;
  person.works = true;
  later();
  expect(reloads).not.toHaveBeenCalled();
});
