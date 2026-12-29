// The sound as two pure functions. The volume cannot jump, whatever the events.
import { describe, expect, it } from 'vitest';
import * as Synth from '../src/domain/Synth.res.mjs';
import { keyed } from './hand';

const rate = 48000;
type Timed = { at: number; event: unknown };
const plays = (marks: number[]) => ({ TAG: 'Plays', _0: marks });
const sounds = (voice: number, at: number, length: number) => ({ TAG: 'Sounds', voice, at, length });

/** Each event enters before the buffer of its time, as in the thread of the sound. */
const runs = (events: Timed[], seconds: number, length = 128) => {
  let state: any = Synth.start;
  const samples: number[] = [];
  const levels: number[][] = [];
  const waits = [...events].sort((a, b) => a.at - b.at);
  for (let i = 0; i < seconds * rate; i += length) {
    const time = i / rate;
    while (waits.length && waits[0].at <= time) state = Synth.next(state, waits.shift()!.event, time);
    const [after, buffer] = Synth.render(state, i, rate, length);
    state = after;
    samples.push(...(buffer as Float32Array));
    levels.push(state.map((voice: any) => voice.level));
  }
  return { state, samples, levels };
};
const loudest = (samples: number[], from: number, to: number) =>
  samples.slice(Math.round(from * rate), Math.round(to * rate)).reduce((most, value) => Math.max(most, Math.abs(value)), 0);

/** The same numbers each time. */
const randoms = (seed: number) => () => (seed = (seed * 16807) % 2147483647) / 2147483647;

describe('A volume', () => {
  it('moves by one small step for each sample, for any events in any order', () => {
    for (let seed = 1; seed <= 12; seed++) {
      const random = randoms(seed);
      const events = Array.from({ length: 150 }, () => {
        const at = random() * 0.5;
        const ms = () => Math.floor(random() * 60);
        const all = ['On', 'Off', 'Stops', plays([ms(), ms(), ms()]), sounds(Math.floor(random() * 5), at + random() * 0.1 - 0.05, ms())];
        return { at, event: all[Math.floor(random() * all.length)] };
      });
      const { levels } = runs(events, 0.6, 1);
      const most = levels.reduce((most, now, i) => Math.max(most, ...now.map((level, n) => Math.abs(level - (i ? levels[i - 1][n] : 0)))), 0);
      expect(most).toBeGreaterThan(0);
      expect(most).toBeLessThanOrEqual(1 / (Synth.attack * rate) + 1e-9);
    }
  });

  it('never goes over 1, with all the voices together', () => {
    const { samples } = runs([{ at: 0, event: 'On' }, ...[0, 1, 2, 3, 4].map(n => ({ at: 0, event: sounds(n, 0, 900) }))], 1);
    expect(loudest(samples, 0, 1)).toBeGreaterThan(0.8);
    expect(loudest(samples, 0, 1)).toBeLessThanOrEqual(1);
  });

  it('does not change when an event comes: only render changes it', () => {
    const { state } = runs([{ at: 0, event: 'On' }], 0.004);
    for (const event of ['On', 'Off', 'Stops', plays([100]), sounds(0, 0, 100)])
      expect(Synth.next(state, event, 0.004).map((voice: any) => [voice.level, voice.phase])).toEqual(state.map((voice: any) => [voice.level, voice.phase]));
  });
});

describe('The volume of the person', () => {
  const volume = (value: number) => ({ TAG: 'Volume', _0: value });

  it('changes a sound with no jump, also the one that sounds', () => {
    const { samples } = runs([{ at: 0, event: 'On' }, { at: 0.2, event: volume(0.2) }, { at: 0.5, event: volume(1) }], 0.9);
    expect(loudest(samples, 0.35, 0.5)).toBeCloseTo(0.024, 3);
    expect(loudest(samples, 0.7, 0.9)).toBeCloseTo(0.6, 2);
    const jump = samples.reduce((most, value, i) => Math.max(most, Math.abs(value - (samples[i - 1] ?? 0))), 0);
    expect(jump).toBeLessThan(0.05);
  });

  it('is nothing at 0, for each voice', () => {
    const { samples } = runs([{ at: 0, event: volume(0) }, { at: 0.1, event: 'On' }, { at: 0.1, event: sounds(1, 0.1, 200) }], 0.4);
    expect(loudest(samples, 0, 0.4)).toBe(0);
  });
});

describe('The sound', () => {
  it('is the same for each size of buffer', () => {
    const events = [{ at: 0, event: plays(keyed('a', 60)) }, { at: 0, event: sounds(2, 0.05, 80) }];
    const [small, large] = [runs(events, 0.5, 128).samples, runs(events, 0.5, 1024).samples];
    expect(small.slice(0, 24000).every((value, i) => Math.abs(value - large[i]) < 1e-6)).toBe(true);
  });

  it('of the key is full 8 ms after the touch, and silent 40 ms after its end', () => {
    const { samples } = runs([{ at: 0, event: 'On' }, { at: 0.1, event: 'Off' }], 0.2);
    expect(loudest(samples, 0.008, 0.1)).toBeCloseTo(0.3, 2);
    expect(loudest(samples, 0.145, 0.2)).toBe(0);
  });

  it('of a message has its marks and its silences', () => {
    const { samples } = runs([{ at: 0, event: plays([100, 100, 300]) }], 0.7);
    const full = (from: number, to: number) => loudest(samples, from, to) > 0.29;
    expect([full(0.05, 0.14), full(0.25, 0.54)]).toEqual([true, true]);
    expect([loudest(samples, 0, 0.04), loudest(samples, 0.181, 0.239), loudest(samples, 0.581, 0.7)]).toEqual([0, 0, 0]);
  });

  it('of a message is silent before the next one starts', () => {
    const { samples } = runs([{ at: 0, event: plays([500]) }, { at: 0.2, event: plays([100]) }], 0.5);
    expect(loudest(samples, 0.2385, 0.2405)).toBeLessThan(0.02);
    expect(loudest(samples, 0.26, 0.3)).toBeCloseTo(0.3, 2);
    expect(loudest(samples, 0.4, 0.5)).toBe(0);
  });

  it('of the key goes on when a message stops', () => {
    const { samples } = runs([{ at: 0, event: plays([300]) }, { at: 0.1, event: 'Stops' }, { at: 0.1, event: 'On' }], 0.6);
    expect(loudest(samples, 0.5, 0.6)).toBeCloseTo(0.3, 2);
  });

  it('of another person keeps the length of a late mark', () => {
    const { samples } = runs([{ at: 0.1, event: sounds(0, 0.05, 100) }], 0.4);
    expect(loudest(samples, 0.18, 0.199)).toBeCloseTo(0.3, 2);
    expect(loudest(samples, 0.25, 0.4)).toBe(0);
  });
});
