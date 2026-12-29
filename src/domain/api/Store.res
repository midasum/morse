// What the features ask of the rows. A device keeps each place of its person
// whole, so every answer is complete with no network.

type signalled = {place: string, author: string, message: string, marks: array<int>}

/** An image, as the browser has it: a Blob. */
type image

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
  /** The person did not say their name yet. False until the gate answered. */
  unnamed: bool,
  /** The persons of the book: they said yes to the person, with a link. */
  contacts: unit => array<string>,
  /** Start a dialog with one person, or a group when there is a title. The
   answer is its id: two persons have one dialog. None: the device does not know
   the place of morse yet, because it never had the network. */
  starts: (array<string>, string) => option<string>,
  adds: (string, array<string>) => unit,
  /** A new id, for a message in this place. */
  mints: string => string,
  /** A message, a score, a progress or a name. */
  writes: array<Row.t> => unit,
  /** Keeps the image of a message on the device, also with no network. The
   answer names it, for the field `drawing` of the message: it leaves after its
   file. None: the device cannot keep it. */
  files: (string, image) => promise<option<JSON.t>>,
  /** The image that a message names: from the device, or from the gate. */
  opens: JSON.t => promise<option<image>>,
  /** The writes that the gate did not accept. */
  refused: array<string>,
  /** How many writes the gate does not have yet. */
  pending: int,
  online: bool,
  /** The person has this place on the screen: they hear its signals, and the
   others see them there. The answer closes it. */
  enters: string => unit => unit,
  /** It goes to an open place. Nobody stores it. With no network, it is lost. */
  signal: (string, string, array<int>) => unit,
  hears: (signalled => unit) => unit,
  /** The persons who have a place open. Empty when this device does not. */
  present: string => array<string>,
  /** The heartbeat of the store: the pushes that wait go again. */
  tick: unit => unit,
  dispose: unit => unit,
}
