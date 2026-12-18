// The ranking of a group, from the learning game of each person.
import { beforeEach, describe, expect, it } from 'vitest';
import * as FakeRadif from '../src/fake/FakeRadif.res.mjs';
import * as Learning from '../src/domain/feature/Learning.res.mjs';
import * as Ranking from '../src/domain/feature/Ranking.res.mjs';
import { device, settles, type Device } from './devices';

let paul: Device, mary: Device;
let group: string;
const plays = (one: Device, progress: string) => {
  one.kept.shelf.set('progress Fr', progress);
  const learning = Learning.make(one.clock, one.tone, Math.random, one.shelf);
  return { learning, ranking: Ranking.make(one.rows, one.chat, learning) };
};
const lines = (ranking: any, language = 'Fr') => ranking.lines(group, language).map((one: any) => [one.name, one.level, one.points, one.me]);

beforeEach(async () => {
  const radif = FakeRadif.make(undefined, 'e1');
  [paul, mary] = ['paul', 'mary'].map(me => device(radif, me));
  paul.rows.writes([{ class: 'Author', id: 'paul', name: 'Paul' }]);
  mary.rows.writes([{ class: 'Author', id: 'mary', name: 'Mary' }]);
  await settles();
  group = paul.chat.starts(['mary'], 'Harmony II');
  await settles();
});

describe('The ranking', () => {
  // Fixture 13
  it('puts the level first, then the points, and shows the person', async () => {
    const one = plays(paul, '2 0 640');
    plays(mary, '2 1 410');
    await settles();
    expect(lines(one.ranking)).toEqual([['Paul', 2, 640, true], ['Mary', 2, 410, false]]);
  });

  it('shows a member who did not play yet', async () => {
    const one = plays(paul, '1 2 100');
    await settles();
    expect(lines(one.ranking)).toEqual([['Paul', 1, 100, true], ['Mary', 1, 0, false]]);
    expect(lines(one.ranking, 'De')).toEqual([['Mary', 1, 0, false], ['Paul', 1, 0, true]]);
  });

  // Fixture 15
  it('gives the points of a train when the network returns', async () => {
    const other = plays(mary, '1 0 0');
    paul.cut();
    const one = plays(paul, '3 0 900');
    await settles();
    expect(lines(one.ranking)[0]).toEqual(['Paul', 3, 900, true]);
    expect(lines(other.ranking).find(([name]: string[]) => name === 'Paul')).toEqual(['Paul', 1, 0, false]);
    paul.joins();
    await settles();
    expect(lines(other.ranking)[0]).toEqual(['Paul', 3, 900, false]);
  });

  // Fixture 23
  it('is complete with no network, the first time that the person opens it', async () => {
    plays(mary, '2 0 500');
    await settles();
    paul.closes();
    const again = device(undefined, 'paul', paul.kept, false);
    await settles();
    const { ranking } = plays(again, '1 0 0');
    expect(lines(ranking)).toEqual([['Mary', 2, 500, false], ['Paul', 1, 0, true]]);
  });

  it('writes a score one time, not for each reading', async () => {
    plays(paul, '2 0 640');
    await settles();
    const pushes = () => paul.sent.flatMap((call: any) => (call.call === 'push' ? call.writes : [])).filter((write: any) => write.row.class === 'Score').length;
    expect(pushes()).toBe(1);
    mary.chat.says(group, 'm1', [100]);
    await settles();
    expect(pushes()).toBe(1);
  });
});
