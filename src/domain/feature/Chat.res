open Tilia

// The dialogs and the groups of a person, and the live sound in the open one.

type person = {id: string, name: string}

type message = {
  id: string,
  author: string,
  name: string,
  mine: bool,
  marks: array<int>,
  /** A drawing has no marks: this names its image, for `sees`. */
  drawing: option<JSON.t>,
  /** The gate does not have it yet. */
  waits: bool,
  /** Another person wrote it, and the person did not listen to it yet. */
  unheard: bool,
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
  /** Another person has the place open too. It is known in the open place only. */
  live: bool,
  /** It has a message that the person did not listen to. */
  unread: bool,
}

/** A drawing of a dialog, for a copy of all of them. */
type drawn = {title: string, name: string, at: float, drawing: JSON.t}

type t = {
  talks: array<talk>,
  /** The persons who can start a dialog with me, by name. */
  people: array<person>,
  talk: string => option<talk>,
  /** Start a dialog with one person, or a group when there is a title. The
   answer is its id. */
  starts: (array<string>, string) => option<string>,
  adds: (string, array<string>) => unit,
  /** The dialog is on the screen: its live messages sound. */
  opens: string => unit,
  /** The person listens to a message: its place and its id. */
  listens: (string, string) => unit,
  closes: unit => unit,
  /** A message that ends: its place, its id and its marks. */
  says: (string, string, array<int>) => unit,
  /** The marks of a message that the person keys now. */
  signals: (string, string, array<int>) => unit,
  /** A new id, for a message in this place. */
  mints: string => string,
  /** A drawing goes, as a message, in this place. False: the device cannot keep
   it, and it does not go. */
  draws: (string, Store.image) => promise<bool>,
  /** The drawings of all the dialogs, sent and received. */
  drawings: unit => array<drawn>,
  /** The image of a drawing. */
  sees: JSON.t => promise<option<Store.image>>,
}

type said = {
  order: float,
  at: float,
  id: string,
  author: string,
  marks: array<int>,
  drawing: option<JSON.t>,
}

type heard = {place: string, id: string, author: string, marks: array<int>}

type state = {
  mutable opened: option<string>,
  mutable heard: array<heard>,
  /** The person listened to each message up to this order, by place. */
  seen: dict<float>,
  /** The messages after it that they listened to, by place. */
  listened: dict<array<string>>,
}

/** A live message that gets no mark for this time goes away, in ms. */
let forgets = 10000

let make = (~rows: Store.t, ~clock: Clock.t, ~tone: Tone.t, ~shelf: Shelf.t): t => {
  let {me} = rows
  let state = tilia({opened: None, heard: [], seen: Dict.make(), listened: Dict.make()})
  let hearings: Map.t<string, Hearing.t> = Map.make()
  let ends: Map.t<string, unit => unit> = Map.make()
  // How many marks of a live message sounded here.
  let sounded: Map.t<string, int> = Map.make()

  let key = place => `seen ${me} ${place}`
  let seen = place =>
    switch state.seen->Dict.get(place) {
    | Some(order) => order
    | None =>
      shelf.reads(key(place))->Option.flatMap(text => Float.fromString(text))->Option.getOr(0.)
    }

  let listenedKey = place => `heard ${me} ${place}`
  let listened = place =>
    switch state.listened->Dict.get(place) {
    | Some(ids) => ids
    | None =>
      shelf.reads(listenedKey(place))
      ->Option.mapOr([], text => text->String.split(" "))
      ->Array.filter(id => id != "")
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
      | Message({id, author, marks, ?drawing, at, order}) =>
        Some({order, at, id, author, marks, drawing})
      | _ => None
      }
    )
    // The order of the gate is the same for all. A message that waits is last.
    // The messages of one push have one time, and then the id says the order.
    ->Array.toSorted((a, b) =>
      switch (a.order, b.order) {
      | (0., 0.) => a.at -. b.at
      | (0., _) => 1.
      | (_, 0.) => -1.
      | (x, y) => x == y ? String.compare(a.id, b.id) : Float.compare(x, y)
      }
    )

  let last = place => ordered(place)->Array.reduce(0., (last, {order}) => Math.max(last, order))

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
      let (read, listened) = (seen(id), listened(id))
      let messages = ordered(id)->Array.map(({order, id, author, marks, drawing}) => {
        id,
        author,
        name: name(author),
        mine: author == me,
        marks,
        drawing,
        waits: order == 0.,
        unheard: author != me && order > read && !(listened->Array.includes(id)),
      })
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
          drawing: None,
          waits: false,
          unheard: false,
        }),
        live: rows.present(id)->Array.some(other => other != me),
        unread: messages->Array.some(message => message.unheard),
      }
    })

  let listens = (place, id) => {
    let ids = listened(place)
    if !(ids->Array.includes(id)) {
      let ids = [...ids, id]
      // The order goes up to the first message that waits for the person, so the
      // list of the ids stays short.
      let read = seen(place)
      let news = ordered(place)->Array.filter(({order}) => order > read)
      let isNew = ({id, author}: said) => author != me && !(ids->Array.includes(id))
      let first = news->Array.findIndex(isNew)
      let done = first == -1 ? news : news->Array.slice(~start=0, ~end=first)
      // Two messages of one push have one order: the two must be done.
      let limit = news[first]->Option.mapOr(infinity, ({order}) => order)
      let upTo =
        done->Array.reduce(read, (upTo, {order}) => order < limit ? Math.max(upTo, order) : upTo)
      let left =
        news->Array.filterMap(({order, id}) =>
          order > upTo && ids->Array.includes(id) ? Some(id) : None
        )
      shelf.keeps(key(place), upTo->Float.toString)
      shelf.keeps(listenedKey(place), left->Array.join(" "))
      batch(() => {
        state.seen->Dict.set(place, upTo)
        state.listened->Dict.set(place, left)
      })
    }
  }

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
            sounded->Map.set(id, sounded->Map.get(id)->Option.getOr(0) + 1)
          }
        )
      }
    }
  })

  // A live message that sounded whole needs no second time.
  observe(() =>
    state.opened->Option.forEach(place =>
      ordered(place)->Array.forEach(
        ({order, id, author, marks}) =>
          if (
            author != me &&
            order > 0. &&
            sounded->Map.get(id) == Some((marks->Array.length + 1) / 2)
          ) {
            sounded->Map.delete(id)->ignore
            listens(place, id)
          },
      )
    )
  )->ignore

  let leaves = ref(() => ())
  let closes = () => {
    leaves.contents()
    leaves := (() => ())
    state.opened = None
  }

  carve(({derived}) => {
    talks: derived(_ =>
      rows.places()
      ->Array.filterMap(talk)
      ->Array.toSorted((a, b) => Float.compare(last(b.id), last(a.id)))
    ),
    people: derived(_ =>
      rows.contacts()
      ->Array.map((id): person => {id, name: name(id)})
      ->Array.toSorted((a, b) => String.localeCompare(a.name, b.name))
    ),
    talk: derived(_ => talk),
    starts: rows.starts,
    adds: rows.adds,
    opens: place => {
      closes()
      state.opened = Some(place)
      leaves := rows.enters(place)
    },
    closes,
    listens,
    says: (place, id, marks) =>
      rows.writes([
        Row.Message({id, place, author: me, alphabet: "latin", marks, at: clock.now(), order: 0.}),
      ]),
    signals: (place, id, marks) => rows.signal(place, id, marks),
    mints: rows.mints,
    draws: async (place, image) => {
      let id = rows.mints(place)
      switch await rows.files(id, image) {
      | None => false
      | Some(drawing) =>
        rows.writes([
          Row.Message({
            id,
            place,
            author: me,
            alphabet: "latin",
            marks: [],
            drawing,
            at: clock.now(),
            order: 0.,
          }),
        ])
        true
      }
    },
    drawings: derived(_ => () =>
      rows.places()->Array.flatMap(place =>
        switch talk(place) {
        | None => []
        | Some({title}) =>
          ordered(place)->Array.filterMap(({order, at, author, drawing}) =>
            drawing->Option.map(drawing => {
              title,
              name: name(author),
              at: order == 0. ? at : order,
              drawing,
            })
          )
        }
      )
    ),
    sees: rows.opens,
  })
}
