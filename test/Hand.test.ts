// The decoder: it reads a text from the durations, at the speed of the person.
import { describe, expect, it } from 'vitest';
import * as Hand from '../src/domain/Hand.res.mjs';
import { finger, keyed, uneven } from './hand';

const read = (marks: number[]) => Hand.read(Hand.start, marks);

describe('The decoder', () => {
  it('reads a regular hand', () => {
    expect(read(keyed('salut', 120))).toBe('salut');
  });

  it('reads the words of a phrase', () => {
    expect(read(keyed('je t aime', 120))).toBe('je t aime');
  });

  it.each([50, 60, 90, 200, 300])('reads a hand of %i ms for a dot, from the first message', unit => {
    expect(read(keyed('bonjour mary', unit))).toBe('bonjour mary');
  });

  it.each([80, 120, 200])('reads an uneven hand of %i ms for a dot', unit => {
    expect(read(keyed('merci mary', unit, uneven))).toBe('merci mary');
  });

  it('reads a finger that leaves long silences inside a letter', () => {
    expect(read(keyed('salut mary', 100, finger(100)))).toBe('salut mary');
  });

  it('reads a message of one kind of mark with the speed that it knows', () => {
    expect(read(keyed('o', 120))).toBe('o');
    expect(read(keyed('s', 120))).toBe('s');
    expect(Hand.read(Hand.fit(Hand.start, keyed('bonjour', 300)), keyed('s', 300))).toBe('s');
  });

  it('shows a sign that is no letter as a question mark', () => {
    // Six dots.
    expect(read([100, 100, 100, 100, 100, 100, 100, 100, 100, 100, 100])).toBe('?');
  });

  it('erases the last word after eight dots', () => {
    const eight = Array.from({ length: 15 }, () => 100);
    expect(read([...keyed('je t aime', 100), 300, ...eight])).toBe('je t');
    expect(read([...keyed('je t aime', 100), 700, ...eight])).toBe('je t');
    expect(read([...keyed('je t aime', 100), 700, ...eight, 700, ...keyed('dis', 100)])).toBe('je t dis');
    expect(read([...keyed('oui', 100), 300, ...eight])).toBe('');
  });
});
