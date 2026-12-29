# Draw on the full screen in the colors of the app

## Settled

- The sheet: full screen, paper `--gap`, line `--ink`, wet, thick, no wells, no board (Anna).
- The send: the native save of the pen, `Saving.region` then `Saving.encode`. A drawing goes as a `.pen` file (Anna).
- The preview: a WebP with a clear ground, so the drawing lies on the background of the dialog (Anna).
- The full screen: the drawing itself, no edge, pan and zoom. The region of the preview covers the screen; a rotation adapts the view (Anna).
- The zoom of the sheet: it starts at 3, which the pen takes from the smallest zoom (Anna, 2026-12-29; it was 2), and the pinch stays between 1 and 32. The wet paper has 32 tiles at most (Anna, epure commit 1edd841). Values in `Paper.res`.
- The brush: a drawing starts with the last brush of the person, and the first one with gouache (Anna, 2026-12-29). This replaces the start on wet paper for each drawing.

## Plan

- [x] The sheet, the send, the preview and the full screen, with their tests
- [x] Each drawing starts on wet paper, also after a drawing on dry paper
- [x] Add counter.dev, only on morse.midasum.com: `publish.mjs` puts it in the published page
- [x] The zoom of the sheet: start at 2, never under 1, 32 wet tiles at most
- [x] Take the pack of the pen of 2026-12-29 11:28, with all the brushes: remove `~wet=true` in `ChatView.res` and also in `Drawing.res`, which the message about the pack does not name
- [x] Start each drawing with the last brush of the person (`Paper.settings`)
- [x] Anna tries it on a telephone
- [x] Take the pack of 2026-12-29 12:57: the first zoom is 3, a fast smudge has no torn blocks, and the brush that mixes has 3 lanes

## To know

- Every pen has all the brushes and mixing modes. The settings keep the brush in `brushName` and `brushOn`; `paper: "wet"` means gouache. `Saving.encode` takes the paint in by itself; `Saving.region` still needs `flattens` before it. `~tiles` also limits ink and the pencil.
- The code: `Paper.res` and `Drawing.res` in `src/domain/feature`, `Sheet` and `Viewer` in `src/view/ChatView.res`. The tests: `test/Paper.test.ts` and `test/Drawing.test.ts`.
- The pen comes from the working tree of epure. After a new pack, remove `node_modules/.vite/deps` and restart `pnpm dev`.

## State (2026-12-29)

- Done: the sheet and the brushes work on the telephone of Anna (2026-12-29). The pack of 12:57 came after this trial.
- `vendor/epure` holds the packs of 2026-12-29 12:57: all the brushes, `Pen.Viewer`, the zoom limits, the fix of the tiles during a pan, and a turn with two fingers, which is off by default. The 258 tests pass.
