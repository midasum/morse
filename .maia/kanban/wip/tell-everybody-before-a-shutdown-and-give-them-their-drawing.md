# Tell everybody before a shutdown, and give them their drawings

## Plan

- [x] Settings: "Download my drawings", one ZIP with the drawings sent and received.
- [x] `pnpm notice "<text>" [YYYY-MM-DD]`, and `pnpm notice --clear`. `--dry-run` publishes nothing.
- [x] Ask radif for the command that writes to all the accounts.
- [ ] Try the download on an iPhone.
- [x] Publish with `pnpm deploy`: a notice shows only in this version and the next ones.
- [ ] Radif has the command.

## Decisions

- The notice is a file beside the app, so it needs no new version. The app reads it at each opening, and when it comes back on the screen.
- The person can close the notice. It comes back at the next opening.
- The download takes two touches: a telephone opens its list only just after a touch.
- The device knows the last 1000 messages of each dialog: older drawings are not in the ZIP.
