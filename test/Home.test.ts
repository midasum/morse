// The progress of a device goes to the Home of the person, on the real radif.
// Louda signs in on a telephone and on a tablet.
import { afterAll, afterEach, beforeAll, describe, expect, it } from 'vitest';
import * as Home from '../src/domain/feature/Home.res.mjs';
import * as Learning from '../src/domain/feature/Learning.res.mjs';
import { device, hangsUp, phone, type Device, type Phone } from './devices';
import { keyed } from './hand';
import { serves, until, type Server } from './radif';

let server: Server;
let all: { closes: () => void }[] = [];
let emails = 0;
const fresh = (name = 'louda') => `${name}-${emails++}@morse.test`;
beforeAll(async () => void (server = await serves()));
afterAll(() => server.closes());
afterEach(() => {
  all.splice(0).forEach(one => one.closes());
  hangsUp();
});

/** The app opens for a person, as Live does. */
const signs = async (email: string, kept: Phone = phone(), online = true) => {
  const one = await device(server, { email, kept, online });
  const learning = Learning.make(one.clock, one.tone, Math.random, one.shelf);
  learning.enters(one.me);
  const stops = Home.make(one.rows, learning);
  const signed = { ...one, rows: one.rows, learning, closes: () => (stops(), one.closes()) };
  all.push(signed);
  return signed;
};
type Signed = Awaited<ReturnType<typeof signs>>;
/** The row of the Home, as this device reads it. */
const held = (one: Signed | Device, language = 'Fr') => one.rows.home()?.find((row: any) => row.language === language);
const at = (row: any) => row && [row.level, row.round, row.points];
const now = (one: Signed) => at(one.learning.progress);
const saved = (one: Signed, level: number, round: number, points: number, language = 'Fr') =>
  until(() => one.rows.pending === 0 && JSON.stringify(at(held(one, language))) === JSON.stringify([level, round, points]), () => JSON.stringify([one.rows.pending, held(one, language), one.rows.refused]), 35000);
const takes = (one: Signed, more: object) => one.learning.takes('Fr', { ...one.learning.learned('Fr'), ...more });

/** Round 3: the person keys the word they read. */
const round = (one: Signed) => {
  one.learning.opens(1, 3);
  for (let i = 0; i < 6; i++) {
    const { play } = one.learning;
    if (play.moment === 'Meets') play.begins();
    one.waits(1000);
    play.keyed({ marks: keyed(play.word, 140), text: play.word, errors: 0 });
    one.waits(450);
  }
  expect(one.learning.play.moment).toBe('Ended');
};

describe('The first sign-in', () => {
  // Fixture 1
  it('sends the progress of the device to the Home', async () => {
    const telephone = phone({ 'progress Fr': '2 3 410', 'times Fr': '-/9000 4200:3/- -/- -/- -/-', 'known Fr': 'le:3/tu:1', 'letters Fr': '636 - - - -' });
    const louda = await signs(fresh(), telephone);
    await saved(louda, 2, 3, 410);
    expect(held(louda)).toMatchObject({ times: '-/9000 -/- -/- -/- -/-', known: 'le:3/tu:1', letters: '636 - - - -', revision: 1 });
    // The run of the level is still on the device. She did nothing in German.
    expect(telephone.shelf.get(`of ${louda.me} times Fr`)).toBe('-/9000 4200:3/- -/- -/- -/-');
    expect([held(louda, 'De'), louda.rows.refused]).toEqual([undefined, []]);
  });

  // Fixture 2
  it('on a second device joins each language, and never takes the person back', async () => {
    const email = fresh();
    const first = await signs(email, phone({ 'progress Fr': '2 3 410' }));
    await saved(first, 2, 3, 410);
    const tablet = await signs(email, phone({ 'progress Fr': '1 4 900', 'progress De': '1 2 80' }));
    await saved(tablet, 1, 2, 80, 'De');
    await until(() => JSON.stringify(now(tablet)) === '[2,3,410]');
    expect(at(held(tablet))).toEqual([2, 3, 410]);
    await saved(first, 1, 2, 80, 'De');
    first.learning.speaks('De');
    expect(now(first)).toEqual([1, 2, 80]);
  }, 60000);

  // Fixture 3
  it('is not lost when the network stops during the send', async () => {
    for (const wait of [0, 5, 20, 60]) {
      const telephone = phone({ 'progress Fr': '2 3 410', 'known Fr': 'le:3' });
      const louda = await signs(fresh(), telephone);
      await new Promise(done => setTimeout(done, wait));
      louda.cut();
      await new Promise(done => setTimeout(done, 50));
      louda.closes();
      const again = await signs('', telephone);
      await saved(again, 2, 3, 410);
      expect([held(again).known, now(again)], `after ${wait} ms`).toEqual(['le:3', [2, 3, 410]]);
    }
  }, 120000);

  it('again writes nothing', async () => {
    const telephone = phone({ 'progress Fr': '2 3 410' });
    const louda = await signs(fresh(), telephone);
    await saved(louda, 2, 3, 410);
    louda.closes();
    const again = await signs('', telephone);
    await saved(again, 2, 3, 410);
    expect(held(again).revision).toBe(1);
  });
});

describe('Two devices', () => {
  it('write with no network, and the Home gets the join', async () => {
    const email = fresh();
    const a = await signs(email, phone({ 'progress Fr': '1 2 80' }));
    await saved(a, 1, 2, 80);
    const b = await signs(email);
    await until(() => JSON.stringify(now(b)) === '[1,2,80]');
    a.cut();
    b.cut();
    round(a);
    round(b);
    takes(b, { progress: { level: 3, round: 1, points: 500 }, letters: [700, undefined, undefined, undefined, undefined] });
    await until(() => a.rows.pending > 0 && b.rows.pending > 0);
    b.joins();
    await saved(b, 3, 1, 500);
    a.joins();
    await saved(a, 3, 1, 500);
    await until(() => held(b).known === held(a).known && held(b).revision === held(a).revision, () => JSON.stringify([held(a), held(b)]), 35000);
    const words = (one: Signed) => ({ ...one.learning.learned('Fr').known });
    expect([held(a).letters, words(a), now(a), now(b)]).toEqual(['700 - - - -', words(b), [3, 1, 500], [3, 1, 500]]);
    expect([a.rows.refused, b.rows.refused]).toEqual([[], []]);
  }, 90000);
});

describe('The Home', () => {
  it('is of its person only', async () => {
    const louda = await signs(fresh(), phone({ 'progress Fr': '2 3 410' }));
    await saved(louda, 2, 3, 410);
    const noah = await signs(fresh('noah'));
    await until(() => noah.rows.home());
    expect([noah.rows.home(), now(noah)]).toEqual([[], [1, 0, 0]]);
  });
});
