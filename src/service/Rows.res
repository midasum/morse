open Tilia

// The rows of a person, in @tilia/query over the line.
//
// "Full sync" with @tilia/query 0.2.0: one query asks each row of a place, and
// stays open for each place of the person. Its record keeps the place on the
// device. The features then read the rows of the place and no other query.

type present = dict<array<string>>

/** The live row takes the values of another one, in place. */
@scope("Object") @val external takes: (Row.t, Row.t) => unit = "assign"

let make = (~me, ~line: Line.t, ~kv: TiliaQuery.Store.Kv.t, ~now): Store.t => {
  let store: ref<option<TiliaQuery.Store.t<Row.t>>> = ref(None)
  let presence = tilia((Dict.make(): present))
  let listener = ref(_ => ())

  let fetch = (ask, channel: TiliaQuery.Channel.read<Row.t>) => {
    let stops = line.watch(ask, ({rows, whole}) =>
      if whole {
        channel.live(rows)
      } else {
        store.contents->Option.forEach(store => store.receive.changed(rows))
      }
    )
    channel.finally(stops)
  }

  let push = (ops: array<TiliaQuery.op<Row.t>>, channel: TiliaQuery.Channel.write<Row.t>) => {
    let rows = ops->Array.filterMap(op =>
      switch op {
      | Upsert({value}) => Some(Row.copy(value))
      // morse removes no row.
      | Remove(_) => None
      }
    )
    line.push(rows, answers =>
      switch answers {
      | None => channel.retry()
      | Some(answers) =>
        answers->Array.forEach(answer =>
          switch answer {
          | Saved({row}) => channel.set(row)
          // The row of the gate joins the one that waits, and the next tick
          // sends it.
          | Conflict({row}) => channel.conflict(row)
          | Refused({id, message}) => channel.reject(id, message)
          | Invalid({id, message}) => channel.reject(id, message, ~kind=Invalid)
          }
        )
      }
    )
  }

  // The row of the gate can come before the answer of a push: another device made
  // the same place, or an answer was lost. The row of the gate then wins, and
  // the push goes again with it. The progress takes the best of both. A score and
  // a name have one author: the last edit stays.
  let merge = (~change: TiliaQuery.change<Row.t>, ~remote: Row.t) =>
    switch change {
    | Created({edited}) | Updated({edited}) =>
      switch remote {
      | Dialogue(_) | Seat(_) | Message(_) => takes(edited, remote)
      | Progress(_) => takes(edited, Learned.rebases(edited, ~onto=remote))
      | Score(_) | Author(_) => ()
      }
      true
    | Clean(_) | Removed(_) => false
    }

  let (query, kept) = TiliaQuery.make({
    id: Row.id,
    matches: Ask.matches,
    now,
    store: TiliaQuery.Store.custom({
      remote: {online: line.online, fetch, push},
      persist: kv,
      merge,
    }),
    onError: (~query as _, ~message) => Console.error(message),
  })
  store := Some(kept)

  line.hears(news =>
    switch news {
    | Signalled({place, author, message, marks}) =>
      listener.contents(({place, author, message, marks}: Store.signalled))
    | Present({place, authors}) => presence->Dict.set(place, authors)
    | _ => ()
    }
  )

  let rows = ask =>
    switch query.array(ask) {
    | Loaded({data}) => data
    | Loading | NoData(_) => []
    }
  let home = () =>
    switch query.array(Place({id: Row.homeId(me)})) {
    | Loaded({claim: Fresh, data}) => Some(data)
    | Loaded(_) | Loading | NoData(_) => None
    }
  let places = () =>
    rows(Mine({id: me}))->Array.filterMap(row =>
      switch row {
      | Row.Seat({place}) => Some(place)
      | _ => None
      }
    )
  let name = id =>
    rows(Author({id: id}))->Array.findMap(row =>
      switch row {
      | Row.Author({name}) => Some(name)
      | _ => None
      }
    )
  // The device keeps each place of the person and the names of its members, with
  // or without a screen on them.
  let stops = observe(() => {
    name(me)->ignore
    places()->Array.forEach(id =>
      rows(Place({id: id}))->Array.forEach(
        row =>
          switch row {
          | Row.Seat({member}) => name(member)->ignore
          | _ => ()
          },
      )
    )
  })

  carve(({derived}) => {
    Store.me,
    places: derived(_ => places),
    place: derived(_ => id => rows(Place({id: id}))),
    home: derived(_ => home),
    name: derived(_ => name),
    writes: rows => batch(() => rows->Array.forEach(row => kept.upsert(Row.copy(row)))),
    refused: derived(_ =>
      kept.status.rejected->Array.map(
        rejection =>
          switch rejection {
          | CreateFailed({message}) | UpdateFailed({message}) | RemoveFailed({message}) => message
          | CreateConflict(_) | UpdateConflict(_) | RemoveConflict(_) => "conflict"
          },
      )
    ),
    online: derived(_ => line.online.value),
    signal: line.signal,
    hears: hears => listener := hears,
    present: derived(_ =>
      place => line.online.value ? presence->Dict.get(place)->Option.getOr([]) : []
    ),
    tick: query.tick,
    dispose: () => {
      stops()
      query.dispose()
    },
  })
}
