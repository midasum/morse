open Tilia

// The ranking of a group. The points come from the learning game of each
// person: the device of the person writes them in each of their groups.

type line = {id: string, name: string, me: bool, level: int, points: int}

type t = {
  /** The lines of a group in a language: the level first, then the points. */
  lines: (string, Words.language) => array<line>,
}

let make = (~rows: Store.t, ~chat: Chat.t, ~learning: Learning.t): t => {
  let score = (place, author, language): option<(int, int)> => {
    let id = Row.scoreId(place, author, language)
    rows.place(place)->Array.findMap(row =>
      switch row {
      | Score(score) if score.id == id => Some((score.level, score.points))
      | _ => None
      }
    )
  }

  // What the device wrote. The store shows a write a little later, and the same
  // score does not go two times.
  let written = Dict.make()

  // Between two rounds only: a round gives points at each answer.
  observe(() => {
    let {level, points} = learning.progress
    let language = Learning.code(learning.language)
    if points > 0 && learning.rests {
      let late =
        chat.talks->Array.filter(talk =>
          talk.group &&
          score(talk.id, rows.me, language) != Some((level, points)) &&
          written->Dict.get(Row.scoreId(talk.id, rows.me, language)) != Some((level, points))
        )
      if late != [] {
        late->Array.forEach(talk =>
          written->Dict.set(Row.scoreId(talk.id, rows.me, language), (level, points))
        )
        rows.writes(
          late->Array.map((talk): Row.t => Score({
            id: Row.scoreId(talk.id, rows.me, language),
            place: talk.id,
            author: rows.me,
            language,
            level,
            points,
          })),
        )
      }
    }
  })->ignore

  carve(({derived}) => {
    lines: derived(_ =>
      (group, language) =>
        chat.talk(group)
        ->Option.mapOr([], talk => talk.members)
        ->Array.map(
          ({id, name}) => {
            let (level, points) = score(group, id, Learning.code(language))->Option.getOr((1, 0))
            {id, name, me: id == rows.me, level, points}
          },
        )
        ->Array.toSorted(
          (a, b) =>
            if a.level != b.level {
              Int.compare(b.level, a.level)
            } else if a.points != b.points {
              Int.compare(b.points, a.points)
            } else {
              String.localeCompare(a.name, b.name)
            },
        )
    ),
  })
}
