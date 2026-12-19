// The words that the person knows, as text.
import { describe, expect, it } from 'vitest';
import * as Known from '../src/domain/Known.res.mjs';

describe('The known words', () => {
  it('come back from their text, phrases too', () => {
    const known = Known.answers(Known.answers(Known.none(), 'je t aime', true), 'le', false);
    expect(Known.reads(Known.writes(known))).toEqual({ 'je t aime': 1, le: 0 });
  });

  it('start again from a text with no meaning', () => {
    for (const text of ['', 'le', 'le:a', ':3']) expect(Known.reads(text), text).toEqual({});
  });
});
