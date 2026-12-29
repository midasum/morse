open Tilia

// One round of the learning game: six questions.

type moment =
  /** The person meets the words of the level, before the round. */
  | Meets
  /** The round waits for a press. */
  | Ready
  /** The word plays. After the first one, it plays by itself. */
  | Plays
  /** The choices show, or the key is open. */
  | Answers
  /** The answer of the person, for a moment. After a wrong one, the word plays
   again and the person tries again. */
  | Told(string)
  | Ended

type t = {
  level: int,
  round: int,
  /** The signs of the word now help the person: it is new, or it failed. */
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
  /** The wrong choices of this question. */
  refused: array<string>,
  /** The last answer was good. */
  good: bool,
  /** This question has a fail: the person learns the word, with no points. */
  missed: bool,
  /** The answers of the round, in order. */
  results: array<bool>,
  correct: int,
  points: int,
  passed: bool,
  /** The time of the answers, in ms. */
  time: int,
  /** Start the round, or play the word again. */
  plays: unit => unit,
  chooses: string => unit,
  /** The person keyed the word. */
  keyed: Keying.message => unit,
  /** The person keyed a wrong letter: they key it again. */
  misses: unit => unit,
  /** Stop the sound and the timers. */
  stops: unit => unit,
}

type state = {
  mutable moment: moment,
  mutable playing: option<string>,
  mutable at: int,
  mutable questions: array<string>,
  mutable choices: array<string>,
  mutable refused: array<string>,
  mutable good: bool,
  mutable missed: bool,
  mutable signs: bool,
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

/** The time of a wrong answer before the word plays again, in ms: the finger
 can still key the rest of the letter. */
let reads = 600

let make = (
  ~clock: Clock.t,
  ~tone: Tone.t,
  ~random: unit => float,
  ~words: array<string>,
  ~level: int,
  ~round: int,
  ~meets: bool,
  ~knows: string => bool,
  ~onAnswer: (string, bool) => unit,
  ~onPoints: int => unit,
  ~onFail: unit => unit,
  ~onEnd: t => unit,
): t => {
  let questions = Rounds.questions(words, random)
  let choices = word => Rounds.choices(words, word, random)
  let signs = word => Rounds.signs(round, ~known=knows(word))
  let first = questions->Array.getUnsafe(0)
  let state = tilia({
    moment: meets ? Meets : Rounds.hears(round) ? Ready : Answers,
    playing: None,
    at: 0,
    questions,
    choices: choices(first),
    refused: [],
    good: false,
    missed: false,
    signs: signs(first),
    results: [],
    correct: 0,
    points: 0,
    time: 0,
  })
  let wait = ref(() => ())
  let since = ref(0.)
  let self = ref(None)
  let word = () => state.questions[state.at]->Option.getOr("")

  let sounds = () => {
    state.moment = Plays
    tone.plays(Alphabet.timing(word(), unit), () => state.moment = Answers)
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
      // The end and its result are one change for the ones who look.
      batch(() => {
        state.moment = Ended
        self.contents->Option.forEach(onEnd)
      })
    } else {
      state.at = state.at + 1
      state.choices = choices(word())
      state.refused = []
      state.missed = false
      state.signs = signs(word())
      asks()
    }

  // The word plays with its signs, and the person tries again. The key is open
  // at once: a touch stops the sound.
  let teaches = () => {
    state.signs = true
    if Rounds.keys(round) {
      state.moment = Answers
      tone.plays(Alphabet.timing(word(), unit), () => ())
    } else {
      sounds()
    }
  }

  // Only the first answer of a question counts.
  let counts = (good, rhythm) => {
    let took = Math.min(longest, clock.now() -. since.contents)
    state.time = state.time + took->Math.round->Float.toInt
    state.results = Array.concat(state.results, [good])
    onAnswer(word(), good)
    if good {
      let points = Rounds.points(~signs=state.signs, rhythm)
      state.correct = state.correct + 1
      state.points = state.points + points
      onPoints(points)
    } else {
      state.missed = true
      state.questions = Rounds.again(state.questions, state.at)
      onFail()
    }
  }

  let tells = (answer, good, rhythm) => {
    if !state.missed {
      counts(good, rhythm)
    }
    state.good = good
    state.moment = Told(answer)
    if !good && !Rounds.keys(round) {
      state.refused = Array.concat(state.refused, [answer])
    }
    wait := (good ? clock.after(450, next) : clock.after(reads, teaches))
  }

  let play = carve(({derived}) => {
    level,
    round,
    signs: derived(_ => state.signs),
    moment: derived(_ => state.moment),
    words,
    playing: derived(_ => state.playing),
    meets: word =>
      if state.moment == Meets {
        state.playing = Some(word)
        tone.plays(Alphabet.timing(word, unit), () => state.playing = None)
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
    refused: derived(_ => state.refused),
    good: derived(_ => state.good),
    missed: derived(_ => state.missed),
    results: derived(_ => state.results),
    correct: derived(_ => state.correct),
    points: derived(_ => state.points),
    passed: derived(_ => state.correct >= Rounds.enough),
    time: derived(_ => state.time),
    plays: () =>
      switch state.moment {
      | Ready => asks()
      // The good letters stay, so the key stays on the screen.
      | Answers if state.missed && Rounds.keys(round) => teaches()
      | Plays | Answers if Rounds.hears(round) => sounds()
      | _ => ()
      },
    chooses: answer =>
      if (
        state.moment == Answers && !Rounds.keys(round) && !(state.refused->Array.includes(answer))
      ) {
        tells(answer, answer == word(), 0)
      },
    keyed: message =>
      if state.moment == Answers && Rounds.keys(round) {
        tells(message.text, true, Rounds.rhythm(word(), message.marks))
      },
    misses: () =>
      if state.moment == Answers && Rounds.keys(round) {
        tells("", false, 0)
      },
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
