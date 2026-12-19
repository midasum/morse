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

/** Open a level, and go past its words. */
const starts = (learning: Learning, level: number) => {
  learning.opens(level);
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
/** The person reads the failure, then presses "Next". */
const goesOn = (learning: Learning) => {
  now += 2000;
  learning.play!.next();
};
const round = (learning: Learning, correct = 10) => {
  for (let i = 0; i < 10; i++) answers(learning, i < correct);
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
    learning.opens(level);
    const play = learning.play!;
    expect([play.round, play.moment]).toEqual([1, 'Meets']);
    expect([...play.words]).toEqual([...learning.levels[level - 1].words]);
  });

  it.each([2, 3, 4, 5])('show each time the person opens a level, at round %i too', next => {
    kept.set('progress Fr', `1 ${next - 1} 0`);
    const learning = learns();
    learning.opens(1);
    expect([learning.play!.round, learning.play!.moment]).toEqual([next, 'Meets']);
    expect(playing).toBeUndefined();
  });

  it('show again after a failed round, and not after a good one', () => {
    const learning = learns();
    starts(learning, 1);
    round(learning);
    learning.goes();
    expect([learning.play!.round, learning.play!.moment]).toEqual([2, 'Ready']);
    round(learning, 5);
    learning.goes();
    expect([learning.play!.round, learning.play!.moment]).toEqual([2, 'Meets']);
  });

  it('play at a touch, one at a time, as often as the person wants', () => {
    const learning = learns();
    learning.opens(1);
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
    learning.opens(1);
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
  it('gives 10 points and the rhythm in round 4, after the sound', () => {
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
    return learning.play!;
  };

  it.each([2, 3, 4, 5])('stays on the screen until the person presses, in round %i', round => {
    const play = from(round);
    const { word } = play;
    if (round === 2) play.chooses(play.choices.find((one: string) => one !== word));
    else play.misses();
    later();
    now += 60000;
    later();
    expect([play.at, play.word, play.good, [...play.results]]).toEqual([0, word, false, [false]]);
    play.next();
    expect(play.at).toBe(1);
  });

  it('is a fail: the same word takes no other answer', () => {
    const play = from(3);
    play.misses();
    play.misses();
    play.keyed(message(play.word));
    expect([[...play.results], play.correct, play.points]).toEqual([[false], 0, 0]);
  });

  it('does not go at once: the finger can still key the rest of the letter', () => {
    const play = from(3);
    play.misses();
    now += 300;
    play.next();
    expect(play.at).toBe(0);
    now += 400;
    play.next();
    expect(play.at).toBe(1);
  });

  it('goes to the next word with the play button too, after the same delay', () => {
    const play = from(4);
    play.misses();
    now += 300;
    play.plays();
    expect([play.at, playing]).toEqual([0, undefined]);
    now += 400;
    play.plays();
    expect([play.at, play.moment]).toEqual([1, 'Plays']);
  });

  it('is the only answer that waits for a press', () => {
    const play = from(3);
    now += 5000;
    play.next();
    expect(play.at).toBe(0);
    play.keyed(message(play.word));
    play.next();
    expect(play.at).toBe(0);
    later();
    expect(play.at).toBe(1);
  });
});

describe('The end of a round', () => {
  it('passes with 8 correct answers, and goes to the next round', () => {
    const learning = learns();
    starts(learning, 1);
    round(learning, 8);
    const play = learning.play!;
    expect([play.moment, play.correct, play.passed]).toEqual(['Ended', 8, true]);
    expect(play.points).toBe(40);
    learning.goes();
    expect([learning.play!.round, learning.play!.at]).toEqual([2, 0]);
  });

  it('plays the same round again after 7', () => {
    const learning = learns();
    starts(learning, 1);
    round(learning, 7);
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
    learning.opens(2);
    expect(learning.play).toBeUndefined();
  });
});

describe('The time', () => {
  /** A round where each question takes some seconds. */
  const timed = (learning: Learning, seconds: number, correct = 10) => {
    learning.play!.begins();
    if (learning.play!.moment === 'Ready') learning.play!.plays();
    for (let i = 0; i < 10; i++) {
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
    learning.opens(1);
    now += 30000;
    timed(learning, 3);
    expect(learning.play!.time).toBe(30000);
  });

  it('counts a question for one minute at most: the person can put the phone away', () => {
    const learning = learns();
    learning.opens(1);
    timed(learning, 3600);
    expect(learning.play!.time).toBe(600000);
  });

  it('of a level is the sum of its rounds', () => {
    const learning = learns();
    learning.opens(1);
    level(learning, 2);
    expect(learning.finished).toEqual({ time: 100000, best: true });
    expect(learning.levels[0].best).toBe(100000);
    expect(learning.levels[1].best).toBeUndefined();
  });

  it('of a level with one fail does not count', () => {
    const learning = learns();
    learning.opens(1);
    for (let i = 0; i < 5; i++) {
      timed(learning, 2, i === 2 ? 9 : 10);
      if (i < 4) learning.goes();
    }
    expect(learning.progress.level).toBe(2);
    expect(learning.finished).toBeUndefined();
    expect(learning.levels[0].best).toBeUndefined();
  });

  it('does not come back when the person leaves a round after a fail', () => {
    const learning = learns();
    learning.opens(1);
    timed(learning, 2);
    learning.goes();
    answers(learning, false);
    learning.stops();
    const after = learns();
    after.opens(1);
    for (let i = 0; i < 4; i++) {
      timed(after, 2);
      if (i < 3) after.goes();
    }
    expect(after.progress.level).toBe(2);
    expect(after.finished).toBeUndefined();
  });

  it('starts again with round 1', () => {
    const learning = learns();
    learning.opens(1);
    timed(learning, 2, 5);
    learning.goes();
    level(learning, 2);
    expect(learning.finished).toEqual({ time: 100000, best: true });
  });

  it('goes on after the app closes in the middle of a level', () => {
    const before = learns();
    before.opens(1);
    timed(before, 2);
    const after = learns();
    after.opens(1);
    expect(after.play!.round).toBe(2);
    for (let i = 0; i < 4; i++) {
      timed(after, 2);
      if (i < 3) after.goes();
    }
    expect(after.finished).toEqual({ time: 100000, best: true });
  });

  it('keeps the best one when the person plays the level again', () => {
    const learning = learns();
    learning.opens(1);
    level(learning, 3);
    learning.opens(1);
    level(learning, 4);
    expect(learning.finished).toEqual({ time: 200000, best: false });
    learning.opens(1);
    level(learning, 1);
    expect(learning.finished).toEqual({ time: 50000, best: true });
    expect(learns().levels[0].best).toBe(50000);
  });

  it('is not known for a level that started before the app measured it', () => {
    kept.set('progress Fr', '1 3 200');
    const learning = learns();
    learning.opens(1);
    timed(learning, 2);
    learning.goes();
    timed(learning, 2);
    expect(learning.progress.level).toBe(2);
    expect(learning.finished).toBeUndefined();
    expect(learning.levels[0].best).toBeUndefined();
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
    expect(learning.progress).toMatchObject({ level: 1, round: 1, points: 50 });
  });

  it('come back with the progress when the app opens again', () => {
    const before = learns();
    before.speaks('En');
    starts(before, 1);
    round(before);
    const after = learns();
    expect(after.language).toBe('En');
    expect(after.progress).toMatchObject({ level: 1, round: 1, points: 50 });
  });
});
