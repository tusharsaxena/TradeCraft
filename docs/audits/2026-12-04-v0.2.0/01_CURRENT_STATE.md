# 01 — Current state: Ka0s TradeCraft v0.2.0 release candidate (standards audit, 2026-12-04)

The second audit of this repo on 2026-12-04. The v0.1.0 bundle at `docs/audits/2026-12-04/` is frozen and
not touched. This run's folder carries the `-v0.2.0` suffix the owner asked for, so the two same-day runs
sit side by side.

## Run facts

| Fact | Value |
|---|---|
| Repo | `TradeCraft` (worktree `#Worktrees/tradecraft-v020`), brand `Ka0s TradeCraft`, slash `/tc` (alias `/tradecraft`) |
| Branch / HEAD | `feat/2026-12-04-v0.2.0-feedback` at `500702d`, clean tree before this bundle. `## Version: 0.2.0`. No `v0.2.0` tag yet (the newest tag is `v0.1.0`). |
| Range since the v0.1.0 audit | `0aca65a..500702d`: 60 commits, 151 files, +23069 / -2122 |
| Standard audited against | **v2.126.0 (2026-12-04)** |
| Standard source | **Network fetch** of `raw.githubusercontent.com/tusharsaxena/WowAddonStandards/master` (`AUDIT.md`, `standards/STANDARDS.md`, all 32 section files on its Sections list, `standards/ADDONS.md`). The sibling checkout `../WowAddonStandards` was not used: its `HEAD` `e2437dd` is not `origin/master` `a390e6c`, so the currency check failed. `master` now carries v2.126.0 and the TradeCraft roster row, which the v0.1.0 run had to read from a feature worktree. |
| Playbook | `AUDIT.md` from the same fetch; agent spec `dev-copilot` 2.13.1 `wow-standards-audit` |
| Kind | **Addon** (`dev-copilot-profile`: `profile=wow kind=addon reason=toc:## Interface`; a root `.toc` exists). The detector and the kind table agree. Measured against every section. |
| Roster row (`standards/ADDONS.md:38`) | Clients **`Forever`**; launcher entries `Enabled · Locked (the mats bar) · Test mode · Show window (the Mats tree) · Mats bar`; skin preview `test`; `none` |
| Deviation-ID prefix | **`TC-`**, reused from the v0.1.0 bundle. A recurring deviation keeps its ID. |
| LibKa0s vendored | **v1.127.0** (the released tag; the v0.1.0 run's pre-release `46b24638` suffix is gone). Test kit revision 70 (`tests/_kit/framework.lua:20`). |

## Gate (run today, all through `~/.claude/dev-copilot/bin/ka0s-bounded`)

| Check | Result |
|---|---|
| `KA0S_KIT_CLIENT=forever lua tests/run.lua` | **577 passed, 0 failed, 3 skipped, 580 total**, exit 0. Two skips are `test_vendor_sync`'s comparisons: this worktree has no `../LibKa0s` sibling. The caller reports they pass with the sibling present (579 passed, 0 failed, 1 skip). This run did that comparison itself with `diff -r` against the `v1.127.0` tag (below), and it is clean. The third skip is the kit's diagnostics opt-out case. It does not apply because the addon keeps the default. |
| `luacheck .` | **0 warnings / 0 errors in 103 files**, exit 0 |
| `bash tests/_kit/run-automated-tests.sh --suite complexity --no-bundle` | pass: 0 warnings, 2617 funcs, 18990 NLOC, max CCN 15, avg CCN 2.4, `bandFiles` 1, over-cap 0. Runner note: *"newest bundle 20261204-203759 measured 9181b09, 5 commit(s) behind HEAD"* |
| `lizard -C 15 -w core modules settings defaults locales` | no output, exit 0 |

## Section walk

**Layout (layout).** It has the same modular tree as v0.1.0 (`core/ defaults/ locales/ modules/ settings/`, plus `tools/seeds/` and `media/logos/`). There are 103 authored `.lua` files (`git ls-files '*.lua'` minus `libs/` and `tests/_kit/`; `tests/` is included), with 24808 lines in all. The largest shipped file is `core/Compat.lua` at 792 lines. **One file is in the 1000-1500 band:** `tests/test_matsbar.lua` at 1103 lines. It is dispositioned in `RESULTS.md`'s band table ("accepted, case count rather than tangle; split ... before 1300"). Nothing is over the cap. `### Files over the 1500-line cap` sits under `## Documented deviations` and reads "Nothing is over the cap".

**TOC (toc-file, clients-§9).** `## Interface: 16001`, `## AllowLoadGameType: camelot` and `## ExcludeLoadGameType: standard` are lines 1-3. `## Version: 0.2.0`. `## OptionalDeps` gains `Auctionator` (the recipe card's prices), and ForeverDB and ForeverDB_Full stay optional. `libs\LibKa0s\LibKa0s.xml` appears once, after Ace3. `X-Standard` is present, and the `X-Curse-Project-ID` slot holds the "not published" comment.

**Libraries (library-stack).** Ace3 subset, LibSharedMedia, LDB, LibDBIcon and LibKa0s v1.127.0. `diff -r` against the tag's `LibKa0s/` prints only `Only in <tag>/LibKa0s/media: sounds`. That is the declared-none sound subset, so it is compliant. `diff -r` against the tag's `testkit/` is empty. The icon folder is exactly the 17 declared names plus `CREDITS.txt` and `LICENSE-open-iconic.txt`. The D6 commit `500702d` restored `chevron-left`, `external-link` and `transfer` from the tag and added them to the declaration. `C.ICONS_PENDING` is now `{}`.

**Patterns (architecture, events-frames-taint, compat, frame-layering).** The bus still has exactly 10 messages (`core/Bus.lua:58-83`) and no `Ka0s_` literal outside it. Events go through `NS.FEATURE_EVENTS` and `NS.SafeRegisterEvent`. The stand-down (`core/TradeCraft.lua:144-155`) calls the Recipe tree, Mats tree and mats bar `StandDown`s, then `UnregisterAllEvents`, `CancelAllTimers` and `NS.BusStandDown()`. v0.2.0's new registrations are the Recipe tree's EventRegistry selection callback, which is undone at `modules/RecipeTree.lua:565`, and the flyout's `GLOBAL_MOUSE_DOWN`, which is registered only while the flyout is open (`modules/MatsBarBar.lua:183`, undone at `:192`, and closed by `MB.StandDown` at `modules/MatsBar.lua:479-481`). The new windows (Recipe tree floating, Mats tree, shopping window) are `HIGH`, `SetToplevel(true)`, clamped and in `UISpecialFrames`. The docked Recipe tree takes ProfessionsFrame's strata, which is a register row. Levels are relative and read `LAYERS.LEVEL`, **except one literal `+ 2`** (`modules/MatsBarSlot.lua:237`; TC-15).

**Settings (options-ui, skinning, launcher).** The category order is now a `ReorderList` drag list (`settings/Pages.lua:96-154`, `MB.MoveCategoryTo`), so TC-02 is closed. The Skin tab is named "Skin" in the README and the docs (TC-09 closed). The skin is adopted. The launcher is unchanged from v0.1.0.

**Windows (standalone-windows).** The Recipe tree (one window, docked or floating) and the Mats tree are primary windows on the shared chrome (`modules/TreeChrome.lua:90-94`, `HeaderButtons` with extras). The tree's marks are `swap,dock,lock,settings,close` and the Mats tree's are `back, forward, swap, lock, settings, close`, each pinned by a test, so the lock mark is there (TC-06 closed). Footers are the library's `Footer` through `core/WidgetsSetup.lua:35`, and no host footer height remains (TC-07 closed). Item tooltips on the bar slots and tree rows use the body placement grouped on the whole display (`modules/Tooltip.lua:428-432`, `modules/ShoppingWindow.lua:152`, `modules/TreeRows.lua:288`). TC-03 is closed, and smoke row BAR-13 checks the placement (TC-03a closed).

**Slash (slash-commands).** `NS.COMMANDS` holds 25 verbs. The hub says 25 (`docs/ARCHITECTURE.md:109`, `:295`), so TC-12 is closed. The disabled state is a real stand-down through the Lifecycle latch. `tests/test_disabled.lua` walks the ten steps (`:74`, `:87`, `:96`, `:104`, `:123`, `:159`, `:232`, `:292`, `:309`) and an eleventh for every surface since the scaffold (`:407`).

**Debug (debug-logging).** The descriptor and diagnostics are unchanged from v0.1.0. The debug console and perf window are titled `TradeCraft - Debug` / `TradeCraft - Perf` (`08513f4`).

**Tests (testing, lint, localization-§7).** The kit gates are declared. The glyph guard runs in `tests/test_locale.lua:154-163` with a falsification case (TC-08 closed). `.luacheckrc` is unchanged.

**Performance (performance, clients-§11).** `docs/performance.md:83-92` now carries `## Data addons` with the sizes on disk, the first-use loads and "unmeasured until an in-game capture" (TC-05 closed). There is still no capture in `docs/perf-analysis/`.

**Automated tests (automated-tests, preview-mode).** Four bundles. The release record `20261204-203759` (`"release": "0.2.0"`) was committed in the bump commit `688364b`, but it measured `9181b09`, the commit **before** the bump. Since then `500702d` changed shipped code (`core/Constants.lua`, three icon TGAs and `CLAUDE.md`'s icon line), so HEAD is a tree no release run measured (TC-04, recurring). Its `ANALYSIS.md` carries `## Preview and simulation data` with the answer *Refreshed*, the files reviewed and the commits (TC-04a closed). The answer says it was "not asked of the owner" and awaits the owner's confirmation. `RESULTS.md` has 4 rows with commit and tree cells. No function is warned on, and the one band row has its disposition.

**Packaging (packaging).** `.pkgmeta` now ignores `tools` (TC-01 closed). There is no `externals:` block.

**Line endings (line-endings).** `.gitattributes`: `* text=auto eol=crlf` (`:26`), both carve-outs (`:36`, `:37`), 20 `binary` lines. Stray counter over the whole tracked set: **0**.

**Root doc set (documentation-§1/§2/§7).** README: a bare badge (`:5`), no logo image, no library section, no numbered list, no font text, `/tc skin` in Usage (`:36`), `## Credits` naming Open Iconic, and a `0.2.0` Version History row. `CLAUDE.md`: `## Standards compliance (read first)` (`:6`), the provenance line `:47` (`v1.127.0`), and the icons line `:48` directly under it. `DEPENDENCIES.md:53` now cites the import block, not a line range, and states the same 3.7 floor as `tools/seeds/matcats.py:42` (TC-10, TC-11 closed).

**`docs/` (documentation-§3).** Tier 1: all six docs are present. Tier 2: `slash-dispatch.md`, `forever-quirks.md`, `debug.md`, `profiles.md`, `compat-layer.md` and `perf-analysis/README.md` are present. `midnight-quirks.md` (Clients `Forever`) and `message-bus.md` (10 messages) are correctly *Not applicable*. **`known-limitations.md` and `taint.md` are marked *Not applicable* "under 60 lines", but the hub's Known Limitations section is now 77 lines (`:200-276`) and Taint Notes is 71 (`:129-199`). Both have passed the spill threshold (TC-14, TC-14a).** The map has its four tables. Every `.md` under `docs/` outside the frozen stores is registered exactly once, and the only map rows with no file are the four N/A rows. The hub is 372 lines. The `forever-quirks.md` vendored block (`:11-193`) is byte-identical to `forever-quirks` v2.126.0. The register has three rows. One of them names no rule of the standard (TC-13).

**Issue store.** `gh issue list --state all`: one issue, #1 "Count bank and alt inventories in Have" (`enhancement`, `severity:medium`, `state:triaged`). No `docs/pending/`.

**Shared subsystems.** All are consumed from LibKa0s through setup files with stubs. `test_surface_parity` is green, and no hand-rolled console, dispatcher, widget maker or harness was found (#47).

## What was not run

- `perf` was **not re-run** at HEAD. The release record's `perf` pass is at `9181b09`.
- The events-frames-taint-§9 symbol lookup was **not re-run** against `wow-ui-source`. The addon's pins in `docs/forever-quirks.md` were read, not re-verified.
- Rendering, placement and the WoW Forever API assumptions are the owner's in-game smoke pass. `docs/smoke-tests.md` → `## Pending sign-off` lists every v0.1.0 and v0.2.0 row as owed.
