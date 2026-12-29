// The rules of the learning game: the words, the questions and the points.
import { describe, expect, it } from 'vitest';
import * as Alphabet from '../src/domain/Alphabet.res.mjs';
import * as Progress from '../src/domain/Progress.res.mjs';
import * as Rounds from '../src/domain/Rounds.res.mjs';
import * as Words from '../src/domain/Words.res.mjs';
import { keyed, uneven } from './hand';

/** A draw that is always the same for a seed. */
export const draw = (seed: number) => () => (seed = (seed * 16807) % 2147483647) / 2147483647;

const words = ['le', 'la', 'tu', 'je'];

describe('The words', () => {
  it.each(['Fr', 'En', 'De'])('are enough in each level of %s, and each letter has a sign', language => {
    const levels: string[][] = Words.levels(language);
    expect(levels).toHaveLength(5);
    for (const level of levels) {
      expect(new Set(level).size).toBe(level.length);
      expect(level.length).toBeGreaterThanOrEqual(4);
      for (const letter of level.join('').replaceAll(' ', '')) expect(Alphabet.sign(letter), letter).not.toBe('');
    }
    expect(levels[0].every(word => word.length === 2)).toBe(true);
    expect(levels[1].every(word => word.length === 3)).toBe(true);
    expect(levels[2].every(word => word.length === 4)).toBe(true);
    expect(levels[3].every(word => word.length > 4 && !word.includes(' '))).toBe(true);
    expect(levels[4].every(phrase => phrase.includes(' '))).toBe(true);
  });
});

describe('The questions of a round', () => {
  it.each([1, 2, 3, 4, 5])('are six, use each word, and never repeat the one before (draw %i)', seed => {
    const questions: string[] = Rounds.questions(words, draw(seed));
    expect(questions).toHaveLength(6);
    expect(new Set(questions)).toEqual(new Set(words));
    questions.slice(1).forEach((word, i) => expect(word).not.toBe(questions[i]));
  });

  it('bring back a wrong word two questions later', () => {
    const questions = ['le', 'la', 'tu', 'je', 'le', 'la'];
    expect(Rounds.again(questions, 0)).toEqual(['le', 'la', 'le', 'je', 'le', 'la']);
    expect(Rounds.again(questions, 4)[5]).toBe('le');
    expect(Rounds.again(questions, 5)).toEqual(questions);
  });

  it.each([1, 2, 3])('show four different choices, with the right one (draw %i)', seed => {
    const choices: string[] = Rounds.choices(['et', 'un', ...words], 'tu', draw(seed));
    expect(choices).toHaveLength(4);
    expect(new Set(choices).size).toBe(4);
    expect(choices).toContain('tu');
  });
});

describe('The points', () => {
  it('are 5 with the signs and 10 without them', () => {
    expect([true, false].map(signs => Rounds.points(signs, 0))).toEqual([5, 10]);
  });

  it('follow the signs: always in round 3, and for a new word when it plays', () => {
    expect([1, 2, 3, 4, 5].map(round => Rounds.signs(round, false))).toEqual([true, true, true, true, false]);
    expect([1, 2, 3, 4, 5].map(round => Rounds.signs(round, true))).toEqual([false, false, true, false, false]);
  });

  it('give up to 5 more for a regular rhythm', () => {
    expect(Rounds.rhythm('merci', keyed('merci', 130))).toBe(5);
    expect(Rounds.rhythm('merci', keyed('merci', 300))).toBe(5);
    const some = Rounds.rhythm('merci', keyed('merci', 130, uneven));
    expect(some).toBeGreaterThan(0);
    expect(some).toBeLessThan(5);
    expect(Rounds.rhythm('merci', keyed('merci', 130, (ms, down, i) => (down && i % 4 === 0 ? ms * 3 : ms)))).toBe(0);
  });
});

describe('The progress', () => {
  it('goes to the next round with 5 correct answers, and not with 4', () => {
    expect(Progress.ends(Progress.start, 1, 1, 4)).toEqual(Progress.start);
    expect(Progress.ends(Progress.start, 1, 1, 5)).toEqual({ level: 1, round: 1, points: 0 });
  });

  // Fixture 12
  it('opens the next level after the fifth round', () => {
    expect(Progress.ends({ level: 1, round: 4, points: 300 }, 1, 5, 5)).toEqual({ level: 2, round: 0, points: 300 });
  });

  it('does not move for a round that is already passed', () => {
    const progress = { level: 2, round: 3, points: 300 };
    expect(Progress.ends(progress, 1, 5, 6)).toEqual(progress);
    expect(Progress.ends(progress, 2, 2, 6)).toEqual(progress);
  });

  it('stops at the fifth round of the last level', () => {
    const progress = Progress.ends({ level: 5, round: 4, points: 900 }, 5, 5, 6);
    expect(progress).toEqual({ level: 5, round: 5, points: 900 });
    expect(Progress.ends(progress, 5, 5, 6)).toEqual(progress);
  });

  it('comes back from its text, and starts again from a text with no meaning', () => {
    const progress = { level: 3, round: 2, points: 640 };
    expect(Progress.reads(Progress.writes(progress))).toEqual(progress);
    for (const text of ['', '9 1 0', '1 8 0', '1 1 -5', 'a b c', '1 1']) expect(Progress.reads(text), text).toEqual(Progress.start);
  });
});
