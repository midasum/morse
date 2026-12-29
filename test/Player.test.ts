// The player of a message: the place, the pause, the jumps and the volume.
import { beforeEach, describe, expect, it } from 'vitest';
import * as Player from '../src/domain/feature/Player.res.mjs';

let now: number;
let timers: { at: number; run: () => void }[];
let shelf: Map<string, string>;
/** What the sound got: the marks of each start, and each stop. */
let sound: unknown[];
let player: any;

const clock = {
  now: () => now,
  after: (ms: number, run: () => void) => {
    const timer = { at: now + ms, run };
    timers.push(timer);
    return () => void (timers = timers.filter(one => one !== timer));
  },
};
const waits = (ms: number) => {
  const end = now + ms;
  for (;;) {
    const next = timers.filter(one => one.at <= end).sort((a, b) => a.at - b.at)[0];
    if (!next) break;
    timers = timers.filter(one => one !== next);
    now = next.at;
    next.run();
  }
  now = end;
};
const opens = () => {
  let stops = () => {};
  return Player.make(clock, {
    plays: (marks: number[], ends: () => void) => {
      stops();
      sound.push(marks);
      stops = clock.after(marks.reduce((sum, ms) => sum + ms, 0), ends);
    },
    stops: () => (stops(), sound.push('stops')),
    volume: (volume: number) => sound.push(volume),
  } as any, { reads: (key: string) => shelf.get(key), keeps: (key: string, text: string) => void shelf.set(key, text) });
};
// 23 seconds: a mark of one second, then a silence of one second.
const long = Array(23).fill(1000);
const shown = () => [player.id, player.at, player.paused];

beforeEach(() => {
  [now, timers, shelf, sound] = [1000, [], new Map(), []];
  player = opens();
  sound.length = 0;
});

describe('The player', () => {
  it('shows the place, and goes away at the end', () => {
    player.plays('a', long);
    waits(7000);
    expect([shown(), player.length]).toEqual([['a', 7000, false], 23000]);
    waits(16000);
    expect(player.id).toBe(undefined);
  });

  it('stops, and takes no touch that comes late', () => {
    player.plays('a', long);
    waits(3000);
    player.stops();
    expect([player.id, player.guards, sound.at(-1)]).toEqual([undefined, true, 'stops']);
    waits(500);
    expect([player.guards, timers]).toEqual([false, []]);
  });

  it('goes on from the place of the pause', () => {
    player.plays('a', long);
    waits(2500);
    player.pauses();
    waits(9000);
    expect(shown()).toEqual(['a', 2500, true]);
    player.pauses();
    expect((sound.at(-1) as number[]).slice(0, 2)).toEqual([500, 1000]);
    waits(1000);
    expect(shown()).toEqual(['a', 3500, false]);
  });

  it('jumps to the start and to the end', () => {
    player.plays('a', long);
    waits(7000);
    player.jumps(-10000);
    expect(player.at).toBe(0);
    waits(150);
    expect(sound.at(-1)).toEqual(long);
    waits(5000);
    player.jumps(10000);
    expect(shown()).toEqual(['a', 15000, false]);
    player.jumps(10000);
    expect(player.id).toBe(undefined);
  });

  it('is silent while the finger moves the point, then plays from there', () => {
    player.plays('a', long);
    for (const at of [4000, 6000, 23000, 9500]) {
      player.goes(at);
      waits(100);
    }
    expect([shown(), sound.filter(Array.isArray).length]).toEqual([['a', 9500, false], 1]);
    waits(50);
    expect((sound.at(-1) as number[]).slice(0, 2)).toEqual([0, 500]);
  });

  it('moves with a pause, and stays silent', () => {
    player.plays('a', long);
    player.pauses();
    player.goes(8000);
    waits(1000);
    expect([shown(), sound.filter(Array.isArray).length]).toEqual([['a', 8000, true], 1]);
  });

  it('keeps the volume on the device', () => {
    player.sets(0.3);
    sound.length = 0;
    expect([opens().volume, sound]).toEqual([0.3, [0.3]]);
  });
});
