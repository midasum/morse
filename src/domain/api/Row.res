// The rows of morse. Each row is in one place, and the place says who reads.

@tag("class")
type t =
  /** The public name of a person. */
  | Author({id: string, name: string})
  /** A place: the dialog of two persons, or a group. */
  | Dialogue({id: string, group: bool, title: string, author: string})
  | Seat({id: string, place: string, member: string, author: string})
  /** `marks` are the durations of the hand. `at` is the time of the device. The
   gate gives `order`: 0 until then. Its author writes a message one time. */
  | Message({
      id: string,
      place: string,
      author: string,
      alphabet: string,
      marks: array<int>,
      at: float,
      order: int,
    })
  | Score({id: string, place: string, author: string, language: string, level: int, points: int})
  /** What the person learned in a language. The texts are the ones that a device
   keeps. `length` is the questions in a round, for the scores. `revision` is the
   one that the device read: the gate takes no write on an older one, and gives
   the next one. */
  | Progress({
      id: string,
      place: string,
      language: string,
      level: int,
      round: int,
      points: int,
      times: string,
      scores: string,
      length: int,
      known: string,
      letters: string,
      revision: int,
    })

let id = row =>
  switch row {
  | Author({id}) | Dialogue({id}) | Seat({id}) | Message({id}) | Score({id}) | Progress({id}) => id
  }

/** A name is in no place: a person asks it by its id. */
let nowhere = ""

let place = row =>
  switch row {
  | Author(_) => nowhere
  | Dialogue({id}) => id
  | Seat({place}) | Message({place}) | Score({place}) | Progress({place}) => place
  }

// An id that comes from its content: two devices with no network make the same
// row, and not two.

let dialogId = (a, b) => `dialog:${[a, b]->Array.toSorted(String.compare)->Array.join(":")}`
/** The two persons of a dialog, from its id. */
let pair = id =>
  switch id->String.split(":") {
  | ["dialog", a, b] if a != "" && b != "" && id == dialogId(a, b) => Some((a, b))
  | _ => None
  }
let seatId = (place, member) => `seat:${place}:${member}`
let scoreId = (place, author, language) => `score:${place}:${author}:${language}`

// The Home is the place of one person, with no seat: nobody else enters it.
let home = "home:"
let homeId = me => home ++ me
let owner = homeId => homeId->String.slice(~start=home->String.length)
let progress = "progress:"
let progressId = (me, language) => `${progress}${me}:${language}`

/** A copy, as plain data. A row that a screen reads is a live value. */
external json: t => JSON.t = "%identity"
external row: JSON.t => t = "%identity"
let copy = value => value->json->JSON.stringify->JSON.parseOrThrow->row
