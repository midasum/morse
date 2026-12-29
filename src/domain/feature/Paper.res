// The paper where a person draws: the settings that its pen starts with. The
// paper and the ink are two colors of the current theme, read when the sheet
// opens: the app has four themes, so no color is written here.

/** The name of the settings on the shelf of the device. */
let key = "pen settings"

/** The pen of a person who never set it: a thick wet line in the contrast
 color of the theme, and no wells. Wet paper means gouache. */
let first = (~ink) =>
  JSON.Object(
    dict{
      "rows": JSON.Number(0.),
      "paper": JSON.String("wet"),
      "width": JSON.Number(3.),
      "color": JSON.String(ink),
    },
  )

/** The settings the person kept, or the first ones when there are none or
 they have no meaning. A drawing starts with the last brush of the person
 (Anna). */
let settings = (~kept: option<string>, ~ink) =>
  switch kept->Option.flatMap(text =>
    try Some(JSON.parseOrThrow(text)) catch {
    | _ => None
    }
  ) {
  | Some(JSON.Object(_) as kept) => kept
  | _ => first(~ink)
  }

/** The smallest and the largest zoom of the pinch. Never under 1: a drawing
 of ten screens slowed down a phone, and adds nothing to a message. The pen
 starts at 3 times the smallest zoom, so a finger draws finer (Anna). */
let zooms = (1., 32.)

/** The most tiles of wet paper, each of 256 by 256 pad units. A screen of
 390 by 844 at zoom 1 touches 15 of them. */
let tiles = 32
