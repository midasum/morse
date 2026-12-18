open Tilia

// The key under the finger: it makes a message from the touches. The time
// comes with each touch, because the event knows it better than the clock.

type ends = Silence(int) | Button

/** The signs under a text to follow. A person learns the letters by heart, so
 the signs go away at the first touch. After a wrong letter, the right sign of
 this letter comes back until the next touch. */
type signs = All | Next | Hidden

type message = {marks: array<int>, text: string, errors: int}

type t = {
  pressed: bool,
  /** A message has started, and is not closed. */
  open_: bool,
  marks: array<int>,
  /** The good letters, and the sign of the wrong letter that went away: for a
   text to follow. */
  done: int,
  wrong: option<string>,
  signs: signs,
  /** The hand of the person, as the last marks show it. */
  hand: Hand.t,
  /** If a touch is a mark. On a circle, it is one during a message only. */
  takes: bool => bool,
  presses: float => unit,
  releases: float => unit,
  /** The touch was a drag: its mark never was. */
  cancels: unit => unit,
  /** End the message: the button of the setting. */
  closes: unit => unit,
}

type state = {mutable cursor: readonly<Cursor.t>, mutable pressed: bool}

let make = (
  ~clock: Clock.t,
  ~tone: Tone.t,
  ~hand: Hand.t,
  ~ends: unit => ends,
  ~guide: string,
  ~onMessage: message => unit,
  ~onMarks: array<int> => unit=_ => (),
  ~onWrong: unit => unit=() => (),
): t => {
  let state = tilia({cursor: readonly(Cursor.make(hand, guide)), pressed: false})
  let wait = ref(() => ())
  let down = ref(0.)
  let up = ref(0.)
  // The good marks of the text to follow that went live.
  let sent = ref(0)

  // With no text, each mark goes live. With a text to follow, each letter goes
  // when it is good, so nobody hears a wrong one. Each mark has the silence
  // before it.
  let goesLive = (silence, length) =>
    if guide == "" {
      onMarks([state.cursor.data.marks->Array.length == 1 ? 0 : silence, length])
    } else {
      let {good, marks} = state.cursor.data
      if good > sent.contents {
        let letter = marks->Array.slice(~start=sent.contents, ~end=good)
        onMarks(sent.contents == 0 ? Array.concat([0], letter) : letter)
        sent := good
      }
    }

  let closes = () => {
    wait.contents()
    let cursor = state.cursor.data
    let marks = Cursor.close(cursor)
    sent := 0
    state.cursor = readonly(Cursor.make(cursor.hand, guide))
    if marks != [] {
      onMessage({marks, text: Cursor.text(cursor), errors: cursor.errors})
    }
  }

  let waits = () =>
    switch ends() {
    | Silence(ms) if guide == "" && state.cursor.data.marks != [] => wait := clock.after(ms, closes)
    | _ => ()
    }

  carve(({derived}) => {
    pressed: derived(_ => state.pressed),
    open_: derived(_ => state.pressed || state.cursor.data.marks != []),
    marks: derived(_ => state.cursor.data.marks),
    done: derived(_ => state.cursor.data.done),
    wrong: derived(_ => state.cursor.data.wrong),
    signs: derived(_ =>
      if state.pressed {
        Hidden
      } else if state.cursor.data.wrong != None {
        Next
      } else if state.cursor.data.marks == [] {
        All
      } else {
        Hidden
      }
    ),
    hand: derived(_ => state.cursor.data.hand),
    takes: derived(self => onCircle => self.open_ || !onCircle),
    presses: at =>
      if !state.pressed {
        wait.contents()
        tone.stops()
        tone.on()
        down := at
        state.pressed = true
      },
    releases: at =>
      if state.pressed {
        tone.off()
        state.pressed = false
        let silence = Cursor.ms(down.contents -. up.contents)
        let length = Math.Int.max(1, Cursor.ms(at -. down.contents))
        let {errors} = state.cursor.data
        state.cursor = readonly(Cursor.mark(state.cursor.data, silence, length))
        up := at
        goesLive(Cursor.lastSilence(state.cursor.data), length)
        if state.cursor.data.errors > errors {
          onWrong()
        }
        if Cursor.over(state.cursor.data) {
          closes()
        } else {
          waits()
        }
      },
    cancels: () =>
      if state.pressed {
        tone.off()
        state.pressed = false
        waits()
      },
    closes,
  })
}
