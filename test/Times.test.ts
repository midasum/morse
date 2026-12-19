// The times of the levels, as text.
import { describe, expect, it } from 'vitest';
import * as Times from '../src/domain/Times.res.mjs';

describe('The times', () => {
  it('come back from their text', () => {
    let times = Times.starts(Times.none, 2, 1, false);
    for (const round of [1, 2, 3, 4, 5]) times = Times.adds(times, 2, round, 4200);
    expect(Times.reads(Times.writes(times))).toEqual(times);
    const [ended, finished] = Times.ends(times, 2);
    expect(finished).toEqual({ time: 21000, best: true });
    expect(Times.reads(Times.writes(ended))).toEqual(ended);
  });

  it('keep their best ones from the first version of the text', () => {
    const times = Times.reads('4200/9000 -/- -/- -/- -/-');
    expect([times[0].run, times[0].best]).toEqual([undefined, 9000]);
  });

  it('start again from a text with no meaning', () => {
    for (const text of ['', 'a b', '1/2 1/2', '-1/- -/- -/- -/- -/-']) expect(Times.reads(text), text).toEqual(Times.none);
  });

  it('read as minutes and seconds', () => {
    expect([0, 999, 9000, 61000, 754000, 3700000].map(Times.text)).toEqual(['0:00', '0:00', '0:09', '1:01', '12:34', '61:40']);
  });
});
