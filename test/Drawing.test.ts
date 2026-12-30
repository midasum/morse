// A drawing goes as a pen file with its preview. Mary opens it on the full
// screen: the region of the preview fills it, and a turn of the telephone keeps
// it filled.
import { describe, expect, it } from 'vitest';
import * as File from '@epure/pen/src/domain/File.res.mjs';
import * as View from '@epure/surface/src/domain/plane/View.res.mjs';
import * as Ink from '@epure/pen/src/domain/Ink.res.mjs';
import * as Viewing from '@epure/pen/src/domain/Viewing.res.mjs';
import * as Drawing from '../src/domain/feature/Drawing.res.mjs';

const frame = { left: 100, top: 50, right: 300, bottom: 200 };
const jpeg = new Uint8Array([0xff, 0xd8, 0xff, 0xe0, 1, 2, 3, 0xff, 0xd9]);
const pen = (angle = 0) =>
  File.encode([], Ink.defaults, false, false, true, undefined, undefined, 1, undefined, {
    image: 'Jpeg',
    width: 780,
    height: 585,
    frame,
    data: jpeg,
  }, angle);
const png = new Uint8Array([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a, 0, 0, 0, 13, 73, 72, 68, 82]);

/** The send, with a pen that gives this file. */
const sends = async (file: Uint8Array | undefined, keeps = true) => {
  const sent: Uint8Array[] = [];
  const answer = await Drawing.sends({
    saves: async () => file,
    draws: async (bytes: Uint8Array) => (sent.push(bytes), keeps),
  });
  return { answer, sent };
};

describe('The send of a drawing', () => {
  const file = new Uint8Array([7]);

  it('sends the pen file once Paul set the region of the preview', async () => {
    expect(await sends(file)).toEqual({ answer: 'Sent', sent: [file] });
  });

  it('sends nothing when nothing is drawn, or when Paul goes back to the drawing', async () => {
    expect(await sends(undefined)).toEqual({ answer: 'Back', sent: [] });
  });

  it('keeps the drawing on the sheet when the device cannot keep the file', async () => {
    expect((await sends(file, false)).answer).toBe('Kept');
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
});

describe('The full screen', () => {
  const tall = { width: 390, height: 844 };
  const wide = { width: 844, height: 390 };
  const turn = 0.5;
  /** The place of the paper in the middle of the screen. */
  const middle = (view: any, { width, height }: typeof tall) => View.toPad(view, { x: width / 2, y: height / 2 });

  it('fills the screen with the region, at the angle that Paul left', async () => {
    const drawing = await Viewing.drawingOf(await pen(turn));
    const { view } = Viewing.shows(drawing, tall, true);
    // The region is 200 × 150; the screen is 390 × 844.
    expect(view.zoom).toBeCloseTo(844 / 150);
    expect(View.angleOf(view)).toBeCloseTo(turn);
    expect(middle(view, tall).x).toBeCloseTo(200);
    expect(middle(view, tall).y).toBeCloseTo(125);
  });

  it('fills the screen again when Mary turns her telephone', async () => {
    const drawing = await Viewing.drawingOf(await pen(turn));
    const { view } = Viewing.shows(drawing, tall, true);
    const turned = Viewing.resized(view, frame, tall, wide, true);
    expect(turned.zoom).toBeCloseTo(844 / 200);
    expect(View.angleOf(turned)).toBeCloseTo(turn);
    expect(middle(turned, wide).x).toBeCloseTo(200);
    expect(middle(turned, wide).y).toBeCloseTo(125);
  });
});
