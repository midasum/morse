open Tilia

// One round of the learning game: ten questions.

type moment =
  /** The person meets the words of the level, before the round. */
  | Meets
  /** The round waits for a press. */
  | Ready
  /** The word plays. After the first one, it plays by itself. */
  | Plays
  /** The choices show, or the key is open. */
  | Answers
  /** The answer of the person. A good one stays for a moment, and a wrong one
   stays until the person presses. */
  | Told(string)
  | Ended

type t = {
  level: int,
  round: int,
  /** The signs help the person. */
  signs: bool,
  moment: moment,
  /** The words of the level, and the one that plays before the round. */
  words: array<string>,
  playing: option<string>,
  /** Play one of the words, before the round. */
  meets: string => unit,
  /** Go to the first question. */
  begins: unit => unit,
  /** The question now, from 0. */
  at: int,
  word: string,
  choices: array<string>,
  /** The last answer was good. */
  good: bool,
  /** The answers of the round, in order. */
  results: array<bool>,
  correct: int,
  points: int,
  passed: bool,
  /** The time of the answers, in ms. */
  time: int,
  /** Start the round, or play the word again. After a fail, go to the next
   question, as `next`. */
  plays: unit => unit,
  chooses: string => unit,
  /** The person keyed the word. */
  keyed: Keying.message => unit,
  /** The person keyed a wrong letter: the word fails at once. */
  misses: unit => unit,
  /** After a fail, go to the next question. */
  next: unit => unit,
  /** Stop the sound and the timers. */
  stops: unit => unit,
}

type state = {
  mutable moment: moment,
  mutable playing: option<string>,
  mutable at: int,
  mutable questions: array<string>,
  mutable choices: array<string>,
  mutable good: bool,
  mutable results: array<bool>,
  mutable correct: int,
  mutable points: int,
  mutable time: int,
}

/** The length of a dot in the sounds to learn, in ms. */
let unit = 140

/** The longest time that counts for a question, in ms: the person can put the
 phone away. */
let longest = 60000.

/** The time before a fail can go, in ms: the finger can still key the rest of
 the letter. */
let reads = 600.

let make = (
  ~clock: Clock.t,
  ~tone: Tone.t,
  ~random: unit => float,
  ~words: array<string>,
  ~level: int,
  ~round: int,
  ~meets: bool,
  ~onPoints: int => unit,
  ~onFail: unit => unit,
  ~onEnd: t => unit,
): t => {
  let questions = Rounds.questions(words, random)
  let choices = word => Rounds.choices(words, word, random)
  let state = tilia({
    moment: meets ? Meets : Rounds.hears(round) ? Ready : Answers,
    playing: None,
    at: 0,
    questions,
    choices: choices(questions->Array.getUnsafe(0)),
    good: false,
    results: [],
    correct: 0,
    points: 0,
    time: 0,
  })
  let wait = ref(() => ())
  let since = ref(0.)
  let failed = ref(0.)
  let self = ref(None)
  let word = () => state.questions[state.at]->Option.getOr("")

  let sounds = () => {
    state.moment = Plays
    tone.plays(Morse.timing(word(), unit), () => state.moment = Answers)
  }
  // The question comes, with its sound.
  let asks = () => {
    since := clock.now()
    if Rounds.hears(round) {
      sounds()
    } else {
      state.moment = Answers
    }
  }

  let next = () =>
    if state.at + 1 >= Rounds.length {
      state.moment = Ended
      self.contents->Option.forEach(onEnd)
    } else {
      state.at = state.at + 1
      state.choices = choices(word())
      asks()
    }

  let leavesFail = () =>
    switch state.moment {
    | Told(_) if !state.good && clock.now() -. failed.contents >= reads => next()
    | _ => ()
    }

  let tells = (answer, good, rhythm) => {
    let took = Math.min(longest, clock.now() -. since.contents)
    state.time = state.time + took->Math.round->Float.toInt
    state.good = good
    state.results = Array.concat(state.results, [good])
    state.moment = Told(answer)
    if good {
      let points = Rounds.points(round, rhythm)
      state.correct = state.correct + 1
      state.points = state.points + points
      onPoints(points)
      wait := clock.after(450, next)
    } else {
      state.questions = Rounds.again(state.questions, state.at)
      failed := clock.now()
      onFail()
    }
  }

  let play = carve(({derived}) => {
    level,
    round,
    signs: Rounds.signs(round),
    moment: derived(_ => state.moment),
    words,
    playing: derived(_ => state.playing),
    meets: word =>
      if state.moment == Meets {
        state.playing = Some(word)
        tone.plays(Morse.timing(word, unit), () => state.playing = None)
      },
    begins: () =>
      if state.moment == Meets {
        tone.stops()
        state.playing = None
        asks()
      },
    at: derived(_ => state.at),
    word: derived(_ => word()),
    choices: derived(_ => state.choices),
    good: derived(_ => state.good),
    results: derived(_ => state.results),
    correct: derived(_ => state.correct),
    points: derived(_ => state.points),
    passed: derived(_ => state.correct >= Rounds.enough),
    time: derived(_ => state.time),
    plays: () =>
      switch state.moment {
      | Ready => asks()
      | Plays | Answers if Rounds.hears(round) => sounds()
      | Told(_) => leavesFail()
      | _ => ()
      },
    chooses: answer =>
      if state.moment == Answers && !Rounds.keys(round) {
        tells(answer, answer == word(), 0)
      },
    keyed: message =>
      if state.moment == Answers && Rounds.keys(round) {
        tells(message.text, message.errors == 0, Rounds.rhythm(word(), message.marks))
      },
    misses: () =>
      if state.moment == Answers && Rounds.keys(round) {
        tells("", false, 0)
      },
    next: leavesFail,
    stops: () => {
      wait.contents()
      tone.stops()
    },
  })

  self := Some(play)
  if state.moment == Answers {
    asks()
  }
  play
}
