open Tilia

// A new version of the app is on the device: a reload opens it. The page loads
// it by itself when the person does nothing, and never takes away their work.

type t = {
  /** A new version waits for the end of the work: the person can take it now. */
  waits: bool,
  /** The new version is here. */
  comes: unit => unit,
}

/** The time with no work before the reload, in ms: between the end of a message
 and its write, nothing says yet that it waits. */
let calm = 1000

/** `rests` reads what the person does now. */
let make = (~clock: Clock.t, ~rests: unit => bool, ~reloads: unit => unit): t => {
  let (here, arrives) = signal(false)
  let timer = ref(() => ())
  observe(() => {
    let now = here.value && rests()
    timer.contents()
    timer := (now ? clock.after(calm, reloads) : () => ())
  })->ignore
  carve(({derived}) => {
    waits: derived(_ => here.value && !rests()),
    comes: () => arrives(true),
  })
}
