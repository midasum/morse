// The look on the page: the browser keeps the choice, and says when the system
// turns dark or light.

type media = {matches: bool}
@scope("window") @val external matchMedia: string => media = "matchMedia"
@send external listen: (media, string, media => unit) => unit = "addEventListener"

let shows: (string, string) => unit = %raw(`(theme, bar) => {
  document.documentElement.dataset.theme = theme;
  document.querySelector("meta[name=theme-color]")?.setAttribute("content", bar);
}`)

let system = matchMedia("(prefers-color-scheme: dark)")

let shelf = LiveShelf.make()
let look = Look.make(
  ~kept=shelf.reads("look"),
  ~keeps=text => shelf.keeps("look", text),
  ~systemDark=system.matches,
)

let start = () => {
  system->listen("change", system => look.turns(system.matches))
  Tilia.observe(() => shows(look.worn.id, look.worn.bar))->ignore
}
