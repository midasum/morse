// The keyboard of an iPhone covers the page and does not make it smaller. This
// gives the page the part of the screen that stays free: see `.phone` in app.css.

type viewport = {height: float, offsetTop: float, scale: float}

@val @scope("window") external viewport: Nullable.t<viewport> = "visualViewport"
// The height of the page. Some browsers make `innerHeight` smaller with the keyboard.
@val @scope(("document", "documentElement")) external pageHeight: float = "clientHeight"
@send external listens: (viewport, string, unit => unit) => unit = "addEventListener"
@val @scope(("document", "documentElement", "style"))
external sets: (string, string) => unit = "setProperty"
@val @scope(("document", "documentElement", "style"))
external removes: string => unit = "removeProperty"

/** The top and the height of the free part, while a keyboard is there. A small
 difference is a bar of the browser, and a zoom is not a keyboard. */
let free = (~screen, {height, offsetTop, scale}) =>
  scale < 1.05 && screen -. height > 120. ? Some((offsetTop, height)) : None

let start = () =>
  viewport
  ->Nullable.toOption
  ->Option.forEach(viewport => {
    let follows = () =>
      switch free(~screen=pageHeight, viewport) {
      | Some((top, height)) =>
        sets("--free-top", `${top->Float.toString}px`)
        sets("--free-height", `${height->Float.toString}px`)
      | None =>
        removes("--free-top")
        removes("--free-height")
      }
    viewport->listens("resize", follows)
    // The browser moves the page to show the field.
    viewport->listens("scroll", follows)
    follows()
  })
