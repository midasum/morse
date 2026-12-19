---
title: Ready for radif, with kept places
tags: tilia-query
order: 0
---

Asked by Anna on 2026-12-19: build around the new design of @tilia/query now, so that the real radif replaces the fake and nothing else changes. The rows of the fake radif can be lost: no migration. The progress of the game must stay: see the card "The progress of a device reaches radif".

The design is in `.maia/inbox/tilia-query-worker.md` (0.3.0) and `.maia/inbox/tilia-query-scopes.md` (0.4.0).

**Steps**

1. [x] `Line` is the only door to radif. It has `follow`, in the shape of the follow channel of 0.4.0. The fake says `live`, `removed` and `lost`. Tests: `test/Line.test.ts` and `test/Radif.test.ts`.
2. [ ] With 0.3.0: the setup file, the worker and the Vite plugin. On 2026-12-19, npm has 0.2.0 only.
3. [ ] With 0.4.0: `scopes`, `keep` for each seat, and the sign-out with `clear`. Warn the person when writes still wait. `Rows.res` then stops its watch on a place.
4. [ ] When radif is online: the app is at `morse.midasum.com` and radif at `db.midasum.com`. `LiveLine.res` looks for the socket at the address of the app: change it. Remove `Live.chats`, and each place that reads it: it shows the chats in development only.

Until step 3, the app still uses the watch on a place: nothing uses `follow` but the tests.
