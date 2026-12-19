// The level of the sound never jumps, whatever stops it. A small copy of Web
// Audio computes the level of each voice, 48 times for each ms.
import { beforeEach, describe, expect, it, vi } from 'vitest';
import * as LiveTone from '../src/service/LiveTone.res.mjs';
import { keyed } from './hand';

type Event = { at: number; to: number; kind: 'set' | 'ramp' | 'target'; tau: number };
const rate = 48000;

class Param {
  value = 1;
  events: Event[] = [];
  add = (kind: Event['kind'], to: number, at: number, tau = 0) => {
    expect(at, 'a curve in the past').toBeGreaterThanOrEqual(now);
    this.events.push({ kind, to, at, tau });
    this.events.sort((a, b) => a.at - b.at);
  };
  setValueAtTime = (to: number, at: number) => this.add('set', to, at);
  linearRampToValueAtTime = (to: number, at: number) => this.add('ramp', to, at);
  setTargetAtTime = (to: number, at: number, tau: number) => this.add('target', to, at, tau);
  levels(samples: number) {
    let level = this.value;
    return Array.from({ length: samples }, (_, i) => {
      const t = i / rate;
      const past = this.events.filter(event => event.at <= t).at(-1);
      const next = this.events.find(event => event.at > t);
      if (next?.kind === 'ramp') level += (next.to - level) / ((next.at - t) * rate + 1);
      else if (past?.kind === 'target') level += (past.to - level) * (1 - Math.exp(-1 / (past.tau * rate)));
      else if (past) level = past.to;
      return level;
    });
  }
}

let now: number;
let voices: { gains: Param[]; stop: number }[];
let timers: (() => void)[];

class Context {
  get currentTime() { return now; }
  destination = {};
  resume = () => Promise.resolve();
  createGain = () => ({ gain: new Param(), to: undefined as any, connect(to: any) { this.to = to; }, disconnect() {} });
  createOscillator = () => {
    const voice = { gains: [] as Param[], stop: Infinity };
    voices.push(voice);
    let first: any;
    return {
      frequency: {},
      start: () => {},
      stop: (at: number) => void (voice.stop = at),
      connect: (to: any) => {
        first = to;
        Object.defineProperty(voice, 'gains', { get: () => { const all = []; for (let node = first; node?.gain; node = node.to) all.push(node.gain); return all; } });
      },
    };
  };
}

/** The level of each voice. A voice that stops goes to 0 at once. */
const levels = (seconds: number) =>
  voices.map(({ gains, stop }) => {
    const all = gains.map(gain => gain.levels(seconds * rate));
    return all[0].map((_, i) => (i / rate >= stop ? 0 : all.reduce((level, gain) => level * gain[i], 1)));
  });
const smooth = (seconds = 1) => {
  for (const level of levels(seconds)) {
    const jump = level.reduce((most, value, i) => Math.max(most, i ? Math.abs(value - level[i - 1]) : value), 0);
    expect(jump).toBeLessThan(0.003);
  }
};
const loudest = (voice: number, from: number, to: number) => Math.max(...levels(1)[voice].slice(from * rate, to * rate));

const make = () => {
  const tone = LiveTone.make({ now: () => now * 1000, after: (_: number, run: () => void) => (timers.push(run), () => {}) });
  tone.off();
  return tone;
};

beforeEach(() => {
  now = 0;
  voices = [];
  timers = [];
  vi.stubGlobal('window', { addEventListener: () => {} });
  vi.stubGlobal('document', { visibilityState: 'visible' });
  vi.stubGlobal('AudioContext', Context);
});

describe('The level of the sound', () => {
  it('is smooth for a message', () => {
    make().plays(keyed('a', 100), () => {});
    smooth();
    expect(loudest(1, 0.04, 0.13)).toBeCloseTo(0.3, 2);
  });

  it.each([0, 0.02, 0.034, 0.08, 0.131, 0.15])('is smooth when a new message stops the first one after %f s', at => {
    const tone = make();
    tone.plays(keyed('t', 100), () => {});
    now = at;
    tone.plays(keyed('e', 100), () => {});
    smooth();
    // The first one is silent before the new one starts.
    expect(loudest(1, at + 0.02, 1)).toBe(0);
    expect(loudest(2, 0, at + 0.029)).toBe(0);
    expect(loudest(2, at + 0.05, at + 0.13)).toBeGreaterThan(0.29);
  });

  it('is smooth when the key stops a message, and when touches come fast', () => {
    const tone = make();
    tone.plays(keyed('o', 100), () => {});
    for (const [at, on] of [[0.1, true], [0.104, false], [0.11, true], [0.2, false], [0.21, true], [0.25, false]] as const) {
      now = at;
      if (on) tone.stops();
      on ? tone.on() : tone.off();
    }
    smooth();
    expect(loudest(0, 0.15, 0.2)).toBeCloseTo(0.3, 2);
  });

  it('is smooth when the marks of another person come late', () => {
    const tone = make();
    tone.sounds(0, 50, 100);
    now = 0.1;
    tone.sounds(0, -20, 60);
    smooth();
  });

  it('does not stop a message that is already over', () => {
    const tone = make();
    tone.plays(keyed('e', 100), () => {});
    const { stop } = voices[1];
    timers[0]();
    now = 0.5;
    tone.stops();
    expect(voices[1].stop).toBe(stop);
  });
});
