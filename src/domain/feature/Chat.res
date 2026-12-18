open Tilia

// The dialogs and the groups of a person, and the live sound in the open one.

type person = {id: string, name: string}

type message = {
  id: string,
  author: string,
  name: string,
  mine: bool,
  marks: array<int>,
  /** The gate does not have it yet. */
  waits: bool,
}

type talk = {
  id: string,
  title: string,
  group: bool,
  /** The person made this group, and can add persons. */
  owns: bool,
  members: array<person>,
  messages: array<message>,
  /** The messages that others key now. */
  lives: array<message>,
  /** Another person of the place is connected. */
  live: bool,
  unread: bool,
}

type t = {
  talks: array<talk>,
  /** The persons of my dialogs and my groups, by name. */
  people: array<person>,
  /** The person of a link. None: not me, and not a person that the gate knows. */
  invited: string => option<person>,
  talk: string => option<talk>,
  /** Start a dialog with one person, or a group when there is a title. The
   answer is its id. */
  starts: (array<string>, string) => string,
  adds: (string, array<string>) => unit,
  /** The dialog is on the screen: its live messages sound, and it is read. */
  opens: string => unit,
  closes: unit => unit,
  /** A message that ends: its place, its id and its marks. */
  says: (string, string, array<int>) => unit,
  /** The marks of a message that the person keys now. */
  signals: (string, string, array<int>) => unit,
  mints: unit => string,
}

type heard = {place: string, id: string, author: string, marks: array<int>}

type state = {
  mutable opened: option<string>,
  mutable heard: array<heard>,
  /** The order of the last message that the person read, by place. */
  seen: dict<int>,
}

/** A live message that gets no mark for this time goes away, in ms. */
let forgets = 10000

let make = (
  ~rows: Store.t,
  ~clock: Clock.t,
  ~tone: Tone.t,
  ~shelf: Shelf.t,
  ~mints: unit => string,
): t => {
  let {me} = rows
  let state = tilia({opened: None, heard: [], seen: Dict.make()})
  let hearings: Map.t<string, Hearing.t> = Map.make()
  let ends: Map.t<string, unit => unit> = Map.make()

  let key = place => `seen ${me} ${place}`
  let seen = place =>
    switch state.seen->Dict.get(place) {
    | Some(order) => order
    | None => shelf.reads(key(place))->Option.flatMap(text => Int.fromString(text))->Option.getOr(0)
    }

  let name = id => rows.name(id)->Option.getOr("?")

  let members = place =>
    rows.place(place)->Array.filterMap(row =>
      switch row {
      | Seat({member}) => Some(member)
      | _ => None
      }
    )

  let ordered = place =>
    rows.place(place)
    ->Array.filterMap(row =>
      switch row {
      | Message({id, author, marks, at, order}) => Some((order, at, id, author, marks))
      | _ => None
      }
    )
    // The order of the gate is the same for all. A message that waits is last.
    ->Array.toSorted(((a, atA, _, _, _), (b, atB, _, _, _)) =>
      switch (a, b) {
      | (0, 0) => atA -. atB
      | (0, _) => 1.
      | (_, 0) => -1.
      | _ => Int.compare(a, b)
      }
    )

  let last = place =>
    ordered(place)->Array.reduce(0, (last, (order, _, _, _, _)) => Math.Int.max(last, order))

  let talk = (id): option<talk> =>
    rows.place(id)
    ->Array.findMap(row =>
      switch row {
      | Dialogue(place) => Some((place.group, place.title, place.author))
      | _ => None
      }
    )
    ->Option.map(((group, title, author)) => {
      let members = members(id)
      let others = members->Array.filter(member => member != me)
      let messages = ordered(id)->Array.map(((order, _, id, author, marks)) => {
        id,
        author,
        name: name(author),
        mine: author == me,
        marks,
        waits: order == 0,
      })
      let read = seen(id)
      {
        id,
        group,
        title: group ? title : others[0]->Option.mapOr("", name),
        owns: group && author == me,
        members: members->Array.map(member => {id: member, name: name(member)}),
        messages,
        lives: state.heard
        ->Array.filter(heard =>
          heard.place == id && !(messages->Array.some(message => message.id == heard.id))
        )
        ->Array.map(heard => {
          id: heard.id,
          author: heard.author,
          name: name(heard.author),
          mine: false,
          marks: heard.marks,
          waits: false,
        }),
        live: rows.present(id)->Array.some(other => other != me),
        unread: ordered(id)->Array.some(((order, _, _, author, _)) => author != me && order > read),
      }
    })

  let sees = () =>
    state.opened->Option.forEach(place => {
      let last = last(place)
      if last > seen(place) {
        shelf.keeps(key(place), last->Int.toString)
        state.seen->Dict.set(place, last)
      }
    })

  let drops = id => {
    ends->Map.get(id)->Option.forEach(stops => stops())
    ends->Map.delete(id)->ignore
    hearings->Map.delete(id)->ignore
    state.heard = state.heard->Array.filter(heard => heard.id != id)
  }

  rows.hears(({place, author, message: id, marks: pairs}) => {
    let known = rows.place(place)->Array.some(row => Row.id(row) == id)
    if author != me && !known {
      ends->Map.get(id)->Option.forEach(stops => stops())
      ends->Map.set(id, clock.after(forgets, () => drops(id)))
      let before = state.heard->Array.find(heard => heard.id == id)
      // The message starts with a mark: its first silence is nothing.
      let marks = switch before {
      | Some(before) => Array.concat(before.marks, pairs)
      | None => pairs->Array.slice(~start=1)
      }
      state.heard = Array.concat(
        state.heard->Array.filter(heard => heard.id != id),
        [{place, id, author, marks}],
      )
      if state.opened == Some(place) {
        let voice = members(place)->Array.toSorted(String.compare)->Array.indexOf(author)
        pairs->Array.forEachWithIndex((length, i) =>
          if mod(i, 2) == 1 {
            let hearing = hearings->Map.get(id)->Option.getOr(Hearing.start)
            let silence = pairs[i - 1]->Option.getOr(0)
            let (after, hearing) = Hearing.next(hearing, clock.now(), silence, length)
            hearings->Map.set(id, hearing)
            tone.sounds(voice, after, length)
          }
        )
      }
    }
  })

  // A message that comes in the open dialog is read.
  observe(sees)->ignore

  let seat = (place, member): Row.t => Seat({
    id: Row.seatId(place, member),
    place,
    member,
    author: me,
  })

  carve(({derived}) => {
    talks: derived(_ =>
      rows.places()
      ->Array.filterMap(talk)
      ->Array.toSorted((a, b) => Int.compare(last(b.id), last(a.id)))
    ),
    people: derived(_ =>
      rows.places()
      ->Array.flatMap(members)
      ->Set.fromArray
      ->Set.values
      ->Iterator.toArray
      ->Array.filter(id => id != me)
      ->Array.map((id): person => {id, name: name(id)})
      ->Array.toSorted((a, b) => String.localeCompare(a.name, b.name))
    ),
    invited: derived(_ =>
      id => id == me ? None : rows.name(id)->Option.map((name): person => {id, name})
    ),
    talk: derived(_ => talk),
    starts: (others, title) => {
      let group = title != ""
      let id = group ? `group:${mints()}` : Row.dialogId(me, others[0]->Option.getOr(me))

      // The gate has the place before its seats.
      if !(rows.places()->Array.includes(id)) {
        rows.writes(
          [
            Row.Dialogue({id, group, title, author: me}),
            seat(id, me),
            ...others->Array.map(other => seat(id, other)),
          ],
        )
      }
      id
    },
    adds: (place, others) => rows.writes(others->Array.map(other => seat(place, other))),
    opens: place => {
      state.opened = Some(place)
      sees()
    },
    closes: () => state.opened = None,
    says: (place, id, marks) =>
      rows.writes([
        Row.Message({id, place, author: me, alphabet: "latin", marks, at: clock.now(), order: 0}),
      ]),
    signals: (place, id, marks) => rows.signal(place, id, marks),
    mints,
  })
}
