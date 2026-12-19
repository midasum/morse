// The best score of each round, for the five levels.

/** The correct answers, and the time in ms: only a round with no fail has one. */
type best = {correct: int, time: option<int>}
/** By level, then by round. */
type t = array<array<option<best>>>

let none: t = Array.fromInitializer(~length=Progress.levels, _ =>
  Array.make(~length=Rounds.last, None)
)

let best = (scores: t, level, round) =>
  scores[level - 1]->Option.flatMap(rounds => rounds[round - 1]->Option.flatMap(best => best))

/** More correct answers are better, then a shorter time. */
let beats = (score, before) =>
  if score.correct != before.correct {
    score.correct > before.correct
  } else {
    switch (score.time, before.time) {
    | (Some(time), Some(before)) => time < before
    | (Some(_), None) => true
    | (None, _) => false
    }
  }

/** A round ends. */
let adds = (scores: t, level, round, correct, time): t => {
  let score = {correct, time: correct == Rounds.length ? Some(time) : None}
  let better = best(scores, level, round)->Option.mapOr(true, before => score->beats(before))
  !better
    ? scores
    : scores->Array.mapWithIndex((rounds, i) =>
        i != level - 1
          ? rounds
          : rounds->Array.mapWithIndex((best, j) => j == round - 1 ? Some(score) : best)
      )
}

/** The best scores of two devices. */
let joins = (a: t, b: t): t =>
  a->Array.mapWithIndex((rounds, i) =>
    rounds->Array.mapWithIndex((one, j) =>
      switch (one, best(b, i + 1, j + 1)) {
      | (Some(score), Some(before)) => Some(score->beats(before) ? score : before)
      | (Some(_), None) => one
      | (None, other) => other
      }
    )
  )

/** "6:48000 5 - - -/…": the rounds, then the levels. */
let writes = (scores: t) =>
  scores
  ->Array.map(rounds =>
    rounds
    ->Array.map(best =>
      switch best {
      | None => "-"
      | Some({correct, time: None}) => correct->Int.toString
      | Some({correct, time: Some(time)}) => `${correct->Int.toString}:${time->Int.toString}`
      }
    )
    ->Array.join(" ")
  )
  ->Array.join("/")

let score = /^(-|\d+(:\d+)?)$/

let reads = (text): t => {
  let scores = text->String.split("/")->Array.map(rounds => rounds->String.split(" "))
  if (
    scores->Array.length == Progress.levels &&
      scores->Array.every(rounds =>
        rounds->Array.length == Rounds.last && rounds->Array.every(text => score->RegExp.test(text))
      )
  ) {
    scores->Array.map(rounds =>
      rounds->Array.map(text => {
        let parts = text->String.split(":")
        parts[0]
        ->Option.flatMap(correct => Int.fromString(correct))
        ->Option.map(
          correct => {
            correct,
            time: parts[1]->Option.flatMap(time => Int.fromString(time)),
          },
        )
      })
    )
  } else {
    none
  }
}
