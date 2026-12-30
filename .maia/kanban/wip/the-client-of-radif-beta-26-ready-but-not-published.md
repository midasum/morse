# The client of radif beta.26, ready but not published

## Plan

- [x] Anna tries the new pen on a telephone, after a restart of `pnpm dev`: the sheet starts at zoom 3, a fast smudge has no torn blocks, and the brush that mixes stays fast with its 3 lanes
- [x] Copy the four files of beta.26 from `/Users/anna/git/radif/.maia/outbox/beta.26/` to `vendor/radif/`, change the version in `package.json` and in the overrides of `pnpm-workspace.yaml`, and install
- [x] Change `asks: true` to `consent: true` in `radif/morse.yaml`, in Group and in Dialogue
- [x] Migrate `.data/radif` with `radif migrate <folder> --copy <new folder>`, while no server runs
- [x] Run the tests and the build
- [x] Delete the files of beta.25 from `vendor/radif/`
- [x] Tell radif that the build is ready
- [x] Publish with `pnpm deploy`, only after radif says that its server runs 29-0

## To know

- db.midasum.com runs 29-0 since 2026-12-29: it refuses a client of 28-0.
- `radif migrate <folder> --copy <new folder>` migrates the folder itself. The new folder gets the old store.
- The old local store is in `.data/radif-28-0`.

## State (2026-12-29)

- The app with beta.26 and the latest pen is online at morse.midasum.com. Its source is committed on `main`, not pushed.
