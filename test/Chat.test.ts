// Dialogs and groups, on several devices and the real radif.
import * as Query from '@tilia/query';
import { afterAll, afterEach, beforeAll, beforeEach, describe, expect, it } from 'vitest';
import { device, hangsUp, meets, person, type Device } from './devices';
import { keyed } from './hand';
import { serves, until, type Server } from './radif';

let server: Server;
let paul: Device, mary: Device, all: Device[];
const salut = keyed('salut', 110);
const talk = (of: Device, id: string) => of.chat.talks.find((one: { id: string }) => one.id === id);
const marks = (of: Device, id: string) => (talk(of, id)?.messages ?? []).map((one: { marks: number[] }) => [...one.marks]);
const has = (of: Device, id: string, ...wanted: number[][]) => until(() => JSON.stringify(marks(of, id)) === JSON.stringify(wanted), () => JSON.stringify(marks(of, id)));
const says = (one: Device, id: string, text: number[]) => {
  const message = one.chat.mints(id);
  one.chat.says(id, message, text);
  return message;
};
const quiet = (ms = 400) => new Promise(done => setTimeout(done, ms));
const opens = async (name: string) => {
  const one = await person(server, name);
  all.push(one);
  return one;
};
/** A dialog that the two devices show. */
const dialogs = async () => {
  const id = paul.chat.starts([mary.me], '');
  await until(() => talk(mary, id) && talk(paul, id));
  return id;
};

beforeAll(async () => void (server = await serves()));
afterAll(() => server.closes());
beforeEach(async () => {
  all = [];
  paul = await opens('Paul');
  mary = await opens('Mary');
  await meets(paul, mary);
}, 60000);
afterEach(() => {
  all.forEach(one => one.closes());
  hangsUp();
});

describe('A dialog', () => {
  it('starts with a person of the book, and shows on the two devices', async () => {
    await until(() => paul.chat.people.map((one: { name: string }) => one.name).join() === 'Mary');
    const id = await dialogs();
    await until(() => talk(paul, id).title === 'Mary' && talk(mary, id).title === 'Paul');
    expect(paul.rows.refused).toEqual([]);
  });

  it('is refused with a person who did not open a link', async () => {
    const eve = await opens('Eve');
    eve.chat.starts([paul.me], '');
    await until(() => eve.rows.refused.length === 1);
    expect(paul.chat.talks).toEqual([]);
  });

  it('is the same one when the other person starts it again', async () => {
    const id = await dialogs();
    expect(mary.chat.starts([paul.me], '')).toBe(id);
    await quiet();
    expect([mary.chat.talks.length, mary.rows.refused]).toEqual([1, []]);
  });

  // Fixture 2
  it('keeps a message for a person who is not connected, with its exact rhythm', async () => {
    const id = await dialogs();
    mary.cut();
    says(paul, id, salut);
    await until(() => paul.rows.pending === 0);
    expect(marks(mary, id)).toEqual([]);
    mary.joins();
    await has(mary, id, salut);
    expect([talk(mary, id).unread, talk(paul, id).unread]).toEqual([true, false]);
    // To open the dialog is not to listen.
    mary.chat.opens(id);
    expect(talk(mary, id).unread).toBe(true);
    mary.chat.listens(id, talk(mary, id).messages[0].id);
    expect(talk(mary, id).unread).toBe(false);
  });

  it('remembers each message that the person listened to, in any order', async () => {
    const id = await dialogs();
    for (const text of [[100], [200], [300]]) says(paul, id, text);
    await until(() => marks(mary, id).length === 3 && !talk(mary, id).messages.some((m: any) => m.waits));
    const news = (one: Device) => talk(one, id).messages.map((m: { unheard: boolean }) => m.unheard);
    const [first, second, third] = talk(mary, id).messages.map((m: { id: string }) => m.id);
    expect([news(mary), news(paul)]).toEqual([[true, true, true], [false, false, false]]);
    mary.chat.listens(id, second);
    expect(news(mary)).toEqual([true, false, true]);
    mary.closes();
    const again = await device(server, { kept: mary.kept });
    all.push(again);
    await until(() => marks(again, id).length === 3);
    expect(news(again)).toEqual([true, false, true]);
    again.chat.listens(id, first);
    again.chat.listens(id, third);
    expect([news(again), talk(again, id).unread]).toEqual([[false, false, false], false]);
    says(paul, id, [400]);
    await until(() => talk(again, id).unread);
    expect(news(again)).toEqual([false, false, false, true]);
  });

  // Fixtures 4 and 14
  it('keeps a message that waits, also when the app closes, then sends it', async () => {
    const id = await dialogs();
    says(mary, id, [300]);
    await has(paul, id, [300]);
    paul.cut();
    says(paul, id, salut);
    await until(() => talk(paul, id).messages[1]?.waits);
    await quiet();
    paul.closes();
    const again = await device(server, { kept: paul.kept, online: false });
    all.push(again);
    await has(again, id, [300], salut);
    expect([talk(again, id).title, talk(again, id).messages[1].waits]).toEqual(['Mary', true]);
    again.joins();
    await has(mary, id, [300], salut);
    await until(() => !talk(again, id).messages[1].waits);
  });

  // Fixture 6
  it('is one dialog when the two persons start it with no network', async () => {
    paul.cut();
    mary.cut();
    const id = paul.chat.starts([mary.me], '');
    expect(mary.chat.starts([paul.me], '')).toBe(id);
    says(paul, id, [100]);
    says(mary, id, [300]);
    await has(paul, id, [100]);
    paul.joins();
    await until(() => paul.rows.pending === 0);
    mary.joins();
    for (const one of [paul, mary]) {
      await has(one, id, [100], [300]);
      expect([one.chat.talks.length, one.rows.refused]).toEqual([1, []]);
    }
  });

  it('that starts with no network is there when the app opens again', async () => {
    paul.cut();
    const id = paul.chat.starts([mary.me], '');
    says(paul, id, [100]);
    await quiet();
    paul.closes();
    const again = await device(server, { kept: paul.kept, online: false });
    all.push(again);
    await has(again, id, [100]);
  });

  // Fixture 16
  it('has the same order for the two persons, after both wrote with no network', async () => {
    const id = await dialogs();
    paul.cut();
    mary.cut();
    says(paul, id, [1]);
    says(mary, id, [2]);
    await quiet(20);
    says(paul, id, [3]);
    mary.joins();
    await until(() => mary.rows.pending === 0);
    paul.joins();
    await until(() => marks(mary, id).length === 3 && paul.rows.pending === 0);
    await until(() => marks(paul, id).length === 3);
    const order = (one: Device) => talk(one, id).messages.map((m: { id: string }) => m.id);
    expect(order(paul)).toEqual(order(mary));
    expect(marks(paul, id)[0]).toEqual([2]);
  });
});

describe('A drawing', () => {
  const png = (text: string) => new Blob([text], { type: 'image/png' });
  const drawings = (of: Device, id: string) => (talk(of, id)?.messages ?? []).filter((one: { drawing?: unknown }) => one.drawing);
  const sees = async (of: Device, drawing: unknown) => await (await of.chat.sees(drawing))?.text();

  // Scenarios 2, 3 and 6
  it('goes as a message with no marks, and the other person opens its image', async () => {
    const id = await dialogs();
    expect(await paul.chat.draws(id, png('a house'))).toBe(true);
    await until(() => drawings(mary, id).length === 1, () => JSON.stringify([talk(paul, id)?.messages, paul.rows.pending, paul.rows.refused]));
    const [drawing] = drawings(mary, id);
    expect([[...drawing.marks], drawing.unheard, drawing.mine]).toEqual([[], true, false]);
    expect(await sees(mary, drawing.drawing)).toBe('a house');
    mary.chat.listens(id, drawing.id);
    expect(drawings(mary, id)[0].unheard).toBe(false);
    expect([paul.rows.refused, mary.rows.refused]).toEqual([[], []]);
  });

  // Scenario 5
  it('waits with no network, then goes', async () => {
    const id = await dialogs();
    paul.cut();
    expect(await paul.chat.draws(id, png('a cat'))).toBe(true);
    await until(() => drawings(paul, id)[0]?.waits);
    expect(await sees(paul, drawings(paul, id)[0].drawing)).toBe('a cat');
    expect(paul.chat.drawings()).toMatchObject([{ title: 'Mary', name: 'Paul' }]);
    paul.joins();
    await until(() => drawings(mary, id).length === 1);
    // Sent for Paul, received for Mary.
    expect(mary.chat.drawings()).toMatchObject([{ title: 'Paul', name: 'Paul' }]);
    expect(Math.abs(mary.chat.drawings()[0].at - Date.now())).toBeLessThan(60000);
    expect(await sees(mary, drawings(mary, id)[0].drawing)).toBe('a cat');
  });
});

describe('A group', () => {
  it('has its title, its persons, and the messages from before for a person who joins', async () => {
    const dan = await opens('Dan');
    await meets(paul, dan);
    const group = paul.chat.starts([mary.me], 'Harmony II');
    await until(() => talk(mary, group)?.members.length === 2);
    says(mary, group, salut);
    await has(paul, group, salut);
    expect(talk(paul, group)).toMatchObject({ title: 'Harmony II', group: true, owns: true });
    await until(() => talk(paul, group).messages[0].name === 'Mary');
    expect(talk(dan, group)).toBeUndefined();
    paul.chat.adds(group, [dan.me]);
    await has(dan, group, salut);
    await until(() => talk(dan, group).members.length === 3);
  });
});

describe('Live', () => {
  let id: string;
  const both = async () => {
    paul.chat.opens(id);
    mary.chat.opens(id);
    await until(() => talk(paul, id).live && talk(mary, id).live);
  };
  beforeEach(async () => void (id = await dialogs()), 60000);

  it('shows who has the dialog open, in this dialog only', async () => {
    mary.chat.opens(id);
    await quiet();
    expect(talk(paul, id).live).toBe(false);
    await both();
    mary.chat.closes();
    await until(() => !talk(paul, id).live);
    mary.chat.opens(id);
    await until(() => talk(paul, id).live);
    mary.cut();
    await until(() => !talk(paul, id).live);
  });

  // Fixture 1
  it('gives each mark to the open dialog of the other person, then one message', async () => {
    await both();
    const message = paul.chat.mints(id);
    paul.chat.signals(id, message, [0, 110]);
    paul.chat.signals(id, message, [120, 330]);
    await until(() => mary.heard.length === 2);
    expect(mary.heard.map(one => one.length)).toEqual([110, 330]);
    expect(talk(mary, id).lives.map((one: { marks: number[] }) => [...one.marks])).toEqual([[110, 120, 330]]);
    paul.chat.says(id, message, [110, 120, 330]);
    await has(mary, id, [110, 120, 330]);
    expect([talk(mary, id).lives, paul.heard]).toEqual([[], []]);
    // She heard each mark of it.
    await until(() => !talk(mary, id).unread);
  });

  it('forgets a live message that never ends', async () => {
    await both();
    paul.chat.signals(id, paul.chat.mints(id), [0, 110]);
    await until(() => talk(mary, id).lives.length === 1);
    mary.waits(9000);
    expect(talk(mary, id).lives).toHaveLength(1);
    mary.waits(2000);
    expect(talk(mary, id).lives).toEqual([]);
  });

  it('loses the marks with no network, and the message has them all', async () => {
    await both();
    paul.cut();
    const message = paul.chat.mints(id);
    paul.chat.signals(id, message, [0, 110]);
    paul.chat.says(id, message, [110, 120, 330]);
    paul.joins();
    await has(mary, id, [110, 120, 330]);
    expect(mary.heard).toEqual([]);
  });
});

describe('With no worker in the browser', () => {
  it('a dialog has its messages, with the network', async () => {
    const dan = await person(server, 'Dan', { worker: false });
    all.push(dan);
    await meets(paul, dan);
    const id = dan.chat.starts([paul.me], '');
    says(dan, id, salut);
    await has(paul, id, salut);
    says(paul, id, [300]);
    await has(dan, id, salut, [300]);
  }, 40000);

  it('a group has its persons, also the ones who wrote nothing', async () => {
    const dan = await person(server, 'Dan', { worker: false });
    all.push(dan);
    await meets(paul, dan);
    const group = paul.chat.starts([mary.me, dan.me], 'Harmony II');
    await until(() => talk(dan, group)?.members.length === 3);
  }, 40000);
});

describe('A sign-out', () => {
  it('leaves nothing of the person on the device', async () => {
    await dialogs();
    expect((await mary.radif.signOut(undefined)).TAG).toBe('Ok');
    expect(mary.radif.state.value).toBe('Reload');
    expect(mary.kept.radif.kept).toEqual({});
    const rows = await new Promise(done => mary.kept.kv.keys(`${Query.Store.rowTag} ${mary.me}`, done));
    expect(rows).toEqual([]);
  });
});
