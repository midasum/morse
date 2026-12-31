// The grid of the letters game: twelve places, and a letter never moves. The
// vowels have a place each. The consonants share six places, from a to z, so
// the grid has one letter of each group at most.

let places = ["a", "e", "i", "o", "u", "y", "bcd", "fgh", "jkl", "mnpq", "rst", "vwxz"]

let place = letter => places->Array.findIndex(group => group->String.includes(letter))

/** The different letters of some words. */
let letters = words =>
  words
  ->Array.flatMap(word => Alphabet.letters(word))
  ->Array.filter(letter => Alphabet.sign(letter) != "")
  ->Set.fromArray
  ->Set.values
  ->Array.fromIterator

let one = (letters, random) => Rounds.shuffle(letters, random)[0]

/** The letters that have a free place in the grid. */
let free = (grid, letters) => {
  let used = grid->Array.map(place)
  letters->Array.filter(letter => !(used->Array.includes(place(letter))))
}

/** The grid with one more letter, in a free place. When no place is free, a new
 letter takes the place of another one. */
let adds = (grid, letters, random) => {
  let others = letters->Array.filter(letter => !(grid->Array.includes(letter)))
  let free = free(grid, letters)
  switch one(free == [] ? others : free, random) {
  | None => grid
  | Some(letter) =>
    grid->Array.filter(other => place(other) != place(letter))->Array.concat([letter])
  }
}

/** The letters of a first grid. */
let first = 3

let start = (letters, random) =>
  Array.fromInitializer(~length=first, i => i)->Array.reduce([], (grid, _) =>
    grid->adds(letters, random)
  )

/** A word that the grid can show: two of its letters never share a place. */
let fits = word => {
  let letters = letters([word])
  word->String.length > 1 &&
    letters->Array.map(place)->Set.fromArray->Set.size == letters->Array.length
}

/** The letters of a word, with `extra` letters that are not in it. */
let around = (word, letters, ~extra, random) =>
  Array.fromInitializer(~length=extra, i => i)->Array.reduce(
    Alphabet.letters(word)->Set.fromArray->Set.values->Array.fromIterator,
    (grid, _) =>
      switch one(free(grid, letters), random) {
      | Some(letter) => Array.concat(grid, [letter])
      | None => grid
      },
  )

/** The letter of each place, for the screen. */
let shown = grid =>
  places->Array.mapWithIndex((_, i) => grid->Array.find(letter => place(letter) == i))
