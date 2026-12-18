// The times of the levels, as text.
import { describe, expect, it } from 'vitest';
import * as Times from '../src/domain/Times.res.mjs';

describe('The times', () => {
  it('come back from their text', () => {
    let times = Times.starts(Times.none, 2);
    times = Times.adds(times, 2, 4200);
    expect(Times.reads(Times.writes(times))).toEqual(times);
    const [ended] = Times.ends(times, 2);
    expect(Times.reads(Times.writes(ended))).toEqual(ended);
  });

  it('start again from a text with no meaning', () => {
    for (const text of ['', 'a b', '1/2 1/2', '-1/- -/- -/- -/- -/-']) expect(Times.reads(text), text).toEqual(Times.none);
  });

  it('read as minutes and seconds', () => {
    expect([0, 999, 9000, 61000, 754000, 3700000].map(Times.text)).toEqual(['0:00', '0:00', '0:09', '1:01', '12:34', '61:40']);
  });
});
