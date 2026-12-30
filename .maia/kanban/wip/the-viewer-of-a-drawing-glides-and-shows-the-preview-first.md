# The viewer of a drawing glides and shows the preview first

## Plan

- [x] Install the latest pack of the pen in `vendor/epure`
- [x] Show a drawing with `Pen.View`, and send it with `Pen.save`
- [x] Run the tests and the build
- [x] Anna tries it on a telephone, after a restart of `pnpm dev`: the preview shows at the tap, the drawing fills the screen, glides, turns with two fingers, opens at the angle that the person left, and adapts when the telephone turns

## Technical approach

- `<Pen.View file fill=true />` takes the place of the viewer of `src/view/ChatView.res`. It reads the file, shows the preview until the drawing is painted, and follows the size of its box. The close and export buttons stay in morse.
- `Pen.save(pad)` does the check for an empty drawing, the region of the preview and the file. `Drawing.sends` keeps only the send to the dialog.

## Refused

- Copy the code of the playground of epure: since commit a156482, the pack holds the viewer.

## Decisions

- 2026-12-29: Morse uses the viewer and the save of the pen, and has no viewer of its own. epure added the option `fill` and the change of size on that day.

## To know

- The pack in `vendor/epure` has the sha1 97ba84d282ed2592bd39346920d7e0652ac9b315. Git does not follow `vendor/`. A new pack has the same version number: copy it, then run `pnpm update @epure/pen`.
- `Pen.View` must keep what is settled for the full screen in [the card of the sheet](draw-on-the-full-screen-in-the-colors-of-the-app.md): no edge, the region of the preview covers the screen, and a rotation adapts the view.
- The source message: `.maia/inbox/from-epure-2026-12-28-23-45-05.md`. The answer about the viewer: `.maia/inbox/from-epure-2026-12-29-18-30-44.md`.
