// A drawing goes as a pen file with its preview. Mary opens it on the full
// screen: the region of the preview fills it, and a turn of the telephone keeps
// it filled.
import { describe, expect, it } from 'vitest';
import * as File from '@epure/pen/src/domain/File.res.mjs';
import * as Ink from '@epure/pen/src/domain/Ink.res.mjs';
import * as Drawing from '../src/domain/feature/Drawing.res.mjs';

const frame = { left: 100, top: 50, right: 300, bottom: 200 };
const jpeg = new Uint8Array([0xff, 0xd8, 0xff, 0xe0, 1, 2, 3, 0xff, 0xd9]);
const pen = () =>
  File.encode([], Ink.defaults, false, false, true, undefined, undefined, 1, undefined, {
    image: 'Jpeg',
    width: 780,
    height: 585,
    frame,
    data: jpeg,
  });
const png = new Uint8Array([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a, 0, 0, 0, 13, 73, 72, 68, 82]);

/** The send, with a pen that answers as Paul does. */
const sends = (region: any, { empty = false, keeps = true } = {}) => {
  const sent: Uint8Array[] = [];
  const frames: unknown[] = [];
  const done = Drawing.sends({
    empty: () => empty,
    region: async () => region,
    pens: async (chosen: unknown) => (frames.push(chosen), new Uint8Array([7])),
    draws: async (bytes: Uint8Array) => (sent.push(bytes), keeps),
  });
  return done.then((answer: string) => ({ answer, sent, frames }));
};

describe('The send of a drawing', () => {
  it('writes the pen file with the region that Paul set, and the drawing goes', async () => {
    const box = { TAG: 'Box', _0: frame };
    const { answer, sent, frames } = await sends(box);
    expect(answer).toBe('Sent');
    expect(frames).toEqual([box]);
    expect(sent).toHaveLength(1);
  });

  it('goes back to the drawing when Paul taps × on the bar of the region, and nothing goes', async () => {
    const { answer, sent, frames } = await sends(undefined);
    expect(answer).toBe('Back');
    expect(frames).toEqual([]);
    expect(sent).toEqual([]);
  });

  it('asks for no region when nothing is drawn', async () => {
    expect((await sends({ TAG: 'Box', _0: frame }, { empty: true })).answer).toBe('Blank');
  });

  it('keeps the drawing on the sheet when the device cannot keep the file', async () => {
    expect((await sends({ TAG: 'Box', _0: frame }, { keeps: false })).answer).toBe('Kept');
  });
});

describe('A drawing in the dialog', () => {
  it('shows the preview of a pen file', async () => {
    const kind = Drawing.kindOf(await pen());
    expect(kind.TAG).toBe('Pen');
    expect(kind._0.image).toBe('Jpeg');
    expect([...kind._0.data]).toEqual([...jpeg]);
    expect(kind._0.frame).toEqual(frame);
  });

  it('shows a drawing sent before as an image', () => {
    expect(Drawing.kindOf(png)).toBe('Image');
  });

  it('opens the pen file with the frame of its preview', async () => {
    const drawing = await Drawing.opens(await pen());
    expect(drawing.strokes).toEqual([]);
    expect(drawing.frame).toEqual(frame);
  });
});

/** The box of the paper that a view shows in a window. */
const seen = (view: { x: number; y: number; zoom: number }, width: number, height: number) => ({
  left: view.x,
  top: view.y,
  right: view.x + width / view.zoom,
  bottom: view.y + height / view.zoom,
});
const near = (a: object, b: object) =>
  Object.entries(b).forEach(([key, value]) => expect((a as any)[key]).toBeCloseTo(value as number, 6));

describe('The full screen', () => {
  it('fills a tall telephone with a wide region: the drawing shows larger, never smaller', () => {
    // The region is 200 × 150; the screen is 390 × 844.
    const view = Drawing.covers(frame, 390, 844);
    expect(view.zoom).toBeCloseTo(844 / 150);
    const box = seen(view, 390, 844);
    expect(box.top).toBeCloseTo(frame.top);
    expect(box.bottom).toBeCloseTo(frame.bottom);
    expect(box.left).toBeGreaterThan(frame.left);
    expect(box.right).toBeLessThan(frame.right);
    expect((box.left + box.right) / 2).toBeCloseTo(200);
  });

  it('fills the screen with the region again when Mary turns her telephone', () => {
    const view = Drawing.covers(frame, 390, 844);
    const turned = Drawing.turns(view, frame, { width: 390, height: 844 }, { width: 844, height: 390 });
    near(turned, Drawing.covers(frame, 844, 390));
  });

  it('keeps the center and the zoom of Mary when she moved the drawing before the turn', () => {
    const view = Drawing.moved(Drawing.covers(frame, 390, 844), [{ x: 0, y: 0 }, { x: 100, y: 0 }], [{ x: 0, y: 0 }, { x: 200, y: 0 }]);
    const turned = Drawing.turns(view, frame, { width: 390, height: 844 }, { width: 844, height: 390 });
    const before = seen(view, 390, 844);
    const after = seen(turned, 844, 390);
    expect((after.left + after.right) / 2).toBeCloseTo((before.left + before.right) / 2);
    expect((after.top + after.bottom) / 2).toBeCloseTo((before.top + before.bottom) / 2);
    expect(turned.zoom / view.zoom).toBeCloseTo(Drawing.coverOf(frame, 844, 390) / Drawing.coverOf(frame, 390, 844));
  });

  it('moves the drawing with one finger and zooms it with two, with no edge', () => {
    const view = { x: 0, y: 0, zoom: 1 };
    near(Drawing.moved(view, [{ x: 50, y: 50 }], [{ x: 10, y: 20 }]), { x: 40, y: 30, zoom: 1 });
    expect(Drawing.moved(view, [{ x: 0, y: 0 }, { x: 10, y: 0 }], [{ x: 0, y: 0 }, { x: 20, y: 0 }]).zoom).toBe(2);
  });
});
