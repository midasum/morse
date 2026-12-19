---
title: The progress of a device reaches radif
tags: radif
---

Agreed by Anna, 2026-12-19. For the progress of the game only, it replaces "The data of today can be lost: no migration" of the card "Ready for radif, with kept places". The rows of the fake radif can still be lost.

**Intention**

Real persons play now at https://morse.midasum.com, with no sign-in. When radif comes and they sign in, they keep what they did.

- At the first sign-in, the app sends the progress of the device to the Home of the person in radif.
- For each language, the farthest progress wins: the level, then the round, then the points. So a second device, or a second sign-in, never takes the person back.
- Settled by Anna, 2026-12-19: the progress made with no sign-in goes to the first person who signs in on the phone. A second person starts from their own Home.
- Settled by Anna, 2026-12-19: a word that the person fails can become known again after a restart of the app, because the highest count wins.

**The keys on the phones of other persons**

Keep their names and the form of their values, or read the old form too. `Fr` is the language: `En` and `De` are the same.

| Key | Value |
| --- | --- |
| `progress Fr` | the level, the rounds passed, the points: `2 3 410` |
| `times Fr` | the run and the best time of each level |
| `scores 6 Fr` | the best score of each round; 6 is the length of a round |
| `known Fr` | the correct answers of each word: `le:3/tu:1` |
| `letters Fr` | the best score of the letters game in each level |
| `language`, `hand`, `ends`, `look` | the settings, and the speed of the hand |

A person who signed in has their own keys: `of <id> progress Fr`. The address of the app must not change, because the browser keeps the progress for this address.

**Chosen by Claude, to confirm**

1. The times, the scores, the known words and the letters game go to the Home too. The best value of each one wins.
2. After a sign-out, the device keeps the progress of the person under their own keys. The next person does not see it. The settings stay with the device.
3. The app reads the Home, joins, then writes, between two rounds only. It can run again with no harm.

**Finding for radif**

The last write must not win for this row: two offline devices would lose the progress of one. The row has a `revision`. The gate refuses a write on an older one and answers `conflict` with its own row. See F11 and F12 in `docs/radif-needs.md`.

**Fixture**

1. Louda plays with no sign-in, and reaches level 2, round 3, with 410 points in French. She signs in. Her Home has level 2, round 3, 410 points.
2. She signs in on a tablet that has level 1 in French and level 1, round 2 in German. Her French stays at level 2, and her German goes to level 1, round 2.
3. The network stops during the send. She opens the app again, and nothing is lost or counted two times.

**Steps**

1. [x] The joins, the Home and the rules of the fake gate, with tests (`test/Home.test.ts`, `test/Learned.test.ts`)
2. [ ] Anna confirms the choices
3. [x] Anna tries a round and a letters game, because their code changed too
4. [ ] With the real radif: check the same tests
