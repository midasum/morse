// The queries: each one is a class of rows, one field and its target.

@tag("ask")
type t =
  /** The public name of a person. */
  | @as("author") Author({id: string})
  /** The seats of a person. */
  | @as("mine") Mine({id: string})
  /** Each row of a place: a device keeps it whole. */
  | @as("place") Place({id: string})

let matches = (ask, row: Row.t) =>
  switch (ask, row) {
  | (Author({id}), Author(author)) => author.id == id
  | (Author(_), _) => false
  | (Mine({id}), Seat({member})) => member == id
  | (Mine(_), _) => false
  | (Place({id}), row) => Row.place(row) == id
  }
