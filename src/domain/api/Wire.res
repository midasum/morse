// What goes between a device and the gate, as text. It follows "On the wire" of
// api.md in radif.

type write = {row: Row.t}

@tag("answer")
type answer =
  | @as("saved") Saved({row: Row.t})
  /** A rule says no. */
  | @as("refused") Refused({id: string, message: string})
  /** The app has an error: the same write fails again. */
  | @as("invalid") Invalid({id: string, message: string})

@tag("call")
type call =
  | @as("find") Find({n: int, ask: Ask.t})
  /** `since` is the stamp of the last answer, or empty. */
  | @as("watch") Watch({n: int, ask: Ask.t, since: string})
  | @as("unwatch") Unwatch({n: int})
  | @as("push") Push({n: int, writes: array<write>})
  /** Nobody stores it. `marks` are pairs: a silence, then a mark. */
  | @as("signal") Signal({place: string, message: string, marks: array<int>})

@tag("news")
type news =
  /** `whole`: these are all the rows. If not, the ones that changed. */
  | @as("rows") Rows({n: int, rows: array<Row.t>, stamp: string, whole: bool})
  | @as("pushed") Pushed({n: int, answers: array<answer>})
  | @as("signalled") Signalled({place: string, author: string, message: string, marks: array<int>})
  /** The persons of a place who are connected. */
  | @as("present") Present({place: string, authors: array<string>})
