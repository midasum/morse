open Tilia

// The letters game: the person hears a letter and touches it in a grid. With
// words, they hear a full word and touch its letters in order. There is no way
// to fail. A wrong touch lowers the bar, and never the score.

type moment = Ready | Plays | Ended

/** What the screen shows of the word that plays: its marks, then its next letter
 too. It comes step by step, when the person does not find the letter. */
type help = Nothing | Signs | Letter

type t = {
  level: int,
  moment: moment,
  /** The letter of each place of the grid. */
  places: array<option<string>>,
  /** The game plays full words. */
  words: bool,
  /** The last letter found, for a flash. */
  found: option<string>,
  /** The last wrong touch. */
  wrong: option<string>,
  /** The word that plays, or a letter alone, and its letters already found. */
  word: string,
  done: int,
  help: help,
  /** The sound is on now. */
  sounds: bool,
  /** The length of a dot in this sound, in ms. */
  unit: int,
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
/** How fast the sound is, for a bar: the usual speed up to 800 points, a little
 faster at 900, two times at 1500. It follows the bar, so it slows down when the
 person does. */
let speed = bar => {
  let more = Math.max(0., bar -. 0.8)
  Math.min(3.5, 1. +. 0.6 *. more +. 1.2 *. more *. more)
}

/** The silence before the same letter or word plays again, in ms. A word needs
 more time to think. */
let again = words => words ? 2000 : 1000
/** How many times it plays with no help, then with its marks, before the letter
 shows. */
let alone = words => words ? 3 : 2
let signs = words => words ? 1 : 2
/** The time after a letter, a word or a wrong touch, before the next sound. */
let found = 150
let complete = 1200
let misses = 500
/** The letters of the first grid that are not in its word. */
let extra = 2

type state = {
  mutable moment: moment,
  mutable grid: array<string>,
  mutable found: option<string>,
  mutable wrong: option<string>,
  mutable word: string,
  mutable done: int,
  /** How many times this word played. */
  mutable times: int,
  mutable sounds: bool,
  /** The speed of this sound. A fast letter gives more. */
  mutable speed: float,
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
  ~words: array<string>,
  ~level: int,
  ~onEnd: int => unit,
): t => {
  let spells = words != []
  let again = again(spells)
  let alone = alone(spells)
  let signs = alone + signs(spells)
  let state = tilia({
    moment: Ready,
    grid: spells ? [] : Grid.start(letters, random),
    found: None,
    wrong: None,
    word: "",
    done: 0,
    times: 0,
    sounds: false,
    speed: 1.,
    plays: 0,
    count: 0,
    score: Score.start(clock.now()),
    now: clock.now(),
  })
  // All the letters of this grid, with the ones that went away.
  let whole = ref(state.grid->Array.copy)
  let clean = ref(true)
  let more = ref(extra)
  let last = ref("")
  let wait = ref(() => ())
  let ticks = ref(() => ())

  let score = () => state.score->Score.best(rules)->Score.points

  let stops = () => {
    wait.contents()
    ticks.contents()
    state.word = ""
    state.done = 0
    state.sounds = false
    tone.stops()
  }
  // The letter to touch now. None when the word is complete: a touch does
  // nothing until the next one.
  let heard = () => Alphabet.letters(state.word)[state.done]
  let help = () => state.times <= alone ? Nothing : state.times <= signs ? Signs : Letter

  let faster = ms => (ms->Int.toFloat /. state.speed)->Math.round->Float.toInt

  let rec says = () =>
    if heard() != None {
      state.times = state.times + 1
      state.plays = state.plays + 1
      state.sounds = true
      // With its marks, the person learns it: the usual speed.
      state.speed = help() == Nothing ? state.score->Score.bar(rules, clock.now())->speed : 1.
      tone.plays(Alphabet.timing(state.word, faster(unit)), () => {
        state.sounds = false
        wait := clock.after(again, says)
      })
    }

  let nextWord = () => {
    if clean.contents && last.contents != "" {
      more := more.contents + 1
    }
    let word = Grid.one(words->Array.filter(word => word != last.contents), random)
    let word = word->Option.getOr(last.contents)
    state.grid = word->Grid.around(letters, ~extra=more.contents, random)
    word
  }

  let nextLetter = () => {
    // With one letter left, the person knows the answer and does not listen.
    if state.grid->Array.length < 2 {
      if clean.contents {
        whole := whole.contents->Grid.adds(letters, random)
      }
      clean := true
      state.grid = whole.contents->Array.copy
    }
    let others = state.grid->Array.filter(letter => letter != last.contents)
    Grid.one(others, random)->Option.getOr("")
  }

  let next = () => {
    let word = spells ? nextWord() : nextLetter()
    if spells {
      clean := true
    }
    last := word
    state.word = word
    state.done = 0
    state.times = 0
    says()
  }

  let rec tick = () => {
    state.now = clock.now()
    if state.score->Score.over(rules, state.now) {
      stops()
      batch(() => {
        state.moment = Ended
        onEnd(score())
      })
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
    words: spells,
    word: derived(_ => state.word),
    done: derived(_ => state.done),
    help: derived(_ => help()),
    sounds: derived(_ => state.sounds),
    unit: derived(_ => faster(unit)),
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
      switch heard() {
      | Some(right) if state.grid->Array.includes(letter) =>
        state.now = clock.now()
        if letter == right {
          state.score = state.score->Score.succeeds(rules, state.now, ~worth=state.speed)
          state.count = state.count + 1
          state.done = state.done + 1

          // In "non", the first "n" stays for the last one.
          if !(Alphabet.letters(state.word)->Array.slice(~start=state.done)->Array.includes(letter)) {
            state.grid = state.grid->Array.filter(other => other != letter)
          }
          state.found = Some(letter)
          state.wrong = None
          if heard() == None {
            wait.contents()
            tone.stops()
            state.sounds = false
            wait := clock.after(faster(spells ? complete : found), next)
          } else {
            // The word goes on. The next letter needs less help than this one.
            state.times = Math.Int.min(state.times, alone)
            if !state.sounds {
              wait.contents()
              wait := clock.after(again, says)
            }
          }
        } else {
          wait.contents()
          tone.stops()
          state.sounds = false
          clean := false
          state.score = state.score->Score.fails(rules, state.now)
          state.wrong = Some(letter)

          // With the marks, a wrong touch brings the letter. Before them, the
          // person hears it again: the marks never come early.
          if help() != Nothing {
            state.times = signs
          }
          wait := clock.after(misses, says)
        }
      | _ => ()
      },
    stops,
  })
}
