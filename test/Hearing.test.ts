// The live sound on the device of the reader: the exact rhythm, a little late.
import { describe, expect, it } from 'vitest';
import * as Hearing from '../src/domain/Hearing.res.mjs';
import { finger, keyed, uneven } from './hand';

/** Key a text, and give the marks as the reader hears them. `late` is the time
 of the network for each mark. */
const hears = (hand: number[], late: (i: number) => number) => {
  let hearing = Hearing.start;
  let time = 0;
  const heard: { from: number; to: number }[] = [];
  for (let i = 0; i < hand.length; i += 2) {
    const silence = i ? hand[i - 1] : 0;
    time += silence + hand[i];
    const now = time + late(i / 2);
    let after: number;
    [after, hearing] = Hearing.next(hearing, now, silence, hand[i]);
    expect(after).toBeGreaterThanOrEqual(0);
    heard.push({ from: now + after, to: now + after + hand[i] });
  }
  return heard.flatMap(({ from, to }, i) => (i ? [from - heard[i - 1].to, to - from] : [to - from]));
};

describe('The live sound', () => {
  it.each([60, 110, 200])('has the exact rhythm of a hand of %i ms, on a network that changes', unit => {
    const hand = keyed('bonjour mary', unit, (ms, down, i) => uneven(finger(unit)(ms, down), down, i));
    expect(hears(hand, i => 40 + 60 * Math.abs(Math.sin(i * 7)))).toEqual(hand);
  });

  // Fixture 17
  it('makes a pause when the network stops, and never changes a mark', () => {
    const hand = keyed('salut', 120);
    const heard = hears(hand, i => (i >= 6 && i < 9 ? 2000 - i : 50));
    expect(heard.filter((_, i) => i % 2 === 0)).toEqual(hand.filter((_, i) => i % 2 === 0));
    heard.forEach((ms, i) => expect(ms).toBeGreaterThanOrEqual(hand[i]));
  });

  it('starts less than one second after the finger', () => {
    const [after] = Hearing.next(Hearing.start, 5000, 0, 360);
    expect(after + 360).toBeLessThan(1000);
  });
});
