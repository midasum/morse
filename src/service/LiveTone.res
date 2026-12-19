// The sound, with Web Audio. An oscillator runs all the time, and its gain
// makes the marks: it rises in 5 ms, with no click, and falls in 40 ms, so the
// end of a mark is soft.

type context
type node
type param

@new external context: {"latencyHint": float} => context = "AudioContext"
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
@send external cancel: (param, float) => unit = "cancelScheduledValues"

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
let attack = 0.005
let release = 0.04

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
  volume->connect(context->destination)
  oscillator->start
  (oscillator, volume->gain)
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
      // Zero asks for the smallest buffer of the device. "interactive" can give
      // a larger one on Android.
      let context = context({"latencyHint": 0.})
      let (_, volume) = voice(context)
      key := Some((context, volume))
      (context, volume)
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
    volume->cancel(0.)
    volume->curve(context->currentTime)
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
        voices->Map.set(n, volume)
        volume
      }
      let at = context->currentTime +. after /. 1000.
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
      let wait = clock.after(((last -. begins) *. 1000.)->Math.round->Float.toInt + 60, ends)
      playing :=
        (
          () => {
            wait()
            volume->cancel(0.)
            volume->setTarget(0., context->currentTime, attack /. 3.)
            oscillator->stop(context->currentTime +. 0.05)
          }
        )
    },
  }
}
