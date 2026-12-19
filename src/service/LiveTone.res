// The sound, with Web Audio. An oscillator runs all the time, and its gain
// makes the marks: it rises in 8 ms, with no click, and falls in 40 ms, so the
// end of a mark is soft.
//
// A level never jumps. Nothing cancels what is already in the time of a gain:
// after a cancel, each browser has its own idea of the level. A curve starts
// from the level of its moment, and a message that stops has a second gain,
// its fader, for this only.

type context
type node
type param

@new external context: {"latencyHint": string} => context = "AudioContext"
@get external destination: context => node = "destination"
@get external currentTime: context => float = "currentTime"
@send external resume: context => promise<unit> = "resume"
@send external createOscillator: context => node = "createOscillator"
@send external createGain: context => node = "createGain"
@send external connect: (node, node) => unit = "connect"
@send external start: node => unit = "start"
@send external stop: (node, float) => unit = "stop"
@get external frequency: node => param = "frequency"
@get external gain: node => param = "gain"
@set external setValue: (param, float) => unit = "value"
@send external setTarget: (param, float, float, float) => unit = "setTargetAtTime"
@send external setValueAtTime: (param, float, float) => unit = "setValueAtTime"
@send external ramp: (param, float, float) => unit = "linearRampToValueAtTime"
@send external disconnect: node => unit = "disconnect"
@set external onEnded: (node, unit => unit) => unit = "onended"

@scope("window") @val
external listen: (string, unit => unit, {"passive": bool}) => unit = "addEventListener"
@scope("document") @val external visibility: string = "visibilityState"

/** iOS: the sound plays when the side switch is on silent too. */
let playback: unit => unit = %raw(`() => {
  if (navigator.audioSession) navigator.audioSession.type = "playback";
}`)

let pitch = 600.
/** The pitches of the other persons. */
let pitches = [500., 700., 420., 820., 560.]
let loud = 0.3
let attack = 0.008
let release = 0.04
/** The fade of a message that something stops. */
let fade = 0.012
/** The sound thread can be a little ahead of the time that it tells. A curve in
 its past would start with a jump. */
let ahead = 0.003
let soon = context => context->currentTime +. ahead

/** Move the gain from its value at this time. The curve is at 95 % of its way
 after the attack or the release, so a short silence cuts no tail. */
let rises = (volume, at) => volume->setTarget(loud, at, attack /. 3.)
let falls = (volume, at) => volume->setTarget(0., at, release /. 3.)

let voice = (context, ~pitch=pitch) => {
  let oscillator = context->createOscillator
  let volume = context->createGain
  oscillator->frequency->setValue(pitch)
  volume->gain->setValue(0.)
  oscillator->connect(volume)
  oscillator->start
  (oscillator, volume)
}

let make = (~clock: Clock.t): Tone.t => {
  let key = ref(None)
  let playing = ref(() => ())
  let voices: Map.t<int, param> = Map.make()

  // A browser gives a sound to a touch only, so the context starts late.
  let live = () =>
    switch key.contents {
    | Some(live) => live
    | None =>
      playback()
      // Not 0, the smallest buffer: a busy phone does not fill it in time, and
      // the sound crackles.
      let context = context({"latencyHint": "interactive"})
      let (_, volume) = voice(context)
      volume->connect(context->destination)
      key := Some((context, volume->gain))
      (context, volume->gain)
    }
  let wakes = () => {
    let (context, _) = live()
    context->resume->Promise.catch(_ => Promise.resolve())->ignore
  }
  // iOS takes the end of a touch as its permission, not its start. The first
  // touch of the app opens the sound for all the next ones.
  ["pointerup", "touchend", "click"]->Array.forEach(event =>
    listen(event, wakes, {"passive": true})
  )
  // The system can hold the sound of an app that is not on the screen. It opens
  // again when the app comes back, not at the next touch of the key.
  listen(
    "visibilitychange",
    () =>
      if visibility == "visible" && key.contents != None {
        wakes()
      },
    {"passive": true},
  )

  let moves = curve => {
    let (context, volume) = live()
    volume->curve(soon(context))
  }
  let stops = () => {
    playing.contents()
    playing := (() => ())
  }

  {
    on: () => {
      moves(rises)
      wakes()
    },
    off: () => moves(falls),
    sounds: (n, after, length) => {
      let (context, _) = live()
      let n = mod(n, pitches->Array.length)
      let volume = switch voices->Map.get(n) {
      | Some(volume) => volume
      | None =>
        let (_, volume) = voice(context, ~pitch=pitches->Array.getUnsafe(n))
        volume->connect(context->destination)
        voices->Map.set(n, volume->gain)
        volume->gain
      }
      let at = soon(context) +. Math.max(0., after) /. 1000.
      let end = at +. length->Int.toFloat /. 1000.
      volume->rises(at)
      volume->falls(end)
    },
    stops,
    plays: (marks, ends) => {
      stops()
      wakes()
      let (context, _) = live()
      let (oscillator, volume) = voice(context)
      let fader = context->createGain
      volume->connect(fader)
      fader->connect(context->destination)
      oscillator->onEnded(() => fader->disconnect)
      let volume = volume->gain
      // After the fade of the message before this one.
      let begins = context->currentTime +. 0.03
      let last = marks->Array.reduceWithIndex(begins, (at, ms, i) => {
        let next = at +. ms->Int.toFloat /. 1000.
        if mod(i, 2) == 0 {
          volume->rises(at)
          volume->falls(next)
        }
        next
      })
      oscillator->stop(last +. 0.2)
      // A timer, not the end of the oscillator: a context that the system
      // holds would never say it.
      let wait = clock.after(((last -. begins) *. 1000.)->Math.round->Float.toInt + 60, () => {
        playing := (() => ())
        ends()
      })
      playing :=
        (
          () => {
            wait()
            let at = soon(context)
            fader->gain->setValueAtTime(1., at)
            fader->gain->ramp(0., at +. fade)
            oscillator->stop(at +. 2. *. fade)
          }
        )
    },
  }
}
