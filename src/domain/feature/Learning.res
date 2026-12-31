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
  /** The person who plays, or "" when nobody signed in. */
  who: string,
  /** A person signs in: the game goes on with what they learned. */
  enters: string => unit,
  /** No round plays now, and no letters game. */
  rests: bool,
  learned: Words.language => Learned.t,
  /** Join what another device of the person learned. */
  takes: (Words.language, Learned.t) => unit,
}

type state = {
  mutable who: string,
  mutable language: Words.language,
  mutable learned: Learned.t,
  mutable play: option<Play.t>,
  mutable letters: option<Letters.t>,
  mutable finished: option<Times.finished>,
}

let code = Learned.code

/** The points of a letters game: 1000 gives as many as a good round. */
let worth = score => score / 20

let make = (~clock: Clock.t, ~tone: Tone.t, ~random: unit => float, ~shelf: Shelf.t): t => {
  let language =
    Learned.languages
    ->Array.find(language => shelf.reads("language") == Some(code(language)))
    ->Option.getOr(Words.Fr)
  let state = tilia({
    who: "",
    language,
    learned: Learned.reads(shelf, ~who="", language),
    play: None,
    letters: None,
    finished: None,
  })

  // Each change writes its own key only.
  let keeps = (name, text) => shelf.keeps(Learned.key(~who=state.who, name, state.language), text)
  let saves = progress => {
    state.learned = {...state.learned, progress}
    keeps("progress", Progress.writes(progress))
  }
  let savesTimes = times => {
    state.learned = {...state.learned, times}
    keeps("times", Times.writes(times))
  }
  let ends = (play: Play.t) => {
    let {level, round, correct, time} = play
    let (times, finished) = state.learned.times->Times.adds(level, round, time)->Times.ends(level)
    savesTimes(times)
    state.finished = finished
    let scores = state.learned.scores->Scores.adds(level, round, correct, time)
    state.learned = {...state.learned, scores}
    keeps("scores", Scores.writes(scores))
    saves(Progress.ends(state.learned.progress, level, round, correct))
  }
  let stops = () => {
    state.play->Option.forEach(play => play.stops())
    state.play = None
    state.letters->Option.forEach(letters => letters.stops())
    state.letters = None
  }
  let gives = points => {
    let {progress} = state.learned
    saves({...progress, points: progress.points + points})
  }
  let starts = (level, round, ~meets) => {
    stops()
    state.finished = None
    savesTimes(
      state.learned.times->Times.starts(
        level,
        round,
        ~finished=state.learned.progress->Progress.finished(level),
      ),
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
          ~knows=word => state.learned.known->Known.knows(word),
          ~onAnswer=(word, good) => {
            let known = state.learned.known->Known.answers(word, good)
            state.learned = {...state.learned, known}
            keeps("known", Known.writes(known))
          },
          ~onPoints=gives,
          ~onFail=() => savesTimes(state.learned.times->Times.fails(level, round)),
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
          ->Array.flatMap(Alphabet.words)
          ->Array.filter(Grid.fits)
          ->Set.fromArray
          ->Set.values
          ->Array.fromIterator
    state.letters = Some(
      Letters.make(~clock, ~tone, ~random, ~letters, ~words, ~level, ~onEnd=score => {
        let letters =
          state.learned.letters->Array.mapWithIndex((best, i) =>
            i == level - 1 ? Some(Math.Int.max(score, best->Option.getOr(0))) : best
          )
        state.learned = {...state.learned, letters}
        keeps("letters", Learned.writesLetters(letters))
        gives(worth(score))
      }),
    )
  }

  let learned = language =>
    language == state.language ? state.learned : Learned.reads(shelf, ~who=state.who, language)

  carve(({derived}) => {
    language: derived(_ => state.language),
    progress: derived(_ => state.learned.progress),
    levels: derived(_ => {
      let {progress: {level, round}, times, scores, letters} = state.learned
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
            best: times->Times.best(number),
            letters: letters[i]->Option.flatMap(score => score),
            rounds: Rounds.names->Array.mapWithIndex(
              ((name, does), j) => {
                let at = j + 1
                {
                  number: at,
                  name,
                  does,
                  best: scores->Scores.best(number, at),
                  open_: state.learned.progress->Progress.opens(number, at),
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
      // One change: nobody sees the progress of one language as the one of another.
      batch(() => {
        state.language = language
        state.learned = Learned.reads(shelf, ~who=state.who, language)
        state.finished = None
      })
    },
    who: derived(_ => state.who),
    enters: who => {
      stops()
      Learned.claims(shelf, ~who)
      batch(() => {
        state.who = who
        state.learned = Learned.reads(shelf, ~who, state.language)
        state.finished = None
      })
    },
    rests: derived(_ =>
      switch (state.play, state.letters) {
      | (None | Some({moment: Ended}), None | Some({moment: Ended})) => true
      | _ => false
      }
    ),
    learned: derived(_ => learned),
    takes: (language, other) => {
      let mine = learned(language)
      let all = Learned.joins(mine, other)
      // A newer app can have longer rounds: their scores are not for this one.
      let all = all.length == mine.length ? all : {...all, scores: mine.scores, length: mine.length}
      Learned.keeps(shelf, ~who=state.who, language, all)
      if language == state.language {
        state.learned = all
      }
    },
    opens: (level, round) =>
      if state.learned.progress->Progress.opens(level, round) {
        starts(level, round, ~meets=true)
      },
    finds: level =>
      if level >= 1 && level <= state.learned.progress.level {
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
