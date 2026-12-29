// The paper where Paul draws: its pen starts thick, wet and in the colors of the
// theme, and keeps what he set.
import { readFileSync } from 'node:fs';
import { describe, expect, it } from 'vitest';
import * as Color from '@epure/pen/src/domain/Color.res.mjs';
import * as Gesture from '@epure/pen/src/domain/Gesture.res.mjs';
import * as Pad from '@epure/pen/src/domain/Pad.res.mjs';
import * as Look from '../src/domain/feature/Look.res.mjs';
import * as Paper from '../src/domain/feature/Paper.res.mjs';

const ink = '#f4eefaff';

/** A token of a theme, as app.css gives it: the last block of the theme that
 sets it, since two themes can share a block. */
const css = readFileSync(new URL('../src/app.css', import.meta.url), 'utf8');
const token = (theme: string, name: string) =>
  [...css.matchAll(new RegExp(`\\.theme-${theme}\\s*\\{([^}]*)\\}`, 'g'))]
    .map(block => block[1].match(new RegExp(`${name}:\\s*(#[0-9a-f]{6})`, 'i'))?.[1])
    .filter(Boolean)
    .at(-1);

describe('The paper', () => {
  it('gives a person who never set the pen a thick wet line in the color of the text, with no wells', () => {
    expect(Paper.settings(undefined, ink)).toEqual({ rows: 0, paper: 'wet', width: 3, color: ink });
  });

  it('keeps the pen that Paul set before', () => {
    const kept = { rows: 2, paper: 'wet', width: 1, color: '#d6453dff', wells: [] };
    expect(Paper.settings(JSON.stringify(kept), ink)).toEqual(kept);
  });

  it.each(['pencil', 'ink'])('starts a drawing with the last brush of Paul: %s', brushName => {
    const kept = { rows: 2, paper: 'strokes', brushName, brushOn: true, width: 1, color: '#d6453dff' };
    const pad = Pad.make(Paper.settings(JSON.stringify(kept), ink));
    expect(Pad.heldBrush(pad)).toBe(brushName);
  });

  it('starts the first drawing with gouache', () => {
    expect(Pad.heldBrush(Pad.make(Paper.settings(undefined, ink)))).toBe('gouache');
  });

  it('starts again when the kept settings have no meaning', () => {
    expect(Paper.settings('{not json', ink)).toEqual(Paper.first(ink));
    expect(Paper.settings('"text"', ink)).toEqual(Paper.first(ink));
  });

  it('starts at zoom 3, and a pinch of Paul never zooms out under 1 nor in past 32', () => {
    expect(Gesture.startOf(Paper.zooms)).toBe(3);
    const view = { x: 0, y: 0, zoom: Gesture.startOf(Paper.zooms) };
    const out = Gesture.pinched(view, { x: 0, y: 0 }, { x: 400, y: 0 }, { x: 190, y: 0 }, { x: 210, y: 0 }, Paper.zooms, false);
    expect(out.zoom).toBe(1);
    const into = Gesture.pinched(view, { x: 190, y: 0 }, { x: 210, y: 0 }, { x: 0, y: 0 }, { x: 400, y: 0 }, Paper.zooms, false);
    expect(into.zoom).toBe(32);
  });

  it.each(Look.themes.map((theme: any) => [theme.id, theme.isDark]))(
    'gives a dark sheet and a light line in a dark theme, and the reverse in a light one: %s',
    (id, isDark) => {
      const paper = token(id, '--gap');
      const line = token(id, '--ink');
      expect(paper && line).toBeTruthy();
      expect(Color.isDark(paper!)).toBe(isDark);
      expect(Color.isDark(line!)).toBe(!isDark);
    },
  );
});
