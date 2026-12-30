// A drawing of a dialog: a pen file with its preview, or an image sent before
// the pen files. What the send does, with no browser: the views give the pen
// and the store.

module File = Pen.File

/** What a file of a message holds. */
type kind = Pen(File.preview) | Image

/** A pen file starts with its preview. Any other file is an image. */
let kindOf = (bytes: File.bytes) =>
  switch File.previewOf(bytes) {
  | Some(preview) => Pen(preview)
  | None => Image
  }

/** What the send needs from the pen and from the dialog. */
type ports = {
  /** The person chooses the region of the preview on the drawing, then the pen
   gives the file. None when nothing is drawn, or when they go back to it. */
  saves: unit => promise<option<File.bytes>>,
  /** The file goes in the dialog. False when the device cannot keep it. */
  draws: File.bytes => promise<bool>,
}

type sent = Back | Sent | Kept

/** The send. With `Back` or `Kept`, the drawing stays on the sheet. */
let sends = async (ports: ports) =>
  switch await ports.saves() {
  | None => Back
  | Some(file) => (await ports.draws(file)) ? Sent : Kept
  }
