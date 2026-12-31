# Ready for radif, with kept places

Morse is live at https://morse.midasum.com, on the real radif at `https://db.midasum.com`. The progress of the game must stay: see the card "The progress of a device reaches radif".

## Plan

- [ ] Try the fixes on a telephone, at `https://morse.ma.midasum.com`: the messages scroll, a touch plays a message again, a red dot shows each message not listened to, the page stays above the keyboard.
- [x] Take the pen of epure at `d1fefbd`, without the option `~finger`, then test and build.
- [x] Take beta.27 of radif: the app warns when the storage of the browser fails, and the secret of a link leaves the address.
- [x] Take the pen of epure at `2c30800`: the eraser takes only the ink that it touches.
- [x] The game starts on an older browser: `Iterator.toArray` needs iOS 18.4 or Chrome 122, `toSorted` needs iOS 16 or Chrome 110.
- [x] Each error shows on the screen with a button "Copy" (`index.html`).
- [x] Publish them with `pnpm deploy`.
- [ ] Try on the live app: a link, a dialog, a group with the live sound, two tabs, and a telephone that had the old service worker.
- [x] Disable the workflow "Deploy to GitHub Pages" on GitHub, and remove `.github/workflows/deploy.yml`.
- [x] At the merge of `origin/main`, remove the file `CNAME` that GitHub added there. The one in `gh-pages` stays: `publish.mjs` writes it.
- [ ] Anna confirms the choices below.

## To confirm by Anna

- The game needs no sign-in. Chat and Ranking ask for it.
- "+" shows only the persons of the book: the ones who opened a link, or whose link the person opened. Radif refuses the others.
- "Invite a friend" makes a new link each time. It ends after 7 days, the default of radif.
- The name is asked one time, after the first sign-in.

## Settled by Anna

- 2026-12-30: when the messages of epure and radif with their latest changes arrive, adapt, build and publish with `pnpm deploy`. Anna gave the word for this publish. Then send radif one line when the page works again.
- This machine tests and builds, and `pnpm deploy` pushes only `dist` to the branch `gh-pages`. GitHub cannot install the packages of radif.
- The packages of radif are private, in `vendor/radif/`. Never commit a file of it: this repository is public.
- The dev server uses the real radif, with its real data.
- Each group is live.
- A link has a secret, works for one person, and ends.

## To go on

- The tab keeps the secret of a link in `sessionStorage` until radif accepts it (`src/view/Link.res`): a telephone can unload the page while the person reads the code in their mail.
- The storage fails in the worker, so `src/service/Unkept.res` tells the pages over a `BroadcastChannel`.
- The contract of radif is `.maia/inbox/from-radif-api 3.md`. Its model for morse is `radif/morse.yaml`.
- Only an email on the list of radif can make an account, or a person who opens an invitation link.
- Radif takes the pages of `https://morse.midasum.com` and `https://morse.ma.midasum.com` only, never localhost. Each address needs its own sign-in, with the code of the mail: its link opens the live app.
- `pnpm dev:local` has a radif on this machine, with no real data. Only the pages of this machine reach it.
- The gate does not know a new place until its push is saved. `Rows.make` keeps a place only when no write waits.
- In the page of a worker, a write shows a little later. Code that writes when a row is missing must remember what it wrote: see `Ranking.res` and `Home.res`.
- `persist` and `keep` need a SharedWorker: Chrome on Android has it from version 148. With no worker, a message that waits is lost when the page closes.
