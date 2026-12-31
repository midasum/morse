open Tilia

// The rows of a person, from radif. The features know `Store` only: here are the
// queries, the ids and the classes of radif.

type store = TiliaQuery.Store.t<Radif.record>
type config = TiliaQuery.config<Radif.ask, Radif.record, store>

module Author = RadifStore.Author
module Contact = RadifStore.Contact
module Domain = RadifStore.Domain
module Membership = RadifStore.Membership
module Personal = RadifStore.Personal

/** The messages of a place that the device asks. A kept place has them all. */
let lasts = 1000

type there = Dialog(Morse.Dialogue.t) | Group(Morse.Group.t)

let make = (
  ~radif: RadifTilia.t,
  ~config: config,
  ~signed: RadifTilia.signed,
  ~shelf: Shelf.t,
): Store.t => {
  let {context, home, book} = signed
  let (id, bytes) = (Records.id, Records.bytes)
  let me = id(context.author)
  let listener = ref(_ => ())
  // The store knows if it reaches the gate, also from its worker.
  let online = ref(None)
  let (query, kept) = TiliaQuery.make({
    ...config,
    store: (schema, binding) => {
      let (source, store) = config.store(schema, binding)
      online := Some(source.online)
      (source, store)
    },
  })
  let online = () => online.contents->Option.mapOr(false, online => online.value)

  let all = plan =>
    switch radif.load(query, plan) {
    | Loaded({data}) => data
    | NotSet | Loading | NoData(_) => []
    }
  let one = plan =>
    switch radif.load(query, plan) {
    | Loaded({data}) => Some(data)
    | NotSet | Loading | NoData(_) => None
    }
  open Radif.Query

  // === The places

  let seats = () =>
    switch radif.seats(query) {
    | Loaded({data}) => data
    | NotSet | Loading | NoData(_) => []
    }
  let domain = () => seats()->Array.findMap(({place}) => Domain.from(place))

  // The gate says the places of the person. The ones made with no network are not
  // there yet, so the device remembers them.
  let key = `made ${me}`
  let (made, setMade) = signal(
    shelf.reads(key)
    ->Option.mapOr([], text => text->String.split(" "))
    ->Array.filter(id => id != ""),
  )
  // The store can be in a worker, and answers a little later: a message can come
  // before the answer.
  let fresh: Map.t<string, there> = Map.make()
  let remembers = ids => {
    shelf.keeps(key, ids->Array.join(" "))
    setMade(ids)
  }

  let there = record =>
    switch Morse.Dialogue.from(record) {
    | Some(dialogue) => Some(Dialog(dialogue))
    | None => Morse.Group.from(record)->Option.map(group => Group(group))
    }
  let seated = () =>
    seats()->Array.filterMap(({place}) =>
      there(place)->Option.map(there => (id(Radif.recordId(place)), there))
    )
  let opened = () => {
    let seated = seated()
    let news =
      made.value
      ->Array.filter(id => !(seated->Array.some(((other, _)) => other == id)))
      ->Array.filterMap(id => {
        let here = [bytes(id)]
        switch (one(Morse.Dialogue.one->ids(here)), one(Morse.Group.one->ids(here))) {
        | (Some(dialogue), _) => Some((id, Dialog(dialogue)))
        | (None, Some(group)) => Some((id, Group(group)))
        | (None, None) => fresh->Map.get(id)->Option.map(there => (id, there))
        }
      })
    Array.concat(seated, news)
  }
  let find = place => opened()->Array.findMap(((id, there)) => id == place ? Some(there) : None)
  let recordOf = there =>
    switch there {
    | Dialog(dialogue) => dialogue->Morse.Dialogue.record
    | Group(group) => group->Morse.Group.record
    }

  let seat = (place, member): Row.t => Seat({id: `${place} ${member}`, place, member, author: me})

  let messages = place =>
    all(Morse.Message.all->whose(Morse.Message.place)->last(lasts)->at(bytes(place)))
  let scores = place => all(Morse.Score.all->whose(Morse.Score.place)->at(bytes(place)))

  let place = place =>
    switch find(place) {
    | None => []
    | Some(there) =>
      let messages = messages(place)->Array.map(Records.message)
      switch there {
      | Dialog({entity, dialogue: {persons}}) =>
        [
          Row.Dialogue({id: place, group: false, title: "", author: id(entity.author)}),
          ...persons->Array.map(person => seat(place, id(person))),
          ...messages,
        ]
      | Group({entity, titled}) =>
        let scores = scores(place)->Array.map(Records.score)
        let members =
          all(Membership.all->whose(Membership.place)->at(bytes(place)))->Array.filterMap(({
            membership,
          }) => membership.state == Some("active") ? membership.member->Option.map(id) : None)
        [
          Row.Dialogue({id: place, group: true, title: titled.title, author: id(entity.author)}),
          ...Set.fromArray(members)
          ->Set.values
          ->Array.fromIterator
          ->Array.map(member => seat(place, member)),
          ...messages,
          ...scores,
        ]
      }
    }

  // === The persons

  let author = person => one(Author.one->ids([bytes(person)]))
  let name = person =>
    author(person)->Option.flatMap(({?author}) => author)->Option.flatMap(({?title}) => title)
  let unnamed = () =>
    switch radif.load(query, Author.one->ids([context.author])) {
    | Loaded({claim: Fresh, data: {?author}}) =>
      author->Option.flatMap(({?title}) => title)->Option.getOr("") == ""
    | _ => false
    }
  let contacts = () =>
    all(Contact.all->whose(Contact.place)->at(book))->Array.filterMap(({?contact}) =>
      switch contact {
      | Some({author, trust: "trusted"}) => Some(id(author))
      | _ => None
      }
    )

  // === The Home

  let homeRow = () => one(Personal.one->ids([home]))
  let starting = (under, language) =>
    Morse.Progress.make(context, ~under=under->Personal.record, ~progress={language: language})
  let learned = () =>
    switch homeRow() {
    | None => None
    | Some(under) =>
      let rows =
        Learned.languages->Array.map(language => starting(under, Learned.code(language)).entity.id)
      switch radif.load(query, Morse.Progress.all->ids(rows)) {
      | Loaded({claim: Fresh, data}) => Some(data)
      | _ => None
      }
    }

  // === What the person writes

  let record = (row: Row.t): option<Radif.record> =>
    switch row {
    | Message({id, place, alphabet, marks, ?drawing}) =>
      find(place)->Option.map(there => {
        let message = Morse.Message.make(
          context,
          ~under=recordOf(there),
          ~message={
            alphabet,
            marks: (Records.marks, Records.json(marks)),
            drawing: ?(drawing->Option.map(Records.bytesOf)),
          },
        )
        // The live signals already have the id.
        {...message, entity: {...message.entity, id: bytes(id)}}->Morse.Message.record
      })
    | Score({place, language, level, points, letters}) =>
      let score: Morse.Score.part = {
        language,
        level: Int.toFloat(level),
        points: Int.toFloat(points),
        letters,
      }
      let before =
        scores(place)->Array.find(({entity, score}) =>
          entity.author == context.author && score.language == language
        )
      switch before {
      | Some(before) => Some({...before, score}->Morse.Score.record)
      | None =>
        find(place)->Option.map(there =>
          Morse.Score.make(context, ~under=recordOf(there), ~score)->Morse.Score.record
        )
      }
    | Progress({language}) =>
      switch (Records.learned(row), homeRow()) {
      | (Some(progress), Some(under)) =>
        let before =
          learned()
          ->Option.getOr([])
          ->Array.find(before => before.progress.language == language)
          ->Option.getOr(starting(under, language))
        Some({...before, progress}->Morse.Progress.record)
      | _ => None
      }
    | Author({name}) =>
      author(me)->Option.map(row => {...row, author: {title: name}}->Author.record)
    | Dialogue(_) | Seat(_) => None
    }

  let sits = (under, member, level) =>
    Membership.make(
      context,
      ~under=under->Morse.Group.record,
      ~membership={member: bytes(member), level, state: "active"},
    )->Membership.record

  // === What the device keeps

  // It keeps each place of the person, with or without a screen on it. A place
  // that the gate takes away is not asked again.
  let asked = Set.make()
  let keeps = place =>
    // The gate does not know a place whose write waits, and would say "not found".
    if kept.status.pending == 0 && !(asked->Set.has(place)) {
      asked->Set.add(place)
      radif.keep(kept, place)
    }
  let stops = observe(() => {
    let seated = seated()
    if radif.kept(kept) != None {
      [home, ...seated->Array.map(((place, _)) => bytes(place))]->Array.forEach(keeps)
    }
    // The list of the dialogs has the names, also with no network.
    name(me)->ignore
    seated->Array.forEach(((_, there)) =>
      switch there {
      | Dialog({dialogue: {persons}}) => persons->Array.forEach(person => name(id(person))->ignore)
      | Group(_) => ()
      }
    )
    let late = made.value->Array.filter(id => !(seated->Array.some(((other, _)) => other == id)))
    if late->Array.length < made.value->Array.length {
      remembers(late)
    }
  })

  carve(({derived}) => {
    Store.me,
    places: derived(_ => () => opened()->Array.map(Pair.first)),
    place: derived(_ => place),
    home: derived(_ => () => learned()->Option.map(rows => rows->Array.map(Records.progress))),
    name: derived(_ => name),
    unnamed: derived(_ => unnamed()),
    contacts: derived(_ => contacts),
    starts: (others, title) =>
      domain()->Option.map(domain => {
        let under = domain->Domain.record
        if title == "" {
          let other = others[0]->Option.getOr(me)
          let dialogue = Morse.Dialogue.make(
            context,
            ~under,
            ~dialogue={persons: [context.author, bytes(other)]},
          )
          let place = id(dialogue.entity.id)
          if find(place) == None {
            kept.upsert(dialogue->Morse.Dialogue.record)
            fresh->Map.set(place, Dialog(dialogue))
            remembers([...made.value, place])
          }
          place
        } else {
          let group = Morse.Group.make(context, ~under, ~titled={title: title})
          let place = id(group.entity.id)
          kept.transaction(
            () => {
              kept.upsert(group->Morse.Group.record)
              kept.upsert(sits(group, me, Radif.Access.admin))
              others->Array.forEach(other => kept.upsert(sits(group, other, Radif.Access.append)))
            },
          )
          fresh->Map.set(place, Group(group))
          remembers([...made.value, place])
          place
        }
      }),
    adds: (place, others) =>
      switch find(place) {
      | Some(Group(group)) =>
        kept.transaction(() =>
          others->Array.forEach(other => kept.upsert(sits(group, other, Radif.Access.append)))
        )
      | _ => ()
      },
    mints: place => id(context.mint(~tenant=Radif.tenant(bytes(place)))),
    writes: rows => {
      let records = rows->Array.filterMap(record)
      kept.transaction(() => records->Array.forEach(kept.upsert))
    },
    files: async (row, image) =>
      switch await radif.file(~row=bytes(row), image->Records.blob) {
      | Ok(value) => Some(Records.file(value))
      | Error(_) => None
      | exception _ => None
      },
    opens: async value =>
      switch await radif.open_(Records.bytesOf(value)) {
      | Ok(blob) => Some(Records.image(blob))
      | Error(_) => None
      | exception _ => None
      },
    refused: derived(_ =>
      kept.status.rejected->Array.map(
        rejection =>
          switch rejection {
          | CreateFailed({message}) | UpdateFailed({message}) | RemoveFailed({message}) => message
          | CreateConflict(_) | UpdateConflict(_) | RemoveConflict(_) => "conflict"
          },
      )
    ),
    pending: derived(_ => kept.status.pending),
    online: derived(_ => online()),
    enters: place =>
      radif.signals(bytes(place), ({author, content}) => {
        let (message, marks) = Records.signalled(content)
        listener.contents({Store.place, author: id(author), message, marks})
      }),
    signal: (place, message, marks) => radif.signal(bytes(place), Records.signal(message, marks)),
    hears: hears => listener := hears,
    present: derived(_ => place => radif.present(bytes(place))->Array.map(id)),
    tick: query.tick,
    dispose: () => {
      stops()
      query.dispose()
    },
  })
}
