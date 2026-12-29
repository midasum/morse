# Send a drawing in a dialog

## Settled

- The surface is `@epure/pen`, in `~/git/epure/pen`. The model host is `pen/src/playground/Phone.res`; the setup is in `pen/llms.txt`.
- A drawing is a statement (Anna): once sent, it is fixed, never edited and never drawn again.
- The image can be exported, to share it or keep it.
- The sheet takes the full screen (Anna).
- The surface starts with the background of the app, `--page` of the current theme, read when the sheet opens. The app has 4 themes, so the color is never written in the code (Anna).

## Open

- The format: the PNG of `Pen.Check.ends`, as now, or the `.pen` file. A `.pen` file is 1.5 to 6.6 KB; its PNG at the ratio of a telephone is 52 to 107 KB. A `.pen` file zooms with no loss, but the dialog needs a small image made on the device.
- The limit: a thin line shows where the image stops, and the image is filled with `--page` before the ink. To confirm.
- A drawing that is not sent: does it stay on the device until it is sent?

## Scenarios

1. Paul touches the pen in the corner of the key. The sheet opens on the full screen.
2. He draws a house with one finger. Undo takes the last line away. Send closes the sheet, and the house is in the dialog, small.
3. Mary sees a new drawing, with the red dot. She touches it: it opens large, and the dot goes away.
4. Mary touches export on the large drawing. The share sheet of her telephone opens with the image.
5. Paul has no network. He sends a drawing: it waits, as a message waits, and goes when the network returns.
6. Nobody can change a drawing after it is sent.

## Technical decisions

- A drawing is a Message with the field `drawing: {kind: Bytes, once: true}` in `radif/morse.yaml`. Its `marks` are empty.
- The drawing is a file of radif: `radif.file(~row, blob)` encrypts it and keeps it on the device, also with no network. `radif.open_` gives it back. Only `Rows` and `Records` know `Radif.bytes`.
- A server of radif with no folder refuses each file ("no object store"), so the test server of `test/radif.ts` has a temporary folder.
- `@epure/pen`, `@epure/surface` and `@epure/physics` come as `.tgz` in `vendor/epure/`, made by `pnpm pack` in `/Users/anna/git/epure`. Morse lists `@epure/surface` too, else the compiler stops with `Not_found`.
- The app gives the pen no physics engine, so the build has no Rapier file.
- The settings of the pen stay on the device, under `pen settings`.

## Plan

- [ ] Anna chooses the format: `.pen` file or PNG
- [ ] The sheet takes the full screen
- [ ] The surface and the image take the background of the theme, with a thin line at the limit
- [ ] Anna tries it on a telephone
