# Candidates: LibKa0s v1.133.0 -> v1.134.0

Sources: `git -C ../LibKa0s log --oneline v1.133.0..v1.134.0` (`01_DELTA.md`), the `## v1.134.0` block of the tag's
`CHANGELOG.md`, and the run's host brief (Ka0sAddonsCommonTasks
`docs/2026-12-15-FADE_AND_FOLDED_MARKER/plan-data/api-brief.md`). 3g's one blocker is fixed in the copy's commit.

## A. Delivered on the copy (no host change)

- **The library's own windows fade** (LK-FADE, LibKa0s#98): the debug console (`/tc debug`), the copy window, the perf
  panel and the waypoint arrow fade in and out with the library defaults (on, 0.2 s, 0.2 s), or the owner's config once
  registered (B1).

## B. Host change required

- **B1 The fade (WidgetsFade 1, Options 9's `FadeRows`):** the General > Window tab, `W.RegisterFade(addonName, ...)`,
  and the addon's own windows and HUD displays through the fader.
- **B2 The fold's mode marker (WidgetsHeader 6, `spec.marker`):** replaces `NS.TreeChrome`'s hand-built folded title
  word (`TEST · TradeCraft - <name>`, the test-sim re-look's TS-1).

## C. Whole-module adoption

Unchanged: the unconsumed majors did not move; their declines stand (`2026-12-09-v1.130.0/03_DECISIONS.md`,
`2026-12-13-v1.132.0/03_DECISIONS.md`).
