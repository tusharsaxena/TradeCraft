# Execution plan: LibKa0s v1.131.1 -> v1.132.0

Gate before each commit: `~/.claude/dev-copilot/bin/ka0s-bounded luacheck .` at 0/0,
`KA0S_KIT_CLIENT=forever ~/.claude/dev-copilot/bin/ka0s-bounded lua tests/run.lua` with 0 failed (the Forever profile
is the only one, `tests/client_pin.lua`) and `python3 tools/seeds/test_matcats.py`; the 1500-line cap;
`docs/test-cases.md` regenerated and the README test badge moved when the count moves; new files refreshed from git
afterwards (`git rm --cached <f> && git checkout -- <f>`, CRLF here).

## Commit 1: RV-TC, the re-vendor

Both payloads whole from the tag, the provenance line rolled to v1.132.0 (the icon line kept), the prune, the docs that
name the vendored tag (`DEPENDENCIES.md`, the `docs/ARCHITECTURE.md` deviation row's re-check note), this bundle (`01`
to `04`) and the v1.131.1 span bundle. No 3g or 3j blocker, no dead stub mirror, no README credit change, nothing to
re-pin.

## Commit 2: RV-TC, the real-name check over test mode (candidate B1)

`tests/test_test_mode.lua` gains "test mode: never draws the player's real name or realm (LibKa0s#138)": the guard
installed on the fresh mock before any source loads (`opts.mock`), so every frame the addon builds records its strings;
a precondition that the guard answers the sentinel; test mode on (tree window, bar, tracker, shopping window, toast), the
sample tooltips' lines and the tree rows noted; no leak. Smoke TEST-5 (nothing names you in test mode) and DIAG-4
(Perf 19's `client:` line) added with empty Results.

## Commit 3: RV-TC, LibKa0s#135 S-2

`bar.backdropColorClassColor` and `bar.borderColorClassColor` (default off, `classColorSource = "player"`) in
`defaults/Profile.lua` and `settings/PageMatsBar.lua`, each immediately right of its swatch, Use the skin's color moved
to the next line; `modules/MatsBarSlot.lua`'s `rowColor` resolves through `NS.FollowColor` (class, skin, swatch; stored
alpha kept). Tests first: the precedence, the stored alpha, the unresolved class and the layout. Docs (`schema.md`,
`settings-panel.md`), smoke BAR-30.

## Commit 4: RV-TC, LibKa0s#135 G-31-follow-up and SD-1

The three one-tab pages' tab renamed for what it holds (Recipe list, Recipe tree, Shopping and tracker); the three
options-ui-§13 citations corrected; the four dead exports deleted with their doc mentions. Tests re-pinned to the new
tab names. Smoke PANEL-3.
