# Croquis of the morse chat

Mode: croquis. Anna said on 2026-12-18 to build it on @tilia/query, with a fake radif until the API settles.

Done on 2026-12-24. Since then, the real radif replaced the fake one (`src/fake/` is gone) and the app has no service worker. Step 9 is the card "The interface in French, English and German".

**Intention**

People talk in morse, in dialogs and groups, and learn it with their contacts.
The learning game is perhaps the most important part of the app.
The app is also a test of the new radif (`~/git/radif/packages/website/content/pages/serving.md`): each thing that the chat cannot do with it is a finding for that page.

- The screen is the key: a short touch is a dot, a long touch is a dash.
- A message is a circle. A touch on the circle plays it.
- A toggle shows the code of the messages, sent and received.
- Three tabs: Chat, Learn, Ranking. The ranking is not in the learning screens.
- The learning game starts with the signs shown, then hides them.
- Each group has its ranking: the level reached and the points of each member.
- A helper: the person types a text, sees its signs, and keys it. The letters light up one by one.
- The time of a message is a cursor, not the clock: a wrong letter goes away, and a long pause becomes short.

Drawings: `chat.svg`, `learn.svg`, `helper.svg`, `time.svg` and `rounds.svg` in `.maia/drawings/`.

**The finger**

- Settled by Anna, 2026-12-18: the whole screen is the key in a dialog, and the lower part stays free for the thumb.
- Phone first, one hand, portrait.
- Each target is at least 48 points, with at least 8 points between two targets.
- The frequent actions are in the lower half. The lower part of a dialog has no circle, so the thumb always has a free place to key.
- During a message, each touch is a key. The circles play again only when the message is closed.
- The sound and the mark start when the finger goes down, not when it goes up.
- A drag scrolls, and cancels the mark that it started.
- No text selection, no zoom on a double touch, no long-press menu. The screen respects the safe areas.

**The cursor, agreed with Anna on 2026-12-18**

- A message has its own time. The cursor is at the end of the last good letter.
- With a text to follow (the helper, or the game), the app knows a wrong letter at its first wrong mark. The game then ends the word. The helper erases the letter, and the cursor goes back to the end of the last good letter.
- With no text, the app cannot know a wrong letter. Eight dots erase the last word.
- In the message, a pause is at most the space between two words, at the speed of the person. The lengths of the marks never change.
- The end of a message is a setting: a silence (short, normal or long; normal is 3 seconds), or a button. With the helper, the last letter ends the message.

**The look, settled by Anna on 2026-12-18**

- The style of cricri: Synthwave '84 is the default theme.
- The settings have System, Light and Dark, then a Dark column and a Light column of themes. A column that the choice closes is grey.
- The app starts in Dark, so that Synthwave '84 is the default on each phone.
- Dark: Synthwave '84, Night. Light: Paper, Dawn. Claude added Night and Dawn, so that each column has a choice.
- Each theme is a list of tokens in `src/app.css`.

**The learning game**

| Level | Content | French |
| --- | --- | --- |
| 1 | 2 letters | le, la, tu, je |
| 2 | 3 letters | oui, non, toi |
| 3 | 4 letters | aime, vous |
| 4 | long words | bonjour, merci |
| 5 | short phrases | je t aime |

Each level has the same five rounds, of six questions:

| Round | The person gets | The person does |
| --- | --- | --- |
| 1 | the sound and the signs | chooses the word |
| 2 | the sound | chooses the word |
| 3 | the written word and its signs | keys what they see |
| 4 | the sound | keys the word |
| 5 | the written word | keys it from memory |

- Settled by Anna, 2026-12-18: the listen circle is always in the hot position, low and in the center, under the thumb. It never moves between two questions.
- Rounds 1 and 2 have two moments. First the person listens, and no choice shows. Then the choices show above the circle.
- A touch on the circle plays the sound again, and the choices hide while it plays.
- In round 4 the same place plays the sound first, then becomes the key. A circle just above the key zone plays the sound again. To check on the phone.
- Settled by Anna, 2026-12-18: the signs under the letters go away at the first touch. The person learns the letters by heart.
- Added by Claude, to confirm: the helper of the chat does the same. After a wrong letter, its right sign comes back until the next touch. The game shows it until the person touches the cross.
- In rounds 3, 4 and 5 the letters light up one by one, in green.
- Settled by Anna, 2026-12-18: a fail is a fail. In the game, a wrong letter ends the word. The screen shows the wrong letter in red with its right sign, and waits for a touch on the cross. A wrong choice waits for it too. There is no "Next" button.
- Settled by Anna, 2026-12-18: the time counts only with no fail. One wrong answer, and the level has no time until the person starts it again at round 1.
- Settled by Anna, 2026-12-18: each level starts with its words. Each word shows with its signs, and a touch plays it. It shows each time the person opens a round, and after a failed round. The person presses "Start round N" to start the challenge.
- Settled by Anna, 2026-12-18: a touch on a level opens the screen of its rounds (`rounds.svg`). Each round shows its name and its best score, with its best time when the score is 6/6. The rounds passed and the next one are open, the others are grey. A round that the person plays again gives points, and does not change the time of the level. "Stop" goes back to this screen.
- Settled by Anna, 2026-12-18: an answer changes the color of its mark at the top. A good answer is a green dash, a wrong one is a red dot. The circle takes the color too, with a check or a cross, so the color is not the only sign.
- Settled by Anna, 2026-12-18: the listen circle has a triangle, because it plays and does not record. A round never starts by itself: the person presses. Then each next word plays by itself, 0.45 s after a good answer.
- Settled by Anna, 2026-12-18: the app measures the time of a level. It is the sum of its rounds, from the first question. The words screen does not count, and a question counts for one minute at most. The levels show the best time.
- Settled by Anna, 2026-12-18: a round has 6 questions, because 10 were too long. 5 correct answers of 6 pass it. Five rounds pass a level, and open the next one.
- A wrong answer comes back later in the round. Nobody loses a point or a life.
- Points: 5 with the signs, 10 without them, and up to 5 more for a regular rhythm.
- Each language has its own words, level and points.
- The ranking of a group sorts by level, then by points.

**Fixture**

1. Mary has the dialog open. Paul keys "SALUT". Mary hears each dot and each dash while he keys, with his exact rhythm.
2. Mary is offline. Paul keys "OUI". Mary opens the app later, and the dialog has a mark. She touches the circle and hears the hand of Paul, with his rhythm.
3. Paul turns the code on. He sees dots and dashes in place of circles. Mary still sees circles.
4. Paul is in a train with no network. He keys "AMI". The circle waits. The network returns, and the message goes.
5. Dan joins the group Harmony II. He hears the messages of the group.
6. Paul and Mary each start a dialog together while they are offline. They have one dialog: its id comes from its two persons (settled in serving.md).
7. Paul tries to change a message that is closed. The server refuses.
8. Paul keys fast, and his thumb touches a circle. The app takes a mark and plays nothing.
9. Louda starts in French at level 1, round 1. She touches the circle, hears "le" and sees its signs, with no choices. The choices show, and she chooses "le". She gets 5 points.
10. Louda hears "tu" in round 4, with no signs. She keys "tu". She gets 10 points, and more for her rhythm.
11. Louda keys "t", then "a" for "u". The "t" is green, the "u" is red with its right sign, and the word is failed. She touches the cross. "tu" comes again later in the round.
12. Louda passes round 5 of level 1. Level 2 opens, and Paul sees her at level 2 in the ranking of Harmony II.
13. In Harmony II, Dan has level 2 and 410 points. Paul has level 2 and 640 points. Paul is before Dan.

14. Paul closes the app with no network, after he keyed "AMI". He opens it again in the train. The dialogs are there, and the circle still waits.
15. Louda passes a round in a train. Her points show at once. The network returns, and Paul sees them.
16. Mary and Paul both key in the same dialog with no network. The network returns, and both messages are there, in the same order for each of them.
17. Paul keys in a train, and the network stops for 2 seconds. Mary hears a pause, then the rest. No dot becomes a dash.
18. Mary and Paul key at the same time. Each one hears the other.
19. Paul types "merci mary" in the helper and sees its signs. He keys "MER", waits 6 seconds, keys a wrong letter, then keys "CI MARY". The message has no wrong letter and no long pause.
20. Mary sets the end of a message to a button. She waits 10 seconds between two letters, and the message stays open.
21. Louda is not sure. She touches the circle again. The choices hide, the sound plays, and the choices come back in the same order.
22. Louda is in no group. She learns, and sees her own level and points only.
23. Paul opens Harmony II one time. In the train, he opens its ranking for the first time. The answer is complete.
24. Louda has passed rounds 1 and 2 of level 2. She touches level 2, and sees round 3 as the next one, with rounds 4 and 5 in grey. She plays round 1 again and gets 6/6. Her best score changes, she gets her points, and the time of the level does not change.

**Technical decisions**

Proposed, except where a line says "Settled". The open notes can change them.

- The usual stack: ReScript 12, React 19, tilia, @tilia/query, Tailwind 4, Vite 8, Vitest. One carve per feature in `src/domain/feature/`, views in `src/view/`, the world injected in `src/service/`.
- Static sketches come first, each with a temporary entry in the main menu, for a review on a phone.
- Settled by Anna, 2026-12-18: the croquis runs on the Serving proposal, with offline support. A fake radif in memory answers `find`, `watch` and `push`. The dev server holds it, so two devices can talk.
- Settled by Anna, 2026-12-18: a connected person hears the exact timing of the hand, live.
- Live: each mark goes complete, when the finger goes up, with the silence before it. The device of the reader plays it 450 ms later. This delay hides the variations of the network, so the rhythm is exact.
- Settled by Anna, 2026-12-18: with the helper, each letter goes live when it is correct, with its exact rhythm. The reader hears it one letter late, and never hears a wrong letter. With no helper, each touch goes live.
- Settled by Anna, 2026-12-18: a dialog is private to its two persons. morse is a toy app: each dialog and each group is live, and the written message is enough of a trace. Guarded persons and auditable places are for the school apps, not for morse. The needs for radif are in `docs/radif-needs.md`.
- Settled by Anna, 2026-12-18: full offline comes very soon. A device holds whole places. radif proposes the "full sync" of tilia/query.
- Live: a late signal makes the delay longer. It never changes the length of a mark.
- Live: a signal is not stored. The Message row goes in one `push` when the message ends, with all its marks. So a lost signal loses nothing.
- Live: the gate needs a fourth call, `signal`: it goes to the watchers of a place, and asks the same right as a Message in this place. This is a finding for serving.md ("The gate has no part made for chats").
- Live: each person of a group has a different pitch, so two hands at the same time stay clear.
- Offline: the store of @tilia/query is the store of the device, in IndexedDB, with its outbox. The fake radif gives it `fetch`, `push`, `lookup` and `merge`, through `Store.custom`.
- Offline: the device keeps each place of the person whole, with one open query for each place (`src/service/Rows.res`). No `lookup` is necessary.
- Offline: the words and the sounds are in the app, so the learning game needs no network. The points wait in the outbox.
- Offline: a service worker keeps the app itself. It needs HTTPS on a phone: `tailscale serve` gives it.
- @tilia/query 0.2.0 has no answer for "what changed" and no kept query. The croquis makes them in its own binding, and the result is a finding for serving.md.
- Model: `Dialogue` is a place. Seats are `Membership` rows. A `Message` row has `author`, `alphabet`, `marks` (durations in ms: down, up, down…). A `Progress` row in the Home of the person has `language`, `level`, `round` and `points`.
- Settled by Anna, 2026-12-18: one ranking for each group, and no Progress place. A `Score` row in each group has `author`, `language`, `level` and `points`. Only its `author` writes it. The device writes one Score for each group of the person: a copy that no rule of the gate can check, so a finding for serving.md.
- Settled by Anna, 2026-12-18: a person finds another person with a link, and no list shows all the persons. The link has the id of its person, and the one who opens it starts the dialog. "+" shows the persons of my dialogs and groups.
- The marks are the truth. The text is derived from the marks and the alphabet, so a message keeps the hand of its author.
- Only the `author` writes a Message, one time, when it ends. It never changes, so it needs no `done`.
- The chat and the game use the same key and the same decoder. The letter limits adapt to the speed of the person.
- Known limit: in the helper and in the game, a first hand faster than about 70 ms for a dot can stay refused, because its dash looks like a dot of the start speed.
- The key listens to pointer events, with `touch-action` set on its zone.
- Sound: Web Audio, one oscillator with a short ramp, to prevent clicks. The first touch opens the audio on iOS.
- Languages: interface and words in French, English and German. `alphabet` is a field from the start, so Greek or Russian needs no change of the model.
- The words are data, one file for each language, with the level of each word.
- The decoder, the timing, the rounds and the points are pure functions, with tests.

## Plan

- [x] Anna answers the notes
- [x] Static sketches: learning first, then chat, then ranking (`src/sketch/`)
- [x] Anna reviews the sketches on the phone
- [x] Tests from the fixture, red first
- [x] Key, decoder and sound. To try on a phone: the sound on iOS, and the feel of the key.
- [x] The learning game, on this device: `src/domain/feature/Learning.res`, the words in `src/domain/Words.res`. The choice of the language is the language to learn.
- [x] Fake radif (`src/fake/`), dialogs and groups, live between two devices, with no network too. To try on two phones.
- [x] Ranking, from the points of the game
- [x] The interface in French, English and German: moved to its own card
- [x] List of findings for serving.md: `docs/radif-needs.md`
