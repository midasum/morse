# The errors of a public user reach the maker

## Plan

- [x] Put the button "Send" in the error screen (`index.html`), and "Copy" when the send fails.
- [x] Ask radif for the address.
- [ ] Radif deploys the address.
- [ ] Try "Send" from the live origin. The button is online since 2026-12-31.

## Technical approach

- `POST https://db.midasum.com/report`, in plain text, with no cookie and no referrer. A success means that the report is kept.
- The text has the errors, the name of the script file (the version of the app) and the browser. It has no name, and no address of the page: a link has a secret.
- The script is in `index.html`, in old JavaScript, so it works when the app does not start.

## Refused

- Send each error with no touch: the person decides what leaves the device.
- An email address in the page: the page and this repository are public.
