# A new version reaches each telephone

## Fixture

- The app comes back on the screen, and the person does nothing: it loads the new version by itself.
- The person draws, plays or keys a message: a bar shows "New version" and "Update". At the end of the work, the app loads the new version.
- A version comes for the first time on a device: nothing loads again.

## Plan

- [x] Build the rule, with its tests (`Update.res`).
- [x] Look for a new version when the app comes back on the screen (`Versions.res`).
- [x] Try three versions in Chrome.
- [x] Publish with `pnpm deploy`.
- [ ] Try it on an iPhone, from the home screen, with the next version after this one.

## Decisions

- Work is: a game, a message that plays, a touch of the key, a text in a field, the wait for the code of the mail, a drawing, and a write that is not sent. A screen says it with `Live.useWork`.
- The app waits one second with no work before it loads: between the end of a message and its write, nothing says yet that it waits.
- "Update" during the work asks first, because the work is lost.
