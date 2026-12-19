// The progress of a person in one language.

type t = {
  /** The level reached, from 1. */
  level: int,
  /** The rounds passed in this level. */
  round: int,
  points: int,
}

let start = {level: 1, round: 0, points: 0}
let levels = 5

/** The person passed the five rounds of a level. */
let finished = (progress, level) =>
  level < progress.level || (level == progress.level && progress.round == Rounds.last)

/** The person can play the rounds already passed, and the next one. */
let opens = (progress, level, round) =>
  level >= 1 &&
  round >= 1 &&
  round <= Rounds.last &&
  (level < progress.level || (level == progress.level && round <= progress.round + 1))

/** A round ends. It moves the progress when it is the next round, and the
 answers are good. */
let ends = (progress, level, round, correct) =>
  if correct < Rounds.enough || level != progress.level || round != progress.round + 1 {
    progress
  } else if round == Rounds.last && level < levels {
    {...progress, level: level + 1, round: 0}
  } else {
    {...progress, round}
  }

/** The farthest one, whole: the level, then the round, then the points. */
let joins = (a, b) => {
  let farther =
    a.level != b.level
      ? a.level > b.level
      : a.round != b.round
      ? a.round > b.round
      : a.points >= b.points
  farther ? a : b
}

let writes = ({level, round, points}) =>
  [level, round, points]->Array.map(n => n->Int.toString)->Array.join(" ")

let reads = text =>
  switch text->String.split(" ")->Array.map(n => n->Int.fromString) {
  | [Some(level), Some(round), Some(points)]
    if level >= 1 &&
    level <= levels &&
    round >= 0 &&
    round <= (level == levels ? Rounds.last : Rounds.last - 1) &&
    points >= 0 => {level, round, points}
  | _ => start
  }
