# The letters game accelerates with the score

## Plan

- [x] Make the sound faster with the bar, and give more for a fast letter.
- [x] Anna tried it on 2026-12-31: the curve stays as it is.
- [x] Publish with `pnpm deploy`.

## Technical approach

- `Letters.speed` is the curve: 1 up to 800 points, 1.17 at 1000, 2 at 1500, 3.5 at most. A dot goes from 140 ms to 40 ms.
- The speed follows the bar, not the score: it slows down when the person does.
- A letter gives its speed to the bar (`worth` in `Score.succeeds`). With no such gain, the bar has a limit near 1800, also for an expert.
- With its marks on the screen, a letter plays at the usual speed.
- 40 ms is the shortest dot: the sound needs 40 ms to go down.

## Simulated scores, before and after

| Player | Before | After |
| --- | --- | --- |
| Beginner | 695 | 695 |
| Good | 981 | 1080 |
| Very good | 1139 | 1689 |
| Expert | 1224 | 2416 |
