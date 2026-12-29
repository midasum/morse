# A player for the messages

Asked by Anna on 2026-12-20. The wireframe is `.maia/drawings/player.svg`.

## Intention

While a message plays, the place of the key is a player: the place in the message, pause, stop, 10 s back and forward, and the volume. A touch anywhere else stops the message.

## Scenarios

1. Louda touches a circle. The message plays, and the key becomes the player.
2. She touches the dialog above the player. The message stops, and the key is back. This touch starts no other message.
3. She pauses, waits, then plays: the message goes on from the same place.
4. She goes 10 s back at 0:07: the message plays from its start. 10 s forward at 0:15 of 0:23: the message ends.
5. She moves the point on the line: the message plays from there.
6. She sets the volume. The next message, and the app after a restart, have this volume.
7. The message ends by itself: the key is back.

## Technical decisions

- A jump into the middle of a mark plays the rest of this mark.
- `Player.res` cuts the marks before the place and plays the rest, so `Tone.plays` does not change. A pause is a stop that remembers the place.
- `Synth` computes the volume, with a small step for each sample, so that it never crackles. The key and the live messages have the same volume. The shelf of the device keeps it.
- The player is the same size as the key, so the dialog does not move.
- The key comes back a moment after a stop, so the touch that stops is never a mark. This is 500 ms, also when the message ends by itself.
- The sound waits until the finger rests for 150 ms on the line.

## Plan

- [x] Anna agrees on the wireframe and the scenarios
- [x] The sound: a start at any place, and the volume
- [x] The player: the place, pause, stop and jumps, with tests
- [x] The screen, and the touch that stops
- [ ] Anna tries it on a telephone (not done: Anna archived the card on 2026-12-22)
