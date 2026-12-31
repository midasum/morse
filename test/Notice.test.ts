import { expect, it } from 'vitest';
import * as Notice from '../src/service/Notice.res.mjs';

it('says something only with a text, and leaves out a date with no meaning', () => {
  const text = 'Morse stops.';
  expect([{}, null, 'text', { text: ' ' }, { text: 3 }].map(json => Notice.reads(json))).toEqual(Array(5).fill(undefined));
  expect(Notice.reads({ text, date: '2027-06-01' })).toEqual({ text, date: '2027-06-01' });
  expect(Notice.reads({ text, date: 'soon' })).toEqual({ text, date: undefined });
});
