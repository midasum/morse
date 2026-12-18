open Tilia

// The learning game: the language, the progress in it, the levels, and the
// round that the person plays.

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
}

type t = {
  language: Words.language,
  progress: Progress.t,
  levels: array<level>,
  play: option<Play.t>,
  /** The level that the last round finished, with its time. */
  finished: option<Times.finished>,
  speaks: Words.language => unit,
  /** Play the next round of a level, or its first one when it is done. */
  opens: int => unit,
  /** After a round: the next one, or the same one again. */
  goes: unit => unit,
  /** Back to the levels. */
  stops: unit => unit,
}

type state = {
  mutable language: Words.language,
  mutable progress: Progress.t,
  mutable play: option<Play.t>,
  mutable times: Times.t,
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

let make = (~clock: Clock.t, ~tone: Tone.t, ~random: unit => float, ~shelf: Shelf.t): t => {
  let reads = language => shelf.reads(key(language))->Option.mapOr(Progress.start, Progress.reads)
  let readsTimes = language =>
    shelf.reads(timesKey(language))->Option.mapOr(Times.none, Times.reads)
  let language =
    Words.languages
    ->Array.map(((language, _)) => language)
    ->Array.find(language => shelf.reads("language") == Some(code(language)))
    ->Option.getOr(Words.Fr)
  let state = tilia({
    language,
    progress: reads(language),
    play: None,
    times: readsTimes(language),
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
    let {level, round, correct, passed, time} = play
    savesTimes(state.times->Times.adds(level, time))
    if passed && round == Rounds.last {
      let (times, finished) = state.times->Times.ends(level)
      savesTimes(times)
      state.finished = finished
    }
    saves(Progress.ends(state.progress, level, round, correct))
  }
  let stops = () => {
    state.play->Option.forEach(play => play.stops())
    state.play = None
  }
  let starts = (level, round, ~meets) => {
    stops()
    state.finished = None

    // The level starts here, so its time too.
    if round == 1 {
      savesTimes(state.times->Times.starts(level))
    }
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
          ~onPoints=points => saves({...state.progress, points: state.progress.points + points}),
          ~onFail=() => savesTimes(state.times->Times.fails(level)),
          ~onEnd=ends,
        ),
      )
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
          }
        },
      )
    }),
    play: derived(_ => state.play),
    finished: derived(_ => state.finished),
    speaks: language => {
      stops()
      shelf.keeps("language", code(language))
      state.language = language
      state.progress = reads(language)
      state.times = readsTimes(language)
      state.finished = None
    },
    opens: level =>
      if level >= 1 && level <= state.progress.level {
        let {round} = state.progress
        let next = level == state.progress.level && round < Rounds.last ? round + 1 : 1
        starts(level, next, ~meets=true)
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
