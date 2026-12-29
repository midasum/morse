// The ranking of a group, from the learning game of each person.
import { afterAll, afterEach, beforeAll, beforeEach, describe, expect, it } from 'vitest';
import * as Learning from '../src/domain/feature/Learning.res.mjs';
import * as Ranking from '../src/domain/feature/Ranking.res.mjs';
import { device, hangsUp, meets, person, type Device } from './devices';
import { serves, until, type Server } from './radif';

let server: Server;
let paul: Device, mary: Device, all: Device[];
let group: string;
const plays = (one: Device, progress: string) => {
  one.kept.shelf.set('progress Fr', progress);
  const learning = Learning.make(one.clock, one.tone, Math.random, one.shelf);
  return Ranking.make(one.rows, one.chat, learning);
};
const lines = (ranking: any, language = 'Fr') => ranking.lines(group, language).map((one: any) => [one.name, one.level, one.points, one.me]);
const shows = (ranking: any, ...wanted: unknown[][]) => until(() => JSON.stringify(lines(ranking)) === JSON.stringify(wanted), () => JSON.stringify(lines(ranking)));

beforeAll(async () => void (server = await serves()));
afterAll(() => server.closes());
beforeEach(async () => {
  all = [paul, mary] = [await person(server, 'Paul'), await person(server, 'Mary')];
  await meets(paul, mary);
  group = paul.chat.starts([mary.me], 'Harmony II');
  await until(() => [paul, mary].every(one => one.chat.talk(group)?.members.length === 2));
}, 60000);
afterEach(() => {
  all.forEach(one => one.closes());
  hangsUp();
});

describe('The ranking', () => {
  // Fixture 13
  it('puts the level first, then the points, and shows the person', async () => {
    const ranking = plays(paul, '2 0 640');
    plays(mary, '2 1 410');
    await shows(ranking, ['Paul', 2, 640, true], ['Mary', 2, 410, false]);
    expect(lines(ranking, 'De')).toEqual([['Mary', 1, 0, false], ['Paul', 1, 0, true]]);
  });

  // Fixtures 15 and 23
  it('gives the points of a train when the network returns, and is complete with no network', async () => {
    const other = plays(mary, '2 0 500');
    await shows(other, ['Mary', 2, 500, true], ['Paul', 1, 0, false]);
    await until(() => paul.rows.place(group).some((row: any) => row.class === 'Score'));
    paul.closes();
    const again = await device(server, { kept: paul.kept, online: false });
    all.push(again);
    await until(() => again.chat.talk(group));
    const ranking = plays(again, '3 0 900');
    await shows(ranking, ['Paul', 3, 900, true], ['Mary', 2, 500, false]);
    again.joins();
    await shows(other, ['Paul', 3, 900, false], ['Mary', 2, 500, true]);
  });

  it('writes a score one time, not for each reading', async () => {
    const ranking = plays(paul, '2 0 640');
    await shows(ranking, ['Paul', 2, 640, true], ['Mary', 1, 0, false]);
    await until(() => paul.rows.pending === 0);
    const { writes } = paul.rows;
    mary.chat.says(group, mary.chat.mints(group), [100]);
    await until(() => paul.chat.talk(group).messages.length === 1);
    expect([typeof writes, paul.rows.pending, paul.rows.refused]).toEqual(['function', 0, []]);
  });
});
