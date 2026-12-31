// The game on an older telephone: `Iterator.toArray` came with iOS 18.4 and
// Chrome 122, `toSorted` with iOS 16 and Chrome 110.
import { afterEach, beforeEach, expect, it } from 'vitest';
import * as Learning from '../src/domain/feature/Learning.res.mjs';

const lists = Array.prototype as any;
const iterators = Object.getPrototypeOf(Object.getPrototypeOf([][Symbol.iterator]()));
const { toSorted } = lists;
const { toArray } = iterators;
beforeEach(() => {
  delete lists.toSorted;
  delete iterators.toArray;
});
afterEach(() => {
  for (const [on, name, value] of [[lists, 'toSorted', toSorted], [iterators, 'toArray', toArray]] as const)
    Object.defineProperty(on, name, { value, writable: true, configurable: true });
});

const clock = { now: () => 0, after: () => () => {} };
const tone = { on() {}, off() {}, plays() {}, stops() {} };

it('starts each round and each letters game', () => {
  const kept = new Map([['progress Fr', '5 4 0']]);
  const learning = Learning.make(clock, tone, Math.random, { reads: (key: string) => kept.get(key), keeps: () => {} });
  for (const { number, rounds } of learning.levels) {
    for (const round of rounds) {
      learning.opens(number, round.number);
      expect(learning.play).toMatchObject({ level: number, round: round.number });
    }
    learning.finds(number);
    expect(learning.letters).toBeDefined();
  }
});
