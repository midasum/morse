// The hand of a person: its speed, and how it reads durations.
//
// A message is an array of durations in ms: down, up, down… The decoder looks
// for the speed that explains them best, and starts from the speed that it
// knows. So one long message corrects a wrong first idea, and one strange mark
// does not.

type t = {
  /** The length of a dot, in ms. */
  unit: float,
  /** The silence inside a letter, in dots. A finger on glass is slow to come
   back: it is often more than 1. */
  gap: float,
}

type space = Inside | Letter | Word

let start = {unit: 140., gap: 1.2}

let slowest = 500.
let fastest = 40.

let log = Math.log

/** How far a duration is from the nearest of some lengths, on a scale where
 twice and half are equally far. One strange duration counts for little. */
let far = (duration, unit, lengths) =>
  lengths
  ->Array.map(length => Math.abs(log(duration /. (unit *. length))))
  ->Array.reduce(0.55, (least, distance) => Math.min(least, distance))
  ->(distance => distance *. distance)

/** The unit between `low` and `high` that explains the durations best, with
 `known` as the first idea. `fault` adds the cost of something else. */
let best = (durations, ~lengths, ~known, ~low, ~high, ~fault=_ => 0.) => {
  let cost = unit =>
    durations->Array.reduce(fault(unit) +. Math.pow(log(unit /. known), ~exp=2.), (sum, duration) =>
      sum +. far(duration, unit, lengths)
    )
  let rec tries = (unit, (least, found)) =>
    if unit > high {
      found
    } else {
      let cost = cost(unit)
      tries(unit *. 1.02, cost < least ? (cost, unit) : (least, found))
    }
  tries(low, (cost(known), known))
}

let downs = (marks: array<int>) => marks->Array.filterWithIndex((_, i) => mod(i, 2) == 0)
let ups = (marks: array<int>) => marks->Array.filterWithIndex((_, i) => mod(i, 2) == 1)
let floats = durations => durations->Array.map(ms => Math.max(1., ms->Int.toFloat))

/** The silence inside a letter, in ms. */
let silence = hand => hand.unit *. hand.gap

// The limits are in the middle between two lengths, on the same scale.
let isDash = (hand, ms) => ms->Int.toFloat > hand.unit *. Math.sqrt(3.)

let space = (hand, ms) => {
  let units = ms->Int.toFloat /. silence(hand)
  units > Math.sqrt(21.) ? Word : units > Math.sqrt(3.) ? Letter : Inside
}

/** A letter of a message: its sign, its marks from `from` up to `to_`, not
 included, and if it starts a word. */
type letter = {sign: string, from: int, to_: int, starts: bool}

let letters = (hand, marks): array<letter> => {
  let letters = []
  marks->Array.forEachWithIndex((ms, i) =>
    if mod(i, 2) == 0 {
      let mark = isDash(hand, ms) ? "-" : "."
      let before = i == 0 ? Word : space(hand, marks[i - 1]->Option.getOr(0))
      switch (before, letters->Array.last) {
      | (Inside, Some(last)) =>
        letters->Array.set(
          letters->Array.length - 1,
          {...last, sign: last.sign ++ mark, to_: i + 1},
        )
      | _ => letters->Array.push({sign: mark, from: i, to_: i + 1, starts: before == Word})
      }
    }
  )
  letters
}

/** Eight dots, or more: the person erases the last word. */
let erases = sign => sign->String.length >= 8 && !(sign->String.includes("-"))

/** The hand that explains a message, from the hand that we know. A silence
 that gives signs with no letter is a bad explanation. */
let fit = (hand, marks) => {
  let unit =
    marks->downs->floats->best(~lengths=[1., 3.], ~known=hand.unit, ~low=fastest, ~high=slowest)
  let unknown = silence =>
    letters({unit, gap: silence /. unit}, marks)
    ->Array.filter(({sign}) => Alphabet.letter(sign) == "?" && !erases(sign))
    ->Array.length
    ->Int.toFloat *. 0.5
  let silence =
    marks
    ->ups
    ->floats
    ->best(
      ~lengths=[1., 3., 7.],
      ~known=unit *. hand.gap,
      ~low=unit *. 0.8,
      ~high=unit *. 3.,
      ~fault=unknown,
    )
  {unit, gap: silence /. unit}
}

/** The marks without the words that eight dots erase. */
let rec trim = (hand, marks) => {
  let letters = letters(hand, marks)
  switch letters->Array.findIndexOpt(letter => erases(letter.sign)) {
  | None => marks
  | Some(i) =>
    let rec wordOf = i =>
      switch letters[i] {
      | Some({starts: false}) if i > 0 => wordOf(i - 1)
      | _ => i
      }
    // Alone after a space, the eight dots erase the word before them.
    let word = wordOf(i)
    let word = word == i && i > 0 ? wordOf(i - 1) : word
    let from = letters[word]->Option.mapOr(0, letter => letter.from)
    let to_ = letters[i]->Option.mapOr(0, letter => letter.to_)
    let rest =
      from == 0
        ? marks->Array.slice(~start=to_ + 1)
        : Array.concat(marks->Array.slice(~start=0, ~end=from - 1), marks->Array.slice(~start=to_))
    trim(hand, rest)
  }
}

/** The text of a message, at the speed of its hand. */
let read = (hand, marks) => {
  let hand = fit(hand, marks)
  letters(hand, trim(hand, marks))
  ->Array.mapWithIndex((letter, i) =>
    (letter.starts && i > 0 ? " " : "") ++ Alphabet.letter(letter.sign)
  )
  ->Array.join("")
}

/** The signs of a message, by word: to draw a message that still grows. */
let signs = (hand, marks) => {
  let hand = fit(hand, marks)
  let words = []
  letters(hand, marks)->Array.forEach(({sign, starts}) =>
    switch words->Array.last {
    | Some(word) if !starts => word->Array.push(sign)
    | _ => words->Array.push([sign])
    }
  )
  words
}

let writes = ({unit, gap}) => `${unit->Float.toString} ${gap->Float.toString}`

let reads = text =>
  switch text->String.split(" ")->Array.map(n => n->Float.fromString) {
  | [Some(unit), Some(gap)] if unit >= fastest && unit <= slowest && gap >= 0.8 && gap <= 3. => {
      unit,
      gap,
    }
  | _ => start
  }
