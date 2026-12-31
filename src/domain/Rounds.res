// The five rounds of a level, the questions of a round, and the points.
//
// 1 hear and see the signs, choose. 2 hear, choose. 3 see the word and its
// signs, key. 4 hear, key. 5 see the word, key.

let last = 5
let length = 6
/** The correct answers that pass a round. */
let enough = 5

/** The name of each round, and what the person does. */
let names = [
  ("Hear and see", "choose the word"),
  ("Hear", "choose the word"),
  ("See the signs", "key the word"),
  ("Repeat", "hear it, then key it"),
  ("From memory", "see the word, then key it"),
]

let hears = round => round == 1 || round == 2 || round == 4
/** The signs show: always in round 3, and for a new word when it plays. */
let signs = (round, ~known) => round == 3 || (hears(round) && !known)
let keys = round => round >= 3

/** The same values in another order. `random` gives a number from 0 to 1. */
let shuffle = (values, random) => {
  let values = values->Array.map(value => (random(), value))
  // Not `toSorted`: a telephone before iOS 16 does not have it.
  values->Array.sort(((a, _), (b, _)) => a -. b)
  values->Array.map(((_, value)) => value)
}

/** The words of the questions: no word comes again before all the others. */
let questions = (words, random): array<string> => {
  let questions = []
  while questions->Array.length < length {
    let next = shuffle(words, random)
    // The first word of a new turn is not the last one of the turn before.
    let next = switch (questions->Array.last, next[0]) {
    | (Some(before), Some(first)) if before == first =>
      Array.concat(next->Array.slice(~start=1), [first])
    | _ => next
    }
    questions->Array.pushMany(next)
  }
  questions->Array.slice(~start=0, ~end=length)
}

/** A wrong word takes the place of a question that comes later. */
let again = (questions: array<string>, at) => {
  let later = Math.Int.min(at + 2, questions->Array.length - 1)
  questions->Array.mapWithIndex((word, i) => i == later ? questions[at]->Option.getOr(word) : word)
}

/** Four words to choose from, with the right one. */
let choices = (words, word, random) =>
  words
  ->Array.filter(other => other != word)
  ->shuffle(random)
  ->Array.slice(~start=0, ~end=3)
  ->Array.concat([word])
  ->shuffle(random)

let points = (~signs, rhythm) => (signs ? 5 : 10) + rhythm

/** The rhythm, from 0 to 5: how near the marks are to a dot and to 3 dots, at
 the speed of the person. */
let rhythm = (word, marks) => {
  let exact = Alphabet.timing(word, 1)->Hand.downs
  let units =
    marks
    ->Hand.downs
    ->Array.mapWithIndex((ms, i) =>
      Math.log(Math.max(1., ms->Int.toFloat) /. exact[i]->Option.getOr(1)->Int.toFloat)
    )
  let mean = values =>
    values->Array.reduce(0., (sum, value) => sum +. value) /.
      Math.max(1., values->Array.length->Int.toFloat)
  let middle = mean(units)
  let away = units->Array.map(unit => Math.abs(unit -. middle))->mean
  Math.max(0., 5. *. (1. -. away /. 0.4))->Math.round->Float.toInt
}
