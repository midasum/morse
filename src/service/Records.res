// Between the rows of the features and the records of radif. The page and the
// worker use it: no `document` and no `localStorage`.

// The id of radif is sixteen bytes. The features have it as a text that an
// address and a storage can take.
let id = Radif.Keys.hex
let bytes = Radif.Keys.unhex

let int = value => value->Option.mapOr(0, value => value->Float.toInt)
let text = value => value->Option.getOr("")

/** The name of the format of the marks, beside them. */
let marks = "marks"
external numbers: JSON.t => array<int> = "%identity"
external json: array<int> => JSON.t = "%identity"

/** The gate did not save it yet. */
let waits = (entity: Radif.Root.Entity.t) => entity.revision == None

let place = (entity: Radif.Root.Entity.t) => entity.place->Option.mapOr("", id)

// The features keep the name of a file as plain data.
external file: Radif.bytes => JSON.t = "%identity"
external bytesOf: JSON.t => Radif.bytes = "%identity"
external blob: Store.image => RadifDb.Wire.Blobs.blob = "%identity"
external image: RadifDb.Wire.Blobs.blob => Store.image = "%identity"

let message = ({entity, message}: Morse.Message.t): Row.t => {
  let (_, value) = message.marks
  Message({
    id: id(entity.id),
    place: place(entity),
    author: id(entity.author),
    alphabet: message.alphabet,
    marks: numbers(value),
    drawing: ?(message.drawing->Option.map(file)),
    at: entity.updated,
    order: waits(entity) ? 0. : entity.updated,
  })
}

let score = ({entity, score}: Morse.Score.t): Row.t => {
  let (place, author) = (place(entity), id(entity.author))
  Score({
    id: Row.scoreId(place, author, score.language),
    place,
    author,
    language: score.language,
    level: int(score.level),
    points: int(score.points),
    letters: text(score.letters),
  })
}

let progress = ({entity, progress}: Morse.Progress.t): Row.t => {
  let me = id(entity.author)
  Progress({
    id: Row.progressId(me, progress.language),
    place: Row.homeId(me),
    language: progress.language,
    level: int(progress.level),
    round: int(progress.round),
    points: int(progress.points),
    times: text(progress.times),
    scores: text(progress.scores),
    length: int(progress.length),
    known: text(progress.known),
    letters: text(progress.letters),
    revision: int(entity.revision),
  })
}

/** The part of a Progress, from the row of the features. An empty text is no
 value. */
let learned = (row: Row.t): option<Morse.Progress.part> =>
  switch row {
  | Progress({language, level, round, points, times, scores, length, known, letters}) =>
    let some = text => text == "" ? None : Some(text)
    Some({
      language,
      level: Int.toFloat(level),
      round: Int.toFloat(round),
      points: Int.toFloat(points),
      length: Int.toFloat(length),
      times: ?some(times),
      scores: ?some(scores),
      known: ?some(known),
      letters: ?some(letters),
    })
  | _ => None
  }

/** Two devices of a person wrote: the progress takes the best of both. */
let joins = (~local: Morse.Progress.t, ~remote: Morse.Progress.t): Morse.Progress.t =>
  switch learned(Learned.rebases(progress(local), ~onto=progress(remote))) {
  | Some(progress) => {...remote, progress}
  | None => remote
  }

// === The signal

// Radif carries whole numbers only. The id of the message is the first four.
let ints = 4
// `Int.fromString` refuses a number of 32 bits with no sign.
@val external parse: (string, @as(16) _) => float = "parseInt"

let signal = (message, marks: array<int>): array<float> =>
  Array.concat(
    Array.fromInitializer(~length=ints, i =>
      message->String.slice(~start=i * 8, ~end=(i + 1) * 8)->parse
    ),
    marks->Array.map(Int.toFloat),
  )

let signalled = (content: array<float>): (string, array<int>) => (
  content
  ->Array.slice(~start=0, ~end=ints)
  ->Array.map(part => part->Float.toString(~radix=16)->String.padStart(8, "0"))
  ->Array.join(""),
  content->Array.slice(~start=ints)->Array.map(mark => mark->Float.toInt),
)
