// A score for learning games. A bar goes up with each good answer, and down
// with each mistake and with time. The score is the highest point of the bar.
//
// No clock and no state here: each function takes the time, in ms.

type rules = {
  /** The height of the bar that gives 1000 points. */
  target: float,
  /** How fast the bar goes down, per second. */
  decay: float,
  /** The length of a game, in ms. */
  length: float,
}

/** The four levels of Numinum. */
let easy = {target: 24., decay: 0.036, length: 60000.}
let medium = {target: 12., decay: 0.018, length: 90000.}
let hard = {target: 8., decay: 0.012, length: 120000.}
let elite = {target: 6., decay: 0.009, length: 150000.}

type t = {
  began: float,
  /** The time of the last answer, and the height of the bar just after it. */
  at: float,
  height: float,
  highest: float,
  /** A mistake with an empty bar: the next good answer gives nothing. */
  owes: bool,
}

let start = now => {began: now, at: now, height: 0., highest: 0., owes: false}

/** The time left, from 1 to 0. */
let left = (score, rules, now) =>
  Math.max(0., Math.min(1., 1. -. (now -. score.began) /. rules.length))

let over = (score, rules, now) => now -. score.began >= rules.length

// The bar stops with the game.
let height = (score, rules, now) => {
  let now = Math.min(now, score.began +. rules.length)
  score.height *. Math.exp(-.rules.decay *. Math.max(0., now -. score.at) /. 1000.)
}

/** `worth` is how much the bar goes up: a harder question can give more. */
let succeeds = (score, rules, now, ~worth=1.) =>
  if over(score, rules, now) {
    score
  } else if score.owes {
    {...score, at: now, height: height(score, rules, now), owes: false}
  } else {
    let height = height(score, rules, now) +. worth
    {...score, at: now, height, highest: Math.max(score.highest, height)}
  }

let fails = (score, rules, now) =>
  if over(score, rules, now) {
    score
  } else {
    let height = height(score, rules, now)
    height < 1.
      ? {...score, at: now, height: 0., owes: true}
      : {...score, at: now, height: height -. 1.}
  }

// The first answers count more than the last ones.
let scale = (height, rules) => {
  let offset = 5.
  Math.log((height +. offset) /. offset) /. Math.log((rules.target +. offset) /. offset)
}

/** The bar now: 1 at the target, and it can go higher. */
let bar = (score, rules, now) => height(score, rules, now)->scale(rules)

/** The highest point of the bar. */
let best = (score, rules) => score.highest->scale(rules)

/** A bar as points: 1000 at the target. */
let points = bar => Math.round(bar *. 1000.)->Float.toInt
