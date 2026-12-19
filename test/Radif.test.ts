// The gate of the fake radif, on the proposal of api.md of 2026-12-18.
import { beforeEach, describe, expect, it } from 'vitest';
import * as FakeRadif from '../src/fake/FakeRadif.res.mjs';
import * as Row from '../src/domain/api/Row.res.mjs';

type News = { news: string; n?: number; rows?: any[]; row?: any; message?: string; [key: string]: unknown };

let radif: any;
let n = 0;
const opens = (me: string) => {
  const news: News[] = [];
  const gate = FakeRadif.connects(radif, me, (one: News) => void news.push(JSON.parse(JSON.stringify(one))));
  const call = (one: object) => {
    const before = news.length;
    gate.receives({ n: ++n, ...one });
    return news.slice(before);
  };
  return {
    news, gate,
    push: (row: object) => (call({ call: 'push', writes: [{ row }] }).filter(one => one.n === n)[0] as any).answers[0],
    pushes: (rows: object[]) => (call({ call: 'push', writes: rows.map(row => ({ row })) }).filter(one => one.n === n)[0] as any).answers,
    watch: (ask: object | string, since = '') => call({ call: 'watch', ask, since }),
    follow: (place: string, since = '') => call({ call: 'follow', place, since }),
    find: (ask: object | string) => call({ call: 'find', ask })[0],
    signal: (place: string, message = 'm1', marks = [0, 100]) => call({ call: 'signal', place, message, marks }),
  };
};
const place = Row.dialogId('paul', 'mary');
const dialogue = { class: 'Dialogue', id: place, group: false, title: '', author: 'paul' };
const seat = (member: string, at = place, author = 'paul') => ({ class: 'Seat', id: Row.seatId(at, member), place: at, member, author });
const message = (author: string, id: string, at = place) => ({ class: 'Message', id, place: at, author, alphabet: 'latin', marks: [100, 100, 300], at: 5, order: 0 });
const group = { class: 'Dialogue', id: 'group:h2', group: true, title: 'Harmony II', author: 'paul' };
const inPlace = (id: string) => ({ ask: 'place', id });

let paul: ReturnType<typeof opens>, mary: ReturnType<typeof opens>, dan: ReturnType<typeof opens>;
beforeEach(() => {
  radif = FakeRadif.make(undefined, 'e1');
  [paul, mary, dan] = ['paul', 'mary', 'dan'].map(opens);
  for (const row of [dialogue, seat('paul'), seat('mary'), group, seat('paul', 'group:h2'), seat('dan', 'group:h2')]) expect(paul.push(row).answer).toBe('saved');
});

describe('Who reads', () => {
  it('a person with a seat reads the place', () => {
    paul.push(message('paul', 'm1'));
    const [answer] = mary.watch(inPlace(place));
    expect(answer.rows!.map(row => row.class).sort()).toEqual(['Dialogue', 'Message', 'Seat', 'Seat']);
  });

  it('a person with no seat reads nothing, and hears no reason', () => {
    expect(dan.watch(inPlace(place))).toEqual([]);
    paul.push(message('paul', 'm1'));
    expect(dan.news.filter(one => one.news === 'rows')).toEqual([]);
    expect(dan.find(inPlace(place)).rows).toEqual([]);
  });

  it('a new seat opens the place to a watch that waits', () => {
    expect(mary.watch(inPlace('group:h2'))).toEqual([]);
    paul.push(seat('mary', 'group:h2'));
    expect(mary.news.findLast(one => one.news === 'rows')!.rows!.map(row => row.id)).toContain('group:h2');
  });

  it('a person asks a name by its id', () => {
    paul.push({ class: 'Author', id: 'paul', name: 'Paul' });
    mary.push({ class: 'Author', id: 'mary', name: 'Mary' });
    expect(dan.find({ ask: 'author', id: 'mary' }).rows!.map(row => row.name)).toEqual(['Mary']);
  });

  it('nobody reads the list of all names', () => {
    mary.push({ class: 'Author', id: 'mary', name: 'Mary' });
    expect(dan.find(inPlace('public')).rows).toEqual([]);
    expect(dan.watch(inPlace('public'))).toEqual([]);
  });

  it('a person reads their own seats only', () => {
    expect(mary.find({ ask: 'mine', id: 'mary' }).rows!.map(row => row.place)).toEqual([place]);
    expect(mary.find({ ask: 'mine', id: 'paul' }).rows).toEqual([]);
  });
});

describe('Who writes', () => {
  it('only the author writes a message, with a seat in the place', () => {
    expect(mary.push(message('paul', 'm1')).answer).toBe('refused');
    expect(dan.push(message('dan', 'm1')).answer).toBe('refused');
    expect(mary.push(message('mary', 'm1')).answer).toBe('saved');
  });

  // Fixture 7
  it('a message never changes, and nobody takes its id', () => {
    paul.push(message('paul', 'm1'));
    expect(paul.push({ ...message('paul', 'm1'), marks: [900] }).answer).toBe('refused');
    expect(mary.push(message('mary', 'm1')).answer).toBe('refused');
    expect(mary.find(inPlace(place)).rows!.find(row => row.id === 'm1').marks).toEqual([100, 100, 300]);
  });

  it('the same push again gets the same answer: the first answer can be lost', () => {
    const first = paul.push(message('paul', 'm1'));
    const second = paul.push(message('paul', 'm1'));
    expect([second.answer, second.row]).toEqual(['saved', first.row]);
  });

  // Fixture 6
  it('two persons start their dialog, and get one', () => {
    expect(mary.push({ ...dialogue, author: 'mary' }).row).toEqual(dialogue);
    expect(mary.push(seat('paul', place, 'mary')).row).toEqual(seat('paul'));
  });

  it('a third person gets the same refusal if a dialog exists or not', () => {
    const tries = (other: string) =>
      [false, true].flatMap(group =>
        ['dan', 'mary'].map(author => {
          const id = Row.dialogId(other, 'mary');
          const { answer, message } = dan.push({ ...dialogue, id, group, title: group ? 'x' : '', author });
          return [answer, message];
        }),
      );
    expect(tries('paul')).toEqual(tries('louda'));
    expect(tries('paul').every(([answer]) => answer === 'refused')).toBe(true);
  });

  it('a dialog has its two persons, and no third one', () => {
    expect(paul.push(seat('dan')).answer).toBe('refused');
    expect(dan.push(dialogue).answer).toBe('refused');
    expect(dan.push({ ...dialogue, id: Row.dialogId('mary', 'paul'), author: 'dan' }).answer).toBe('refused');
  });

  it('only the person who made a group gives its seats', () => {
    expect(dan.push(seat('mary', 'group:h2', 'dan')).answer).toBe('refused');
    expect(mary.push(seat('mary', 'group:h2', 'mary')).answer).toBe('refused');
    expect(paul.push(seat('mary', 'group:h2')).answer).toBe('saved');
  });

  it('only the author writes a score, one for each language, and can write it again', () => {
    const score = (author: string, points: number, language = 'Fr') => ({ class: 'Score', id: Row.scoreId('group:h2', author, language), place: 'group:h2', author, language, level: 1, points });
    expect(dan.push(score('dan', 10)).answer).toBe('saved');
    expect(dan.push(score('dan', 20)).answer).toBe('saved');
    expect(paul.push(score('dan', 0)).answer).toBe('refused');
    expect(dan.push({ ...score('dan', 99), id: 'score:other' }).answer).toBe('refused');
    expect(paul.find(inPlace('group:h2')).rows!.filter(row => row.class === 'Score').map(row => row.points)).toEqual([20]);
  });

  it('a person writes their own name only', () => {
    expect(paul.push({ class: 'Author', id: 'paul', name: 'Paul' }).answer).toBe('saved');
    expect(paul.push({ class: 'Author', id: 'mary', name: 'Eve' }).answer).toBe('refused');
  });

  it('a row with no meaning is invalid', () => {
    for (const row of [{}, null, 'x', { class: 'Message' }, { ...message('paul', 'm9'), marks: ['x'] }, { ...message('paul', 'm9'), marks: [] }, { ...message('paul', 'm9'), marks: Array(5001).fill(1) }])
      expect(paul.push(row as object), JSON.stringify(row)).toMatchObject({ answer: 'invalid' });
  });
});

describe('A push of many writes', () => {
  it('gives one answer for each write, in order, and a refused one does not stop the others', () => {
    const answers = paul.pushes([message('paul', 'm1'), message('mary', 'm2'), message('paul', 'm3')]);
    expect(answers.map((one: any) => one.answer)).toEqual(['saved', 'refused', 'saved']);
    expect(answers[1].id).toBe('m2');
  });
});

describe('What changed', () => {
  it('a watch gives the rows since a stamp, then each new one', () => {
    const [whole] = mary.watch(inPlace(place));
    expect(whole.whole).toBe(true);
    mary.gate.leaves();
    paul.push(message('paul', 'm1'));
    mary = opens('mary');
    const [since] = mary.watch(inPlace(place), whole.stamp as string);
    expect([since.whole, since.rows!.map(row => row.id)]).toEqual([false, ['m1']]);
    paul.push(message('paul', 'm2'));
    expect(mary.news.at(-1)!.rows!.map(row => row.id)).toEqual(['m2']);
  });

  it('a stamp of another store gives the whole place', () => {
    expect(mary.watch(inPlace(place), 'old:4')[0].whole).toBe(true);
    expect(mary.watch(inPlace(place), 'what')[0].whole).toBe(true);
  });

  it('the gate gives each message its place in the order, whatever the device says', () => {
    const [a, b] = [paul.push({ ...message('paul', 'm1'), order: 900 }), mary.push(message('mary', 'm2'))];
    expect(b.row.order).toBeGreaterThan(a.row.order);
  });

  it('comes back from its saved text, with the same stamps', () => {
    paul.push(message('paul', 'm1'));
    const stamp = mary.watch(inPlace(place))[0].stamp as string;
    radif = FakeRadif.make(JSON.parse(JSON.stringify(FakeRadif.saved(radif))), 'e2');
    mary = opens('mary');
    const [answer] = mary.watch(inPlace(place), stamp);
    expect([answer.whole, answer.rows]).toEqual([false, []]);
  });
});

describe('A follow', () => {
  it('gives the whole place, then says that it is live', () => {
    const [rows, live] = mary.follow(place);
    expect([rows.news, rows.whole, rows.removed, rows.rows!.length]).toEqual(['rows', true, [], 3]);
    expect(live).toEqual({ news: 'live', n: rows.n });
  });

  it('gives only the changes since a stamp, and is live with no change too', () => {
    const { stamp } = mary.follow(place)[0];
    expect(mary.follow(place, stamp as string).slice(0, 2)).toMatchObject([{ whole: false, rows: [], removed: [] }, { news: 'live' }]);
    paul.push(message('paul', 'm1'));
    expect(mary.follow(place, stamp as string)[0]).toMatchObject({ whole: false, rows: [{ id: 'm1' }] });
  });

  it('is lost with no seat, with the same answer if the place exists or not', () => {
    const [one, other] = [dan.follow(place), dan.follow('group:none')];
    expect([one, other].map(news => news.map(({ n: _, ...rest }) => rest))).toEqual([[{ news: 'lost' }], [{ news: 'lost' }]]);
    // It is over: a later seat does not open it.
    const before = mary.follow('group:h2').length;
    paul.push(seat('mary', 'group:h2'));
    expect(before).toBe(1);
    expect(mary.news.at(-1)!.news).toBe('lost');
  });

  it('hears the signals and shows the person in the place, until it stops', () => {
    paul.follow(place);
    mary.follow(place);
    expect(paul.news.at(-1)).toEqual({ news: 'present', place, authors: ['mary', 'paul'] });
    paul.signal(place);
    expect(mary.news.at(-1)!.news).toBe('signalled');
    mary.gate.receives({ call: 'unwatch', n: mary.news.findLast(one => one.news === 'live')!.n });
    expect(paul.news.at(-1)).toEqual({ news: 'present', place, authors: ['paul'] });
  });
});

describe('The signal', () => {
  it('goes to the watchers of the place, with the author that the gate knows, and is not stored', () => {
    mary.watch(inPlace(place));
    paul.watch(inPlace(place));
    const before = JSON.stringify(FakeRadif.saved(radif));
    paul.signal(place);
    expect(mary.news.at(-1)).toEqual({ news: 'signalled', place, author: 'paul', message: 'm1', marks: [0, 100] });
    expect(paul.news.filter(one => one.news === 'signalled')).toEqual([]);
    expect(JSON.stringify(FakeRadif.saved(radif))).toBe(before);
  });

  it('needs a seat and an open watch', () => {
    mary.watch(inPlace(place));
    dan.watch(inPlace(place));
    const heard = () => mary.news.filter(one => one.news === 'signalled').length;
    dan.signal(place);
    paul.signal(place);
    expect(heard()).toBe(0);
    paul.watch(inPlace(place));
    paul.signal(place);
    expect(heard()).toBe(1);
  });

  it('has a limit of size', () => {
    mary.watch(inPlace(place));
    paul.watch(inPlace(place));
    paul.signal(place, 'm1', Array(400).fill(1));
    expect(mary.news.filter(one => one.news === 'signalled')).toEqual([]);
  });
});

describe('Who is connected', () => {
  it('shows to the persons of the place, and goes when the person leaves', () => {
    paul.watch(inPlace(place));
    mary.watch(inPlace(place));
    expect(paul.news.at(-1)).toEqual({ news: 'present', place, authors: ['mary', 'paul'] });
    mary.gate.leaves();
    expect(paul.news.at(-1)).toEqual({ news: 'present', place, authors: ['paul'] });
  });
});
