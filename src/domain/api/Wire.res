// What goes between a device and the gate, as text. It follows "On the wire" of
// api.md in radif.

type write = {row: Row.t}

@tag("answer")
type answer =
  | @as("saved") Saved({row: Row.t})
  /** The device did not read the last row: here it is. */
  | @as("conflict") Conflict({row: Row.t})
  /** A rule says no. */
  | @as("refused") Refused({id: string, message: string})
  /** The app has an error: the same write fails again. */
  | @as("invalid") Invalid({id: string, message: string})

@tag("call")
type call =
  | @as("find") Find({n: int, ask: Ask.t})
  /** `since` is the stamp of the last answer, or empty. */
  | @as("watch") Watch({n: int, ask: Ask.t, since: string})
  /** Keep a place whole on the device: its rows, then each change. */
  | @as("follow") Follow({n: int, place: string, since: string})
  /** Stops a watch or a follow. */
  | @as("unwatch") Unwatch({n: int})
  | @as("push") Push({n: int, writes: array<write>})
  /** Nobody stores it. `marks` are pairs: a silence, then a mark. */
  | @as("signal") Signal({place: string, message: string, marks: array<int>})

@tag("news")
type news =
  /** `whole`: these are all the rows. If not, the ones that changed, and the ids
   of the ones that left. */
  | @as("rows")
  Rows({
      n: int,
      rows: array<Row.t>,
      removed: array<string>,
      stamp: string,
      whole: bool,
    })
  /** A follow has all the changes up to now. */
  | @as("live") Live({n: int})
  /** The person has no seat, or the place does not exist: the same answer. The
   follow is over. */
  | @as("lost") Lost({n: int})
  | @as("pushed") Pushed({n: int, answers: array<answer>})
  | @as("signalled") Signalled({place: string, author: string, message: string, marks: array<int>})
  /** The persons of a place who are connected. */
  | @as("present") Present({place: string, authors: array<string>})
