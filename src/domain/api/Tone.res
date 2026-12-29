type t = {
  /** The tone of the key, while the finger is down. */
  on: unit => unit,
  off: unit => unit,
  /** Play the marks of a message, then call the function. A new message stops
   the one that plays. */
  plays: (array<int>, unit => unit) => unit,
  /** Play one mark of another person, after some ms. Each voice has its own
   pitch, so two hands at the same time stay clear. */
  sounds: (int, float, int) => unit,
  /** Stop the message that plays. Its function is not called. */
  stops: unit => unit,
  /** The volume of all the sounds, from 0 to 1. */
  volume: float => unit,
}
