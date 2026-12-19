// The learning game, as Louda plays it.
import { beforeEach, describe, expect, it } from 'vitest';
import * as Learning from '../src/domain/feature/Learning.res.mjs';
import { keyed } from './hand';

let kept: Map<string, string>;
let timers: (() => void)[];
let playing: { marks: number[]; ends: () => void } | undefined;
let seed: number;
let now: number;

const clock = { now: () => now, after: (_ms: number, run: () => void) => (timers.push(run), () => void (timers = timers.filter(t => t !== run))) };
const tone = {
  on: () => {},
  off: () => {},
  plays: (marks: number[], ends: () => void) => void (playing = { marks, ends }),
  stops: () => void (playing = undefined),
};
const random = () => (seed = (seed * 16807) % 2147483647) / 2147483647;
const shelf = { reads: (key: string) => kept.get(key), keeps: (key: string, text: string) => void kept.set(key, text) };
const learns = () => Learning.make(clock, tone, random, shelf);
type Learning = ReturnType<typeof learns>;

/** The sound ends. */
const sounds = () => {
  const { ends } = playing!;
  playing = undefined;
  ends();
};
/** The answer stays on the screen for a moment, then goes. */
const later = () => {
  const run = timers;
  timers = [];
  run.forEach(timer => timer());
};
const message = (word: string, errors = 0) => ({ marks: keyed(word, 140), text: word, errors });

/** Open the next round of a level, or its first one when it is done. */
const opens = (learning: Learning, level: number) =>
  learning.opens(level, learning.levels[level - 1].rounds.find((round: { now: boolean }) => round.now)?.number ?? 1);

/** Open a level, and go past its words. */
const starts = (learning: Learning, level: number) => {
  opens(learning, level);
  learning.play?.begins();
};

/** Answer the question now, well or not. */
const answers = (learning: Learning, good = true) => {
  const play = learning.play!;
  play.begins();
  if (play.moment === 'Ready') play.plays();
  if (play.round <= 2) {
    sounds();
    play.chooses(good ? play.word : play.choices.find((word: string) => word !== play.word));
  } else {
    if (play.round === 4) sounds();
    if (good) play.keyed(message(play.word));
    else play.misses();
  }
  later();
  if (!good) goesOn(learning);
};
/** The word plays again after a fail, and the person gives the right answer. */
const goesOn = (learning: Learning) => {
  const play = learning.play!;
  now += 2000;
  if (play.round <= 2) {
    sounds();
    play.chooses(play.word);
  } else play.keyed(message(play.word, 1));
  later();
};
const round = (learning: Learning, correct = 6) => {
  for (let i = 0; i < 6; i++) answers(learning, i < correct);
};

beforeEach(() => {
  kept = new Map();
  timers = [];
  playing = undefined;
  seed = 42;
  now = 0;
});

describe('The words of a level', () => {
  it.each([1, 2, 3, 4, 5])('show before the first round of level %i', level => {
    kept.set('progress Fr', `${level} 0 0`);
    const learning = learns();
    opens(learning, level);
    const play = learning.play!;
    expect([play.round, play.moment]).toEqual([1, 'Meets']);
    expect([...play.words]).toEqual([...learning.levels[level - 1].words]);
  });

  it.each([2, 3, 4, 5])('show each time the person opens a level, at round %i too', next => {
    kept.set('progress Fr', `1 ${next - 1} 0`);
    const learning = learns();
    opens(learning, 1);
    expect([learning.play!.round, learning.play!.moment]).toEqual([next, 'Meets']);
    expect(playing).toBeUndefined();
  });

  it('show again after a failed round, and not after a good one', () => {
    const learning = learns();
    starts(learning, 1);
    round(learning);
    learning.goes();
    expect([learning.play!.round, learning.play!.moment]).toEqual([2, 'Ready']);
    round(learning, 4);
    learning.goes();
    expect([learning.play!.round, learning.play!.moment]).toEqual([2, 'Meets']);
  });

  it('play at a touch, one at a time, as often as the person wants', () => {
    const learning = learns();
    opens(learning, 1);
    const play = learning.play!;
    play.meets('tu');
    expect(play.playing).toBe('tu');
    expect(playing!.marks).toEqual(keyed('tu', 140));
    play.meets('je');
    expect(play.playing).toBe('je');
    sounds();
    expect(play.playing).toBeUndefined();
    play.meets('je');
    expect(play.playing).toBe('je');
    expect([play.moment, learning.progress.points]).toEqual(['Meets', 0]);
  });

  it('stop, and the first question comes, when the person starts', () => {
    const learning = learns();
    opens(learning, 1);
    const play = learning.play!;
    play.meets('tu');
    play.begins();
    expect([play.moment, play.playing, play.at]).toEqual(['Plays', undefined, 0]);
    expect(playing!.marks).toEqual(keyed(play.word, 140));
    play.meets('tu');
    expect(playing!.marks).toEqual(keyed(play.word, 140));
  });

  it('never take the person back from a question', () => {
    const learning = learns();
    starts(learning, 1);
    sounds();
    learning.play!.begins();
    expect(learning.play!.moment).toBe('Answers');
  });
});

describe('Listening', () => {
  // Fixture 9
  it('plays each new word by itself, and shows no choice before the sound ends', () => {
    const learning = learns();
    starts(learning, 1);
    const play = learning.play!;
    expect([play.round, play.moment, play.signs]).toEqual([1, 'Plays', true]);
    expect(playing!.marks).toEqual(keyed(play.word, 140));
    sounds();
    expect(play.moment).toBe('Answers');
    expect(play.choices).toContain(play.word);
    play.chooses(play.word);
    expect(playing).toBeUndefined();
    later();
    expect([play.at, play.moment]).toEqual([1, 'Plays']);
    expect(playing!.marks).toEqual(keyed(play.word, 140));
  });

  // Fixture 9
  it('gives 5 points for a correct choice with the signs', () => {
    const learning = learns();
    starts(learning, 1);
    answers(learning);
    expect(learning.progress.points).toBe(5);
    expect([learning.play!.at, learning.play!.correct]).toEqual([1, 1]);
  });

  // Fixture 21
  it('hides the choices during a second listening, and keeps their order', () => {
    const learning = learns();
    starts(learning, 1);
    const play = learning.play!;
    sounds();
    const before = [...play.choices];
    play.plays();
    expect(play.moment).toBe('Plays');
    sounds();
    expect([...play.choices]).toEqual(before);
  });

  it('tells each answer at once, good or wrong', () => {
    const learning = learns();
    starts(learning, 1);
    const play = learning.play!;
    expect([...play.results]).toEqual([]);
    sounds();
    play.chooses(play.word);
    expect([...play.results]).toEqual([true]);
    later();
    answers(learning, false);
    expect([...play.results]).toEqual([true, false]);
  });

  it('takes one answer only', () => {
    const learning = learns();
    starts(learning, 1);
    const play = learning.play!;
    sounds();
    play.chooses(play.word);
    play.chooses(play.word);
    play.plays();
    expect(learning.progress.points).toBe(5);
    expect(play.moment).toEqual({ TAG: 'Told', _0: play.word });
  });

  it('takes no choice before the sound', () => {
    const learning = learns();
    starts(learning, 1);
    learning.play!.chooses(learning.play!.word);
    expect(learning.progress.points).toBe(0);
    expect(learning.play!.at).toBe(0);
  });

  it('brings back a wrong word later', () => {
    const learning = learns();
    starts(learning, 1);
    const { word } = learning.play!;
    answers(learning, false);
    expect(learning.progress.points).toBe(0);
    answers(learning);
    expect(learning.play!.word).toBe(word);
  });
});

describe('The start of a round', () => {
  /** Louda passes round 1, and goes to round 2. */
  const second = () => {
    const learning = learns();
    starts(learning, 1);
    round(learning);
    learning.goes();
    return learning;
  };

  it('waits for a press: only the next words play by themselves', () => {
    const play = second().play!;
    expect([play.round, play.moment]).toEqual([2, 'Ready']);
    expect(playing).toBeUndefined();
    play.plays();
    expect(play.moment).toBe('Plays');
    sounds();
    play.chooses(play.word);
    later();
    expect([play.at, play.moment]).toEqual([1, 'Plays']);
    expect(playing).toBeDefined();
  });

  it('does not count the time before the press', () => {
    const play = second().play!;
    now += 20000;
    play.plays();
    now += 2000;
    sounds();
    play.chooses(play.word);
    expect(play.time).toBe(2000);
  });
});

describe('Keying', () => {
  const from = (round: number) => {
    kept.set('progress Fr', `1 ${round - 1} 0`);
    const learning = learns();
    starts(learning, 1);
    return learning;
  };

  it('has no sound before the answer in rounds 3 and 5', () => {
    for (const round of [3, 5]) {
      const play = from(round).play!;
      expect([play.round, play.moment, play.signs]).toEqual([round, 'Answers', round === 3]);
    }
  });

  // Fixture 10
  it('gives 10 points and the rhythm in round 4 for a known word, after the sound', () => {
    kept.set('known Fr', 'le:3/la:3/tu:3/je:3/et:3/un:3/il:3/on:3');
    const learning = from(4);
    expect(learning.play!.moment).toBe('Plays');
    answers(learning);
    expect(learning.progress.points).toBe(15);
  });

  // Fixture 11
  it('counts a word with a wrong letter as wrong, and brings it back', () => {
    const learning = from(3);
    const { word } = learning.play!;
    answers(learning, false);
    expect([learning.progress.points, learning.play!.correct]).toEqual([0, 0]);
    answers(learning);
    expect(learning.play!.word).toBe(word);
  });
});

describe('A fail', () => {
  const from = (round: number) => {
    kept.set('progress Fr', `1 ${round - 1} 0`);
    const learning = learns();
    starts(learning, 1);
    if (round === 2 || round === 4) sounds();
    return learning;
  };
  const wrong = (play: { word: string; choices: string[]; refused: string[] }) =>
    play.choices.find(word => word !== play.word && !play.refused.includes(word))!;

  // Game, fixture 1
  it.each([3, 4, 5])('plays the word again in round %i, and the person keys it until it is done', round => {
    const learning = from(round);
    const play = learning.play!;
    const { word } = play;
    play.misses();
    expect([play.moment, play.good, [...play.results]]).toEqual([{ TAG: 'Told', _0: '' }, false, [false]]);
    expect(playing).toBeUndefined();
    later();
    expect([play.at, play.word, play.moment, play.signs]).toEqual([0, word, 'Answers', true]);
    expect(playing!.marks).toEqual(keyed(word, 140));
    play.misses();
    later();
    play.keyed(message(word, 2));
    expect([play.good, play.missed, [...play.results]]).toEqual([true, true, [false]]);
    later();
    expect([play.at, play.missed, play.correct, learning.progress.points]).toEqual([1, false, 0, 0]);
  });

  // Game, fixture 2
  it('plays the word with its signs after a wrong choice, then shows the same choices', () => {
    const learning = from(1);
    const play = learning.play!;
    sounds();
    const choices = [...play.choices];
    const first = wrong(play);
    play.chooses(first);
    later();
    expect([play.moment, play.signs, play.at]).toEqual(['Plays', true, 0]);
    sounds();
    expect([[...play.choices], [...play.refused]]).toEqual([choices, [first]]);
    play.chooses(first);
    expect(play.moment).toBe('Answers');
    play.chooses(play.word);
    later();
    expect([play.at, [...play.refused], [...play.results], learning.progress.points]).toEqual([1, [], [false], 0]);
  });

  it('keeps the key on the screen when the person listens again in round 4', () => {
    const play = from(4).play!;
    play.misses();
    later();
    playing = undefined;
    play.plays();
    expect([play.moment, playing!.marks]).toEqual(['Answers', keyed(play.word, 140)]);
  });

  it('leaves no sound behind when the person stops', () => {
    const learning = from(3);
    learning.play!.misses();
    learning.stops();
    later();
    expect(playing).toBeUndefined();
  });
});

describe('The signs of a word', () => {
  // Game, fixture 6
  it('go away after 3 correct answers, and come back after a fail', () => {
    const all = (count: number) => ['le', 'la', 'tu', 'je', 'et', 'un', 'il', 'on'].map(word => `${word}:${count}`).join('/');
    kept.set('known Fr', all(2));
    const learning = learns();
    starts(learning, 1);
    const play = learning.play!;
    const { word } = play;
    expect(play.signs).toBe(true);
    answers(learning);
    expect(kept.get('known Fr')).toContain(`${word}:3`);

    kept.set('known Fr', all(3));
    const after = learns();
    starts(after, 1);
    expect(after.play!.signs).toBe(false);
    const failed = after.play!.word;
    answers(after, false);
    expect(after.play!.signs).toBe(false);
    answers(after);
    expect([after.play!.word, after.play!.signs]).toEqual([failed, true]);
    // 5 from the first game, then 10 for a word with no signs.
    expect(after.progress.points).toBe(15);
  });
});

describe('The end of a round', () => {
  it('passes with 5 correct answers, and goes to the next round', () => {
    const learning = learns();
    starts(learning, 1);
    round(learning, 5);
    const play = learning.play!;
    expect([play.moment, play.correct, play.passed]).toEqual(['Ended', 5, true]);
    expect(play.points).toBe(25);
    learning.goes();
    expect([learning.play!.round, learning.play!.at]).toEqual([2, 0]);
  });

  it('plays the same round again after 4', () => {
    const learning = learns();
    starts(learning, 1);
    round(learning, 4);
    expect(learning.play!.passed).toBe(false);
    learning.goes();
    expect([learning.play!.round, learning.play!.at, learning.play!.correct]).toEqual([1, 0, 0]);
    expect(learning.play!.moment).toBe('Meets');
  });

  // Fixture 12
  it('opens level 2 after the five rounds of level 1', () => {
    const learning = learns();
    starts(learning, 1);
    expect(learning.levels.map((level: { open_: boolean }) => level.open_)).toEqual([true, false, false, false, false]);
    for (let i = 0; i < 5; i++) {
      round(learning);
      learning.goes();
    }
    expect(learning.progress.level).toBe(2);
    expect([learning.play!.level, learning.play!.round]).toEqual([2, 1]);
    expect(learning.levels.map((level: { done: number }) => level.done)).toEqual([5, 0, 0, 0, 0]);
  });

  it('stays at the levels when the person stops, and keeps the points', () => {
    const learning = learns();
    starts(learning, 1);
    answers(learning);
    learning.stops();
    expect(learning.play).toBeUndefined();
    expect(playing).toBeUndefined();
    expect(learning.progress.points).toBe(5);
  });

  it('does not open a closed level', () => {
    const learning = learns();
    opens(learning, 2);
    expect(learning.play).toBeUndefined();
  });
});

describe('The time', () => {
  /** A round where each question takes some seconds. */
  const timed = (learning: Learning, seconds: number, correct = 6) => {
    learning.play!.begins();
    if (learning.play!.moment === 'Ready') learning.play!.plays();
    for (let i = 0; i < 6; i++) {
      now += seconds * 1000;
      answers(learning, i < correct);
    }
  };
  const level = (learning: Learning, seconds: number) => {
    for (let i = 0; i < 5; i++) {
      timed(learning, seconds);
      if (i < 4) learning.goes();
    }
  };

  it('of a round counts from the first question, not from the words', () => {
    const learning = learns();
    opens(learning, 1);
    now += 30000;
    timed(learning, 3);
    expect(learning.play!.time).toBe(18000);
  });

  it('counts a question for one minute at most: the person can put the phone away', () => {
    const learning = learns();
    opens(learning, 1);
    timed(learning, 3600);
    expect(learning.play!.time).toBe(360000);
  });

  it('of a level is the sum of its rounds', () => {
    const learning = learns();
    opens(learning, 1);
    level(learning, 2);
    expect(learning.finished).toEqual({ time: 60000, best: true });
    expect(learning.levels[0].best).toBe(60000);
    expect(learning.levels[1].best).toBeUndefined();
  });

  it('of a level with one fail does not count', () => {
    const learning = learns();
    opens(learning, 1);
    for (let i = 0; i < 5; i++) {
      timed(learning, 2, i === 2 ? 5 : 6);
      if (i < 4) learning.goes();
    }
    expect(learning.progress.level).toBe(2);
    expect(learning.finished).toBeUndefined();
    expect(learning.levels[0].best).toBeUndefined();
  });

  it('does not come back when the person leaves a round after a fail', () => {
    const learning = learns();
    opens(learning, 1);
    timed(learning, 2);
    learning.goes();
    answers(learning, false);
    learning.stops();
    const after = learns();
    opens(after, 1);
    for (let i = 0; i < 4; i++) {
      timed(after, 2);
      if (i < 3) after.goes();
    }
    expect(after.progress.level).toBe(2);
    expect(after.finished).toBeUndefined();
  });

  it('starts again with round 1', () => {
    const learning = learns();
    opens(learning, 1);
    timed(learning, 2, 4);
    learning.goes();
    level(learning, 2);
    expect(learning.finished).toEqual({ time: 60000, best: true });
  });

  it('goes on after the app closes in the middle of a level', () => {
    const before = learns();
    opens(before, 1);
    timed(before, 2);
    const after = learns();
    opens(after, 1);
    expect(after.play!.round).toBe(2);
    for (let i = 0; i < 4; i++) {
      timed(after, 2);
      if (i < 3) after.goes();
    }
    expect(after.finished).toEqual({ time: 60000, best: true });
  });

  it('keeps the best one when the person plays the level again', () => {
    const learning = learns();
    opens(learning, 1);
    level(learning, 3);
    opens(learning, 1);
    level(learning, 4);
    expect(learning.finished).toEqual({ time: 120000, best: false });
    opens(learning, 1);
    level(learning, 1);
    expect(learning.finished).toEqual({ time: 30000, best: true });
    expect(learns().levels[0].best).toBe(30000);
  });

  it('is not known for a level that started before the app measured it', () => {
    kept.set('progress Fr', '1 3 200');
    const learning = learns();
    opens(learning, 1);
    timed(learning, 2);
    learning.goes();
    timed(learning, 2);
    expect(learning.progress.level).toBe(2);
    expect(learning.finished).toBeUndefined();
    expect(learning.levels[0].best).toBeUndefined();
  });
});

describe('The rounds of a level', () => {
  type Shown = { open_: boolean; now: boolean; best?: { correct: number; time?: number } };
  const rounds = (learning: Learning, level = 1): Shown[] => learning.levels[level - 1].rounds;
  /** Play a round, with some seconds for each question. */
  const plays = (learning: Learning, level: number, number: number, seconds = 2, correct = 6) => {
    learning.opens(level, number);
    const play = learning.play!;
    expect([play.level, play.round, play.moment]).toEqual([level, number, 'Meets']);
    play.begins();
    for (let i = 0; i < 6; i++) {
      now += seconds * 1000;
      answers(learning, i < correct);
    }
  };

  // Fixture 24
  it('are open when they are passed, and the next one too', () => {
    kept.set('progress Fr', '2 2 0');
    const learning = learns();
    expect(rounds(learning, 1).map(round => round.open_)).toEqual([true, true, true, true, true]);
    expect(rounds(learning, 2).map(round => round.open_)).toEqual([true, true, true, false, false]);
    expect(rounds(learning, 3).map(round => round.open_)).toEqual([false, false, false, false, false]);
    expect(rounds(learning, 2).map(round => round.now)).toEqual([false, false, true, false, false]);
    expect(rounds(learning, 1).some(round => round.now)).toBe(false);
  });

  it('do not start when they are closed', () => {
    kept.set('progress Fr', '1 1 0');
    const learning = learns();
    for (const number of [0, 3, 6]) learning.opens(1, number);
    expect(learning.play).toBeUndefined();
  });

  // Fixture 24
  it('give points again, and do not move the progress', () => {
    kept.set('progress Fr', '1 3 100');
    const learning = learns();
    plays(learning, 1, 1);
    expect(learning.progress).toMatchObject({ level: 1, round: 3, points: 130 });
  });

  it('keep the best score, and a time only with no fail', () => {
    kept.set('progress Fr', '1 1 0');
    const learning = learns();
    expect(rounds(learning)[0].best).toBeUndefined();
    plays(learning, 1, 1, 1, 5);
    expect(rounds(learning)[0].best).toEqual({ correct: 5, time: undefined });
    plays(learning, 1, 1, 3);
    expect(rounds(learning)[0].best).toEqual({ correct: 6, time: 18000 });
    plays(learning, 1, 1, 1, 5);
    plays(learning, 1, 1, 4);
    expect(rounds(learning)[0].best).toEqual({ correct: 6, time: 18000 });
    plays(learning, 1, 1, 2);
    expect(rounds(learns())[0].best).toEqual({ correct: 6, time: 12000 });
  });

  it('have their own scores in each language', () => {
    const learning = learns();
    plays(learning, 1, 1);
    learning.speaks('De');
    expect(rounds(learning)[0].best).toBeUndefined();
    learning.speaks('Fr');
    expect(rounds(learning)[0].best).toEqual({ correct: 6, time: 12000 });
  });

  // Fixture 24
  it('do not change the time of the level when the person plays them again', () => {
    const learning = learns();
    plays(learning, 1, 1);
    plays(learning, 1, 2);
    plays(learning, 1, 1, 9);
    plays(learning, 1, 2, 9, 4);
    for (const number of [3, 4, 5]) plays(learning, 1, number);
    expect(learning.finished).toEqual({ time: 60000, best: true });
    plays(learning, 1, 5, 1);
    expect(learning.finished).toBeUndefined();
    expect(learning.levels[0].best).toBe(60000);
  });

  it('measure the level again from round 1, after a fail', () => {
    const learning = learns();
    plays(learning, 1, 1);
    plays(learning, 1, 2, 2, 5);
    for (const number of [1, 2, 3, 4, 5]) plays(learning, 1, number, 3);
    expect(learning.finished).toEqual({ time: 90000, best: true });
  });
});

describe('The letters game', () => {
  it('plays letters in level 1, and full words from level 2', () => {
    kept.set('progress Fr', '5 0 0');
    const learning = learns();
    learning.finds(1);
    expect(learning.letters!.words).toBe(false);
    for (const language of ['Fr', 'En', 'De'])
      for (const level of [2, 3, 4, 5]) {
        kept.set(`progress ${language}`, '5 0 0');
        learning.speaks(language);
        learning.finds(level);
        const game = learning.letters!;
        game.begins();
        expect(game.words).toBe(true);
        expect(learning.levels[level - 1].words.join(' ').split(' ')).toContain(game.word);
      }
  });

  it('is open in each open level, keeps its best score, and gives points', () => {
    const learning = learns();
    learning.finds(2);
    expect(learning.letters).toBeUndefined();
    learning.finds(1);
    const game = learning.letters!;
    game.begins();
    for (let i = 0; i < 3; i++) {
      game.places.filter(Boolean).forEach((letter: string) => game.touches(letter));
      later();
    }
    now += 60000;
    later();
    expect(game.moment).toBe('Ended');
    expect(learning.levels[0].letters).toBe(game.score);
    expect(learning.progress.points).toBe(Math.floor(game.score / 20));
    expect(learns().levels[0].letters).toBe(game.score);
    learning.finds(1);
    learning.letters!.begins();
    now += 60000;
    later();
    expect(learning.levels[0].letters).toBe(game.score);
  });
});

describe('The languages', () => {
  it('have each their own words, level and points', () => {
    const learning = learns();
    starts(learning, 1);
    round(learning);
    learning.stops();
    learning.speaks('De');
    expect(learning.progress).toMatchObject({ level: 1, round: 0, points: 0 });
    expect(learning.levels[0].words).toContain('du');
    learning.speaks('Fr');
    expect(learning.progress).toMatchObject({ level: 1, round: 1, points: 30 });
  });

  it('come back with the progress when the app opens again', () => {
    const before = learns();
    before.speaks('En');
    starts(before, 1);
    round(before);
    const after = learns();
    expect(after.language).toBe('En');
    expect(after.progress).toMatchObject({ level: 1, round: 1, points: 30 });
  });
});
