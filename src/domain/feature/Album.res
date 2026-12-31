// All the drawings of the dialogs of a person, in one ZIP file: a folder for each
// dialog, and for each drawing its image and its pen file.

type file = {name: string, bytes: Pen.File.bytes, at: float}
@module("../zip.mjs") external zip: array<file> => array<Pen.File.bytes> = "zip"

type t = {
  parts: array<Pen.File.bytes>,
  /** The drawings in it, and the ones that did not come. */
  count: int,
  missing: int,
}

/** A name for a file, on each system. */
let clean = text => {
  let text =
    text
    ->String.replaceRegExp(/[\\\/:*?"<>|\x00-\x1f]/g, " ")
    ->String.replaceRegExp(/\s+/g, " ")
    ->String.replaceRegExp(/^[. ]+|[. ]+$/g, "")
  text == "" ? "Morse" : text
}

/** "2026-12-31 14h05", in the time of the device. */
let time = at => {
  let date = Date.fromTime(at)
  let two = n => n->Int.toString->String.padStart(2, "0")
  `${date->Date.getFullYear->Int.toString}-${two(date->Date.getMonth + 1)}-${two(
      date->Date.getDate,
    )} ${two(date->Date.getHours)}h${two(date->Date.getMinutes)}`
}

/** The end of the name of an image, from its first bytes. */
let ending = (bytes: Pen.File.bytes) => {
  let byte: (Pen.File.bytes, int) => int = %raw(`(bytes, i) => bytes[i] ?? 0`)
  switch (byte(bytes, 0), byte(bytes, 8)) {
  | (0x89, _) => "png"
  | (0xff, _) => "jpg"
  | (0x52, 0x57) => "webp"
  | _ => "png"
  }
}

/** One drawing after the other: a telephone has little memory. `sees` gives the
 bytes of a drawing, or None when the network does not. */
let make = async (
  ~drawings: array<Chat.drawn>,
  ~sees: JSON.t => promise<option<Pen.File.bytes>>,
  ~onStep: int => unit,
): t => {
  let files = []
  let used = Set.make()
  let missing = ref(0)
  let rec free = (path, n) => {
    let one = n == 1 ? path : `${path} ${n->Int.toString}`
    if used->Set.has(one) {
      free(path, n + 1)
    } else {
      used->Set.add(one)
      one
    }
  }
  for i in 0 to drawings->Array.length - 1 {
    let {title, name, at, drawing} = drawings->Array.getUnsafe(i)
    switch await sees(drawing) {
    | None => missing := missing.contents + 1
    | Some(bytes) =>
      let path = free(`${clean(title)}/${time(at)} ${clean(name)}`, 1)
      let adds = (end, bytes) => files->Array.push({name: `${path}.${end}`, bytes, at})
      switch Drawing.kindOf(bytes) {
      | Pen({data}) =>
        adds(ending(data), data)
        adds("pen", bytes)
      | Image => adds(ending(bytes), bytes)
      }
    }
    onStep(i + 1)
  }
  {
    parts: zip(files),
    count: drawings->Array.length - missing.contents,
    missing: missing.contents,
  }
}
