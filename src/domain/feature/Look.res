open Tilia

// The look of the app: light, dark, or as the system. The person chooses a
// theme for the dark and a theme for the light.

type mode = System | Light | Dark

/** `bar` is the color of the bars of the phone around the page. */
type theme = {id: string, name: string, isDark: bool, bar: string}

// The tokens of each theme are in app.css. The first one of each side is the
// default of this side.
let themes = [
  {id: "synthwave", name: "Synthwave '84", isDark: true, bar: "#3c2a5e"},
  {id: "night", name: "Night", isDark: true, bar: "#141312"},
  {id: "paper", name: "Paper", isDark: false, bar: "#f7f5f0"},
  {id: "dawn", name: "Dawn", isDark: false, bar: "#ffe3f6"},
]

type t = {
  mode: mode,
  /** The theme of each side, by id. */
  dark: string,
  light: string,
  /** The theme on the page now. */
  worn: theme,
  /** If the themes of a side, dark or not, are open to a choice. */
  opens: bool => bool,
  goes: mode => unit,
  picks: string => unit,
  /** The system is dark now, or light. */
  turns: bool => unit,
}

type state = {
  mutable mode: mode,
  mutable dark: string,
  mutable light: string,
  mutable system: bool,
}

let find = (id, isDark) => themes->Array.find(theme => theme.id == id && theme.isDark == isDark)

let modes = [(System, "System"), (Light, "Light"), (Dark, "Dark")]

/** The kept text is the mode, the dark theme and the light theme. */
let reads = kept =>
  switch kept->Option.getOr("")->String.split(" ") {
  | [mode, dark, light] =>
    switch (modes->Array.find(((_, name)) => name == mode), find(dark, true), find(light, false)) {
    | (Some((mode, _)), Some(_), Some(_)) => Some((mode, dark, light))
    | _ => None
    }
  | _ => None
  }

let make = (~kept: option<string>, ~keeps: string => unit, ~systemDark: bool): t => {
  let (mode, dark, light) = reads(kept)->Option.getOr((Dark, "synthwave", "paper"))
  let state = tilia({mode, dark, light, system: systemDark})
  let isDark = () =>
    switch state.mode {
    | System => state.system
    | Dark => true
    | Light => false
    }
  let opens = side => state.mode == System || isDark() == side
  let saves = () => {
    let mode =
      modes->Array.find(((mode, _)) => mode == state.mode)->Option.mapOr("", ((_, name)) => name)
    keeps(`${mode} ${state.dark} ${state.light}`)
  }
  carve(({derived}) => {
    mode: derived(_ => state.mode),
    dark: derived(_ => state.dark),
    light: derived(_ => state.light),
    worn: derived(_ => {
      let side = isDark()
      find(side ? state.dark : state.light, side)->Option.getOr(themes->Array.getUnsafe(0))
    }),
    opens: derived(_ => opens),
    goes: mode => {
      state.mode = mode
      saves()
    },
    picks: id =>
      if find(id, true) != None && opens(true) {
        state.dark = id
        saves()
      } else if find(id, false) != None && opens(false) {
        state.light = id
        saves()
      },
    turns: dark => state.system = dark,
  })
}
