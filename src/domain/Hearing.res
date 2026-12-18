// The live sound on the device of the reader.
//
// Each mark comes complete, when the finger goes up, with the silence before
// it. The reader plays it a little later, so that the variations of the network
// do not change the rhythm. A mark that comes too late makes a pause, and the
// next marks follow from there. The length of a mark never changes.

/** The end of the last mark, in the time of the reader. None before the first
 mark. */
type t = option<float>

let start: t = None

/** The room for the network and for the length of a mark, in ms. */
let delay = 450.

/** The time to wait before a mark plays, and the hearing after it. */
let next = (hearing: t, now, silence, length): (float, t) => {
  let from = switch hearing {
  | None => now +. delay
  | Some(end) => Math.max(now, end +. silence->Int.toFloat)
  }
  (from -. now, Some(from +. length->Int.toFloat))
}
