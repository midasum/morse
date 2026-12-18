// The time of a message is a cursor: a wrong letter goes away, and a long
// pause becomes short.
import { describe, expect, it } from 'vitest';
import * as Cursor from '../src/domain/Cursor.res.mjs';
import * as Hand from '../src/domain/Hand.res.mjs';
import { keyed, uneven } from './hand';

type Cursor = { marks: number[]; done: number; lit: number; wrong?: string; errors: number; hand: { unit: number } };

/** Key durations on a cursor, after a first silence. */
const keys = (cursor: Cursor, marks: number[], silence = 0): Cursor => {
  for (let i = 0; i < marks.length; i += 2) cursor = Cursor.mark(cursor, i === 0 ? silence : marks[i - 1], marks[i]);
  return cursor;
};
const free = (): Cursor => Cursor.make(Hand.start, '');
const guided = (text: string): Cursor => Cursor.make(Hand.start, text);
const read = (cursor: Cursor) => Hand.read(Hand.start, cursor.marks);
const downs = (marks: number[]) => marks.filter((_, i) => i % 2 === 0);

describe('The cursor with no text', () => {
  it('keeps the exact rhythm of the hand', () => {
    const hand = keyed('salut', 110, uneven);
    expect(keys(free(), hand).marks).toEqual(hand);
  });

  it('makes a pause of 6 seconds as long as the space between two words', () => {
    const cursor = keys(keys(free(), keyed('je', 120)), keyed('joue', 120), 6000);
    expect(Math.max(...cursor.marks)).toBeLessThan(1200);
    expect(read(cursor)).toBe('je joue');
  });

  it('takes the word that eight dots erase out of the message', () => {
    const eight = Array.from({ length: 15 }, () => 120);
    let cursor = keys(free(), keyed('je rit', 120));
    cursor = keys(cursor, eight, 840);
    cursor = keys(cursor, keyed('joue', 120), 840);
    expect(Cursor.close(cursor)).toEqual([...keyed('je', 120), 840, ...keyed('joue', 120)]);
  });
});

describe('The cursor with a text to follow', () => {
  it('lights the letters one by one', () => {
    let cursor = guided('tu');
    expect([cursor.done, cursor.lit]).toEqual([0, 0]);
    cursor = keys(cursor, keyed('t', 120));
    expect([cursor.done, cursor.lit]).toEqual([1, 0]);
    cursor = Cursor.mark(cursor, 360, 120);
    expect([cursor.done, cursor.lit]).toEqual([1, 1]);
  });

  // Fixture 11
  it('erases the "a" that Louda keys for "u", and keeps the "t"', () => {
    let cursor = keys(guided('tu'), keyed('t', 120));
    const good = cursor.marks;
    cursor = keys(cursor, keyed('a', 120), 360);
    expect(cursor.marks).toEqual(good);
    expect([cursor.done, cursor.lit, cursor.wrong, cursor.errors]).toEqual([1, 0, '.-', 1]);
    cursor = keys(cursor, keyed('u', 120), 900);
    expect(Cursor.over(cursor)).toBe(true);
    expect(read(cursor)).toBe('tu');
    expect(cursor.wrong).toBeUndefined();
  });

  it('knows a wrong letter at its first wrong mark', () => {
    // "s" for "m": the first dot is wrong.
    expect(Cursor.mark(guided('m'), 0, 120)).toMatchObject({ done: 0, lit: 0, wrong: '.', errors: 1 });
  });

  // Fixture 19
  it('gives a message with no wrong letter and no long pause', () => {
    let cursor = keys(guided('merci mary'), keyed('mer', 120));
    cursor = keys(cursor, keyed('m', 120), 6000).errors === 1 ? keys(cursor, keyed('m', 120), 6000) : cursor;
    expect(cursor.errors).toBeGreaterThan(0);
    cursor = keys(cursor, keyed('ci mary', 120), 2000);
    expect(Cursor.over(cursor)).toBe(true);
    expect(read(cursor)).toBe('merci mary');
    expect(Math.max(...cursor.marks)).toBeLessThan(1200);
  });

  it('never changes the length of a good mark', () => {
    const hand = keyed('merci', 110, uneven);
    expect(downs(keys(guided('merci'), hand).marks)).toEqual(downs(hand));
  });

  it('shortens a pause inside a letter, so that the letter stays whole', () => {
    // "c" with 2 seconds in its middle.
    expect(read(keys(guided('ici'), [120, 120, 120, 400, 360, 120, 120, 2000, 360, 120, 120, 360, 120, 120, 120]))).toBe('ici');
  });

  it('puts the space between two letters that come too fast', () => {
    // "et" with no silence between the letters, which reads as "a".
    expect(read(keys(guided('et'), [120, 120, 360]))).toBe('et');
  });

  it('follows a slow beginner after a few marks', () => {
    // Dots of 300 ms: long at first, for the speed at the start.
    let cursor = guided('s');
    for (let i = 0; i < 12 && !Cursor.over(cursor); i++) cursor = Cursor.mark(cursor, 500, 300);
    expect(Cursor.over(cursor)).toBe(true);
    expect(cursor.hand.unit).toBeGreaterThan(Hand.start.unit);
  });

  it.each([70, 90, 200, 300])('gives a message that each reader reads, from a new hand of %i ms for a dot', unit => {
    const text = 'merci mary';
    let cursor = guided(text);
    // The person keys the letter at the cursor again, until the text is complete.
    for (let i = 0; i < 200 && !Cursor.over(cursor); i++) {
      const letter = text.replace(' ', '')[cursor.done];
      const length = keyed(letter, unit, uneven).filter((_, i) => i % 2 === 0)[cursor.lit];
      cursor = Cursor.mark(cursor, cursor.lit ? unit * 1.3 : unit * 5, length);
    }
    expect(read(cursor)).toBe(text);
  });

  it('never takes a short dot for a dash, however often it comes', () => {
    let cursor = guided('t');
    for (let i = 0; i < 30; i++) cursor = Cursor.mark(cursor, 500, 100);
    expect([cursor.done, cursor.errors]).toEqual([0, 30]);
  });
});
