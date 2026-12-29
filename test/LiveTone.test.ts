// The wire to the thread of the sound: the real file of the thread, on a copy
// of its world.
import { tilia } from 'tilia';
import { beforeEach, describe, expect, it, vi } from 'vitest';
import * as LiveTone from '../src/service/LiveTone.res.mjs';

let Tone: any;
let thread: any;
let timers: { ms: number; run: () => void }[];
let opens: () => void;

vi.stubGlobal('AudioWorkletProcessor', class { port = { onmessage: (_: { data: unknown }) => {} }; });
vi.stubGlobal('registerProcessor', (_: string, made: unknown) => void (Tone = made));
vi.stubGlobal('currentTime', 0);
vi.stubGlobal('currentFrame', 0);
vi.stubGlobal('sampleRate', 48000);

const make = () => LiveTone.make({ now: () => 0, after: (ms: number, run: () => void) => {
  const timer = { ms, run };
  timers.push(timer);
  return () => void (timers = timers.filter(one => one !== timer));
} });
const turns = () => new Promise(done => setTimeout(done, 0));
/** The loudest sample of the next 20 ms. */
const hears = () => {
  let most = 0;
  for (let i = 0; i < 8; i++) {
    const channel = new Float32Array(128);
    expect(thread.process([], [[channel]])).toBe(true);
    most = Math.max(most, ...channel.map(Math.abs));
  }
  return most;
};

beforeEach(async () => {
  await import('../src/service/tone.worklet.mjs');
  timers = [];
  thread = undefined;
  vi.stubGlobal('window', { addEventListener: () => {} });
  vi.stubGlobal('document', { visibilityState: 'visible' });
  vi.stubGlobal('AudioContext', class {
    currentTime = 0;
    destination = {};
    resume = () => Promise.resolve();
    audioWorklet = { addModule: () => new Promise<void>(done => (opens = done)) };
  });
  vi.stubGlobal('AudioWorkletNode', class {
    constructor() { thread = new Tone(); }
    connect() {}
    port = { postMessage: (event: unknown) => thread.port.onmessage({ data: structuredClone(event) }) };
  });
});

describe('The tone', () => {
  it('goes from the key to the sound, and back to silence', async () => {
    const tone = make();
    opens();
    await turns();
    expect(hears()).toBe(0);
    tone.on();
    expect(hears()).toBeCloseTo(0.3, 2);
    tone.off();
    hears();
    hears();
    expect(hears()).toBe(0);
  });

  it('plays the marks of a stored message', async () => {
    const tone = make();
    opens();
    await turns();
    const stored = tilia({ messages: [{ marks: [100, 50, 100] }] });
    tone.plays(stored.messages[0].marks, () => {});
    // The middle of the first mark.
    vi.stubGlobal('currentFrame', 0.09 * 48000);
    expect(hears()).toBeCloseTo(0.3, 2);
    vi.stubGlobal('currentFrame', 0);
  });

  it('keeps a touch that comes before the thread is ready', async () => {
    make().on();
    opens();
    await turns();
    expect(hears()).toBeCloseTo(0.3, 2);
  });

  it('says the end of a message, but not of one that stops', async () => {
    const tone = make();
    const ends = vi.fn();
    tone.plays([100, 100, 300], ends);
    expect(timers.map(timer => timer.ms)).toEqual([580]);
    tone.stops();
    expect(timers).toEqual([]);
    tone.plays([100], ends);
    tone.plays([200], ends);
    expect(timers.map(timer => timer.ms)).toEqual([280]);
    timers[0].run();
    expect(ends).toHaveBeenCalledTimes(1);
  });
});
