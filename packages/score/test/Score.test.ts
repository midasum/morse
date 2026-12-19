// The scenarios of Numinum (app/test/Progress.feature).
import { describe, expect, it } from 'vitest';
import * as Score from '../src/Score.res.mjs';

type Step = typeof Score.succeeds;
const rules = Score.easy;
const times = (n: number, step: Step, from = Score.start(0), now = 0) => {
  let score = from;
  for (let i = 0; i < n; i++) score = step(score, rules, now);
  return score;
};
const points = (score: ReturnType<typeof Score.start>, now = 0) => Score.points(Score.bar(score, rules, now));

describe('The score', () => {
  it.each([[2, 191], [10, 625], [20, 916], [30, 1107], [31, 1123], [60, 1459], [71, 1548]])('of %i good answers is %i', (n, expected) => {
    expect(points(times(n, Score.succeeds))).toBe(expected);
  });

  it('never goes down after a mistake: only the bar does', () => {
    const score = times(2, Score.fails, times(2, Score.succeeds));
    expect([points(score), Score.points(Score.best(score, rules))]).toEqual([0, 191]);
  });

  it('does not go up with the first good answer after a mistake at zero', () => {
    const failed = times(10, Score.fails);
    expect(points(times(1, Score.succeeds, failed))).toBe(0);
    expect(points(times(2, Score.succeeds, failed))).toBe(104);
  });

  it('stops with the game', () => {
    const score = times(10, Score.succeeds, Score.start(0), 59000);
    expect([59000, 60000, 70000].map(now => points(score, now))).toEqual([625, 611, 611]);
    expect(Score.succeeds(score, rules, 60000)).toEqual(score);
    expect(Score.fails(score, rules, 60000)).toEqual(score);
  });

  it('gives the time left', () => {
    expect([0, 30000, 60000, 90000].map(now => Score.left(Score.start(0), rules, now))).toEqual([1, 0.5, 0, 0]);
  });
});
