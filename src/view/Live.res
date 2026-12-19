// What the screens share: the sound, the clock, the hand of the person, the
// settings, the learning game, and the rows of the person.

/** The chat and the ranking need a gate, and only the dev server has one: the
 fake radif. The built app has the learning game only. When the gate is online,
 remove this value and each place that reads it. */
let chats: bool = %raw(`import.meta.env.DEV`)

let clock = LiveClock.make()
let tone = LiveTone.make(~clock)

/** `?as=mary`: this tab is another person, to try two of them on one computer. */
let other: option<string> = %raw(`new URLSearchParams(location.search).get("as") ?? undefined`)

let shelf: Shelf.t = {
  let shelf = LiveShelf.make()
  switch other {
  | None => shelf
  | Some(name) => {
      reads: key => shelf.reads(`as ${name} ${key}`),
      keeps: (key, text) => shelf.keeps(`as ${name} ${key}`, text),
    }
  }
}

let learning = Learning.make(~clock, ~tone, ~random=Math.random, ~shelf)

let hand = ref(shelf.reads("hand")->Option.mapOr(Hand.start, Hand.reads))
let knows = (known: Hand.t) => {
  hand := known
  shelf.keeps("hand", Hand.writes(known))
}

/** When a message ends. */
let ends = ref(
  switch shelf.reads("ends") {
  | Some("button") => Keying.Button
  | Some(ms) => Silence(Int.fromString(ms)->Option.getOr(3000))
  | None => Silence(3000)
  },
)
let setsEnds = value => {
  ends := value
  shelf.keeps(
    "ends",
    switch value {
    | Keying.Button => "button"
    | Silence(ms) => ms->Int.toString
    },
  )
}

// === The person

@module("@tilia/query/indexeddb")
external indexedDb: {"name": string} => TiliaQuery.Store.Kv.t = "make"
@scope("crypto") @val external mints: unit => string = "randomUUID"
@scope("Date") @val external date: unit => float = "now"

type session = {rows: Store.t, chat: Chat.t, ranking: Ranking.t}

/** The link of a person has their id. It has nothing of the address of this
 screen: that can have a key. */
let link = (id): string =>
  %raw(`id => new URL(import.meta.env.BASE_URL, location.origin).href + "#with/" + encodeURIComponent(id)`)(
    id,
  )

let starts = (id, name) => {
  let line = Line.make(LiveLine.opens(~me=id, ~clock))
  let rows = Rows.make(~me=id, ~line, ~kv=indexedDb({"name": `morse ${id}`}), ~now=date)
  let chat = Chat.make(~rows, ~clock, ~tone, ~shelf, ~mints)
  // The game is now the one of this person, with what the device learned before.
  learning.enters(id)
  Home.make(~rows, ~learning)->ignore
  let ranking = Ranking.make(~rows, ~chat, ~learning)
  // The others find the person by this name.
  Tilia.observe(() => {
    let known = rows.name(id) == Some(name)
    if rows.online && !known {
      rows.writes([Author({id, name})])
    }
  })->ignore
  setInterval(rows.tick, 10000)->ignore
  {rows, chat, ranking}
}

type known = {id: string, name: string}
external known: JSON.t => array<known> = "%identity"

/** The persons of this device. Only this device can be them again: the fake
 radif has no sign in. */
let persons = () => shelf.reads("persons")->Option.mapOr([], text => text->JSON.parseOrThrow->known)

let keeps = (id, name) => {
  let others = persons()->Array.filter(person => person.id != id)
  shelf.keeps("persons", JSON.stringifyAny(Array.concat(others, [{id, name}]))->Option.getOr("[]"))
}

let (session, sets) = Tilia.signal(
  switch (shelf.reads("me"), shelf.reads("name")) {
  | (Some(id), Some(name)) if chats && id != "" =>
    keeps(id, name)
    Some(Tilia.readonly(starts(id, name)))
  | _ => None
  },
)

let enters = (id, name) => {
  shelf.keeps("me", id)
  shelf.keeps("name", name)
  keeps(id, name)
  sets(Some(Tilia.readonly(starts(id, name))))
}

/** Another person takes the telephone. The rows of each person stay apart. */
let leaves: unit => unit = () => {
  shelf.keeps("me", "")
  shelf.keeps("name", "")
  %raw(`location.reload()`)
}

/** A key for a screen. It starts with the hand of the last message. */
let useKeying = (~guide="", ~onMarks=_ => (), ~onWrong=() => (), ~onMessage) => {
  let latest = React.useRef((onMarks, onWrong, onMessage))
  latest.current = (onMarks, onWrong, onMessage)
  let (keying, _) = React.useState(() => {
    let keying = ref(None)
    let made = Keying.make(
      ~clock,
      ~tone,
      ~hand=hand.contents,
      ~ends=() => ends.contents,
      ~guide,
      ~onMessage=message => {
        keying.contents->Option.forEach((keying: Keying.t) => knows(keying.hand))
        let (_, _, onMessage) = latest.current
        onMessage(message)
      },
      ~onMarks=marks => {
        let (onMarks, _, _) = latest.current
        onMarks(marks)
      },
      ~onWrong=() => {
        // A fail teaches the speed of the hand too.
        keying.contents->Option.forEach((keying: Keying.t) => knows(keying.hand))
        let (_, onWrong, _) = latest.current
        onWrong()
      },
    )
    keying := Some(made)
    made
  })
  React.useEffect0(() => Some(() => keying.cancels()))
  keying
}
