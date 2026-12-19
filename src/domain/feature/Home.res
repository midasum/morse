open Tilia

// The progress of the person in their Home. The device reads the Home, joins it
// with its own progress, and writes the result. It can do this again at any time:
// the result is the same, and nobody goes back.

let make = (~rows: Store.t, ~learning: Learning.t) => {
  let me = rows.me
  // What the device took from the Home, and what it wrote, for each language.
  let taken = Dict.make()
  let written = Dict.make()
  let text = (learned, language) =>
    learned->Learned.row(~me, ~language, ~revision=0)->Row.json->JSON.stringify

  let sends = (home, language) => {
    let code = Learned.code(language)
    let before = home->Array.find(row => Row.id(row) == Row.progressId(me, code))
    let there = before->Option.flatMap(Learned.fromRow)
    let was = there->Option.map(there => there->text(code))

    // One time for each change. A word that the person fails now is not known
    // any more, and the same row must not make it known again.
    switch there {
    | Some(there) if taken->Dict.get(code) != was =>
      learning.takes(language, there)
      was->Option.forEach(was => taken->Dict.set(code, was))
    | _ => ()
    }

    let mine = learning.learned(language)
    let all = there->Option.mapOr(mine, there => Learned.joins(there, mine))
    let next = all->text(code)
    let nothing = Learned.none->text(code)

    // The same text does not go two times: a gate that refuses it would get it
    // for ever.
    if next != was->Option.getOr(nothing) && written->Dict.get(code) != Some(next) {
      let revision = switch before {
      | Some(Progress({revision})) => revision
      | _ => 0
      }
      taken->Dict.set(code, next)
      written->Dict.set(code, next)
      rows.writes([all->Learned.row(~me, ~language=code, ~revision)])
    }
  }

  // Between two rounds only, and after the device really read the Home: with no
  // answer of the gate, an empty Home and an unknown one look the same.
  observe(() =>
    if learning.who == me && learning.rests {
      rows.home()->Option.forEach(home =>
        Learned.languages->Array.forEach(language => sends(home, language))
      )
    }
  )
}
