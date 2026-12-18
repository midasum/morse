// Dialogs and groups, on several devices.
import { beforeEach, describe, expect, it } from 'vitest';
import * as FakeRadif from '../src/fake/FakeRadif.res.mjs';
import * as Row from '../src/domain/api/Row.res.mjs';
import { device, settles, type Device } from './devices';
import { keyed } from './hand';

let radif: unknown;
let paul: Device, mary: Device, dan: Device;
const salut = keyed('salut', 110);
const talk = (of: Device, id: string) => of.chat.talks.find((one: { id: string }) => one.id === id);
const marks = (of: Device, id: string) => talk(of, id).messages.map((one: { marks: number[] }) => [...one.marks]);
const named = async (one: Device, name: string) => {
  one.rows.writes([{ class: 'Author', id: one.me, name }]);
  await settles();
};
const dialog = Row.dialogId('paul', 'mary');

beforeEach(async () => {
  radif = FakeRadif.make(undefined, 'e1');
  [paul, mary, dan] = ['paul', 'mary', 'dan'].map(me => device(radif, me));
  await named(paul, 'Paul');
  await named(mary, 'Mary');
  await named(dan, 'Dan');
});

describe('A dialog', () => {
  it('starts with a person, and shows on the two devices', async () => {
    expect(paul.chat.starts(['mary'], '')).toBe(dialog);
    await settles();
    expect(talk(paul, dialog).title).toBe('Mary');
    expect(talk(mary, dialog).title).toBe('Paul');
    expect(dan.chat.talks).toEqual([]);
  });

  it('asks the names of its persons only, and not the list of all names', async () => {
    mary.chat.starts(['paul'], '');
    await settles();
    expect(talk(paul, dialog).title).toBe('Mary');
    const asks = paul.sent.filter((call: any) => call.call === 'watch').map((call: any) => `${call.ask.ask} ${call.ask.id}`);
    expect(asks).toContain('author mary');
    expect(asks).not.toContain('author dan');
  });

  it('shows the persons of my places only, one time each', async () => {
    const people = (one: Device) => one.chat.people.map((other: { name: string }) => other.name);
    expect(people(paul)).toEqual([]);
    paul.chat.starts(['mary'], '');
    await settles();
    expect(people(paul)).toEqual(['Mary']);
    paul.chat.starts(['mary', 'dan'], 'Harmony II');
    await settles();
    expect(people(paul)).toEqual(['Dan', 'Mary']);
    expect(people(dan)).toEqual(['Mary', 'Paul']);
  });

  // The link of a person has their id.
  it('gives the name of a person from a link, before a dialog', async () => {
    dan.chat.invited('paul');
    await settles();
    expect(dan.chat.invited('paul')).toEqual({ id: 'paul', name: 'Paul' });
    dan.chat.invited('nobody');
    await settles();
    expect(dan.chat.invited('nobody')).toBeUndefined();
    expect(dan.chat.invited('dan')).toBeUndefined();
  });

  it('is the same one when the person starts it again', async () => {
    paul.chat.starts(['mary'], '');
    await settles();
    expect(mary.chat.starts(['paul'], '')).toBe(dialog);
    await settles();
    expect(mary.chat.talks).toHaveLength(1);
  });

  // Fixture 2
  it('keeps a message for a person who is not connected, with its exact rhythm', async () => {
    paul.chat.starts(['mary'], '');
    await settles();
    mary.cut();
    paul.chat.says(dialog, 'm1', salut);
    await settles();
    expect(talk(mary, dialog).messages).toEqual([]);
    mary.joins();
    await settles();
    expect(marks(mary, dialog)).toEqual([salut]);
    expect(talk(mary, dialog).unread).toBe(true);
    mary.chat.opens(dialog);
    expect(talk(mary, dialog).unread).toBe(false);
    expect(talk(paul, dialog).unread).toBe(false);
  });

  // Fixture 4
  it('keeps a message that waits for the network, then sends it', async () => {
    paul.chat.starts(['mary'], '');
    await settles();
    paul.cut();
    paul.chat.says(dialog, 'm1', salut);
    await settles();
    expect(talk(paul, dialog).messages[0].waits).toBe(true);
    paul.joins();
    await settles();
    expect(talk(paul, dialog).messages[0].waits).toBe(false);
    expect(marks(mary, dialog)).toEqual([salut]);
  });

  // Fixture 6
  it('is one dialog when the two persons start it with no network', async () => {
    paul.cut();
    mary.cut();
    paul.chat.starts(['mary'], '');
    mary.chat.starts(['paul'], '');
    paul.chat.says(dialog, 'm1', [100]);
    mary.chat.says(dialog, 'm2', [300]);
    expect(marks(paul, dialog)).toEqual([[100]]);
    paul.joins();
    await settles();
    mary.joins();
    await settles();
    for (const one of [paul, mary]) {
      expect(one.chat.talks).toHaveLength(1);
      expect(marks(one, dialog)).toEqual([[100], [300]]);
      expect(one.rows.refused).toEqual([]);
    }
  });

  // Fixture 14
  it('is there when the app opens again with no network, and the message still waits', async () => {
    paul.chat.starts(['mary'], '');
    mary.chat.says(dialog, 'm0', [300]);
    await settles();
    paul.cut();
    paul.chat.says(dialog, 'm1', salut);
    await settles();
    paul.closes();
    const again = device(radif, 'paul', paul.kept, false);
    await settles();
    expect(talk(again, dialog).title).toBe('Mary');
    expect(talk(again, dialog).messages.at(-1)).toMatchObject({ id: 'm1', waits: true });
    again.joins();
    await settles();
    expect(marks(mary, dialog).at(-1)).toEqual(salut);
  });

  // Fixture 16
  it('has the same order for the two persons, after both wrote with no network', async () => {
    paul.chat.starts(['mary'], '');
    await settles();
    paul.cut();
    mary.cut();
    paul.chat.says(dialog, 'p1', [1]);
    mary.chat.says(dialog, 'm1', [2]);
    paul.chat.says(dialog, 'p2', [3]);
    mary.joins();
    await settles();
    paul.joins();
    await settles();
    const order = (one: Device) => talk(one, dialog).messages.map((m: { id: string }) => m.id);
    expect(order(paul)).toEqual(['m1', 'p1', 'p2']);
    expect(order(mary)).toEqual(order(paul));
  });
});

describe('A group', () => {
  let group: string;
  beforeEach(async () => {
    group = paul.chat.starts(['mary'], 'Harmony II');
    await settles();
  });

  it('has its title, and each message has its person', async () => {
    mary.chat.says(group, 'm1', salut);
    await settles();
    expect(talk(paul, group)).toMatchObject({ title: 'Harmony II', group: true });
    expect(talk(paul, group).messages[0]).toMatchObject({ name: 'Mary', mine: false });
    expect(talk(mary, group).messages[0].mine).toBe(true);
  });

  // Fixture 5
  it('gives its messages to a person who joins', async () => {
    paul.chat.says(group, 'm1', salut);
    await settles();
    expect(talk(dan, group)).toBeUndefined();
    paul.chat.adds(group, ['dan']);
    await settles();
    expect(marks(dan, group)).toEqual([salut]);
  });
});

describe('Live', () => {
  beforeEach(async () => {
    paul.chat.starts(['mary'], '');
    await settles();
  });

  it('shows who is connected', async () => {
    expect(talk(paul, dialog).live).toBe(true);
    mary.cut();
    await settles();
    expect(talk(paul, dialog).live).toBe(false);
  });

  // Fixture 1
  it('gives each mark to the open dialog of the other person, then one message', async () => {
    mary.chat.opens(dialog);
    paul.chat.signals(dialog, 'm1', [0, 110]);
    paul.chat.signals(dialog, 'm1', [120, 330]);
    await settles();
    expect(mary.heard.map(one => one.length)).toEqual([110, 330]);
    expect(talk(mary, dialog).lives.map((one: { marks: number[] }) => [...one.marks])).toEqual([[110, 120, 330]]);
    expect(talk(mary, dialog).messages).toEqual([]);
    paul.chat.says(dialog, 'm1', [110, 120, 330]);
    await settles();
    expect(talk(mary, dialog).lives).toEqual([]);
    expect(marks(mary, dialog)).toEqual([[110, 120, 330]]);
    expect(paul.heard).toEqual([]);
  });

  it('makes no sound in a dialog that is not open', async () => {
    paul.chat.signals(dialog, 'm1', [0, 110]);
    await settles();
    expect(mary.heard).toEqual([]);
  });

  // Fixture 18
  it('lets two persons key at the same time, with two voices', async () => {
    const group = paul.chat.starts(['mary', 'dan'], 'Harmony II');
    await settles();
    dan.chat.opens(group);
    paul.chat.signals(group, 'p1', [0, 110]);
    mary.chat.signals(group, 'm1', [0, 330]);
    await settles();
    expect(talk(dan, group).lives).toHaveLength(2);
    expect(new Set(dan.heard.map(one => one.voice)).size).toBe(2);
  });

  it('forgets a live message that never ends', async () => {
    mary.chat.opens(dialog);
    paul.chat.signals(dialog, 'm1', [0, 110]);
    await settles();
    mary.waits(9000);
    expect(talk(mary, dialog).lives).toHaveLength(1);
    mary.waits(2000);
    expect(talk(mary, dialog).lives).toEqual([]);
  });

  it('loses the marks with no network, and the message has them all', async () => {
    mary.chat.opens(dialog);
    paul.cut();
    paul.chat.signals(dialog, 'm1', [0, 110]);
    paul.chat.says(dialog, 'm1', [110, 120, 330]);
    paul.joins();
    await settles();
    expect(mary.heard).toEqual([]);
    expect(marks(mary, dialog)).toEqual([[110, 120, 330]]);
  });
});
