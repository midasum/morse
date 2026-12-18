// The international morse code of the Latin letters.

type mark = Dot | Dash

let signs = Dict.fromArray([
  ("a", ".-"),
  ("b", "-..."),
  ("c", "-.-."),
  ("d", "-.."),
  ("e", "."),
  ("f", "..-."),
  ("g", "--."),
  ("h", "...."),
  ("i", ".."),
  ("j", ".---"),
  ("k", "-.-"),
  ("l", ".-.."),
  ("m", "--"),
  ("n", "-."),
  ("o", "---"),
  ("p", ".--."),
  ("q", "--.-"),
  ("r", ".-."),
  ("s", "..."),
  ("t", "-"),
  ("u", "..-"),
  ("v", "...-"),
  ("w", ".--"),
  ("x", "-..-"),
  ("y", "-.--"),
  ("z", "--.."),
])

/** The sign of a letter: "a" is ".-". Empty for a letter with no sign. */
let sign = letter => signs->Dict.get(letter->String.toLowerCase)->Option.getOr("")

let byLetter = signs->Dict.toArray->Array.map(((letter, sign)) => (sign, letter))->Dict.fromArray

/** The letter of a sign, "?" when no letter has it. */
let letter = sign => byLetter->Dict.get(sign)->Option.getOr("?")

let marks = (sign): array<mark> =>
  sign->String.split("")->Array.map(mark => mark == "-" ? Dash : Dot)

let letters = word => word->String.split("")

let words = text => text->String.split(" ")->Array.filter(word => word != "")

/** The exact durations of a text, in ms: down, up, down… A dash is 3 dots.
 The silence is 1 dot in a letter, 3 between two letters, 7 between two words. */
let timing = (text, unit): array<int> => {
  let durations = []
  words(text)->Array.forEachWithIndex((word, i) =>
    letters(word)->Array.forEachWithIndex((letter, j) =>
      marks(sign(letter))->Array.forEachWithIndex(
        (mark, k) => {
          if durations->Array.length > 0 {
            durations->Array.push(unit * (k > 0 ? 1 : j > 0 ? 3 : i > 0 ? 7 : 1))
          }
          durations->Array.push(mark == Dash ? unit * 3 : unit)
        },
      )
    )
  )
  durations
}
