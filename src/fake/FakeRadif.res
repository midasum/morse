// A fake radif: the gate in memory, on the proposal of api.md in radif. It
// answers find, watch, follow, push and signal.
//
// A place says who reads: a seat. A field says who writes: the author. The Home of
// a person has no seat: only this person reads and writes in it.

type entry = {row: Row.t, stamp: int}
type saved = {source: string, clock: int, entries: array<entry>}

/** A watch on a place with no seat waits for one. A follow does not: it is lost. */
type watch = {n: int, ask: Ask.t, follows: bool, since: string, mutable open_: bool}
type connection = {
  me: string,
  sends: Wire.news => unit,
  watches: Map.t<int, watch>,
}

type stats = {mutable signals: int, mutable sent: int, mutable largest: int}

type t = {
  /** Names the stamps of this store: another store gives everything again. */
  source: string,
  mutable clock: int,
  entries: Map.t<string, entry>,
  connections: Set.t<connection>,
  stats: stats,
}

type gate = {receives: Wire.call => unit, leaves: unit => unit}

let make = (~kept: option<saved>, ~source): t => {
  source: kept->Option.mapOr(source, kept => kept.source),
  clock: kept->Option.mapOr(0, kept => kept.clock),
  entries: kept
  ->Option.mapOr([], kept => kept.entries)
  ->Array.map(entry => (Row.id(entry.row), entry))
  ->Map.fromArray,
  connections: Set.make(),
  stats: {signals: 0, sent: 0, largest: 0},
}

let saved = (radif: t) => {
  source: radif.source,
  clock: radif.clock,
  entries: radif.entries->Map.values->Iterator.toArray,
}

let held = (radif, id) => radif.entries->Map.get(id)->Option.map(entry => entry.row)

// === Who reads

let sits = (radif, me, place) => radif->held(Row.seatId(place, me)) != None

let reads = (radif, me, ask: Ask.t) =>
  switch ask {
  | Author(_) => true
  | Mine({id}) => id == me
  | Place({id}) => id == Row.homeId(me) || radif->sits(me, id)
  }

// === Who writes

let longest = 5000
let name = 80

/** A changed app can send anything: the types say nothing here. */
let isText: 'a => bool = %raw(`value => typeof value === "string" && value.length > 0 && value.length <= 400`)
let isCount: 'a => bool = %raw(`value => Number.isInteger(value) && value >= 0 && value < 1e9`)
let isList: 'a => bool = %raw(`value => Array.isArray(value)`)
let isFlag: 'a => bool = %raw(`value => typeof value === "boolean"`)
let isNumber: 'a => bool = %raw(`value => Number.isFinite(value)`)
let isRow: 'a => bool = %raw(`value => value !== null && typeof value === "object" && ["Author", "Dialogue", "Seat", "Message", "Score", "Progress"].includes(value.class)`)
let isTitle: 'a => bool = %raw(`value => typeof value === "string" && value.length <= 80`)

/** The 36 words of a language make 300 letters. */
let isKept: 'a => bool = %raw(`value => typeof value === "string" && value.length <= 4000`)

let areMarks = (marks, most) =>
  isList(marks) &&
  marks->Array.length > 0 &&
  marks->Array.length <= most &&
  marks->Array.every(isCount)

let valid = (row: Row.t) =>
  isRow(row) &&
  switch row {
  | Author({id, name}) => isText(id) && isText(name) && isTitle(name)
  | Dialogue({id, group, title, author}) =>
    isText(id) && isFlag(group) && isTitle(title) && isText(author)
  | Seat({id, place, member, author}) =>
    isText(id) && isText(place) && isText(member) && isText(author)
  | Message({id, place, author, alphabet, marks, at}) =>
    isText(id) &&
    isText(place) &&
    isText(author) &&
    isText(alphabet) &&
    areMarks(marks, longest) &&
    isNumber(at)
  | Score({id, place, author, language, level, points}) =>
    isText(id) &&
    isText(place) &&
    isText(author) &&
    isText(language) &&
    isCount(level) &&
    isCount(points)
  | Progress(row) =>
    isText(row.id) &&
    isText(row.place) &&
    isText(row.language) &&
    [row.level, row.round, row.points, row.length, row.revision]->Array.every(isCount) &&
    [row.times, row.scores, row.known, row.letters]->Array.every(isKept)
  }

type verdict =
  /** Save this row. */
  | Lands(Row.t)
  /** The row is there already: the answer is the row of the gate. */
  | Stands(Row.t)
  /** The device did not read this row, the last one. */
  | Moved(Row.t)
  | No(string)

/** The id of a dialog has the person and one other. */
let between = (me, id) =>
  switch Row.pair(id) {
  | Some((a, b)) => a != b && (a == me || b == me)
  | None => false
  }

let judge = (radif, me, row: Row.t): verdict => {
  let before = radif->held(Row.id(row))
  switch (row, before) {
  | (Author({id}), _) => id == me ? Lands(row) : No("A person writes their own name only")
  // A third person can compute the id. The answer is the same if the dialog
  // exists or not.
  | (Dialogue({group, id}), _) if (!group || Row.pair(id) != None) && !between(me, id) =>
    No("A dialog is between the person and one other")
  // The two persons can each start their dialog with no network.
  | (Dialogue({group}), Some(Dialogue(_) as before)) if !group => Stands(before)
  | (Dialogue({author}), Some(Dialogue({author: first}) as before)) =>
    author == me && first == me ? Stands(before) : No("This place exists")
  | (Dialogue({group, id, author}), None) =>
    if author != me {
      No("The author is the person who writes")
    } else if group {
      Row.pair(id) == None && id->String.startsWith("group:")
        ? Lands(row)
        : No("This is not the id of a group")
    } else {
      Lands(row)
    }
  | (Seat({id, place, member, author}), before) =>
    let may = switch (radif->held(place), Row.pair(place)) {
    | (Some(Dialogue({group: false})), Some((a, b))) =>
      (a == me || b == me) && (member == a || member == b)
    | (Some(Dialogue({group: true, author: first})), _) => first == me
    | _ => false
    }
    if !may || author != me || id != Row.seatId(place, member) {
      No("The person cannot give this seat")
    } else {
      before->Option.mapOr(Lands(row), before => Stands(before))
    }
  // An id that another person can compute must not be taken from its owner.
  | (Message({id}), _) if id->String.startsWith(Row.progress) =>
    No("This is not the id of a message")
  | (Message({author, place}), None) =>
    author == me && radif->sits(me, place)
      ? Lands(row)
      : No("The author writes a message, with a seat in the place")
  | (Message({author, marks, place}), Some(Message(first) as before)) =>
    // The same write again: its first answer was lost.
    author == me && first.author == me && first.place == place && first.marks == marks
      ? Stands(before)
      : No("A message never changes")
  | (Score({id, place, author, language}), None | Some(Score(_))) =>
    author == me && id == Row.scoreId(place, author, language) && radif->sits(me, place)
      ? Lands(row)
      : No("The author writes their own score, with a seat in the place")
  | (Progress({id, place, language, revision}), before) =>
    if place != Row.homeId(me) || id != Row.progressId(me, language) {
      No("A person writes in their own Home only")
    } else {
      switch before {
      | Some(Progress({revision: last}) as before) if last != revision => Moved(before)
      | None | Some(Progress(_)) => Lands(row)
      | Some(_) => No("Another row has this id")
      }
    }
  | (_, Some(_)) => No("Another row has this id")
  }
}

// === What changed

let stampOf = (radif, n) => `${radif.source}:${n->Int.toString}`

/** The number of a stamp of this store. */
let since = (radif, text) =>
  switch text->String.split(":") {
  | [source, n] if source == radif.source => Int.fromString(n)
  | _ => None
  }

let answers = (radif, connection, watch) =>
  if radif->reads(connection.me, watch.ask) {
    let from = radif->since(watch.since)
    let rows =
      radif.entries
      ->Map.values
      ->Iterator.toArray
      ->Array.filter(({row, stamp}) =>
        Ask.matches(watch.ask, row) && from->Option.mapOr(true, from => stamp > from)
      )
      ->Array.map(entry => entry.row)
    watch.open_ = true
    connection.sends(
      Rows({
        n: watch.n,
        rows,
        // morse removes no row.
        removed: [],
        stamp: radif->stampOf(radif.clock),
        whole: from == None,
      }),
    )
    if watch.follows {
      connection.sends(Live({n: watch.n}))
    }
  } else if watch.follows {
    connection.watches->Map.delete(watch.n)->ignore
    connection.sends(Lost({n: watch.n}))
  }

/** The persons with an open watch on a place. */
let present = (radif, place) => {
  let watching = connection =>
    connection.watches
    ->Map.values
    ->Iterator.toArray
    ->Array.some(watch => watch.open_ && watch.ask == Place({id: place}))
  let there = radif.connections->Set.values->Iterator.toArray->Array.filter(watching)
  (
    there,
    there->Array.map(connection => connection.me)->Set.fromArray->Set.values->Iterator.toArray,
  )
}

let tells = (radif, place) => {
  let (there, authors) = radif->present(place)
  let authors = authors->Array.toSorted(String.compare)
  there->Array.forEach(connection => connection.sends(Present({place, authors})))
}

let opens = (radif, connection, watch) => {
  radif->answers(connection, watch)
  switch watch.ask {
  | Place({id}) if watch.open_ => radif->tells(id)
  | _ => ()
  }
}

let lands = (radif, row: Row.t) => {
  radif.clock = radif.clock + 1
  let stamp = radif.clock
  let row = switch row {
  | Message(message) => Row.Message({...message, order: stamp})
  | Progress(progress) => Row.Progress({...progress, revision: progress.revision + 1})
  | row => row
  }
  radif.entries->Map.set(Row.id(row), {row, stamp})
  radif.connections->Set.forEach(connection =>
    connection.watches->Map.forEach(watch =>
      if watch.open_ {
        if Ask.matches(watch.ask, row) {
          connection.sends(
            Rows({
              n: watch.n,
              rows: [row],
              removed: [],
              stamp: radif->stampOf(stamp),
              whole: false,
            }),
          )
        }
      } else {
        // A new seat opens the place to the watch that waits.
        radif->opens(connection, watch)
      }
    )
  )
  row
}

let pushes = (radif, me, row: Row.t): Wire.answer =>
  if !valid(row) {
    let id = isRow(row) && isText(Row.id(row)) ? Row.id(row) : ""
    Invalid({id, message: "The row has no meaning"})
  } else {
    switch radif->judge(me, row) {
    | Lands(row) => Saved({row: radif->lands(row)})
    | Stands(row) => Saved({row: row})
    | Moved(row) => Conflict({row: row})
    | No(message) => Refused({id: Row.id(row), message})
    }
  }

/** The most marks and silences in one signal. A letter has 12. */
let signalled = 64

let signals = (radif, connection, place, message, marks) => {
  let (there, _) = radif->present(place)
  if (
    isText(place) &&
    isText(message) &&
    areMarks(marks, signalled) &&
    there->Array.includes(connection) &&
    radif->sits(connection.me, place)
  ) {
    let {stats} = radif
    stats.signals = stats.signals + 1
    stats.largest = Math.Int.max(stats.largest, marks->Array.length)
    there
    ->Array.filter(other => other.me != connection.me)
    ->Array.forEach(other => {
      stats.sent = stats.sent + 1
      other.sends(Signalled({place, author: connection.me, message, marks}))
    })
  }
}

let connects = (radif, ~me, ~sends): gate => {
  let connection = {me, sends, watches: Map.make()}
  radif.connections->Set.add(connection)
  let closes = watch => {
    connection.watches->Map.delete(watch.n)->ignore
    switch watch.ask {
    | Place({id}) if watch.open_ => radif->tells(id)
    | _ => ()
    }
  }
  let starts = watch => {
    connection.watches->Map.set(watch.n, watch)
    radif->opens(connection, watch)
  }
  {
    receives: call =>
      switch call {
      | Find({n, ask}) =>
        let found = ref([])
        radif->answers(
          {
            ...connection,
            sends: news =>
              switch news {
              | Rows({rows}) => found := rows
              | _ => ()
              },
          },
          {n, ask, follows: false, since: "", open_: false},
        )
        sends(
          Rows({
            n,
            rows: found.contents,
            removed: [],
            stamp: radif->stampOf(radif.clock),
            whole: true,
          }),
        )
      | Watch({n, ask, since}) => starts({n, ask, follows: false, since, open_: false})
      | Follow({n, place, since}) =>
        starts({n, ask: Place({id: place}), follows: true, since, open_: false})
      | Unwatch({n}) => connection.watches->Map.get(n)->Option.forEach(closes)
      | Push({n, writes}) =>
        sends(Pushed({n, answers: writes->Array.map(({row}) => radif->pushes(me, row))}))
      | Signal({place, message, marks}) => radif->signals(connection, place, message, marks)
      },
    leaves: () => {
      radif.connections->Set.delete(connection)->ignore
      connection.watches->Map.values->Iterator.toArray->Array.forEach(closes)
    },
  }
}
