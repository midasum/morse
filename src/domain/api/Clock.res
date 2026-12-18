type t = {
  /** A time in ms that only goes up. */
  now: unit => float,
  /** Run a function after some ms. The answer cancels it. */
  after: (int, unit => unit) => unit => unit,
}
