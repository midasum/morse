// What the features ask of the rows. A device keeps each place of its person
// whole, so every answer is complete with no network.

type signalled = {place: string, author: string, message: string, marks: array<int>}

type t = {
  me: string,
  /** The places where the person has a seat. */
  places: unit => array<string>,
  /** Each row of a place. */
  place: string => array<Row.t>,
  /** Each row of the Home of the person. None until the gate gave it: what the
   device kept from before can be old. */
  home: unit => option<array<Row.t>>,
  /** The public name of a person. */
  name: string => option<string>,
  writes: array<Row.t> => unit,
  /** The writes that the gate did not accept. */
  refused: array<string>,
  online: bool,
  /** Nobody stores a signal. With no network, it is lost. */
  signal: (string, string, array<int>) => unit,
  hears: (signalled => unit) => unit,
  /** The persons of a place who are connected. */
  present: string => array<string>,
  /** The heartbeat of the store: the pushes that wait go again. */
  tick: unit => unit,
  dispose: unit => unit,
}
