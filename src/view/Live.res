// What the screens share: the sound, the clock, the hand of the person, the
// settings, the learning game, and the rows of the person.

let clock = LiveClock.make()
let tone = LiveTone.make(~clock)

let shelf = LiveShelf.make()

let player = Player.make(~clock, ~tone, ~shelf)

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

/** The store of the worker, or the one of the page. The plugin of Vite says it. */
@module("virtual:tilia-query") external shared: Rows.config = "setup"
@val external reloads: unit => unit = "location.reload"
@scope("window") @val external asks: string => bool = "confirm"
@scope("globalThis") @val
external listen: (string, unit => unit) => unit = "addEventListener"

let radif = Setup.radif

type session = {rows: Store.t, chat: Chat.t, ranking: Ranking.t}

/** The address that a link of radif opens. It has nothing of the address of this
 screen: that can have a key. */
let address = (link): string =>
  %raw(`link => new URL(import.meta.env.BASE_URL, location.origin).href + "#with/" + encodeURIComponent(link)`)(
    link,
  )

let starts = signed => {
  let rows = Rows.make(~radif, ~config=shared, ~signed, ~shelf)
  let chat = Chat.make(~rows, ~clock, ~tone, ~shelf)
  // The game is now the one of this person, with what the device learned before.
  learning.enters(rows.me)
  Home.make(~rows, ~learning)->ignore
  let ranking = Ranking.make(~rows, ~chat, ~learning)
  setInterval(rows.tick, 10000)->ignore
  {rows, chat, ranking}
}

let (session, sets) = Tilia.signal((None: option<Tilia.readonly<session>>))

/** The browser did not keep a write, so the next start does not have it. */
let (unkept, setsUnkept) = Tilia.signal(false)
Unkept.hears(() => setsUnkept(true))->ignore

/** How many parts of the screen have work that a reload would lose. */
let (works, setsWorks) = Tilia.signal(0)

/** A part of the screen has such work, while `on`. */
let useWork = on =>
  React.useEffect1(() =>
    if on {
      setsWorks(works.value + 1)
      Some(() => setsWorks(works.value - 1))
    } else {
      None
    }
  , [on])

let update = Update.make(
  ~clock,
  ~rests=() =>
    learning.rests &&
    player.id == None &&
    works.value == 0 &&
    session.value->Option.mapOr(true, ({data: {rows}}) => rows.pending == 0),
  ~reloads,
)
Versions.watches(update.comes)
// A new version of the app has the store now: this page reads nothing new.
listen("tilia-query:replaced", update.comes)

/** The person takes the new version during their work. */
let updates = () =>
  if asks("What you do now is lost. Update?") {
    reloads()
  }

// A page has one person for its life: after a sign-out, it loads again.
Tilia.watch(
  () => radif.state.value,
  state =>
    switch state {
    | SignedIn(signed) | SessionEnded(signed) =>
      if session.value == None {
        sets(Some(Tilia.readonly(starts(signed))))
      }
    | Reload => reloads()
    | Opening | SignedOut | OldFormat => ()
    },
)->ignore

/** The message of the maker. The person can close it until the next opening. */
let (notice, setsNotice) = Tilia.signal(None)
let closed = ref(None)
let looks = async () =>
  switch await Notice.asks() {
  | Ok(news) if news != closed.contents || news == None => setsNotice(news)
  | _ => ()
  }
let closesNotice = () => {
  closed := notice.value
  setsNotice(None)
}
looks()->ignore
Versions.returns(() => looks()->ignore)

/** The person signs out. The rows leave the device. What they learned stays,
 under their own keys. */
let leaves = async () => {
  let pending = session.value->Option.mapOr(0, ({data: {rows}}) => rows.pending)
  let sure =
    pending == 0 ||
      asks(`${pending->Int.toString} changes are not sent yet. If you leave now, they are lost.`)
  if sure {
    switch await radif.signOut() {
    | Ok() => ()
    // Something can still be on the device: it deletes it one more time.
    | Error(_) => (await radif.signOut())->ignore
    }
    reloads()
  }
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
  let (open_, opens) = React.useState(() => false)
  React.useEffect0(() => Some(Tilia.observe(() => opens(_ => keying.open_))))
  useWork(open_)
  keying
}
