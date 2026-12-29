// A hand that keys a text: the marks are durations in ms, down, up, down…
import * as Alphabet from '../src/domain/Alphabet.res.mjs';

/** The exact timing of a text, then each duration changed by `change`. */
export const keyed = (text: string, unit: number, change = (ms: number, _down: boolean, _i: number) => ms): number[] =>
  Alphabet.timing(text, unit).map((ms: number, i: number) => Math.round(change(ms, i % 2 === 0, i)));

/** A hand that is never regular: up to 25 % more or less, always the same. */
export const uneven = (ms: number, _down: boolean, i: number) => ms * (1 + 0.25 * Math.sin(i * 12.9898));

/** A finger on glass: the short silences inside a letter are long. */
export const finger = (unit: number) => (ms: number, down: boolean) => (!down && ms === unit ? unit * 1.8 : ms);
