Delta: LibKa0s v1.130.0 -> v1.130.1

The payload is the LibKa0s tag `v1.130.1` (annotated tag object `871239e8`, on the release-record commit `0fb3ee3e`;
pushed, `git -C ../LibKa0s ls-remote --tags origin v1.130.1` prints
`871239e8ba0c0380a5b6a9b85906fbc7042b695f refs/tags/v1.130.1`), taken with
`git -C ../LibKa0s archive v1.130.1 LibKa0s testkit tools | tar -x -C <scratch>/new`, never the working tree. This is
TradeCraft's re-vendor in the 2026-12-10 side-findings run (branch `feat/2026-12-10-side-findings`). No owner is
present; the run lead's ruling stands in for the interview (see `03_DECISIONS.md`). Written before the copy.

v1.130.1 is a kit-only patch: every LibStub minor stays at its v1.130.0 value and the test kit moves from revision 73
to 74 (`run-automated-tests.sh` reads perf rows wider than five columns; LibKa0s `CHANGELOG.md`, *v1.130.1*).

## Step 0 (this addon)

Run for TradeCraft alone (the roster walk of Step 0 restricted to this repo; the run is fenced to it):

```
TradeCraft  2026-12-09-v1.130.0  base v1.129.0  vendored-before v1.129.0@6f464a8  ok
```

The newest single-tag bundle's base agrees with the provenance line before its re-vendor commit `6f464a8`. No
correction owed.

## Base (3a)

- `grep -n '[Bb]undles' CLAUDE.md` gives line 50:
  `Bundles [LibKa0s](https://github.com/tusharsaxena/LibKa0s) v1.130.0 (MIT).`
- `git log -1 --format=%H -- libs/LibKa0s tests/_kit` gives `6f464a8`, and its `CLAUDE.md` names v1.130.0. The two
  answers agree. `git log --format='%h %s' 6f464a8..HEAD -- CLAUDE.md` prints one commit, `2351bab` (a docs sync),
  which leaves the provenance line alone.
- `git -C ../LibKa0s archive v1.130.0 LibKa0s testkit` extracted and compared: `diff -rq` against `libs/LibKa0s`
  prints only the 206 icon entries the addon does not declare and `media/sounds/callout` (no `LibKa0s sounds:` line,
  so none); against `tests/_kit` it prints nothing. The payload is v1.130.0's.

The base is **v1.130.0**. `git -C ../LibKa0s log --oneline v1.130.0..v1.130.1` lists three commits after the v1.130.0
merge: `67f4cb8f` (kit revision 74), `8fbfb952` (v1.130.1) and `0fb3ee3e` (its release record).
`git -C ../LibKa0s diff --stat v1.130.0 v1.130.1 -- LibKa0s testkit` ends
`3 files changed, 36 insertions(+), 14 deletions(-)`: `testkit/README.md`, `testkit/framework.lua` and
`testkit/run-automated-tests.sh`. Nothing under `LibKa0s/` changes.

## Actual version (3b)

`grep -hoE 'local (MAJOR, )?[A-Z_]*MINOR *= *("[^"]+", *)?[0-9]+' libs/LibKa0s/*.lua` gives 113 constants, v1.130.0's
minors (Core 21, Options 41, OptionsWidgets 48, WaypointArrow 4 and the rest). The line and the bytes agree.

## Per-file minor delta (3c)

The tag's `LibKa0s/LibKa0s.xml` lists 113 Lua files (113 at v1.130.0). 3c's loop over them prints the same constant in
the `old:` and `new:` column for every one of the 113: **no file moved a minor.** No file is new and none is removed.
No cross-major skew.

## Diffs (3d)

Before the copy:

- `diff -rq --strip-trailing-cr <scratch>/new/LibKa0s libs/LibKa0s` and the byte diff print only `Only in
  <scratch>/new/LibKa0s/media/...` lines (the undeclared icons and `media/sounds/callout`). Content and bytes clean.
- `diff -rq --strip-trailing-cr <scratch>/new/testkit tests/_kit` and the byte diff both print `README.md`,
  `framework.lua` and `run-automated-tests.sh` as differing: the tag moving ahead of revision 73.

Nothing has forked.

## Consumption map (3e)

`grep -rnoE 'LibStub\("LibKa0s-[A-Za-z]+-1\.0", true\)' . --include='*.lua' --exclude-dir=libs --exclude-dir=tests
--exclude-dir=docs` names Bus, Compat, Core, DebugLog, Env, ForeverDB, Launcher, Lifecycle, Media, Options, Perf,
Pool, Recipes (2 sites), Schema, Skin (2), Slash, Toast, Tooltip (11), TooltipBlock, WaypointArrow and Widgets,
unchanged from v1.130.0. (The command spec's `grep -v '/libs/'` form does not filter here: `grep -r .` prints the
paths without a leading `./`, so `libs/...` carries no leading slash; the `--exclude-dir` form is the same read.)
Export, Feed, Callout, Charts, Verdict, Sim, IconBrowser, Item and Role are not looked up by the host.

## Kit revision (3f)

`grep -n 'Kit.VERSION'` gives 74 in the extract's `testkit/framework.lua` and 73 in `tests/_kit/framework.lua`.
Both payloads are copied whole in one commit (the v1.9.0 / kit 11 pairing rule; here only the kit's bytes move, and
the library copy is a no-op). No TradeCraft suite pins `KIT_VERSION` (`grep -rn KIT_VERSION tests --exclude-dir=_kit`
is empty).

## Contract delta (3g)

No major moved a minor (3c), so no library contract can have moved under an unchanged signature. The one document in
range is the kit's: `docs/api/testkit/version-74-docs.md` (header lines 7-17; *What changed*, lines 23-60; *What a
consumer owes*, lines 62-67) against `version-73-docs.md`. Its change is to `run-automated-tests.sh`'s perf-row
predicate: five-field rows with an integer second field count exactly as through revision 73 (line 40), and "A
five-column table renders byte for byte as it did through revision 73" (lines 48-49). TradeCraft's `tests/perf.lua`
prints five-column rows: its last two bundles' `manifest.json` both record `"scenarios": 28`
(`docs/automated-tests/20261209-220036/`, `docs/automated-tests/20261209-192220/`). Not a contract change here.

- `grep -rn '__Attach[A-Za-z]*' . --include='*.lua' --exclude-dir=libs --exclude-dir=Libs --exclude-dir=_kit` prints
  nothing: the host supplies no member through an attach seam.

### Blockers

None.

## Span bundle (3h)

The listing (the audit's payload walk plus the provenance rolls on `CLAUDE.md`, since the store's horizon
`2026-12-04 00:00`) prints `v1.125.0`, `v1.127.0`, `v1.129.0` and `v1.130.0` as vendored; the store records
`v1.127.0`, `v1.129.0` and `v1.130.0`. `v1.125.0` is the scaffold's first adoption (`3095787`), the base named on line
1 of `2026-12-04-v1.127.0/01_DELTA.md`; a first adoption is `wow-new-addon`'s, as `2026-12-08-v1.129.0/01_DELTA.md`
(*Span bundle*) ruled and `2026-12-09-v1.130.0/01_DELTA.md` repeated. No span bundle is written.

## Icon declaration (3i)

`grep -n 'LibKa0s icons:' CLAUDE.md` gives line 51, the next non-blank line under the provenance line: `add, cart,
chevron-down, chevron-left, chevron-right, chevron-up, clear, close, confirm, copy, dash, external-link, info, lock,
move, reset, settings, task, transfer, unlock, volume-high` (21 names, all Open Iconic). Kept: no payload file changes
in this range, so no new library draw exists, and the tag's `docs/releasing.md` change (three lines: the semver
example, the v1.130.1 note, the provenance example) leaves the *Library-drawn icons are the host's to declare* table
(from line 723) alone. Hand lists have drifted before (KickCD `tests/test_mediasetup.lua:28`, WhatGroup
`tests/test_mediasetup.lua:19`), and the owner's in-client smoke is the backstop for a name the host forgot to
declare.

## Whole-folder icon tests (3j)

`grep -rn "media/icons\|lib.ICONS\|\.ICONS)" tests --include='*.lua' | grep -v '/_kit/'` finds
`tests/test_recipe_tree.lua:593-600`, which opens the file of each art name the code uses and accepts it only when
declared. It reads declared names only, so the prune cannot turn it red. No blocker.

## Dead stub mirrors

`grep -rn '__releaseChrome' . --include='*.lua' --exclude-dir=libs --exclude-dir=_kit` prints nothing.

## Deviation rows re-checked at this re-vendor

`docs/ARCHITECTURE.md` `## Documented deviations`, the library-stack-§7 row (`btn.__tip` on three header marks):
its trigger is "every re-vendor of LibKa0s". Widgets does not move in v1.130.1 (still minor 32), so still no public
tip setter. The row stands.
