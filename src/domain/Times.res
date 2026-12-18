// The time that the person takes to finish each level, in ms.

/** `spent` is the time of the rounds since round 1. None: a fail, or the app did
 not measure the level from its first round. Only a level with no fail has a
 time. */
type level = {spent: option<int>, best: option<int>}
type t = array<level>

let none: t = Array.make(~length=5, {spent: None, best: None})

let changes = (times: t, level, change) =>
  times->Array.mapWithIndex((time, i) => i == level - 1 ? change(time) : time)

/** The person plays round 1 of a level. */
let starts = (times, level) => times->changes(level, time => {...time, spent: Some(0)})

/** A round ends. */
let adds = (times, level, ms) =>
  times->changes(level, time => {...time, spent: time.spent->Option.map(spent => spent + ms)})

/** One wrong answer: the level has no time until it starts again. */
let fails = (times, level) => times->changes(level, time => {...time, spent: None})

type finished = {time: int, best: bool}

/** The level ends: its time, and if it is the best one. */
let ends = (times: t, level) =>
  switch times[level - 1] {
  | Some({spent: Some(time), best}) =>
    let better = best->Option.mapOr(true, best => time < best)
    (
      times->changes(level, _ => {spent: None, best: better ? Some(time) : best}),
      Some({time, best: better}),
    )
  | _ => (times, None)
  }

let best = (times: t, level) => times[level - 1]->Option.flatMap(time => time.best)

let writes = (times: t) => {
  let text = ms => ms->Option.mapOr("-", ms => ms->Int.toString)
  times->Array.map(({spent, best}) => text(spent) ++ "/" ++ text(best))->Array.join(" ")
}

let digits = /^(-|\d+)\/(-|\d+)$/

let reads = (text): t => {
  let times = text->String.split(" ")
  if (
    times->Array.length == none->Array.length &&
      times->Array.every(time => digits->RegExp.test(time))
  ) {
    times->Array.map(time =>
      switch time->String.split("/") {
      | [spent, best] => {spent: Int.fromString(spent), best: Int.fromString(best)}
      | _ => {spent: None, best: None}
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
