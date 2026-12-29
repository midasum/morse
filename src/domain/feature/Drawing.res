// A drawing of a dialog: a pen file with its preview, or an image sent before
// the pen files. What the send does and what the full screen shows, with no
// browser: the views give the pen and the store.

module File = Pen.File

/** What a file of a message holds. */
type kind = Pen(File.preview) | Image

/** A pen file starts with its preview. Any other file is an image. */
let kindOf = (bytes: File.bytes) =>
  switch File.previewOf(bytes) {
  | Some(preview) => Pen(preview)
  | None => Image
  }

/** The zoom that fills a window with a frame: the larger of the two sides, so
 the drawing shows larger, never smaller. */
let coverOf = (box: Pen.Ink.bounds, ~width, ~height) =>
  Math.max(width /. (box.right -. box.left), height /. (box.bottom -. box.top))

/** The view that fills a window with a frame, at its center. */
let covers = (box: Pen.Ink.bounds, ~width, ~height): Pen.Gesture.view => {
  let zoom = coverOf(box, ~width, ~height)
  {
    x: (box.left +. box.right) /. 2. -. width /. 2. /. zoom,
    y: (box.top +. box.bottom) /. 2. -. height /. 2. /. zoom,
    zoom,
  }
}

type size = {width: float, height: float}

/** The view after a turn of the telephone: the same center, and a zoom that
 keeps its ratio to the cover of the frame. A view that did not move still
 covers the frame. */
let turns = (view: Pen.Gesture.view, box, ~before: size, ~after: size): Pen.Gesture.view => {
  let centerX = view.x +. before.width /. 2. /. view.zoom
  let centerY = view.y +. before.height /. 2. /. view.zoom
  let zoom =
    view.zoom *.
    coverOf(box, ~width=after.width, ~height=after.height) /.
    coverOf(box, ~width=before.width, ~height=before.height)
  {x: centerX -. after.width /. 2. /. zoom, y: centerY -. after.height /. 2. /. zoom, zoom}
}

/** The view after the fingers went from `before` to `after`: the paper stays
 under them. One finger moves it, two also zoom it. As the chat of epure. */
let moved = (
  view: Pen.Gesture.view,
  before: array<Pen.Gesture.spot>,
  after: array<Pen.Gesture.spot>,
): Pen.Gesture.view => {
  let middle = (spots: array<Pen.Gesture.spot>) => {
    let count = Int.toFloat(spots->Array.length)
    let sum = pick => spots->Array.reduce(0., (sum, spot) => sum +. pick(spot)) /. count
    (sum((spot: Pen.Gesture.spot) => spot.x), sum((spot: Pen.Gesture.spot) => spot.y))
  }
  let apart = (spots: array<Pen.Gesture.spot>) =>
    switch spots {
    | [a, b] => Math.hypot(a.x -. b.x, a.y -. b.y)
    | _ => 0.
    }
  let ratio = apart(before) > 0. && apart(after) > 0. ? apart(after) /. apart(before) : 1.
  let zoom = Math.max(0.02, Math.min(40., view.zoom *. ratio))
  let (bx, by) = middle(before)
  let (ax, ay) = middle(after)
  {x: view.x +. bx /. view.zoom -. ax /. zoom, y: view.y +. by /. view.zoom -. ay /. zoom, zoom}
}

/** What a pen file gives back. */
type t = {
  strokes: array<Pen.Pad.stroke>,
  page: option<Pen.Pages.t>,
  paper: Pen.Wet.t,
  frame: option<Pen.Ink.bounds>,
}

let opens = async (bytes: File.bytes): t => {
  strokes: File.decode(bytes),
  page: File.pageOf(bytes),
  paper: await File.paperOf(bytes),
  frame: File.previewOf(bytes)->Option.map(({frame}) => frame),
}

/** A pad that shows the drawing, and covers the window with the frame of its
 preview. The tiles do not go through `loads`: it copies them for undo, and
 nobody draws here. */
let shows = (drawing: t, ~window: size): Pen.Pad.t => {
  let {width, height} = window
  let pad = Pen.Pad.make(~page=?drawing.page)
  pad.fits({width, height})
  pad.loads(drawing.strokes)
  drawing.paper.tiles->Dict.forEachWithKey((tile, key) => pad.paper.tiles->Dict.set(key, tile))
  drawing.frame->Option.forEach(frame => pad.view = covers(frame, ~width, ~height))
  pad
}

/** What the send needs from the pen and from the dialog. */
type ports = {
  /** Nothing is drawn. */
  empty: unit => bool,
  /** The person chooses the region of the preview on the drawing: none when
   they go back to it. */
  region: unit => promise<option<Pen.Frame.t>>,
  /** The pen file of the drawing, with its preview in this frame. */
  pens: Pen.Frame.t => promise<File.bytes>,
  /** The file goes in the dialog. False when the device cannot keep it. */
  draws: File.bytes => promise<bool>,
}

type sent = Blank | Back | Sent | Kept

/** The send: the region of the preview, then the file. With `Back` or `Kept`,
 the drawing stays on the sheet. */
let sends = async (ports: ports) =>
  if ports.empty() {
    Blank
  } else {
    switch await ports.region() {
    | None => Back
    | Some(frame) => (await ports.draws(await ports.pens(frame))) ? Sent : Kept
    }
  }
