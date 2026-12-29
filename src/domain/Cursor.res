// The time of a message is a cursor, not the clock. The cursor is at the end
// of the last good letter: a wrong letter goes away, and a long pause becomes
// short. The length of a mark never changes.

type t = {
  /** The hand before this message. */
  known: Hand.t,
  /** The hand now. */
  hand: Hand.t,
  /** The durations of the hand, without what went away. */
  raw: array<int>,
  /** The durations of the message, with its pauses made short. */
  marks: array<int>,
  /** The text to follow, empty when there is none. */
  guide: string,
  /** The good letters of the text to follow. */
  done: int,
  /** The good marks of the next letter. */
  lit: int,
  /** The marks up to the end of the last good letter. */
  good: int,
  /** The sign of the wrong letter that went away just now. */
  wrong: option<string>,
  errors: int,
}

let make = (hand, guide) => {
  known: hand,
  hand,
  raw: [],
  marks: [],
  guide,
  done: 0,
  lit: 0,
  good: 0,
  wrong: None,
  errors: 0,
}

/** The letters of a text, each with its sign, and if it starts a word. */
let targets = guide =>
  Alphabet.words(guide)->Array.flatMap(word =>
    Alphabet.letters(word)
    ->Array.mapWithIndex((letter, i) => (letter, Alphabet.sign(letter), i == 0))
    ->Array.filter(((_, sign, _)) => sign != "")
  )

/** The text to follow is complete. */
let over = cursor => cursor.guide != "" && cursor.done >= targets(cursor.guide)->Array.length

let ms = length => length->Math.round->Float.toInt
let between = (value, low, high) => Math.max(low, Math.min(high, value))
/** `value`, moved toward `seen`. */
let toward = (value, seen, by) => value +. (seen -. value) *. by

let push = (marks, silence, length) =>
  marks == [] ? [length] : Array.concat(marks, [silence, length])

/** A mark with no text to follow: everything stays, but a long pause. */
let adds = (cursor, silence, length) => {
  let closed = Hand.space(cursor.hand, silence) != Inside
  let raw = (closed ? Hand.trim(cursor.hand, cursor.raw) : cursor.raw)->push(silence, length)
  let hand = Hand.fit(cursor.known, raw)
  let longest = ms(8. *. Hand.silence(hand))
  {
    ...cursor,
    raw,
    marks: raw->Array.mapWithIndex((ms, i) => mod(i, 2) == 1 ? Math.Int.min(ms, longest) : ms),
    hand,
  }
}

/** The place of each silence of a text: in a letter, before a letter, before a
 word. */
let spaces = targets =>
  targets
  ->Array.flatMap(((_, sign, starts)) =>
    Array.fromInitializer(~length=sign->String.length, (i): Hand.space =>
      i > 0 ? Inside : starts ? Word : Letter
    )
  )
  ->Array.slice(~start=1)

/** The marks of a text to follow. The app knows the place of each silence, so
 it gives to each one a length that every reader reads as this place. */
let settles = (hand: Hand.t, targets, raw) => {
  let spaces = spaces(targets)
  let place = i => spaces[i / 2]->Option.getOr(Hand.Inside)
  let silence =
    raw
    ->Array.filterWithIndex((_, i) => mod(i, 2) == 1 && place(i) == Inside)
    ->Hand.floats
    ->Hand.best(
      ~lengths=[1.],
      ~known=hand.unit *. 1.2,
      ~low=hand.unit *. 0.8,
      ~high=hand.unit *. 3.,
    )
  raw->Array.mapWithIndex((duration, i) =>
    if mod(i, 2) == 0 {
      duration
    } else {
      let seen = duration->Int.toFloat
      ms(
        switch place(i) {
        | Inside => Math.min(seen, 1.3 *. silence)
        | Letter => between(seen, 2.7 *. silence, 3.4 *. silence)
        | Word => 7. *. silence
        },
      )
    }
  )
}

/** A mark with a text to follow: it is the next one, or the letter goes away. */
let follows = (cursor, (_, sign, _), silence, length) => {
  let {hand, lit} = cursor
  let expected = sign->String.charAt(lit)
  let mark = Hand.isDash(hand, length) ? "-" : "."
  let dot = length->Int.toFloat /. (expected == "-" ? 3. : 1.)
  let unit = by => between(toward(hand.unit, dot, by), Hand.fastest, Hand.slowest)
  if mark == expected {
    let raw = cursor.raw->push(silence, length)
    let ends = lit + 1 == sign->String.length
    let inside = lit > 0 && Hand.space(hand, silence) == Inside
    let gap = between(silence->Int.toFloat /. hand.unit, 0.8, 3.)
    let hand: Hand.t = {
      unit: unit(0.2),
      gap: inside ? toward(hand.gap, gap, 0.2) : hand.gap,
    }
    {
      ...cursor,
      raw,
      marks: settles(hand, targets(cursor.guide), raw),
      hand,
      done: ends ? cursor.done + 1 : cursor.done,
      lit: ends ? 0 : lit + 1,
      good: ends ? raw->Array.length : cursor.good,
      wrong: None,
    }
  } else {
    // A mark near the limit can be the right mark of a slower or a faster
    // hand: the hand moves a little. A clear mark is an error, and moves
    // nothing.
    let units = length->Int.toFloat /. hand.unit
    let near = expected == "-" ? units > 1.1 : units < 2.9
    {
      ...cursor,
      raw: cursor.raw->Array.slice(~start=0, ~end=cursor.good),
      marks: cursor.marks->Array.slice(~start=0, ~end=cursor.good),
      hand: near ? {...hand, unit: unit(0.3)} : hand,
      lit: 0,
      wrong: Some(sign->String.slice(~start=0, ~end=lit) ++ mark),
      errors: cursor.errors + 1,
    }
  }
}

/** One mark of `length` ms, after `silence` ms. */
let mark = (cursor, silence, length) =>
  switch targets(cursor.guide)[cursor.done] {
  | Some(target) => follows(cursor, target, silence, length)
  | None => cursor.guide == "" ? adds(cursor, silence, length) : cursor
  }

/** The silence before the last mark, as the message has it. */
let lastSilence = cursor => cursor.marks[cursor.marks->Array.length - 2]->Option.getOr(0)

/** The marks of the message, when it ends. */
let close = cursor =>
  cursor.guide == ""
    ? Hand.trim(cursor.hand, cursor.marks)
    : cursor.marks->Array.slice(~start=0, ~end=cursor.good)

let text = cursor =>
  if cursor.guide == "" {
    Hand.read(cursor.known, cursor.marks)
  } else {
    targets(cursor.guide)
    ->Array.slice(~start=0, ~end=cursor.done)
    ->Array.mapWithIndex(((letter, _, starts), i) => (starts && i > 0 ? " " : "") ++ letter)
    ->Array.join("")
  }
