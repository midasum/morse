// The grid of the letters game: twelve places, and a letter never moves. The
// vowels have a place each. The consonants share six places, from a to z, so
// the grid has one letter of each group at most.

let places = ["a", "e", "i", "o", "u", "y", "bcd", "fgh", "jkl", "mnpq", "rst", "vwxz"]

let place = letter => places->Array.findIndex(group => group->String.includes(letter))

/** The different letters of some words. */
let letters = words =>
  words
  ->Array.flatMap(word => Morse.letters(word))
  ->Array.filter(letter => Morse.sign(letter) != "")
  ->Set.fromArray
  ->Set.values
  ->Iterator.toArray

let one = (letters, random) => Rounds.shuffle(letters, random)[0]

/** The grid with one more letter, in a free place. When no place is free, a new
 letter takes the place of another one. */
let adds = (grid, letters, random) => {
  let used = grid->Array.map(place)
  let others = letters->Array.filter(letter => !(grid->Array.includes(letter)))
  let free = others->Array.filter(letter => !(used->Array.includes(place(letter))))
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

/** The letter of each place, for the screen. */
let shown = grid =>
  places->Array.mapWithIndex((_, i) => grid->Array.find(letter => place(letter) == i))
