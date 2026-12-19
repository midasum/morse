// The progress of a device goes to the Home of the person. Louda signs in on a
// telephone and on a tablet.
import * as Query from '@tilia/query';
import { beforeEach, describe, expect, it } from 'vitest';
import * as FakeRadif from '../src/fake/FakeRadif.res.mjs';
import * as Home from '../src/domain/feature/Home.res.mjs';
import * as Learning from '../src/domain/feature/Learning.res.mjs';
import { device, settles, type Device } from './devices';
import { keyed } from './hand';

/** A telephone: its texts, and the rows of each person who signed in. */
const phone = (texts: Record<string, string> = {}) => ({ shelf: new Map(Object.entries(texts)), kvs: new Map<string, any>() });
type Phone = ReturnType<typeof phone>;

let radif: any;
beforeEach(() => void (radif = FakeRadif.make(undefined, 'e1')));

/** The app opens for a person, as Live does. */
const signs = (on: Phone, me = 'louda', online = true) => {
  if (!on.kvs.has(me)) on.kvs.set(me, Query.Store.memory());
  const one = device(radif, me, { kv: on.kvs.get(me), shelf: on.shelf }, online);
  const learning = Learning.make(one.clock, one.tone, Math.random, one.shelf);
  learning.enters(me);
  const stops = Home.make(one.rows, learning);
  return { ...one, learning, closes: () => (stops(), one.closes()) };
};
type Signed = ReturnType<typeof signs>;
/** Nobody signed in. */
const plays = (on: Phone) => {
  const one = device(radif, '', { kv: Query.Store.memory(), shelf: on.shelf }, false);
  return Learning.make(one.clock, one.tone, Math.random, one.shelf);
};

const held = (language = 'Fr', me = 'louda') => FakeRadif.held(radif, `progress:${me}:${language}`) as any;
const at = (row: any) => row && [row.level, row.round, row.points];
const now = (learning: any) => at(learning.progress);
const pushes = (one: Device | Signed) => one.sent.filter((call: any) => call.call === 'push').length;

/** The network answers, and the heartbeat of the app sends what waits. */
const beats = async (...ones: Signed[]) => {
  for (let i = 0; i < 4; i++) {
    await settles();
    ones.forEach(one => one.rows.tick());
  }
  await settles();
};

/** Answer the question now. In round 3 the person keys the word they read. */
const answers = (one: Signed, good = true) => {
  const { play } = one.learning;
  if (play.moment === 'Meets') play.begins();
  one.waits(1000);
  if (!good) {
    play.misses();
    one.waits(1000);
  }
  play.keyed({ marks: keyed(play.word, 140), text: play.word, errors: 0 });
  one.waits(450);
};
const round = (one: Signed, level = 1) => {
  one.learning.opens(level, 3);
  for (let i = 0; i < 6; i++) answers(one);
  expect(one.learning.play.moment).toBe('Ended');
};

describe('The first sign-in', () => {
  // Fixture 1
  it('sends the progress of the device to the Home', async () => {
    const telephone = phone({ 'progress Fr': '2 3 410', 'times Fr': '-/9000 4200:3/- -/- -/- -/-', 'known Fr': 'le:3/tu:1', 'letters Fr': '636 - - - -' });
    const louda = signs(telephone);
    await beats(louda);
    expect(held()).toMatchObject({ level: 2, round: 3, points: 410, times: '-/9000 -/- -/- -/- -/-', known: 'le:3/tu:1', letters: '636 - - - -', revision: 1 });
    expect(now(louda.learning)).toEqual([2, 3, 410]);
    // The run of the level is still on the device.
    expect(telephone.shelf.get('of louda times Fr')).toBe('-/9000 4200:3/- -/- -/- -/-');
    // She did nothing in the other languages.
    expect([held('En'), held('De'), pushes(louda)]).toEqual([undefined, undefined, 1]);
  });

  // Fixture 2
  it('on a second device joins each language, and never takes the person back', async () => {
    const first = signs(phone({ 'progress Fr': '2 3 410' }));
    await beats(first);
    const tablet = signs(phone({ 'progress Fr': '1 4 900', 'progress De': '1 2 80' }));
    await beats(first, tablet);
    expect([at(held()), at(held('De'))]).toEqual([[2, 3, 410], [1, 2, 80]]);
    expect(now(tablet.learning)).toEqual([2, 3, 410]);
    first.learning.speaks('De');
    expect(now(first.learning)).toEqual([1, 2, 80]);
  });

  // Fixture 3
  it('is not lost when the network stops during the send', async () => {
    // Each time, the network stops a little later.
    for (let step = 0; step < 12; step++) {
      radif = FakeRadif.make(undefined, `e${step}`);
      const telephone = phone({ 'progress Fr': '2 3 410', 'known Fr': 'le:3' });
      const louda = signs(telephone);
      for (let i = 0; i < step; i++) await new Promise(done => setTimeout(done, 0));
      louda.cut();
      await settles();
      louda.closes();
      const again = signs(telephone);
      await beats(again);
      expect([at(held()), held().known, now(again.learning)], `step ${step}`).toEqual([[2, 3, 410], 'le:3', [2, 3, 410]]);
    }
  });

  it('with no network waits for the Home, then joins it', async () => {
    const first = signs(phone({ 'progress Fr': '3 1 700' }));
    await beats(first);
    const old = signs(phone({ 'progress Fr': '1 2 80', 'known Fr': 'tu:2' }), 'louda', false);
    await beats(old);
    expect([now(old.learning), old.rows.home()]).toEqual([[1, 2, 80], undefined]);
    old.joins();
    await beats(old, first);
    expect(now(old.learning)).toEqual([3, 1, 700]);
    expect(held()).toMatchObject({ level: 3, round: 1, points: 700, known: 'tu:2' });
  });

  it('again sends nothing', async () => {
    const telephone = phone({ 'progress Fr': '2 3 410' });
    const louda = signs(telephone);
    await beats(louda);
    louda.closes();
    const again = signs(telephone);
    await beats(again);
    expect([pushes(again), held().revision]).toEqual([0, 1]);
  });

  it('never sends one language as another, when the person changes it', async () => {
    const louda = signs(phone({ 'progress Fr': '2 3 410', 'progress De': '1 2 80' }));
    await beats(louda);
    for (const language of ['De', 'En', 'Fr']) louda.learning.speaks(language);
    await beats(louda);
    expect([at(held()), at(held('De')), held('En')]).toEqual([[2, 3, 410], [1, 2, 80], undefined]);
  });

  it('never repeats a write that the gate refuses', async () => {
    const telephone = phone({ 'progress Fr': '2 3 410' });
    // Another row has the id.
    FakeRadif.lands(radif, { class: 'Score', id: 'progress:louda:Fr', place: 'x', author: 'x', language: 'Fr', level: 1, points: 0 });
    const louda = signs(telephone);
    await beats(louda);
    expect([pushes(louda), louda.rows.refused.length, now(louda.learning)]).toEqual([1, 1, [2, 3, 410]]);
  });
});

describe('A telephone of two persons', () => {
  it('gives the progress with no sign-in to the first one only', async () => {
    const telephone = phone({ 'progress Fr': '2 3 410', 'known Fr': 'le:3' });
    const louda = signs(telephone);
    await beats(louda);
    louda.closes();
    expect(now(plays(telephone))).toEqual([1, 0, 0]);
    const noah = signs(telephone, 'noah');
    await beats(noah);
    expect([now(noah.learning), held('Fr', 'noah')]).toEqual([[1, 0, 0], undefined]);
    expect(at(held())).toEqual([2, 3, 410]);
  });

  it('gives each one their own progress again, with what did not reach the gate', async () => {
    const telephone = phone({ 'progress Fr': '1 2 80' });
    const louda = signs(telephone);
    await beats(louda);
    louda.cut();
    round(louda);
    const after = now(louda.learning);
    expect([after[1], at(held())]).toEqual([3, [1, 2, 80]]);
    louda.closes();
    const noah = signs(telephone, 'noah');
    await beats(noah);
    expect(now(noah.learning)).toEqual([1, 0, 0]);
    noah.closes();
    const offline = signs(telephone, 'louda', false);
    await beats(offline);
    expect(now(offline.learning)).toEqual(after);
    offline.joins();
    await beats(offline);
    expect([at(held()), held('Fr', 'noah')]).toEqual([after, undefined]);
  });

  it('never writes the progress of one in the Home of the other', async () => {
    const louda = signs(phone({ 'progress Fr': '2 3 410' }));
    await beats(louda);
    // The game goes to Noah, and the rows of Louda are still open.
    louda.learning.enters('noah');
    louda.learning.takes('Fr', { ...louda.learning.learned('Fr'), progress: { level: 5, round: 0, points: 1 } });
    await beats(louda);
    expect(at(held())).toEqual([2, 3, 410]);
  });
});

describe('Two devices', () => {
  const opens = async () => {
    const [a, b] = [signs(phone({ 'progress Fr': '1 2 80' })), signs(phone())];
    await beats(a, b);
    expect(now(b.learning)).toEqual([1, 2, 80]);
    return [a, b];
  };
  const both = (a: Signed, b: Signed) => {
    const words = (one: Signed) => ({ ...one.learning.learned('Fr').known });
    expect(words(a)).toEqual(words(b));
    expect([now(a.learning), now(b.learning)]).toEqual([at(held()), at(held())]);
  };

  it.each([0, 1])('write with no network, and the Home gets the join: order %i', async order => {
    const [a, b] = await opens();
    a.cut();
    b.cut();
    round(a);
    round(b);
    a.learning.opens(1, 4);
    a.learning.stops();
    b.learning.takes('Fr', { ...b.learning.learned('Fr'), progress: { level: 3, round: 1, points: 500 }, letters: [700, undefined, undefined, undefined, undefined] });
    await beats(a, b);
    for (const one of order ? [a, b] : [b, a]) {
      one.joins();
      await beats(one);
    }
    await beats(a, b);
    expect([at(held()), held().letters]).toEqual([[3, 1, 500], '700 - - - -']);
    // Each device keyed six words: the scores and the words of both are there.
    expect(held().scores.split('/')[0]).toMatch(/^- - 6:\d+ - -$/);
    both(a, b);
  });

  it('write at the same moment, and nothing is lost if one of them closes', async () => {
    const [one, other] = [phone({ 'progress Fr': '1 2 80' }), phone()];
    let [a, b] = [signs(one), signs(other)];
    await beats(a, b);
    a.learning.takes('Fr', { ...a.learning.learned('Fr'), letters: [500, undefined, undefined, undefined, undefined] });
    b.learning.takes('Fr', { ...b.learning.learned('Fr'), progress: { level: 2, round: 0, points: 300 } });
    await settles();
    // The gate took one of the two writes. Each device closes before it sends again.
    expect(held().revision).toBe(2);
    a.closes();
    b.closes();
    [a, b] = [signs(one), signs(other)];
    await beats(a, b);
    expect(held()).toMatchObject({ level: 2, round: 0, points: 300, letters: '500 - - - -' });
    both(a, b);
  });

  it('do not disturb a round, or a letters game', async () => {
    const [a, b] = await opens();
    b.learning.opens(1, 3);
    answers(b);
    const { play } = b.learning;
    const points = b.learning.progress.points;
    a.learning.takes('Fr', { ...a.learning.learned('Fr'), progress: { level: 4, round: 1, points: 900 } });
    await beats(a, b);
    expect(at(held())).toEqual([4, 1, 900]);
    expect([b.learning.play === play, play.at, now(b.learning)]).toEqual([true, 1, [1, 2, points]]);
    for (let i = 0; i < 5; i++) answers(b);
    expect([play.moment, now(b.learning)]).toEqual(['Ended', [4, 1, 900]]);

    b.learning.finds(1);
    b.learning.letters.begins();
    a.learning.takes('Fr', { ...a.learning.learned('Fr'), progress: { level: 5, round: 1, points: 950 } });
    await beats(a, b);
    expect(now(b.learning)).toEqual([4, 1, 900]);
    b.learning.stops();
    expect(now(b.learning)).toEqual([5, 1, 950]);
  });

  it('a round makes one write, and a failed word stays failed on its device', async () => {
    const louda = signs(phone({ 'progress Fr': '1 2 80' }));
    await beats(louda);
    const before = pushes(louda);
    round(louda);
    await beats(louda);
    expect(pushes(louda) - before).toBe(1);

    // She knows each word. Then she fails one.
    const { words } = louda.learning.levels[0];
    const known = Object.fromEntries(words.map((word: string) => [word, 3]));
    louda.learning.takes('Fr', { ...louda.learning.learned('Fr'), known });
    await beats(louda);
    louda.learning.opens(1, 3);
    louda.learning.play.begins();
    const { word } = louda.learning.play;
    answers(louda, false);
    expect(louda.learning.learned('Fr').known[word]).toBe(2);
    louda.learning.stops();
    await beats(louda);
    expect(louda.learning.learned('Fr').known[word]).toBe(2);
  });
});

describe('The Home', () => {
  const row = (me: string, more = {}) => ({ class: 'Progress', id: `progress:${me}:Fr`, place: `home:${me}`, language: 'Fr', level: 2, round: 3, points: 410, times: '', scores: '', length: 6, known: '', letters: '', revision: 0, ...more });
  const opens = (me: string) => {
    const news: any[] = [];
    const gate = FakeRadif.connects(radif, me, (one: any) => void news.push(JSON.parse(JSON.stringify(one))));
    const call = (one: object) => (gate.receives({ n: 1, ...one }), news.at(-1));
    return { news, call, push: (one: object) => call({ call: 'push', writes: [{ row: one }] }).answers[0] };
  };

  it('is read by its person only', () => {
    const [louda, noah] = ['louda', 'noah'].map(opens);
    louda.push(row('louda'));
    const ask = { ask: 'place', id: 'home:louda' };
    expect(louda.call({ call: 'find', ask }).rows).toHaveLength(1);
    expect(noah.call({ call: 'find', ask }).rows).toEqual([]);
    expect(noah.call({ call: 'follow', place: 'home:louda', since: '' })).toEqual({ news: 'lost', n: 1 });
    noah.news.length = 0;
    noah.call({ call: 'watch', ask, since: '' });
    louda.push(row('louda', { points: 500, revision: 1 }));
    expect(noah.news).toEqual([]);
  });

  it('is written by its person only, with the same refusal if the row is there or not', () => {
    const [louda, noah] = ['louda', 'noah'].map(opens);
    const tries = () => [row('louda'), row('noah', { place: 'home:louda' }), row('louda', { place: 'home:noah' })].map(one => noah.push(one));
    const before = tries();
    expect(before.map(one => one.answer)).toEqual(['refused', 'refused', 'refused']);
    expect(louda.push(row('louda')).answer).toBe('saved');
    expect(tries()).toEqual(before);
    expect(noah.push({ class: 'Seat', id: 'seat:home:louda:noah', place: 'home:louda', member: 'noah', author: 'noah' }).answer).toBe('refused');
    expect(at(held())).toEqual([2, 3, 410]);
  });

  it('nobody takes the id of its row for a message', () => {
    const noah = opens('noah');
    noah.push({ class: 'Dialogue', id: 'group:g', group: true, title: 'G', author: 'noah' });
    noah.push({ class: 'Seat', id: 'seat:group:g:noah', place: 'group:g', member: 'noah', author: 'noah' });
    expect(noah.push({ class: 'Message', id: 'progress:louda:Fr', place: 'group:g', author: 'noah', alphabet: 'latin', marks: [1], at: 1, order: 0 }).answer).toBe('refused');
  });

  it('takes no write on an old row, and gives the last one', () => {
    const louda = opens('louda');
    expect(louda.push(row('louda')).row.revision).toBe(1);
    expect(louda.push(row('louda', { level: 1 }))).toEqual({ answer: 'conflict', row: row('louda', { revision: 1 }) });
    expect(louda.push(row('louda', { points: 500, revision: 1 }))).toMatchObject({ answer: 'saved', row: { points: 500, revision: 2 } });
  });

  it('takes no row with no meaning', () => {
    const louda = opens('louda');
    for (const more of [{ level: -1 }, { round: 'x' }, { points: 1.5 }, { times: null }, { known: 'x'.repeat(4001) }, { language: '' }, { revision: undefined }])
      expect(louda.push(row('louda', more)).answer, JSON.stringify(more)).toBe('invalid');
  });
});
