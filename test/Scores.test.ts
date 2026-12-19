// The best scores of the rounds, as text.
import { describe, expect, it } from 'vitest';
import * as Scores from '../src/domain/Scores.res.mjs';

describe('The scores', () => {
  it('come back from their text', () => {
    const scores = Scores.adds(Scores.adds(Scores.none, 1, 1, 6, 48000), 5, 5, 5, 30000);
    expect(Scores.reads(Scores.writes(scores))).toEqual(scores);
    expect([Scores.best(scores, 1, 1), Scores.best(scores, 5, 5)]).toEqual([
      { correct: 6, time: 48000 },
      { correct: 5, time: undefined },
    ]);
  });

  it('start again from a text with no meaning', () => {
    for (const text of ['', '- - - - -', 'a - - - -/- - - - -/- - - - -/- - - - -/- - - - -'])
      expect(Scores.reads(text), text).toEqual(Scores.none);
  });
});
