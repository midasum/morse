open Tilia

// The player of a message: the place in it, the pause, the jumps and the volume.

type t = {
  /** The message that plays, or that has a pause. */
  id: option<string>,
  /** The place and the length of the message, in ms. */
  at: int,
  length: int,
  paused: bool,
  /** The message ended now: a touch that comes late for the player is no mark. */
  guards: bool,
  /** From 0 to 1, for all the sounds. The device keeps it. */
  volume: float,
  plays: (string, array<int>) => unit,
  /** Pause, or go on. */
  pauses: unit => unit,
  /** Go to a place. The sound waits until the finger rests. */
  goes: int => unit,
  /** Go some ms back or forward. After the end, the message ends. */
  jumps: int => unit,
  stops: unit => unit,
  sets: float => unit,
}

type state = {
  mutable id: option<string>,
  mutable at: int,
  mutable length: int,
  mutable paused: bool,
  mutable guards: bool,
  mutable volume: float,
}

let usual = 0.7
/** The times of the player, in ms. */
let tick = 100
let rests = 150
let late = 500

/** The part of a message after a place. It starts with a mark, as each message:
 in a silence, this mark has no length. */
let cut = (marks, at) => {
  let until = ref(0)
  let left = []
  marks->Array.forEachWithIndex((ms, i) => {
    let from = until.contents
    until := from + ms
    if until.contents > at {
      if left == [] && mod(i, 2) == 1 {
        left->Array.push(0)
      }
      left->Array.push(until.contents - Math.Int.max(from, at))
    }
  })
  left
}

let make = (~clock: Clock.t, ~tone: Tone.t, ~shelf: Shelf.t): t => {
  let volume =
    shelf.reads("volume")
    ->Option.flatMap(text => Float.fromString(text))
    ->Option.getOr(usual)
  let state = tilia({id: None, at: 0, length: 0, paused: false, guards: false, volume})
  tone.volume(volume)

  let message = ref([])
  let wait = ref(() => ())
  let guard = ref(() => ())

  let ends = () => {
    wait.contents()
    if state.id != None {
      guard.contents()
      state.id = None
      state.guards = true
      guard := clock.after(late, () => state.guards = false)
    }
  }

  let starts = () => {
    wait.contents()
    if state.at >= state.length {
      ends()
    } else {
      let (from, began) = (state.at, clock.now())
      let rec moves = () => {
        state.at = Math.Int.min(state.length, from + Float.toInt(clock.now() -. began))
        wait := clock.after(tick, moves)
      }
      tone.plays(cut(message.contents, from), ends)
      wait := clock.after(tick, moves)
    }
  }

  let goes = at =>
    if state.id != None {
      wait.contents()
      tone.stops()
      state.at = Math.Int.max(0, Math.Int.min(state.length, at))
      if !state.paused {
        wait := clock.after(rests, starts)
      }
    }

  carve(({derived}) => {
    id: derived(_ => state.id),
    at: derived(_ => state.at),
    length: derived(_ => state.length),
    paused: derived(_ => state.paused),
    guards: derived(_ => state.guards),
    volume: derived(_ => state.volume),
    plays: (id, marks) => {
      message := marks
      state.length = marks->Array.reduce(0, (sum, ms) => sum + ms)
      state.at = 0
      state.paused = false
      state.id = Some(id)
      starts()
    },
    pauses: () =>
      if state.id != None {
        if state.paused {
          state.paused = false
          starts()
        } else {
          wait.contents()
          tone.stops()
          state.paused = true
        }
      },
    goes,
    jumps: ms =>
      if state.at + ms >= state.length {
        tone.stops()
        ends()
      } else {
        goes(state.at + ms)
      },
    stops: () => {
      if state.id != None {
        tone.stops()
      }
      ends()
    },
    sets: volume => {
      state.volume = volume
      shelf.keeps("volume", volume->Float.toString)
      tone.volume(volume)
    },
  })
}
