open Tilia

// The ranking of a group: how well each person hears morse. One number for each
// one, the sum of their best scores in the letters game over the levels. The
// device of a person writes their scores in each of their groups.

type line = {
  id: string,
  name: string,
  me: bool,
  score: int,
  /** The best score at each level. None: not played yet. */
  levels: array<option<int>>,
}

type t = {
  /** The lines of a group in a language, the highest score first. */
  lines: (string, Words.language) => array<line>,
}

let make = (~rows: Store.t, ~chat: Chat.t, ~learning: Learning.t): t => {
  let score = (place, author, language) => {
    let id = Row.scoreId(place, author, language)
    rows.place(place)->Array.findMap(row =>
      switch row {
      | Score(score) if score.id == id => Some((score.level, score.points, score.letters))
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
      let letters = learning.learned(learning.language).letters->Learned.writesLetters
      let now = Some((level, points, letters))
      let late =
        chat.talks->Array.filter(talk =>
          talk.group &&
          score(talk.id, rows.me, language) != now &&
          written->Dict.get(Row.scoreId(talk.id, rows.me, language)) != now
        )
      if late != [] {
        late->Array.forEach(talk =>
          written->Dict.set(Row.scoreId(talk.id, rows.me, language), (level, points, letters))
        )
        rows.writes(
          late->Array.map((talk): Row.t => Score({
            id: Row.scoreId(talk.id, rows.me, language),
            place: talk.id,
            author: rows.me,
            language,
            level,
            points,
            letters,
          })),
        )
      }
    }
  })->ignore

  carve(({derived}) => {
    lines: derived(_ =>
      (group, language) => {
        let lines =
          chat.talk(group)
          ->Option.mapOr([], talk => talk.members)
          ->Array.map(({id, name}) => {
            let levels =
              score(group, id, Learning.code(language))
              ->Option.mapOr("", ((_, _, letters)) => letters)
              ->Learned.readsLetters
            {
              id,
              name,
              me: id == rows.me,
              score: levels->Array.reduce(0, (sum, best) => sum + best->Option.getOr(0)),
              levels,
            }
          })
        lines->Array.sort((a, b) =>
          a.score == b.score ? String.localeCompare(a.name, b.name) : Int.compare(b.score, a.score)
        )
        lines
      }
    ),
  })
}
