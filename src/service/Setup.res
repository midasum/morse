// The store of morse, for the page and for the worker: both import this file. So
// it uses no `document` and no `localStorage`, and it opens nothing when it loads.

// The worker reads the types of morse from here only.
Morse.Message.klass->ignore

let online = "https://db.midasum.com"

/** Radif, also for the work on the app: its data is real. `pnpm dev:local` gives
 the address of a server on this machine. */
let server: string =
  %raw(`import.meta.env.VITE_RADIF`)->Nullable.toOption->Option.getOr(online)

let radif = RadifTilia.connect({
  server,
  app: "morse",
  persist: TiliaQueryIndexedDb.make({
    // The rows of one server never go to the other.
    name: server == online ? "morse radif" : "morse radif local",
    onError: _ => Unkept.says(),
  }),
  merges: [RadifTilia.merge(Morse.Progress.klass, Records.joins)],
})

let setup = radif.tilia
