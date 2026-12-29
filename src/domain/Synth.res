// The sound, as two pure functions:
//
//   next:   state, event => state
//   render: state, audio time => state, buffer
//
// An event never touches the level. It only says when a voice wants to sound.
// Render alone moves the level, by one small step for each sample, so no event
// and no order of events can make the volume jump.
//
// It runs in the thread of the sound: keep it with no import.

/** In seconds of audio time. */
type mark = {from: float, until: float}

type voice = {
  pitch: float,
  /** The finger is down. */
  held: bool,
  /** The marks to play, with no order. */
  marks: array<mark>,
  /** From 0 to 1. Only `render` changes it. */
  level: float,
  /** The loudness that the person wants, and the one now. Only `render` changes
   `gain`. */
  wanted: float,
  gain: float,
  /** The place in the wave, from 0 to 1. */
  phase: float,
}

/** The first voice is the one of this device: its key, and the message that it
 plays. The others are the other persons. */
type state = array<voice>

type event =
  | On
  | Off
  /** Marks and silences, in ms. It takes the place of the message that plays. */
  | Plays(array<int>)
  | Stops
  /** A mark of another person: the audio time in seconds, the length in ms. */
  | Sounds({voice: int, at: float, length: int})
  /** For all the voices, from 0 to 1. */
  | Volume(float)

let loud = 0.3
/** The time from silence to full, and from full to silence, in seconds. */
let attack = 0.008
let release = 0.04

/** The ear hears the square as regular steps. The usual volume is 0.7. */
let loudness = volume => 0.6 *. volume *. volume

let others = 5
let start: state = [600., 500., 700., 420., 820., 560.]->Array.map(pitch => {
  pitch,
  held: false,
  marks: [],
  level: 0.,
  wanted: loud,
  gain: loud,
  phase: 0.,
})

let changes = (state: state, n, change): state =>
  state->Array.mapWithIndex((voice, i) => i == n ? change(voice) : voice)

/** The marks of a message that starts at this time. */
let score = (lengths, at) => {
  let marks = []
  let from = ref(at)
  lengths->Array.forEachWithIndex((ms, i) => {
    let until = from.contents +. ms->Int.toFloat /. 1000.
    if i->Int.bitwiseAnd(1) == 0 {
      marks->Array.push({from: from.contents, until})
    }
    from := until
  })
  marks
}

let next = (state, event, ~time) =>
  switch event {
  | On => state->changes(0, voice => {...voice, held: true})
  | Off => state->changes(0, voice => {...voice, held: false})
  | Stops => state->changes(0, voice => {...voice, marks: []})
  // The message before this one has the time to go down to silence.
  | Plays(lengths) => state->changes(0, voice => {...voice, marks: lengths->score(time +. release)})
  | Volume(volume) => state->Array.map(voice => {...voice, wanted: loudness(volume)})
  // A late mark keeps its length.
  | Sounds({voice, at, length}) =>
    let from = Math.max(at, time)
    let mark = {from, until: from +. length->Int.toFloat /. 1000.}
    state->changes(1 + voice, voice => {...voice, marks: voice.marks->Array.concat([mark])})
  }

/** The volume of a level: the curve is flat at its two ends. */
let shape = level => level *. level *. (3. -. 2. *. level)

type samples
@new external buffer: int => samples = "Float32Array"
@get_index external get: (samples, int) => float = ""
@set_index external set: (samples, int, float) => unit = ""

/** The next samples, from this audio time: the number of samples before them, so
 that no rounding moves a mark. The voices together are never louder
 than 1, so many hands do not crackle. */
let render = (state: state, ~frame, ~rate, ~length): (state, samples) => {
  let time = i => (frame + i)->Int.toFloat /. rate
  let waves = buffer(length)
  let volumes = buffer(length)
  let up = 1. /. (attack *. rate)
  let down = 1. /. (release *. rate)

  let state = state->Array.map(voice => {
    let marks = voice.marks->Array.filter(({until}) => until > time(0))
    if !voice.held && marks->Array.length == 0 && voice.level == 0. {
      {...voice, marks, gain: voice.wanted, phase: 0.}
    } else {
      let level = ref(voice.level)
      let gain = ref(voice.gain)
      let phase = ref(voice.phase)
      let step = voice.pitch /. rate
      for i in 0 to length - 1 {
        let t = time(i)
        let sounds = voice.held || marks->Array.some(({from, until}) => from <= t && t < until)
        level := (
            sounds ? Math.min(1., level.contents +. up) : Math.max(0., level.contents -. down)
          )

        // As slow as the end of a sound: a jump would crackle.
        gain := (
            voice.wanted > gain.contents
              ? Math.min(voice.wanted, gain.contents +. down)
              : Math.max(voice.wanted, gain.contents -. down)
          )
        let volume = gain.contents *. shape(level.contents)
        waves->set(
          i,
          waves->get(i) +. volume *. Math.sin(2. *. Math.Constants.pi *. phase.contents),
        )
        volumes->set(i, volumes->get(i) +. volume)
        let next = phase.contents +. step
        // Each sound starts at the same place of the wave.
        phase := (level.contents == 0. ? 0. : next >= 1. ? next -. 1. : next)
      }
      {...voice, marks, level: level.contents, gain: gain.contents, phase: phase.contents}
    }
  })

  for i in 0 to length - 1 {
    waves->set(i, waves->get(i) /. Math.max(1., volumes->get(i)))
  }
  (state, waves)
}
