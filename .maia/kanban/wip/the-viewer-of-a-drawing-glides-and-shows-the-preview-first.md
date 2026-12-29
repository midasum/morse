# The viewer of a drawing glides and shows the preview first

## Technical approach (proposed)

- Use `<Pen.Viewer drawing cover />` from the pack of the pen in place of the `Viewer` of `src/view/ChatView.res`. It has the glide, the zoom and the turn with two fingers.
- `cover` takes `<Pen.Preview bytes alt />`, with the first bytes of the file. `drawing` is `None` while the file loads, then `Some(await Pen.Viewing.drawingOf(bytes))`.
- The box needs a position, and `pen.css` must be loaded. The close button stays in morse. Another drawing needs another `key`.

## Refused

- Copy the code of the playground of epure: since commit a156482, the pack holds the viewer.

## To know

- `vendor/epure` holds the pack with `Pen.Viewer` since 2026-12-29.
- To check: `Pen.Viewer` must keep what is settled for the full screen in [the card of the sheet](draw-on-the-full-screen-in-the-colors-of-the-app.md): no edge, the region of the preview covers the screen, and a rotation adapts the view.
- The source message: `.maia/inbox/from-epure-2026-12-28-23-45-05.md`.
