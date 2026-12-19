---
title: The progress of a device reaches radif
tags: radif
order: 0.5
---

Agreed by Anna, 2026-12-19. For the progress of the game only, it replaces "The data of today can be lost: no migration" of the card "Ready for radif, with kept places". The rows of the fake radif can still be lost.

**Intention**

Real persons play now at https://morse.midasum.com, with no sign-in. When radif comes and they sign in, they keep what they did.

- At the first sign-in, the app sends the progress of the device to the Home of the person in radif.
- For each language, the farthest progress wins: the level, then the round, then the points. So a second device, or a second sign-in, never takes the person back.

**Until then**

The phones of other persons have these keys in `localStorage`. Keep their names and the form of their values, or read the old form too. `Fr` is the language: `En` and `De` are the same.

| Key | Value |
| --- | --- |
| `progress Fr` | the level, the rounds passed, the points: `2 3 410` |
| `times Fr` | the run and the best time of each level |
| `scores 6 Fr` | the best score of each round; 6 is the length of a round |
| `known Fr` | the correct answers of each word: `le:3/tu:1` |
| `letters Fr` | the best score of the letters game in each level |
| `language`, `hand`, `ends`, `look` | the settings, and the speed of the hand |

The address of the app must not change, because the browser keeps the progress for this address.

**To answer before the build**

Ask Anna only what the code and the design do not settle.

1. The design in `docs/radif-needs.md` has a row for the progress only. Which of the times, the scores, the known words and the letters game does a person miss? How do two devices join them?
2. What happens on a phone that two persons use, or when a second person signs in there?
3. What stays on the device after the sending, and after a sign-out?
4. The send fails half-way, or the device is offline: can it run again with no harm?

**Proposed by Claude, not agreed**

- For 1: each of them has a best value, so two devices can join with no conflict: the shortest time, the best score, the highest count.
- For 4: "the farthest wins" gives the same result when it runs two times, if the app reads radif, joins, then writes. The device keeps its copy until radif says "saved".

**Fixture, proposed**

1. Louda plays with no sign-in, and reaches level 2, round 3, with 410 points in French. She signs in. Her Home has level 2, round 3, 410 points.
2. She signs in on a tablet that has level 1 in French and level 1, round 2 in German. Her French stays at level 2, and her German goes to level 1, round 2.
3. The network stops during the send. She opens the app again, and nothing is lost or counted two times.
