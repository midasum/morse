# One number for each person in the ranking

## Plan

- [x] Add `letters` to `Score` in `radif/morse.yaml`: the best score of each level.
- [x] Show the sum, and the score of each level at a touch.
- [x] Ask radif to put the field on db.midasum.com.
- [x] Run on the client beta.28 of radif.
- [x] Push the model to db.midasum.com, with a touch of Anna.
- [x] Publish with `pnpm deploy` after the push of the model: Anna gave the word on 2026-12-31.

## Decisions

- One number, with no level and no choice of level in the list (Anna, 2026-12-31).
- `level` and `points` still go in each Score: the page of before reads them.
- A person who did not open the new version has no `letters`, so they show 0 until then.
- Morse pushes its own model from this Mac, with `radif model push`. For a new field, push the model first, then publish the page.
