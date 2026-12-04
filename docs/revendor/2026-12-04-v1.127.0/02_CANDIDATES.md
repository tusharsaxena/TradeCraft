# Candidates: LibKa0s v1.125.0 -> v1.127.0

Sources: `git -C ../LibKa0s log --oneline 46b24638..v1.127.0`, the v1.126.0 and v1.127.0 `CHANGELOG.md` blocks, and
the `Since` markers in the API documents of the two majors that moved (Widgets, Feed).

## A. Reached the addon on the re-vendor alone

- The v1.127.0 release itself: ForeverDB 5 and Recipes 1.1.1 are the bytes TradeCraft was built against at 46b24638.
  Nothing changes for the host. The tag only makes them a release.
- `DebugLogDiagnostics.lua`: one comment changed (minor stays 16).

## B. Host change required

1. **`btn:SetTint(token)` / `btn:GetTint()` on a header mark** (WidgetsHeader 4). Evidence:
   `docs/api/Widgets/version-31.4.7.18.3.8.8.7.4.2.2-docs.md:23-32`. Would touch the title-bar marks TradeCraft builds
   through Widgets' header (the Mats tree and shopping windows). Additive. No current TradeCraft surface shows a
   state on a mark, so there is no defect for it to fix.

## C. Whole-module adoption

1. **LibKa0s-Feed-1.0** (now minor 5, with `d.strata`). Evidence: `docs/api/Feed/version-5.7.6.3.3.3-docs.md`.
   TradeCraft does not look up Feed, and its craft tracker uses Toast. Additive in principle, but it would replace
   the tracker's Toast use. No recorded decline exists in `docs/` or the issue store.
