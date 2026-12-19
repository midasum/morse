---
title: Learning that feels like a game
tags: anna
order: -1
---

Asked by Anna on 2026-12-19. Built on 2026-12-19, with tests. Anna tries it on the phone, and the game changes with what she feels.

**Intention**

- The app is hard to learn, and it feels like a job. A fail must teach, not block.
- The levels stay.
- Settled by Anna, 2026-12-19: a fail becomes a retry of the same word. The word plays again and its right sign shows. The person keys from the wrong letter, and the good letters stay, until the word is done. After a wrong choice, the person hears the word, sees its signs and chooses again. The retry gives no points, and the word comes back later in the round. This replaces "a fail is a fail" of 2026-12-18.
- Settled by Anna, 2026-12-19: for some time, the person reads the signs and listens together, because the visual memory helps. In the listening rounds, the signs show during the sound while a word is new. After 3 correct answers, this word plays with no signs. After a fail, its signs come back for the next time.
- Settled by Anna, 2026-12-19: a game of letters, optional, in each level and open from the start. The person hears a letter and touches it in a grid. The right letter goes away. A wrong touch changes nothing in the grid, so there is no way to fail. The goal is to remove as many letters as possible.
- Settled by Anna, 2026-12-19: the sounds are random letters, not words, so the person cannot guess the next one. The grid starts with 2 or 3 letters. The grid replaces the falling letters.
- Settled by Anna, 2026-12-19: the grid has twelve fixed places, and never scrambles. The goal is to recognize A, not to find it. The vowels have a place each. The consonants share six places, so only one letter of each group shows at a time.
- Settled by Anna, 2026-12-19: the grid never goes down to one letter, because the person would know the answer without listening. At two letters, the next good touch brings a new grid. After some good answers with no wrong touch, the new grid has one more letter, up to twelve. A game lasts 60 seconds, and counts the letters removed.
- Settled by Anna, 2026-12-19, on the phone: a letter goes when the finger comes down, not when it goes up. Touch, gone.
- Asked by Anna, 2026-12-19, on the phone: the screen must live while the sound plays. When the person finds nothing, help comes step by step: first nothing, then the marks that move with the sound, then the letter above them. The number of sounds for each step is to check.
- Asked by Anna, 2026-12-19: a word plays two or three times before its marks show, with a longer pause between words. Built: three times, 2 seconds between two repeats, 1.2 seconds before another word.
- Asked by Anna, 2026-12-19: the score works as in Numinum, in a small module that is easy to publish as open source. Other projects need it too (the games of Lea). Anna thinks of Epure for its home, and is not sure.

```
a     e     i
o     u     y
bcd   fgh   jkl
mnpq  rst   vwxz
```

Drawings: `retry.svg` and `grid.svg` in `.maia/drawings/`.

**The score**

`packages/score`: pure functions, no dependency, MIT, with the scenarios of Numinum as tests. Not published: it has no final name.

- A good answer adds 1 to the bar, a wrong one removes 1, and the bar goes down with time.
- The score is the highest point of the bar, so it never goes down.
- The target of morse is 10, not 24: one good letter each 2.5 s for 60 s gives about 1000, and 636 with 24.

**Chosen by Claude, to confirm**

- Level 1: a letter plays two times with no help, two with its marks, then it shows. One second between two sounds (`alone`, `signs` and `again` in `Letters.res`).
- A word shows its marks one time, then its letter.
- A wrong touch plays the sound again and lowers the bar, as in Numinum. It never brings the marks early.
- A letter that goes grows and fades, and its marks fly away. This stops nothing: the next sound comes after 0.15 s.
- Round 4 is a listening round too: its new words show their signs during the sound.
- A letters game gives its score divided by 20 as points: 1000 gives 50.
- A grid with no wrong touch makes the next one larger by one letter.
- The letters of a level are the ones of its words and of the levels before it.

**Fixture**

1. Louda keys "toi" and fails the "o". The "o" is red, its right sign shows, and the word plays. She keys the "o" again, then "i". She gets no points for "toi", and it comes back later in the round.
2. Louda hears "le" and chooses "tu". She hears "le" again and sees its signs at the same time. She chooses "le", and the round goes on.
3. Louda opens the letters of level 1, and sees "a", "e" and "l". She hears "l" and touches "e": nothing changes in the grid. She touches "l", and it goes away.
4. "a" and "e" are left. Louda hears "a" and touches it. A new grid comes, with "l" at the same place.
5. Louda stops for 10 seconds. Her bar goes down, and her score does not change.
6. Louda has 3 correct answers for "le". "le" plays with no signs, and "tu", a new word, plays with its signs. She fails "le", and the next time "le" plays with its signs.
7. Louda hears "l" two times and does not know it. At the third sound, its marks fill one by one. At the fifth, "L" shows above them. She touches "l".

**Steps**

1. [x] The score module
2. [x] The retry, and the signs word by word
3. [x] The letters game
4. [x] The help step by step, and the animations
5. [x] Anna tries it on the phone
