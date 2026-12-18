// Several devices on one fake radif. Each device has its own network, its own
// storage and the real @tilia/query.
import * as Query from '@tilia/query';
import * as Chat from '../src/domain/feature/Chat.res.mjs';
import * as FakeRadif from '../src/fake/FakeRadif.res.mjs';
import * as Line from '../src/service/Line.res.mjs';
import * as Rows from '../src/service/Rows.res.mjs';

export type Heard = { voice: number; after: number; length: number };

/** The answers come back later, as on a network. */
export const settles = async () => {
  for (let i = 0; i < 30; i++) await new Promise(done => setTimeout(done, 0));
};

let ids = 0;

export const device = (radif: unknown, me: string, kept = { kv: Query.Store.memory(), shelf: new Map<string, string>() }, starts = true) => {
  let on = starts;
  let now = 1000;
  let drops: (() => void) | undefined;
  let comes: (() => void) | undefined;
  let timers: { at: number; run: () => void }[] = [];
  const heard: Heard[] = [];
  const sent: unknown[] = [];
  /** A wire that carries text only, as a socket does. */
  const opens = (receives: (news: unknown) => void, opened: (send: (call: unknown) => void) => void, dropped: () => void) => {
    const connects = () => {
      const gate = FakeRadif.connects(radif, me, (news: unknown) => {
        const text = JSON.stringify(news);
        setTimeout(() => drops && receives(JSON.parse(text)), 0);
      });
      drops = () => {
        drops = undefined;
        comes = connects;
        gate.leaves();
        dropped();
      };
      opened((call: unknown) => {
        sent.push(call);
        const text = JSON.stringify(call);
        setTimeout(() => drops && gate.receives(JSON.parse(text)), 0);
      });
    };
    if (on) connects();
    else comes = connects;
  };
  const clock = {
    now: () => now,
    after: (ms: number, run: () => void) => {
      const timer = { at: now + ms, run };
      timers.push(timer);
      return () => void (timers = timers.filter(t => t !== timer));
    },
  };
  const tone = { on() {}, off() {}, plays() {}, stops() {}, sounds: (voice: number, after: number, length: number) => void heard.push({ voice, after, length }) };
  const shelf = { reads: (key: string) => kept.shelf.get(key), keeps: (key: string, text: string) => void kept.shelf.set(key, text) };
  const line = Line.make(opens);
  const rows = Rows.make(me, line, kept.kv, () => now);
  const chat = Chat.make(rows, clock, tone, shelf, () => `id-${me}-${ids++}`);
  return {
    me, rows, chat, heard, sent, kept, line, clock, tone, shelf,
    cut: () => {
      on = false;
      drops?.();
    },
    joins: () => {
      on = true;
      const connects = comes;
      comes = undefined;
      connects?.();
    },
    waits: (ms: number) => {
      now += ms;
      const due = timers.filter(t => t.at <= now);
      timers = timers.filter(t => t.at > now);
      due.forEach(t => t.run());
    },
    closes: () => {
      rows.dispose();
      on = false;
      drops?.();
    },
  };
};
export type Device = ReturnType<typeof device>;
