// What a person learned: the join of two devices, the keys of the phone, and the row.
import { describe, expect, it } from 'vitest';
import * as Learned from '../src/domain/Learned.res.mjs';

let seed = 7;
const below = (n: number) => (seed = (seed * 16807) % 2147483647) % n;
const some = (make: () => string) => (below(3) ? make() : '-');
const list = (n: number, make: () => string, between = ' ') => Array.from({ length: n }, make).join(between);

/** The texts of a phone, with small numbers: two of them are often equal. */
const texts = () => ({
  'progress Fr': `${1 + below(3)} ${below(3)} ${below(3) * 10}`,
  'times Fr': list(5, () => `-/${some(() => `${1 + below(3)}000`)}`),
  'scores 6 Fr': list(5, () => list(5, () => some(() => (below(2) ? `6:${1 + below(3)}000` : `${below(6)}`))), '/'),
  'known Fr': ['le', 'tu', 'je t aime'].filter(() => below(3)).map(word => `${word}:${below(4)}`).join('/'),
  'letters Fr': list(5, () => some(() => `${below(3) * 100}`)),
});
const shelf = (kept: Map<string, string>) => ({ reads: (key: string) => kept.get(key), keeps: (key: string, text: string) => void kept.set(key, text) });
const learned = (from: object = texts()): any => Learned.reads(shelf(new Map(Object.entries(from))), '', 'Fr');
const row = (one: unknown) => JSON.stringify(Learned.row(one, 'louda', 'Fr', 0));

describe('The join', () => {
  it('gives the same row in any order, any group and any number of times', () => {
    for (let i = 0; i < 500; i++) {
      const [a, b, c] = [learned(), learned(), learned()];
      // Another version of the app has longer rounds.
      if (below(4) === 0) b.length = 8;
      const ab = Learned.joins(a, b);
      expect(row(ab)).toBe(row(Learned.joins(b, a)));
      expect(row(Learned.joins(ab, c))).toBe(row(Learned.joins(a, Learned.joins(b, c))));
      expect(row(Learned.joins(a, a))).toBe(row(a));
      expect(row(Learned.joins(ab, b))).toBe(row(ab));
    }
  });

  it('takes the best of each, and the progress of one device whole', () => {
    const all = Learned.joins(
      learned({ 'progress Fr': '2 3 410', 'times Fr': '-/9000 -/- -/- -/- -/-', 'scores 6 Fr': '6:48000 5 - - -/- - - - -/- - - - -/- - - - -/- - - - -', 'known Fr': 'le:3/tu:1', 'letters Fr': '636 - - - -' }),
      learned({ 'progress Fr': '2 1 900', 'times Fr': '-/8000 -/7000 -/- -/- -/-', 'scores 6 Fr': '6:50000 6:60000 4 - -/- - - - -/- - - - -/- - - - -/- - - - -', 'known Fr': 'tu:2', 'letters Fr': '500 700 - - -' }),
    );
    expect(Learned.row(all, 'louda', 'Fr', 4)).toEqual({
      class: 'Progress', id: 'progress:louda:Fr', place: 'home:louda', language: 'Fr', level: 2, round: 3, points: 410,
      times: '-/8000 -/7000 -/- -/- -/-', scores: '6:48000 6:60000 4 - -/- - - - -/- - - - -/- - - - -/- - - - -', length: 6,
      known: 'le:3/tu:2', letters: '636 700 - - -', revision: 4,
    });
  });

  it('never mixes the scores of rounds with another length', () => {
    const [mine, longer] = [learned({ 'scores 6 Fr': '6 - - - -/- - - - -/- - - - -/- - - - -/- - - - -' }), learned({ 'scores 6 Fr': '8 - - - -/- - - - -/- - - - -/- - - - -/- - - - -' })];
    longer.length = 8;
    expect(Learned.joins(mine, longer)).toMatchObject({ length: 8, scores: longer.scores });
  });

  it('does not send a time run, and keeps the one of the device', () => {
    const mine = learned({ 'times Fr': '4200:2/- -/- -/- -/- -/-' });
    expect(JSON.parse(row(mine)).times).toBe('-/- -/- -/- -/- -/-');
    expect(Learned.joins(mine, Learned.fromRow(JSON.parse(row(mine)))).times[0].run).toEqual({ spent: 4200, rounds: 2 });
  });
});

describe('The phones of today', () => {
  const old = { 'progress Fr': '2 3 410', 'times Fr': '4200:2/9000 -/- -/- -/- -/-', 'scores 6 Fr': '6:48000 5 - - -/- - - - -/- - - - -/- - - - -/- - - - -', 'known Fr': 'le:3/tu:1', 'letters Fr': '636 - - - -' };

  it('are read, and written with the same names and the same texts', () => {
    const kept = new Map<string, string>();
    Learned.keeps(shelf(kept), '', 'Fr', learned(old));
    expect(Object.fromEntries(kept)).toEqual(old);
  });

  it('give all to the first person, with the run, and nothing to the second one', () => {
    const kept = new Map(Object.entries(old));
    Learned.claims(shelf(kept), 'louda');
    Learned.claims(shelf(kept), 'noah');
    expect(Learned.reads(shelf(kept), 'louda', 'Fr')).toEqual(learned(old));
    expect(Learned.reads(shelf(kept), 'noah', 'Fr')).toEqual(Learned.none);
    expect(Learned.reads(shelf(kept), '', 'Fr')).toEqual(Learned.none);
  });

  it('keep the old texts when the browser refuses the new ones', () => {
    const kept = new Map(Object.entries(old));
    Learned.claims({ reads: (key: string) => kept.get(key), keeps: (key: string, text: string) => void (text === '' && kept.set(key, text)) }, 'louda');
    expect(Object.fromEntries(kept)).toEqual(old);
  });
});
