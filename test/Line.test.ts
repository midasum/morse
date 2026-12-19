// The line of a device: a follow, as the store of @tilia/query will use it.
import { beforeEach, describe, expect, it } from 'vitest';
import * as Row from '../src/domain/api/Row.res.mjs';
import * as FakeRadif from '../src/fake/FakeRadif.res.mjs';
import { device, settles, type Device } from './devices';

const place = Row.dialogId('paul', 'mary');
const message = (id: string) => ({ class: 'Message', id, place, author: 'paul', alphabet: 'latin', marks: [100], at: 1, order: 0 });

let radif: unknown;
let paul: Device, mary: Device;
let said: unknown[][];
const ids = (rows: { id: string }[]) => rows.map(row => row.id);
const channel = {
  whole: (rows: { id: string }[], stamp: string) => void said.push(['whole', ids(rows).length, stamp]),
  changes: (rows: { id: string }[], removed: string[], stamp: string) => void said.push(['changes', ids(rows), removed, stamp]),
  live: () => void said.push(['live']),
  lost: () => void said.push(['lost']),
  end: () => void said.push(['end']),
};
const pushes = (...rows: object[]) => new Promise(done => paul.line.push(rows, done));

beforeEach(async () => {
  radif = FakeRadif.make(undefined, 'e1');
  said = [];
  paul = device(radif, 'paul');
  mary = device(radif, 'mary');
  const seat = (member: string) => ({ class: 'Seat', id: Row.seatId(place, member), place, member, author: 'paul' });
  await pushes({ class: 'Dialogue', id: place, group: false, title: '', author: 'paul' }, seat('paul'), seat('mary'));
});

describe('A follow', () => {
  it('gives the place, then each change with its stamp', async () => {
    mary.line.follow(place, undefined, channel);
    await settles();
    await pushes(message('m1'));
    await settles();
    expect(said).toEqual([['whole', 3, 'e1:3'], ['live'], ['changes', ['m1'], [], 'e1:4']]);
  });

  it('ends when the network drops, and the line does not open it again', async () => {
    mary.line.follow(place, 'e1:3', channel);
    await settles();
    mary.cut();
    mary.joins();
    await pushes(message('m1'));
    await settles();
    expect(said).toEqual([['changes', [], [], 'e1:3'], ['live'], ['end']]);
    mary.line.follow(place, 'e1:3', channel);
    await settles();
    expect(said.slice(3)).toEqual([['changes', ['m1'], [], 'e1:4'], ['live']]);
  });

  it('ends at once with no network', () => {
    mary.cut();
    mary.line.follow(place, undefined, channel);
    expect(said).toEqual([['end']]);
  });

  it('is lost with no seat', async () => {
    device(radif, 'dan').line.follow(place, undefined, channel);
    await settles();
    expect(said).toEqual([['lost']]);
  });

  it('says nothing after it stops', async () => {
    const stops = mary.line.follow(place, undefined, channel);
    await settles();
    stops();
    said = [];
    await pushes(message('m1'));
    mary.cut();
    await settles();
    expect(said).toEqual([]);
  });
});
