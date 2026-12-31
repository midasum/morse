// The sound of the device. This file sends events to the thread of the sound,
// and never touches a volume: `Synth` computes each sample there.

type context
type node
type port

@new external context: {"latencyHint": string} => context = "AudioContext"
@get external destination: context => node = "destination"
@get external currentTime: context => float = "currentTime"
@send external resume: context => promise<unit> = "resume"
@get external worklets: context => {"addModule": string => promise<unit>} = "audioWorklet"
@new
external node: (
  context,
  string,
  {"numberOfInputs": int, "outputChannelCount": array<int>},
) => node = "AudioWorkletNode"
@send external connect: (node, node) => unit = "connect"
@get external port: node => port = "port"
@send external post: (port, Synth.event) => unit = "postMessage"

@scope("window") @val
external listen: (string, unit => unit, {"passive": bool}) => unit = "addEventListener"
@scope("document") @val external visibility: string = "visibilityState"

/** The file of the thread of the sound. */
@module("./tone.worklet.mjs?worker&url") external worklet: string = "default"

/** iOS: the sound plays when the side switch is on silent too. */
let playback: unit => unit = %raw(`() => {
  if (navigator.audioSession) navigator.audioSession.type = "playback";
}`)

/** The page shows the error to the person (index.html). */
let reports: exn => unit = %raw(`error => globalThis.reportError?.(error)`)

let make = (~clock: Clock.t): Tone.t => {
  playback()
  // Not 0, the smallest buffer: a busy phone does not fill it in time, and the
  // sound crackles.
  let context = context({"latencyHint": "interactive"})

  // The thread is ready before the first touch. An event that comes sooner waits.
  let early = []
  let sends = ref(event => early->Array.push(event))
  let opens = async () =>
    try {
      await (context->worklets)["addModule"](worklet)
      let node = context->node("tone", {"numberOfInputs": 0, "outputChannelCount": [1]})
      node->connect(context->destination)
      let port = node->port
      sends := (event => port->post(event))
      early->Array.forEach(event => port->post(event))
    } catch {
    | error =>
      Console.error2("No sound:", error)
      reports(error)
    }
  opens()->ignore

  let wakes = () => context->resume->Promise.catch(_ => Promise.resolve())->ignore
  // A browser gives a sound to a touch only, and iOS takes the end of a touch as
  // its permission, not its start. The first touch of the app opens the sound for
  // all the next ones.
  let touched = ref(false)
  ["pointerup", "touchend", "click"]->Array.forEach(event =>
    listen(
      event,
      () => {
        touched := true
        wakes()
      },
      {"passive": true},
    )
  )
  // The system can hold the sound of an app that is not on the screen. It opens
  // again when the app comes back, not at the next touch of the key.
  listen(
    "visibilitychange",
    () =>
      if visibility == "visible" && touched.contents {
        wakes()
      },
    {"passive": true},
  )

  let wait = ref(() => ())
  {
    on: () => {
      sends.contents(On)
      wakes()
    },
    off: () => sends.contents(Off),
    sounds: (voice, after, length) =>
      sends.contents(
        Sounds({
          voice: mod(voice, Synth.others),
          at: context->currentTime +. after /. 1000.,
          length,
        }),
      ),
    stops: () => {
      wait.contents()
      sends.contents(Stops)
    },
    volume: volume => sends.contents(Volume(volume)),
    plays: (marks, ends) => {
      wait.contents()
      // A copy: the marks of a stored message are a proxy of tilia, and the browser
      // sends no proxy to another thread.
      sends.contents(Plays(marks->Array.copy))
      wakes()
      // A timer, not the thread of the sound: the system can hold it, and it
      // would never say that the message ends.
      let length = marks->Array.reduce(0, (sum, ms) => sum + ms)
      wait := clock.after(length + (2. *. Synth.release *. 1000.)->Float.toInt, ends)
    },
  }
}
