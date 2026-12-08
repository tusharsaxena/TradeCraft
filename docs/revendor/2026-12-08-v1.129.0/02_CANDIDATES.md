# Candidates: LibKa0s v1.127.0 -> v1.129.0

Sources: `git -C ../LibKa0s log --oneline v1.127.0..v1.129.0`, the v1.128.0 and v1.129.0 `CHANGELOG.md` blocks
(LibKa0s@v1.129.0 `CHANGELOG.md:13-254`), the `Since` markers in the new API documents of the majors that moved, the
M3 hand-off (Ka0sAddonsCommonTasks `docs/2026-12-08-COLLECTION_SWEEP/plan-data/m3-handoff.md`) and the
`adoption-prompt.md` index's "Do not hand-roll" column. The sweep's plan (`01_SPEC.md` §6) pre-decides the mandated
adoptions; they are listed here as decided, not offered.

## A. Reached the addon on the re-vendor alone

- LKA-7's lint rename across seventeen files (an unread receiver named `_`): every colon call lands as before.
- TooltipBlock 2 (LIB-IS-43): `LineFont` reads each font once; the item tooltip block's refill is cheaper.
- Toast 5, Core 21, WidgetsDragHandle 19 (LKA-25): a secret size takes the fallback where it raised. The tracker's
  toast and the windows' resize bounds are the paths that reach it.
- Recipes 2 (LKA-20): an empty answer is a fresh table. TradeCraft only counts and iterates them.
- ForeverDB 6 (LKA-21): the base load is refused in combat by the library too (TradeCraft already refused it).
- Kit revisions 71 and 72: `afterSuite`, a cheaper `M.__fire`, the hook record and `Kit.flushNotes`.

## B. Host change required

Mandated (`01_SPEC.md` §6; ordered as the plan lists them):

1. **`Skin.Escape` / `S.Escape`** (Skin 19, LIB-TC-35; `docs/api/Skin/version-19.1.28.11.20.19.2.1.21.1.4.10-docs.md:23-34`).
   Touches `core/SkinSetup.lua` `NS.SkinEscape`. Replaces host code, byte-identical by contract. Item TC-35.
2. **`Footer(parent, { pixelStopAt = frame })`** (CorePixel 3, Widgets 32, ISS-LK132;
   `docs/api/Core/version-21.3-docs.md:29-37`). Touches `core/WidgetsSetup.lua` `NS.MakeFooter`. Additive hardening;
   the footer deviation row was already retired at v0.2.0's M3, so none to retire.
3. **A row's `tooltip` as `fun(): string?`** (OptionsWidgets 47, ISS-LK133;
   `docs/api/Options/version-40.5.47.3.7.2.9.18.3.1.4.21.1.13.7.5.8.8.12.2.1.2.5.2-docs.md`, *Function tooltips*).
   Touches `settings/Pages.lua` (`list.elsewhere`), `locales/enUS.lua`, `tests/test_schema.lua`. Additive.
4. **`O.TextRow(ctx, text, { gapBelow = true })`** (OptionsWidgets 47, ISS-LK127; the same document, lines 24-28).
   Touches `settings/PageMatsBar.lua` (the Order tab's note, the one site in `inputs/issue-LK-127.md`). One visible
   8 px gap.
5. **`O.SkinNoticeArm`** (OptionsSkinPickerQueue 2, LIB-PCS-25): mandated only where `NOTICE_RETRY` exists.
   `grep -rn NOTICE_RETRY --exclude-dir=libs --exclude-dir=tests .` is empty here, so it does not apply.

Lead-decided (Steps 5 to 7, the run lead's standing rule: adopt a clear win that retires host code or a gap, has no
behavior regression and is testable headlessly):

6. **Slash descriptor `isPerfHeld`, `Sl:PerfHeldLine()`** (Slash 24, LIB-ABT-6; `docs/api/Slash/version-24.2-docs.md:49-68`).
   Touches `settings/Slash.lua`, `core/LifecycleSetup.lua`. Fixes a live defect: under the perf hold alone six
   feature verbs ran, `unlock` writing the profile (slash-commands-§7 step 7).
7. **Drop `Classify:LoadSources`' own combat guard** (ForeverDB 6, LKA-21; `docs/api/ForeverDB/version-6-docs.md:29`).
   Replaces one host line, but the host's guard is broader (it refuses even when ForeverDB is already loaded).
8. **`Core.PixelStop(root)` on the tracker and the mats bar** (CorePixel 3). Additive; both are UIParent HUDs.
9. **`place = { width = n | fn }`** (WidgetsDragPlace 3, ISS-LK131). The mats bar's handle reads plain geometry.
10. **`O.Section(ctx, label, { gapAbove = true })`** (OptionsWidgets 47). No copied gap in the host.
11. **`lib.CreateMediaPicker`** (OptionsMedia 5, LIB-LKST-17). No host picker.
12. **DebugLog descriptor `unchangedSuffix`** (DebugLog 24, LIB-CM-17). No host counter.
13. **Kit `M.__hooks()` / `M.__fireHooks()`, `Kit.flushNotes`** (kit 72). Test-side: used by the adoptions above.

## C. Whole-module adoption

14. **LibKa0s-Export-1.0** (new, ISS-LK122; `docs/api/Export/version-1.1-docs.md`). No export surface in TradeCraft.
15. **LibKa0s-Feed-1.0** (FeedModel 8, FeedRow 8). Not consumed; the tracker's notice is a Toast. Unreached at the
    v1.127.0 bundle, with no recorded decline.
16. **LibKa0s-Sim-1.0** (Sim 7: `panel.onShown`, `panel.close`). Not consumed; test mode is TradeCraft's own.
17. **LibKa0s-IconBrowser-1.0** (IconBrowser 4: `fileIdOnly`, `onPickerOpen`). Not consumed.

Verdict, Callout and Charts moved minors too (LKA-7 and the library's own #127 notes) and carry no new host member;
TradeCraft consumes none of them, so nothing is offered.
