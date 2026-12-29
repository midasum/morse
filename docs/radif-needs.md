# What morse needs from radif

For the design of the new gate, `serving.md` in radif. Written on 2026-12-18.
Nothing here is built on radif yet: the app has its learning game on the device
only. Where a line says "Anna", she decided it. The rest is a proposal.

## The app

People talk in morse, in dialogs and groups, and learn it together. A touch on
the screen is a mark. A message is the durations of its marks, so it keeps the
hand of its author. Persons who are connected hear each touch live, with its
exact rhythm. The app also works with no network.

| Row | Place | Who reads | Who writes |
| --- | ----- | --------- | ---------- |
| Dialogue | A place, with the bar `none` | Its seats | Its admin |
| Message: `author`, `alphabet`, `marks`, `drawing` (a PNG file, with no marks) | Its Dialogue | The seats of the Dialogue | Its author, one time: it never changes |
| Score: `author`, `language`, `level`, `points` | Each group of the person | The seats of the group | Its author |
| Progress: `language`, `level`, `round`, `points`, `times`, `scores`, `length`, `known`, `letters`, `revision` | The Home of the person | The person | The person |

## What fits in Serving

- A dialog or a group is one place. Its seats say who reads.
- A message is one `push`, when it ends. The device needs no second write.
- The outbox, the kept place and the claim `local` give the offline work.
- `watch` on the place gives the messages of an open dialog.
- "My seats", with the last stamp of each place, gives the list and the unread
  marks.

morse needs no service, no search, no count and no join.

## What it needs

| # | Need | Test |
| - | ---- | ---- |
| M1 | **A live signal that nobody stores.** It goes to the watchers of a place. | Paul puts his finger down. Mary has the dialog open, and hears the tone about 250 ms later. The store has no new row. |
| M2 | **An auditable place refuses signals.** (Anna) | Dan teaches Noah. The device of Dan, with a changed app, sends a signal in their dialog. The gate refuses it, and Noah receives nothing. The messages still pass, as rows. |
| M3 | **Who is connected.** | Mary opens the dialog. Paul sees her as connected. She closes the app, and the mark goes. |
| M4 | **A row that its author writes one time.** | Paul sends a message. His changed app then pushes other marks for this message. The gate refuses. Mary cannot write a message with Paul as the author. |
| M5 | **The last messages.** | Mary opens a dialog of 4 000 messages. Her device receives the last 50. |
| M6 | **One order for all.** | Paul and Mary both send a message with no network. The network returns. Each of them sees the two messages in the same order. |
| M7 | **One dialogue for two persons.** | Paul and Mary each start their dialog with no network. The network returns. They have one dialog, with the messages of both. |
| M8 | **A ranking in a group.** | Louda passes a level. Her device writes her Score in each of her groups. Paul sees it in Harmony II, and cannot write it. |

## M1: the signal

Proposal: a fourth call, `signal`, beside `find`, `watch` and `push`.

- It names a place and has a small content. For morse: the id of the message to
  come, "down" or "up", and the time of the finger.
- It asks the right to write a Message in this place.
- The gate writes the author from the session, so a device cannot use the name
  of another person.
- The watchers of the place receive it. It has no stamp, no row and no Event.
- It never waits in the outbox. With no network, it is lost. The Message has
  all the marks, so nothing is missing after its `push`.
- It has a limit of size and of rate. A hand makes about 10 to 25 signals in a
  second, and a group can have 30 watchers.
- A seat that ends closes the watch, and so the signals too.

A `push` for each mark was the other way. It writes about 10 revisions in a
second for one hand, for data that nobody reads later.

## M2: no signal where the communication is auditable

Anna, 2026-12-18: "for auditable communication (like teacher / student) we
should forbid this."

The reason: a signal leaves no trace. A person can key a text, erase it before
the end, and send no message. The other person heard it, and no auditor can
read it. Live sound, erased letters and typing marks all have this hole.

Proposal:

- The default is no signal. A class of place allows it. So a model that forgets
  the question is safe.
- A place can forbid what its class allows. It cannot allow what a place above
  it forbids. So the admin of a school forbids signals for the whole school.
- The gate refuses the call. A rule in the app alone protects nothing.
- A refused signal gives a reason, and the app then shows "this dialog is not
  live" before the person starts to key.
- In such a place, a message arrives when it ends, as a row. It never changes,
  and its author cannot remove it without a trace.

## Open

1. Is M3 a signal too? "Mary is connected" has no content, but it tells when a
   person is awake. Does an auditable place show it?
2. Does an auditable place keep a removed message, or only the Event of the
   removal?
3. M7, settled on 2026-12-18: the id of a dialog of two persons comes from the
   ids of the two Authors. Still a proposal: the gate refuses a dialog when its
   writer is not one of its two persons, with the same answer if it exists or
   not. The fake does this.
4. M4 needs "a field says who writes", which is not agreed, and a field that
   only the creation writes.
5. M8: one Score for each author and language in a group. This can be an
   invariant: `count(scores of this author and language) <= 1`. No rule can
   check that the points are honest.
6. Dan joins a group. Does he hear the messages from before?

## The answer of radif, 2026-12-18

The radif session added morse to `serving.md` (needs N11 to N14) and wrote
`stories/later/morse.yaml`. Anna has not agreed on these points yet. The fake
radif follows them, and keeps each one easy to change.

1. A signal goes on the socket that watches the place. So it needs an open
   watch. `signal(place, content)` stays the function that the app calls.
2. The gate writes the author, and checks the right to write a Message in the
   place. No row, no stamp, no Event, no outbox.
3. No signal by default. A class allows it. A place above can forbid it for
   each place under it. The app sees the refusal before the person keys.
4. Only the creation writes the fields of a Message. A second push on the same
   id is refused.
5. The order for all is the order in which the server saves the rows. A message
   that a person keyed offline can move when the network returns.

Two limits that this file missed:

- A Dialogue has the bar `none`, so no auditor reads it. An auditable dialogue
  needs a read-only seat for the auditor.
- A school forbids signals only in the places under it. A dialogue that Dan
  makes in his Home is outside this rule.

radif wants from the fake: the rate and the size of the signals, and how the
reorder of offline messages looks to a person.

## Decisions of Anna, 2026-12-18

The radif session sent them. They win over the sections above where the two
differ.

- "A place says who reads, a field says who writes." A Message is written by its
  author, one time. The fields of a Score state `author`.
- "Dialogs are private to the two people." There is one kind of dialogue: two
  persons, the bar `none`, no auditor.
- A guarded person, such as a child, has no dialogue.
- "A guarded person cannot enter a place with signals." So a group with signals
  refuses a guarded person.
- "Mary reads each place that Noah reads, and writes nothing." Mary is the
  guardian of Noah.

The effect on morse, decided by Anna on the same day: morse is a toy app, and
does no more than a chat app of today.

- morse has no guarded person, no auditable place and no second kind of group.
- Each dialog and each group is live. The message is written when it ends, and
  this is enough of a trace here.
- The rules on guarded persons and on auditable places are for the school apps.
  M2 leaves the needs of morse.

In the design of radif:

- Only a class allows signals, and no class does by default. The proposal "a
  place above can forbid them" is gone: morse has no story that needs it.

Still open: one Score for each author and language, who is connected (M3), a
removed message, one dialogue for two persons (M7), the messages from before a
join.

## Full sync, 2026-12-18

Anna: "Full offline WILL be needed very soon." So a device must hold whole
places, and answer any query on them with no network.

| # | Need | Test |
| - | ---- | ---- |
| M9 | **A place is whole on the device.** | Paul opens Harmony II one time. In the train, he opens its ranking for the first time. The answer is complete, with no network. |
| M10 | **A long time with no network.** | Paul uses morse for two weeks with no network, and closes the app each day. Nothing is lost. Then he syncs. |
| M11 | **Two devices sync with no server.** Anna asks if this is possible. | Paul and Mary are in a hut with no network. Paul keys a message. Mary receives it from his phone. Later, the server takes the same message one time. |

A Message is a simple first case for M11: its author writes it one time, and
nobody changes it.

## Findings of the croquis, 2026-12-18

The croquis runs on `@tilia/query` 0.2.0 and a fake gate (`src/fake/FakeRadif.res`)
that follows `api.md`: `find`, `watch`, `push` and `signal`. It has 162 tests, and
a check with three browsers on one server.

| # | Finding | Effect |
| - | ------- | ------ |
| F1 | **A signal is one mark**: a silence and a length, 2 integers. With the helper it is one letter, 12 integers at most. | A hand of 100 ms for a dot sends 5 signals each second at most, and a hand of 60 ms sends 8. The fake accepts 64 integers. It has no limit of rate yet. |
| F2 | **The reader plays a mark 450 ms after its end.** | The rhythm stays exact when the delay of the network changes by less than 450 ms. A later mark makes a pause, and its length does not change. |
| F3 | **The same write again needs a comparison.** The gate adds `order` to a Message, so the row of the gate is not the row of the device. | The gate compares the fields of the author only. `api.md` must say which fields count. |
| F4 | **Two devices make the same dialog.** The gate answers the first row to the second device. | The watch can bring this row before the answer of the push. `@tilia/query` then sees a conflict. The binding needs a `merge` that takes the row of the gate. radif must supply it. |
| F5 | **A dialog needs three writes, in order**: the place, then two seats. | With no seat, its author cannot read the place. A push of many writes must keep its order. |
| F6 | **A watch can wait for a right.** Paul makes a dialog with no network, and his device watches a place that the gate does not know. | The fake keeps the watch and opens it with the first seat. It gives no reason, so it tells nothing about a place. |
| F7 | **One open query for each place makes full offline work**, with no change of `@tilia/query`. | Each start of the app downloads each place again, because the stamp is not stored. A network that returns gets the changes only. `follow` and `keep` correct this. |
| F8 | **An offline message moves.** It is last on its device, then takes its place in the order of the gate. | Paul sees his message go below the ones that Mary sent before. |
| F9 | **A Score is a copy that the gate cannot check.** | A person can write any level. This is acceptable in a toy app. |
| F10 | **A person finds another person with a link**, settled by Anna. Nobody lists the names: a device asks an `Author` by its id. | The link of the fake has only the id of Paul, and no end. The id is not a secret: each member of a group reads it, and can write to Paul. The real gate will refuse this dialog, because it asks for a trusted Contact (`stories/direct-seat.yaml` in radif). Open in `api.md`: a link with a secret and an end time, which gives the two Contacts. In the code, `invited` opens the link and `starts` starts the dialog, so the first one can change alone. |
| F11 | **The progress of two devices needs a check of the revision.** Two devices of one person write with no network, then both come back. | If the last write wins, the gate keeps the progress of one device only. In the fake, a Progress has the `revision` that the device read. The gate refuses a write on an older one, and answers `conflict` with its row. The device joins the two and writes again. radif must supply this check. |
| F12 | **The texts of a Progress are the ones of the device**: the best time of each level, the best score of each round of `length` questions, the count of each known word, the best letters game. | The gate reads none of them, and limits their length. The largest one now has 276 letters. |

Not tried: a real phone, two tabs of one person, and a place with thousands of rows.
