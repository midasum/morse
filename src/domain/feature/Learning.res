open Tilia

// The learning game: the language, the progress in it, the levels, and the
// round that the person plays.

type round = {
  number: int,
  name: string,
  /** What the person does in it. */
  does: string,
  best: option<Scores.best>,
  open_: bool,
  /** The next round to pass. */
  now: bool,
}

type level = {
  number: int,
  name: string,
  words: array<string>,
  /** The rounds passed. */
  done: int,
  open_: bool,
  /** The level that the person learns now. */
  now: bool,
  /** The best time of the level, in ms. */
  best: option<int>,
  rounds: array<round>,
  /** The best score of the letters game. */
  letters: option<int>,
}

type t = {
  language: Words.language,
  progress: Progress.t,
  levels: array<level>,
  play: option<Play.t>,
  letters: option<Letters.t>,
  /** The level that the last round finished, with its time. */
  finished: option<Times.finished>,
  speaks: Words.language => unit,
  /** Play a round of a level: one already passed, or the next one. */
  opens: (int, int) => unit,
  /** Open the letters game of a level. */
  finds: int => unit,
  /** After a round: the next one, or the same one again. */
  goes: unit => unit,
  /** Back to the levels. */
  stops: unit => unit,
}

type state = {
  mutable language: Words.language,
  mutable progress: Progress.t,
  mutable play: option<Play.t>,
  mutable letters: option<Letters.t>,
  mutable known: Known.t,
  mutable games: array<option<int>>,
  mutable times: Times.t,
  mutable scores: Scores.t,
  mutable finished: option<Times.finished>,
}

let code = (language: Words.language) =>
  switch language {
  | Fr => "Fr"
  | En => "En"
  | De => "De"
  }

let key = language => "progress " ++ code(language)
let timesKey = language => "times " ++ code(language)
// A score counts only beside the scores of rounds with the same length.
let scoresKey = language => `scores ${Rounds.length->Int.toString} ${code(language)}`

let knownKey = language => "known " ++ code(language)
let gamesKey = language => "letters " ++ code(language)

/** The best score of the letters game, for each level: "636 - - - -". */
let readsGames = text => {
  let games = text->String.split(" ")->Array.map(score => Int.fromString(score))
  Array.fromInitializer(~length=Progress.levels, i => games[i]->Option.flatMap(score => score))
}
let writesGames = games =>
  games->Array.map(score => score->Option.mapOr("-", n => n->Int.toString))->Array.join(" ")

/** The points of a letters game: 1000 gives as many as a good round. */
let worth = score => score / 20

let make = (~clock: Clock.t, ~tone: Tone.t, ~random: unit => float, ~shelf: Shelf.t): t => {
  let reads = language => shelf.reads(key(language))->Option.mapOr(Progress.start, Progress.reads)
  let readsTimes = language =>
    shelf.reads(timesKey(language))->Option.mapOr(Times.none, Times.reads)
  let readsScores = language =>
    shelf.reads(scoresKey(language))->Option.mapOr(Scores.none, Scores.reads)
  let readsKnown = language => shelf.reads(knownKey(language))->Option.getOr("")->Known.reads
  let readsGames = language => shelf.reads(gamesKey(language))->Option.getOr("")->readsGames
  let language =
    Words.languages
    ->Array.map(((language, _)) => language)
    ->Array.find(language => shelf.reads("language") == Some(code(language)))
    ->Option.getOr(Words.Fr)
  let state = tilia({
    language,
    progress: reads(language),
    play: None,
    letters: None,
    known: readsKnown(language),
    games: readsGames(language),
    times: readsTimes(language),
    scores: readsScores(language),
    finished: None,
  })

  let saves = progress => {
    state.progress = progress
    shelf.keeps(key(state.language), Progress.writes(progress))
  }
  let savesTimes = times => {
    state.times = times
    shelf.keeps(timesKey(state.language), Times.writes(times))
  }
  let ends = (play: Play.t) => {
    let {level, round, correct, time} = play
    let (times, finished) = state.times->Times.adds(level, round, time)->Times.ends(level)
    savesTimes(times)
    state.finished = finished
    state.scores = state.scores->Scores.adds(level, round, correct, time)
    shelf.keeps(scoresKey(state.language), Scores.writes(state.scores))
    saves(Progress.ends(state.progress, level, round, correct))
  }
  let stops = () => {
    state.play->Option.forEach(play => play.stops())
    state.play = None
    state.letters->Option.forEach(letters => letters.stops())
    state.letters = None
  }
  let gives = points => saves({...state.progress, points: state.progress.points + points})
  let starts = (level, round, ~meets) => {
    stops()
    state.finished = None
    savesTimes(
      state.times->Times.starts(level, round, ~finished=state.progress->Progress.finished(level)),
    )
    Words.levels(state.language)[level - 1]->Option.forEach(words =>
      state.play = Some(
        Play.make(
          ~clock,
          ~tone,
          ~random,
          ~words,
          ~level,
          ~round,
          ~meets,
          ~knows=word => state.known->Known.knows(word),
          ~onAnswer=(word, good) => {
            state.known = state.known->Known.answers(word, good)
            shelf.keeps(knownKey(state.language), Known.writes(state.known))
          },
          ~onPoints=gives,
          ~onFail=() => savesTimes(state.times->Times.fails(level, round)),
          ~onEnd=ends,
        ),
      )
    )
  }

  // The letters of this level, and of the ones before it. From level 2, the
  // game plays the words of the level, and the ones of its phrases.
  let finds = level => {
    stops()
    let letters =
      Words.levels(state.language)->Array.slice(~start=0, ~end=level)->Array.flat->Grid.letters
    let words =
      level == 1
        ? []
        : Words.levels(state.language)[level - 1]
          ->Option.getOr([])
          ->Array.flatMap(Morse.words)
          ->Array.filter(Grid.fits)
          ->Set.fromArray
          ->Set.values
          ->Iterator.toArray
    state.letters = Some(
      Letters.make(~clock, ~tone, ~random, ~letters, ~words, ~level, ~onEnd=score => {
        state.games =
          state.games->Array.mapWithIndex((best, i) =>
            i == level - 1 ? Some(Math.Int.max(score, best->Option.getOr(0))) : best
          )
        shelf.keeps(gamesKey(state.language), writesGames(state.games))
        gives(worth(score))
      }),
    )
  }

  carve(({derived}) => {
    language: derived(_ => state.language),
    progress: derived(_ => state.progress),
    levels: derived(_ => {
      let {level, round} = state.progress
      Words.levels(state.language)->Array.mapWithIndex(
        (words, i) => {
          let number = i + 1
          {
            number,
            name: Words.names[i]->Option.getOr(""),
            words,
            done: number < level ? Rounds.last : number == level ? round : 0,
            open_: number <= level,
            now: number == level,
            best: state.times->Times.best(number),
            letters: state.games[i]->Option.flatMap(score => score),
            rounds: Rounds.names->Array.mapWithIndex(
              ((name, does), j) => {
                let at = j + 1
                {
                  number: at,
                  name,
                  does,
                  best: state.scores->Scores.best(number, at),
                  open_: state.progress->Progress.opens(number, at),
                  now: number == level && at == round + 1,
                }
              },
            ),
          }
        },
      )
    }),
    play: derived(_ => state.play),
    letters: derived(_ => state.letters),
    finished: derived(_ => state.finished),
    speaks: language => {
      stops()
      shelf.keeps("language", code(language))
      state.language = language
      state.progress = reads(language)
      state.times = readsTimes(language)
      state.scores = readsScores(language)
      state.known = readsKnown(language)
      state.games = readsGames(language)
      state.finished = None
    },
    opens: (level, round) =>
      if state.progress->Progress.opens(level, round) {
        starts(level, round, ~meets=true)
      },
    finds: level =>
      if level >= 1 && level <= state.progress.level {
        finds(level)
      },
    goes: () =>
      state.play->Option.forEach(({level, round, passed}) =>
        if !passed {
          // The words come back: they help after a failed round.
          starts(level, round, ~meets=true)
        } else if round < Rounds.last {
          starts(level, round + 1, ~meets=false)
        } else if level < Progress.levels {
          starts(level + 1, 1, ~meets=true)
        } else {
          stops()
        }
      ),
    stops,
  })
}
