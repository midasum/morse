open Tilia

// The letters game: the person hears a letter and touches it in a grid. There
// is no way to fail. A wrong touch lowers the bar, and never the score.

type moment = Ready | Plays | Ended

/** What the screen shows of the letter that plays. It comes step by step, when
 the person does not find the letter. */
type help = Nothing | Signs | Letter

type t = {
  level: int,
  moment: moment,
  /** The letter of each place of the grid. */
  places: array<option<string>>,
  /** The last letter found. It is already out of the grid: for a flash. */
  found: option<string>,
  /** The last wrong touch. */
  wrong: option<string>,
  /** The letter that plays, for its help. */
  heard: option<string>,
  help: help,
  /** The sound is on now. */
  sounds: bool,
  /** The number of this sound in the game: each one starts its animation. */
  plays: int,
  /** The letters found. */
  count: int,
  /** The bar now, and its highest point: 1 at the target. */
  bar: float,
  highest: float,
  score: int,
  /** How intense the screen is, from 0 to 1. It follows the bar, so it cools
   when the person slows down. */
  heat: float,
  /** From 900 points, the colors change too. */
  excited: bool,
  /** The time left, from 1 to 0. */
  left: float,
  begins: unit => unit,
  touches: string => unit,
  stops: unit => unit,
}

/** Morse is slow: a good player finds a letter each 2.5 seconds. */
let rules = {...Score.easy, target: 10.}

/** Nothing under 500 points, then it shows at once, and it is full at 1000. */
let heat = bar => bar < 0.5 ? 0. : Math.min(1., 0.3 +. 0.7 *. (bar -. 0.5) /. 0.5)

/** The length of a dot, in ms. */
let unit = 140
/** The silence before the letter plays again, in ms. */
let again = 1000
/** A letter plays this number of times with each help, then the next one comes. */
let patience = 2
/** The time after a good touch, and after a wrong one, before the next sound. */
let found = 150
let misses = 500

type state = {
  mutable moment: moment,
  mutable grid: array<string>,
  mutable found: option<string>,
  mutable wrong: option<string>,
  mutable heard: option<string>,
  /** How many times this letter played. */
  mutable times: int,
  mutable sounds: bool,
  mutable plays: int,
  mutable count: int,
  mutable score: Score.t,
  mutable now: float,
}

let make = (
  ~clock: Clock.t,
  ~tone: Tone.t,
  ~random: unit => float,
  ~letters: array<string>,
  ~level: int,
  ~onEnd: int => unit,
): t => {
  let state = tilia({
    moment: Ready,
    grid: Grid.start(letters, random),
    found: None,
    wrong: None,
    heard: None,
    times: 0,
    sounds: false,
    plays: 0,
    count: 0,
    score: Score.start(clock.now()),
    now: clock.now(),
  })
  // All the letters of this grid, with the ones that went away.
  let whole = ref(state.grid->Array.copy)
  let clean = ref(true)
  let last = ref("")
  let wait = ref(() => ())
  let ticks = ref(() => ())

  let score = () => state.score->Score.best(rules)->Score.points

  let stops = () => {
    wait.contents()
    ticks.contents()
    // None between two letters: a touch does nothing.
    state.heard = None
    state.sounds = false
    tone.stops()
  }
  let help = () =>
    state.times <= patience ? Nothing : state.times <= 2 * patience ? Signs : Letter

  let rec says = () =>
    state.heard->Option.forEach(letter => {
      state.times = state.times + 1
      state.plays = state.plays + 1
      state.sounds = true
      tone.plays(Morse.timing(letter, unit), () => {
        state.sounds = false
        wait := clock.after(again, says)
      })
    })

  let next = () => {
    // With one letter left, the person knows the answer and does not listen.
    if state.grid->Array.length < 2 {
      if clean.contents {
        whole := whole.contents->Grid.adds(letters, random)
      }
      clean := true
      state.grid = whole.contents->Array.copy
    }
    let others = state.grid->Array.filter(letter => letter != last.contents)
    let letter = Grid.one(others, random)
    last := letter->Option.getOr("")
    state.heard = letter
    state.times = 0
    says()
  }

  let rec tick = () => {
    state.now = clock.now()
    if state.score->Score.over(rules, state.now) {
      stops()
      state.moment = Ended
      onEnd(score())
    } else {
      ticks := clock.after(100, tick)
    }
  }

  carve(({derived}) => {
    level,
    moment: derived(_ => state.moment),
    places: derived(_ => Grid.shown(state.grid)),
    found: derived(_ => state.found),
    wrong: derived(_ => state.wrong),
    heard: derived(_ => state.heard),
    help: derived(_ => help()),
    sounds: derived(_ => state.sounds),
    plays: derived(_ => state.plays),
    count: derived(_ => state.count),
    bar: derived(_ => state.score->Score.bar(rules, state.now)),
    highest: derived(_ => state.score->Score.best(rules)),
    score: derived(_ => score()),
    heat: derived(_ => state.score->Score.bar(rules, state.now)->heat),
    excited: derived(_ => state.score->Score.bar(rules, state.now) >= 0.9),
    left: derived(_ => state.score->Score.left(rules, state.now)),
    begins: () =>
      if state.moment == Ready {
        state.moment = Plays
        state.score = Score.start(clock.now())
        tick()
        next()
      },
    touches: letter =>
      switch state.heard {
      | Some(right) if state.grid->Array.includes(letter) =>
        wait.contents()
        tone.stops()
        state.sounds = false
        state.now = clock.now()
        if letter == right {
          state.heard = None
          state.score = state.score->Score.succeeds(rules, state.now)
          state.count = state.count + 1
          state.grid = state.grid->Array.filter(other => other != letter)
          state.found = Some(letter)
          state.wrong = None
          wait := clock.after(found, next)
        } else {
          clean := false
          state.score = state.score->Score.fails(rules, state.now)
          state.wrong = Some(letter)
          // A wrong touch brings the next help.
          state.times = switch help() {
          | Nothing => patience
          | Signs | Letter => 2 * patience
          }
          wait := clock.after(misses, says)
        }
      | _ => ()
      },
    stops,
  })
}
