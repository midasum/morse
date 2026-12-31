// The letters game, as Louda plays it.
import { beforeEach, describe, expect, it } from 'vitest';
import * as Grid from '../src/domain/Grid.res.mjs';
import * as Letters from '../src/domain/feature/Letters.res.mjs';
import { keyed } from './hand';

let now: number;
let timers: { at: number; run: () => void }[];
let playing: { marks: number[]; stop: () => void } | undefined;
let ended: number[];
let seed: number;

const clock = {
  now: () => now,
  after: (ms: number, run: () => void) => {
    const timer = { at: now + ms, run };
    timers.push(timer);
    return () => void (timers = timers.filter(t => t !== timer));
  },
};
const tone = {
  on: () => {},
  off: () => {},
  plays: (marks: number[], ends: () => void) => {
    playing?.stop();
    const stop = clock.after(marks.reduce((sum, ms) => sum + ms, 0), () => ((playing = undefined), ends()));
    playing = { marks, stop };
  },
  stops: () => (playing?.stop(), void (playing = undefined)),
};
const random = () => (seed = (seed * 16807) % 2147483647) / 2147483647;
const waits = (ms: number) => {
  const until = now + ms;
  for (;;) {
    const next = timers.filter(t => t.at <= until).sort((a, b) => a.at - b.at)[0];
    if (!next) break;
    timers = timers.filter(t => t !== next);
    now = next.at;
    next.run();
  }
  now = until;
};

const all = [...'abcdefghijklmnopqrstuvwxyz'];
const game = (letters = all, words: string[] = []) => {
  const made = Letters.make(clock, tone, random, letters, words, 1, (score: number) => void ended.push(score));
  made.begins();
  return made;
};
type Game = ReturnType<typeof game>;
const shown = (game: Game): string[] => game.places.filter(Boolean);
/** The letter that plays. */
const heard = (game: Game) => shown(game).find(letter => `${keyed(letter, game.unit)}` === `${playing!.marks}`)!;
const finds = (game: Game) => {
  const letter = heard(game);
  game.touches(letter);
  return letter;
};

beforeEach(() => {
  now = 0;
  timers = [];
  playing = undefined;
  ended = [];
  seed = 42;
});

describe('The grid', () => {
  it('has a place for each letter, and one letter in each place', () => {
    for (const letter of all) expect(Grid.place(letter), letter).toBeGreaterThanOrEqual(0);
    let grid: string[] = Grid.start(all, random);
    expect(grid).toHaveLength(3);
    for (let i = 0; i < 30; i++) {
      const before = grid.length;
      grid = Grid.adds(grid, all, random);
      expect(grid).toHaveLength(Math.min(12, before + 1));
      expect(new Set(grid.map(letter => Grid.place(letter))).size).toBe(grid.length);
    }
  });

  it('has only the letters of the words', () => {
    expect(new Set(Grid.letters(['le', 'je t aime']))).toEqual(new Set('lejtaim'));
    const few: string[] = Grid.adds(Grid.start(['a', 'e'], random), ['a', 'e'], random);
    expect(new Set(few)).toEqual(new Set('ae'));
  });
});

describe('A touch', () => {
  // Game, fixture 3
  it('on the wrong letter keeps the grid, and plays it again with no help yet', () => {
    const play = game();
    const before = shown(play);
    const right = heard(play);
    const wrong = before.find(letter => letter !== right)!;
    expect(play.help).toBe('Nothing');
    for (const help of ['Nothing', 'Signs', 'Letter', 'Letter']) {
      play.touches(wrong);
      expect([shown(play), play.count, play.wrong]).toEqual([before, 0, wrong]);
      waits(500);
      expect([heard(play), play.help]).toEqual([right, help]);
    }
  });

  // Game, fixture 3
  it('on the right letter takes it away, and the next one plays', () => {
    const play = game();
    const before = shown(play);
    const right = finds(play);
    // At once: no timer runs before the letter goes.
    expect(shown(play)).toEqual(before.filter(letter => letter !== right));
    expect([play.found, play.count]).toEqual([right, 1]);
    waits(200);
    expect(heard(play)).not.toBe(right);
  });

  it('does nothing between two letters', () => {
    const play = game();
    finds(play);
    for (const letter of shown(play)) play.touches(letter);
    expect([play.count, play.wrong]).toEqual([1, undefined]);
  });
});

describe('A grid', () => {
  // Game, fixture 4
  it('never goes down to one letter, and gets one more after no wrong touch', () => {
    const play = game();
    const places = [...play.places];
    finds(play);
    waits(400);
    finds(play);
    waits(400);
    expect(shown(play)).toHaveLength(4);
    places.forEach((letter, i) => letter && expect(play.places[i]).toBe(letter));
  });

  it('keeps its size after a wrong touch', () => {
    const play = game();
    play.touches(shown(play).find(letter => letter !== heard(play))!);
    waits(600);
    finds(play);
    waits(400);
    finds(play);
    waits(400);
    expect(shown(play)).toHaveLength(3);
  });

  it('plays the letter again when nobody touches', () => {
    const play = game();
    const letter = heard(play);
    const time = keyed(letter, 140).reduce((sum, ms) => sum + ms, 0);
    waits(time + 100);
    expect([playing, play.sounds]).toEqual([undefined, false]);
    waits(1000);
    expect([heard(play), play.sounds]).toEqual([letter, true]);
  });

  it('shows the marks at the third sound, and the letter at the fifth', () => {
    const play = game();
    const letter = heard(play);
    const time = keyed(letter, 140).reduce((sum, ms) => sum + ms, 0) + 1000;
    const helps = Array.from({ length: 6 }, () => {
      const { help } = play;
      waits(time);
      return help;
    });
    expect(helps).toEqual(['Nothing', 'Nothing', 'Signs', 'Signs', 'Letter', 'Letter']);
    finds(play);
    waits(200);
    expect([play.help, play.plays]).toEqual(['Nothing', 8]);
  });
});

describe('A word', () => {
  const lasts = (word: string) => keyed(word, 140).reduce((sum, ms) => sum + ms, 0);
  const touches = (play: Game, letters: string) => [...letters].forEach(letter => play.touches(letter));

  it('plays in full, in a grid with other letters', () => {
    const play = game(all, ['oui']);
    expect(playing!.marks).toEqual(keyed('oui', 140));
    expect(shown(play)).toHaveLength(5);
    expect(shown(play)).toEqual(expect.arrayContaining(['o', 'u', 'i']));
  });

  it('goes letter by letter, in order, and the sound goes on', () => {
    const play = game(all, ['oui']);
    play.touches('o');
    expect([play.done, play.count, play.sounds, shown(play).includes('o')]).toEqual([1, 1, true, false]);
    play.touches('i');
    expect([play.done, play.wrong, play.sounds]).toEqual([1, 'i', false]);
    waits(500);
    expect(playing!.marks).toEqual(keyed('oui', 140));
    touches(play, 'ui');
    expect([play.done, play.count, play.sounds]).toEqual([3, 3, false]);
  });

  it('plays again in full when a letter is missing, with more help each time', () => {
    const play = game(all, ['oui']);
    play.touches('o');
    waits(lasts('oui') + 1900);
    expect(playing).toBe(undefined);
    waits(100);
    expect([playing!.marks, play.help]).toEqual([keyed('oui', 140), 'Nothing']);
    const helps = [1, 2, 3].map(() => (waits(lasts('oui') + 2000), play.help));
    expect(helps).toEqual(['Nothing', 'Signs', 'Letter']);
    play.touches('u');
    expect(play.help).toBe('Nothing');
  });

  it('plays three times before its marks, with wrong touches too', () => {
    const play = game(all, ['oui']);
    const helps = Array.from({ length: 4 }, () => {
      const { help } = play;
      play.touches('i');
      waits(500);
      return help;
    });
    expect(helps).toEqual(['Nothing', 'Nothing', 'Nothing', 'Signs']);
    expect(play.help).toBe('Letter');
  });

  it('keeps a letter that comes again in the word', () => {
    const play = game(all, ['non']);
    play.touches('n');
    expect(shown(play)).toContain('n');
    touches(play, 'on');
    expect([play.done, shown(play).includes('n')]).toEqual([3, false]);
  });

  it('brings another word, with one more letter after no wrong touch', () => {
    const play = game(all, ['oui', 'mer']);
    const first = play.word;
    touches(play, first);
    play.touches(shown(play)[0]);
    expect([play.count, play.wrong]).toEqual([3, undefined]);
    waits(1200);
    expect(play.word).not.toBe(first);
    expect(shown(play)).toHaveLength(6);
    play.touches(play.word[2]);
    waits(500);
    touches(play, play.word);
    waits(1200);
    expect([play.word, shown(play).length]).toEqual([first, 6]);
  });

  it('has no two letters in one place', () => {
    expect(['oui', 'non', 'main', 'rot', 't'].map(word => Grid.fits(word))).toEqual([true, true, false, false, false]);
  });
});

describe('The score', () => {
  // Game, fixture 5
  it('stays when the bar goes down', () => {
    const play = game();
    finds(play);
    waits(400);
    const { score, bar } = play;
    waits(10000);
    expect(play.bar).toBeLessThan(bar);
    expect(play.score).toBe(score);
  });

  it('heats the screen from 500 points, and the screen cools when the person stops', () => {
    expect([0, 0.49, 0.5, 0.75, 1, 1.4].map(bar => Number(Letters.heat(bar).toFixed(2)))).toEqual([0, 0, 0.3, 0.65, 1, 1]);
    const play = game();
    const heats = Array.from({ length: 8 }, () => {
      finds(play);
      waits(200);
      return play.heat;
    });
    expect(heats[0]).toBe(0);
    expect(heats[7]).toBeGreaterThan(0.6);
    expect(play.excited).toBe(false);
    finds(play);
    waits(200);
    finds(play);
    expect(play.excited).toBe(true);
    waits(30000);
    expect([play.heat, play.excited, play.score > 900]).toEqual([0, false, true]);
  });

  it('makes the sound faster from 800 points, more and more', () => {
    expect([0, 0.8, 0.9, 1, 1.5, 2, 9].map(bar => Number(Letters.speed(bar).toFixed(2)))).toEqual([1, 1, 1.07, 1.17, 2.01, 3.45, 3.5]);
  });

  it('has no limit in sight for a person who hears fast letters', () => {
    const play = game();
    const units: number[] = [];
    while (play.moment === 'Plays') {
      waits(400);
      if (play.word) units.push(play.unit), play.touches(play.word);
    }
    expect(units[0]).toBe(140);
    expect(units).toEqual([...units].sort((a, b) => b - a));
    expect(units.at(-1)).toBe(40);
    expect(play.score).toBeGreaterThan(2500);
  });

  it('gives back the usual speed when the marks help, and a slower one after a rest', () => {
    const play = game();
    for (let i = 0; i < 16; i++) finds(play), waits(200);
    const fast = play.unit;
    expect(fast).toBeLessThan(120);
    while (play.help === 'Nothing') waits(100);
    expect(play.unit).toBe(140);
    finds(play);
    waits(200);
    expect(play.unit).toBeGreaterThan(fast);
  });

  it('comes after 60 seconds, and the sound stops', () => {
    const play = game();
    finds(play);
    waits(59900);
    expect(play.moment).toBe('Plays');
    waits(200);
    expect([play.moment, play.left, ended]).toEqual(['Ended', 0, [play.score]]);
    expect([timers, playing]).toEqual([[], undefined]);
  });

  it('does not come when the person leaves', () => {
    const play = game();
    finds(play);
    play.stops();
    waits(90000);
    expect(ended).toEqual([]);
  });
});
