// The page takes the part of the screen that the keyboard leaves free.
import { afterEach, describe, expect, it, vi } from 'vitest';

afterEach(() => void (vi.unstubAllGlobals(), vi.resetModules()));

describe('The keyboard', () => {
  it('makes the page smaller while it is there', async () => {
    const style = new Map<string, string>();
    const viewport = Object.assign(new EventTarget(), { height: 800, offsetTop: 0, scale: 1 });
    vi.stubGlobal('window', { visualViewport: viewport });
    vi.stubGlobal('document', {
      documentElement: { clientHeight: 800, style: { setProperty: (k: string, v: string) => style.set(k, v), removeProperty: (k: string) => style.delete(k) } },
    });
    const { start } = await import('../src/service/Keyboard.res.mjs');
    const shows = (more: object, event = 'resize') => {
      Object.assign(viewport, more);
      viewport.dispatchEvent(new Event(event));
      return Object.fromEntries(style);
    };
    start();
    expect(Object.fromEntries(style)).toEqual({});
    expect(shows({ height: 480 })).toEqual({ '--free-top': '0px', '--free-height': '480px' });
    expect(shows({ offsetTop: 200 }, 'scroll')).toEqual({ '--free-top': '200px', '--free-height': '480px' });
    // It closes. Then a bar of the browser, and a zoom.
    expect(shows({ height: 800, offsetTop: 0 })).toEqual({});
    expect(shows({ height: 744 })).toEqual({});
    expect(shows({ height: 400, scale: 2 })).toEqual({});
  });
});
