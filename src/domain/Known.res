// The words that the person knows by ear. A new word plays with its signs, and
// after some correct answers it plays without them.

/** The correct answers of each word, up to `enough`. */
type t = dict<int>

let enough = 3
let none = (): t => Dict.make()

let count = (known: t, word) => known->Dict.get(word)->Option.getOr(0)
let knows = (known, word) => count(known, word) >= enough

/** An answer. After a fail, the next good answer makes the word known again. */
let answers = (known: t, word, good): t => {
  let count = count(known, word)
  let next = good ? Math.Int.min(enough, count + 1) : Math.Int.min(enough - 1, count)
  let known = known->Dict.copy
  known->Dict.set(word, next)
  known
}

/** The highest count of each word, from two devices. */
let joins = (a: t, b: t): t => {
  let known = a->Dict.copy
  b->Dict.forEachWithKey((other, word) =>
    known->Dict.set(word, Math.Int.max(count(a, word), other))
  )
  known
}

/** "le:3/je t aime:1" */
let writes = (known: t) =>
  known
  ->Dict.toArray
  ->Array.map(((word, count)) => `${word}:${count->Int.toString}`)
  ->Array.join("/")

let reads = (text): t => {
  let known = none()
  text
  ->String.split("/")
  ->Array.forEach(part =>
    switch part->String.split(":") {
    | [word, count] if word != "" =>
      switch Int.fromString(count) {
      | Some(count) if count >= 0 => known->Dict.set(word, Math.Int.min(enough, count))
      | _ => ()
      }
    | _ => ()
    }
  )
  known
}
