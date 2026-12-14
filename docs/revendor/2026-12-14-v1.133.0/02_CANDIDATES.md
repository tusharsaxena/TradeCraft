# Candidates: LibKa0s v1.132.0 -> v1.133.0

Sources: `git -C ../LibKa0s log --oneline v1.132.0..v1.133.0` (four commits, `01_DELTA.md`), the `## v1.133.0 —
2026-12-14` block of the tag's `CHANGELOG.md`, and `docs/api/DebugLog/version-24.17.2.6-docs.md`. 3g found no blocker.

## A. Delivered on the copy (no host change)

- **DebugLogWindow 6, the console folds to its title bar** (LK-139, LibKa0s#139, ruling D9): `/tc debug` opens a
  console with Copy | Clear | minimize | settings | close; the fold is the session's, needs no host field, and draws the
  `minimise` / `expand` art from this addon's copy (declared in this commit).

## B. Host change required

None in the library delta. The rollout's adoption for this addon (WidgetsHeader 5's `spec.minimize` and `W.Fold`,
already in the payload since v1.132.0, declined "not now" there) is item MIN-TC of the M6 addendum, carried by the
commits after this re-vendor.

## C. Whole-module adoption

Unchanged: the unconsumed majors did not move; their declines stand (`2026-12-09-v1.130.0/03_DECISIONS.md`,
`2026-12-13-v1.132.0/03_DECISIONS.md`).
