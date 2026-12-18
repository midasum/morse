open Tilia

// The line of one device to the gate. The network can drop at any time: a watch
// goes on from its last stamp, and a push that had no answer says so.

type rows = {rows: array<Row.t>, whole: bool}

type t = {
  online: signal<bool>,
  /** Follow a query: its rows, then each change. The answer stops it. */
  watch: (Ask.t, rows => unit) => unit => unit,
  /** None: no answer came, and the same push can go again. */
  push: (array<Row.t>, option<array<Wire.answer>> => unit) => unit,
  signal: (string, string, array<int>) => unit,
  /** Hear the signals, and who is connected. One listener. */
  hears: (Wire.news => unit) => unit,
}

/** Opens a connection, and opens it again each time it drops. */
type opens = (
  ~receives: Wire.news => unit,
  ~opened: (Wire.call => unit) => unit,
  ~dropped: unit => unit,
) => unit

type followed = {ask: Ask.t, hears: rows => unit, mutable stamp: string}

let make = (opens: opens): t => {
  let (online, sets) = signal(false)
  let send = ref(None)
  let n = ref(0)
  let watches: Map.t<int, followed> = Map.make()
  let pushes: Map.t<int, option<array<Wire.answer>> => unit> = Map.make()
  let listener = ref(_ => ())

  let next = () => {
    n := n.contents + 1
    n.contents
  }
  let sends = call => send.contents->Option.forEach(send => send(call))
  let asks = (n, {ask, stamp}) => sends(Wire.Watch({n, ask, since: stamp}))

  opens(
    ~receives=news =>
      switch news {
      | Rows({n, rows, stamp, whole}) =>
        watches
        ->Map.get(n)
        ->Option.forEach(watch => {
          watch.stamp = stamp
          watch.hears({rows, whole})
        })
      | Pushed({n, answers}) =>
        let answer = pushes->Map.get(n)
        pushes->Map.delete(n)->ignore
        answer->Option.forEach(answer => answer(Some(answers)))
      | Signalled(_) | Present(_) => listener.contents(news)
      },
    ~opened=connection => {
      send := Some(connection)
      watches->Map.forEachWithKey((watch, n) => asks(n, watch))
      sets(true)
    },
    ~dropped=() => {
      send := None
      let lost = pushes->Map.values->Iterator.toArray
      pushes->Map.clear
      sets(false)
      lost->Array.forEach(answer => answer(None))
    },
  )

  {
    online,
    watch: (ask, hears) => {
      let n = next()
      let watch = {ask, hears, stamp: ""}
      watches->Map.set(n, watch)
      asks(n, watch)
      () => {
        watches->Map.delete(n)->ignore
        sends(Unwatch({n: n}))
      }
    },
    push: (rows, answer) =>
      if send.contents == None {
        answer(None)
      } else {
        let n = next()
        pushes->Map.set(n, answer)
        sends(Push({n, writes: rows->Array.map((row): Wire.write => {row: row})}))
      },
    signal: (place, message, marks) => sends(Signal({place, message, marks})),
    hears: hears => listener := hears,
  }
}
