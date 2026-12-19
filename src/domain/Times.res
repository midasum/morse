// The time that the person takes to finish each level, in ms.

/** The rounds of a level in order, from round 1, with no fail: their time, and
 how many they are. */
type run = {spent: int, rounds: int}
/** No run: a fail, or the app did not measure the level from its first round.
 Only a level with no fail has a time. */
type level = {run: option<run>, best: option<int>}
type t = array<level>

let none: t = Array.make(~length=5, {run: None, best: None})

let changes = (times: t, level, change) =>
  times->Array.mapWithIndex((time, i) => i == level - 1 ? change(time) : time)

/** The round that comes next in the run. To redo another round changes nothing. */
let counts = (time, round) =>
  switch time.run {
  | Some({rounds}) => round == rounds + 1
  | None => false
  }

/** The person plays a round. Round 1 starts a run when there is none, or when
 the level is already `finished`. */
let starts = (times, level, round, ~finished) =>
  times->changes(level, time =>
    round == 1 && (finished || time.run == None)
      ? {...time, run: Some({spent: 0, rounds: 0})}
      : time
  )

/** A round ends. */
let adds = (times, level, round, ms) =>
  times->changes(level, time =>
    time->counts(round)
      ? {...time, run: time.run->Option.map(({spent}) => {spent: spent + ms, rounds: round})}
      : time
  )

/** One wrong answer: the level has no time until it starts again. */
let fails = (times, level, round) =>
  times->changes(level, time => time->counts(round) ? {...time, run: None} : time)

type finished = {time: int, best: bool}

/** The level ends with its last round: its time, and if it is the best one. */
let ends = (times: t, level) =>
  switch times[level - 1] {
  | Some({run: Some({spent: time, rounds}), best}) if rounds == Rounds.last =>
    let better = best->Option.mapOr(true, best => time < best)
    (
      times->changes(level, _ => {run: None, best: better ? Some(time) : best}),
      Some({time, best: better}),
    )
  | _ => (times, None)
  }

let best = (times: t, level) => times[level - 1]->Option.flatMap(time => time.best)

/** The best times of two devices. A run stays on its device: the first one. */
let joins = (a: t, b: t): t =>
  a->Array.mapWithIndex((one, i) =>
    switch b[i] {
    | None => one
    | Some(other) => {
        run: one.run == None ? other.run : one.run,
        best: switch (one.best, other.best) {
        | (Some(a), Some(b)) => Some(Math.Int.min(a, b))
        | (Some(_), None) => one.best
        | (None, best) => best
        },
      }
    }
  )

/** For each level "spent:rounds/best". */
let writes = (times: t) =>
  times
  ->Array.map(({run, best}) =>
    run->Option.mapOr("-", ({spent, rounds}) => `${spent->Int.toString}:${rounds->Int.toString}`) ++
    "/" ++
    best->Option.mapOr("-", ms => ms->Int.toString)
  )
  ->Array.join(" ")

// The first version had no rounds in its run: its best times stay.
let digits = /^(-|\d+(:\d)?)\/(-|\d+)$/

let reads = (text): t => {
  let times = text->String.split(" ")
  if (
    times->Array.length == none->Array.length &&
      times->Array.every(time => digits->RegExp.test(time))
  ) {
    times->Array.map(time =>
      switch time->String.split("/") {
      | [run, best] => {
          run: switch run->String.split(":")->Array.map(n => Int.fromString(n)) {
          | [Some(spent), Some(rounds)] => Some({spent, rounds})
          | _ => None
          },
          best: Int.fromString(best),
        }
      | _ => {run: None, best: None}
      }
    )
  } else {
    none
  }
}

/** Minutes and seconds: "4:12". */
let text = ms => {
  let seconds = ms / 1000
  `${(seconds / 60)->Int.toString}:${mod(seconds, 60)->Int.toString->String.padStart(2, "0")}`
}
