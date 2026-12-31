// Several devices on one real radif. Each device has its own network, its own
// storage and the real client. Its store is in a worker, as in the app.
import * as Query from '@tilia/query';
import * as Workers from '@tilia/query/worker';
import * as Platform from '@radif/tilia/src/service/Platform.res.mjs';
import * as RadifTilia from '@radif/tilia/src/weld/RadifTilia.res.mjs';
import * as Chat from '../src/domain/feature/Chat.res.mjs';
import * as Naming from '../src/domain/feature/Naming.res.mjs';
import * as Morse from '../src/service/Morse.res.mjs';
import * as Records from '../src/service/Records.res.mjs';
import * as Rows from '../src/service/Rows.res.mjs';
import * as MemoryBlobs from '@radif/db/src/service/MemoryBlobs.res.mjs';
import { until, type Server } from './radif';

export type Heard = { voice: number; after: number; length: number };

// Node 22 has no locks. Here, each worker has a name of its own.
if (!navigator.locks) Object.assign(navigator, { locks: { request: async (_: string, __: object, run: () => unknown) => run() } });

let names = 0;
const ports: MessagePort[] = [];
const beats: ReturnType<typeof setInterval>[] = [];
/** An open port or a heartbeat keeps the tests from their end. */
export const hangsUp = () => {
  ports.splice(0).forEach(port => port.close());
  beats.splice(0).forEach(clearInterval);
};

/** The files that a device read. */
const cache = () => {
  const { blobs, held } = MemoryBlobs.make();
  const none = { ok() {}, error() {} };
  return { get: blobs.get, put: blobs.put, drop: (finds: (object: string) => boolean) => held().filter(finds).forEach((object: string) => blobs.remove(object, none)) };
};

/** What stays on a telephone when the app closes. */
export const phone = (texts: Record<string, string> = {}) => ({
  kv: Query.Store.memory(),
  shelf: new Map(Object.entries(texts)),
  radif: { kept: {} as object },
  /** The files of the device: the ones that wait for their row, and the ones it read. */
  files: { waiting: MemoryBlobs.make().blobs, cache: cache() },
});
export type Phone = ReturnType<typeof phone>;

/** The platform of radif in Node, with a storage and a network of this device. */
const platform = (kept: Phone, net: { on: boolean; cuts: Set<() => void> }) => {
  const tabs: { run?: (word: unknown) => void }[] = [];
  // After a sign-out, a late file stays out of the device.
  let over = false;
  const { waiting, cache } = kept.files;
  const files = {
    waiting: { ...waiting, put: (object: string, blob: any, reply: any) => (over ? reply.error('the session ended') : waiting.put(object, blob, reply)) },
    cache: { ...cache, put: (object: string, blob: any, reply: any) => (over ? reply.ok() : cache.put(object, blob, reply)) },
    clear: (reply: any) => reply.ok(),
    ends: () => void (over = true),
  };
  const device = {
    ...Platform.device,
    network: (address: string, options: object, reply: { error: (refusal: unknown) => void }) =>
      net.on ? Platform.device.network(address, options, reply) : void queueMicrotask(() => reply.error(undefined)),
    opens: (server: string) => (opened: () => void, heard: (text: string) => void, closed: () => void) => {
      let open = true;
      let cut = () => {};
      const ends = () => {
        if (!open) return;
        open = false;
        net.cuts.delete(cut);
        closed();
      };
      if (!net.on) {
        queueMicrotask(ends);
        return { send() {}, close: ends };
      }
      const socket = Platform.device.opens(server)(() => open && opened(), (text: string) => open && heard(text), ends);
      cut = () => (socket.close(), ends());
      net.cuts.add(cut);
      return { send: (text: string) => open && socket.send(text), close: () => socket.close() };
    },
    store: () => ({
      read: (reply: any) => void queueMicrotask(() => reply.ok(kept.radif.kept)),
      change: (change: any, reply: any) => void queueMicrotask(() => reply.ok((kept.radif.kept = change(kept.radif.kept)))),
    }),
    tabs: () => {
      const tab: { run?: (word: unknown) => void } = {};
      tabs.push(tab);
      return {
        tell: (word: unknown) => tabs.forEach(other => other !== tab && queueMicrotask(() => other.run?.(word))),
        hear: (run: (word: unknown) => void) => void (tab.run = run),
      };
    },
    pages: () => ({ enter() {}, inside: (reply: any) => reply([]) }),
    files: () => files,
  };
  return { page: { ...device, worker: false }, worker: { ...device, worker: true, leave() {} } };
};

/** A worker of the real @tilia/query, and the way of a page to it. */
const works = (config: unknown) => {
  const scope = globalThis as { onconnect?: (event: object) => void };
  const tick = Workers.serve(config, `morse ${names++}`);
  const connect = scope.onconnect!;
  delete scope.onconnect;
  const start = () => {
    const { port1, port2 } = new MessageChannel();
    connect({ ports: [port1] });
    ports.push(port1, port2);
    return { port: port2 };
  };
  return { tick, start };
};

/** The app opens on a telephone. With an email, the person signs in first. */
export const device = async (server: Server, { email, kept = phone(), online = true, worker = true }: { email?: string; kept?: Phone; online?: boolean; worker?: boolean }) => {
  const net = { on: online, cuts: new Set<() => void>() };
  let now = 1000;
  let timers: { at: number; run: () => void }[] = [];
  const heard: Heard[] = [];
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
  const machine = platform(kept, net);
  const options = { server: server.address, app: 'morse', persist: kept.kv, merges: [RadifTilia.merge(Morse.Progress.klass, Records.joins)] };
  const own = worker ? works(RadifTilia.make(machine.worker, undefined, options).tilia) : undefined;
  const radif = RadifTilia.make(machine.page, undefined, options);
  const config = own ? { ...radif.tilia, store: Workers.shared(own.start) } : radif.tilia;
  const state = () => radif.state.value;
  await until(() => state() !== 'Opening');
  if (email && state() === 'SignedOut') {
    await radif.askCode(email, undefined);
    const answer = await radif.signIn(email, await server.code(email), undefined);
    if (answer.TAG !== 'Ok') throw new Error(JSON.stringify(answer));
  }
  const rows = Rows.make(radif, config, state()._0, shelf);
  const chat = Chat.make(rows, clock, tone, shelf);
  const ticks = () => (own?.tick(), rows.tick());
  const beat = setInterval(ticks, 200);
  beats.push(beat);
  return {
    me: rows.me as string, rows, chat, radif, heard, kept, clock, tone, shelf, ticks,
    cut: () => {
      net.on = false;
      [...net.cuts].forEach(cut => cut());
    },
    joins: () => void (net.on = true),
    waits: (ms: number) => {
      now += ms;
      const due = timers.filter(t => t.at <= now);
      timers = timers.filter(t => t.at > now);
      due.forEach(t => t.run());
    },
    closes: () => {
      clearInterval(beat);
      rows.dispose();
      net.on = false;
      [...net.cuts].forEach(cut => cut());
    },
  };
};
export type Device = Awaited<ReturnType<typeof device>>;

let emails = 0;
/** A new person of morse, with their name. */
export const person = async (server: Server, name: string, options: { kept?: Phone; worker?: boolean } = {}) => {
  const email = `${name.toLowerCase()}-${emails++}@morse.test`;
  const one = await device(server, { email, ...options });
  await until(() => one.rows.unnamed);
  Naming.names(one.rows, name);
  await until(() => one.rows.name(one.me) === name && one.rows.pending === 0);
  return Object.assign(one, { email });
};
/** The other opens a link of one. */
export const meets = async (one: Device, other: Device) => {
  const { _0: { link } } = await one.radif.invite(undefined, undefined);
  const answer = await other.radif.join(link);
  if (answer.TAG !== 'Ok') throw new Error(JSON.stringify(answer));
  await until(() => [[one, other], [other, one]].every(([a, b]) => a.rows.contacts().includes(b.me)), () => 'the contacts', 35000);
};
