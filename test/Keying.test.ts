// The key under the finger: the sound, the end of a message, the drag.
import { beforeEach, describe, expect, it } from 'vitest';
import * as Hand from '../src/domain/Hand.res.mjs';
import * as Keying from '../src/domain/feature/Keying.res.mjs';
import { keyed, uneven } from './hand';

type Message = { marks: number[]; text: string; errors: number };

let now: number;
let timers: { at: number; run: () => void }[];
let heard: string[];
let messages: Message[];

const clock = {
  after: (ms: number, run: () => void) => {
    const timer = { at: now + ms, run };
    timers.push(timer);
    return () => void (timers = timers.filter(t => t !== timer));
  },
};
const tone = {
  on: () => void heard.push('on'),
  off: () => void heard.push('off'),
  plays: (_marks: number[], _done: () => void) => void heard.push('plays'),
  stops: () => void heard.push('stops'),
};
const silence = { TAG: 'Silence', _0: 3000 };

/** Time goes on: each timer runs at its moment. */
const waits = (ms: number) => {
  const until = now + ms;
  for (;;) {
    const next = timers.filter(t => t.at <= until).sort((a, b) => a.at - b.at)[0];
    if (!next) break;
    timers = timers.filter(t => t !== next);
    now = next.at;
    next.run();
  }
  now = until;
};
const key = (ends: unknown = silence, guide = '') =>
  Keying.make(clock, tone, Hand.start, () => ends, guide, (message: Message) => void messages.push(message));
const keys = (keying: ReturnType<typeof key>, marks: number[]) =>
  marks.forEach((ms, i) => {
    if (i % 2 === 0) keying.presses(now);
    waits(ms);
    if (i % 2 === 0) keying.releases(now);
  });

beforeEach(() => {
  now = 1000;
  timers = [];
  heard = [];
  messages = [];
});

describe('The key', () => {
  it('sounds when the finger goes down, and stops when it goes up', () => {
    const keying = key();
    keying.presses(now);
    expect(heard.at(-1)).toBe('on');
    expect(keying.pressed).toBe(true);
    waits(120);
    keying.releases(now);
    expect(heard.at(-1)).toBe('off');
    expect(keying.pressed).toBe(false);
  });

  it('stops the message that plays', () => {
    key().presses(now);
    expect(heard).toEqual(['stops', 'on']);
  });

  it('ignores a second finger', () => {
    const keying = key();
    keying.presses(now);
    waits(100);
    keying.presses(now);
    waits(260);
    keying.releases(now);
    keying.releases(now);
    expect(keying.marks).toEqual([360]);
  });

  it('cancels the mark that a drag starts', () => {
    const keying = key();
    keys(keying, keyed('a', 120));
    const before = [...keying.marks];
    waits(200);
    keying.presses(now);
    waits(80);
    keying.cancels();
    expect(keying.marks).toEqual(before);
    expect(heard.at(-1)).toBe('off');
    waits(3000);
    expect(messages.map(m => m.text)).toEqual(['a']);
  });

  // Fixture 8
  it('takes a touch on a circle as a mark during a message only', () => {
    const keying = key();
    expect(keying.takes(true)).toBe(false);
    expect(keying.takes(false)).toBe(true);
    keys(keying, keyed('e', 120));
    expect(keying.takes(true)).toBe(true);
    waits(3000);
    expect(keying.takes(true)).toBe(false);
  });
});

describe('The signs of a text to follow', () => {
  it('show before the first touch, then go away for the whole text', () => {
    const keying = key(silence, 'tu');
    expect(keying.signs).toBe('All');
    keying.presses(now);
    expect(keying.signs).toBe('Hidden');
    waits(360);
    keying.releases(now);
    waits(5000);
    expect([keying.done, keying.signs]).toEqual([1, 'Hidden']);
  });

  it('come back for a letter that went wrong, until the next touch', () => {
    const keying = key(silence, 'tu');
    keys(keying, keyed('t', 120));
    waits(360);
    keys(keying, [360]);
    expect([keying.wrong, keying.signs]).toEqual(['-', 'Next']);
    waits(360);
    keying.presses(now);
    expect(keying.signs).toBe('Hidden');
    waits(120);
    keying.releases(now);
    expect(keying.signs).toBe('Hidden');
  });

  it('come back for the first letter too', () => {
    const keying = key(silence, 'tu');
    keys(keying, [120]);
    expect([keying.wrong, keying.signs]).toEqual(['.', 'Next']);
  });
});

describe('A wrong letter', () => {
  it('says so at its first wrong mark, one time', () => {
    let wrong = 0;
    const keying = Keying.make(clock, tone, Hand.start, () => silence, 'tu', () => {}, () => {}, () => void wrong++);
    keys(keying, keyed('t', 120));
    waits(360);
    expect(wrong).toBe(0);
    keys(keying, [360]);
    expect([wrong, keying.done, keying.wrong]).toEqual([1, 1, '-']);
  });
});

describe('The marks that go live', () => {
  let sent: number[][];
  const live = (guide = '') => {
    sent = [];
    return Keying.make(clock, tone, Hand.start, () => silence, guide, () => {}, (marks: number[]) => void sent.push([...marks]));
  };

  it('go one by one, with the silence before', () => {
    keys(live(), keyed('a', 120));
    expect(sent).toEqual([[0, 120], [120, 360]]);
  });

  it('go letter by letter with a text to follow, and a wrong letter never goes', () => {
    const keying = live('tu');
    keys(keying, keyed('t', 120));
    expect(sent).toEqual([[0, 360]]);
    waits(360);
    keys(keying, keyed('a', 120));
    expect(sent).toHaveLength(1);
    waits(360);
    keys(keying, keyed('u', 120));
    expect(sent).toHaveLength(2);
    expect(sent[1].filter((_, i) => i % 2 === 1)).toEqual([120, 120, 360]);
  });
});

describe('The end of a message', () => {
  it('comes after the silence of the setting', () => {
    const keying = key();
    const hand = keyed('salut', 110, uneven);
    keys(keying, hand);
    waits(2900);
    expect(messages).toEqual([]);
    waits(200);
    expect(messages).toEqual([{ marks: hand, text: 'salut', errors: 0 }]);
    expect(keying.marks).toEqual([]);
    expect(keying.open_).toBe(false);
  });

  it('never comes while the finger is down', () => {
    const keying = key();
    keying.presses(now);
    waits(5000);
    expect(messages).toEqual([]);
    keying.releases(now);
  });

  // Fixture 20
  it('comes with the button only, when the setting says so', () => {
    const keying = key('Button');
    keys(keying, keyed('o', 120));
    waits(10000);
    expect(messages).toEqual([]);
    keys(keying, keyed('k', 120));
    keying.closes();
    expect(messages).toHaveLength(1);
    expect(messages[0].text).toBe('o k');
  });

  // Fixture 19
  it('comes with the last letter of a text to follow, and with no silence before', () => {
    const keying = key(silence, 'oui');
    keys(keying, keyed('ou', 120));
    waits(6000);
    expect(messages).toEqual([]);
    keys(keying, keyed('i', 120));
    expect(messages).toHaveLength(1);
    expect(messages[0].text).toBe('oui');
  });

  it('gives nothing when eight dots erased the only word', () => {
    const keying = key();
    keys(keying, [...keyed('non', 120), 360, ...Array.from({ length: 15 }, () => 120)]);
    waits(3000);
    expect(messages).toEqual([]);
    expect(keying.open_).toBe(false);
  });

  it('keeps the speed of the hand for the next message', () => {
    const keying = key();
    keys(keying, keyed('bonjour', 300));
    waits(3000);
    keys(keying, keyed('s', 300));
    waits(3000);
    expect(messages.map(m => m.text)).toEqual(['bonjour', 's']);
  });
});
