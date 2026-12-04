# 01 — Current state: Ka0s TradeCraft (standards audit, 2026-12-04)

## Run facts

| Fact | Value |
|---|---|
| Repo | `TradeCraft` (folder), brand `Ka0s TradeCraft`, slash `/tc` (alias `/tradecraft`) |
| Branch / HEAD | `feat/2026-12-04-v0.1.0` at `0aca65a` (clean tree before this bundle) |
| Standard audited against | **v2.126.0 (2026-12-04)** |
| Standard source | Local worktree `#Worktrees/WowAddonStandards-tradecraft` at `81bb9b3` (branch `feat/2026-12-04-add-tradecraft`). Not the network copy: GitHub `master` is one version behind (v2.125.x) and has no TradeCraft roster row, so the sibling-checkout currency checks in the agent spec (HEAD == `origin/master`) fail by construction. The owner's run instructions name this worktree as the source, and the bundle records it that way. |
| Playbook | `AUDIT.md` from the same worktree; agent spec `dev-copilot` 2.13.1 `agents/wow-standards-audit.md` |
| Kind | **Addon** (`dev-copilot-profile`: `profile=wow kind=addon reason=toc:## Interface`; it has a root `.toc`) — measured against every section |
| Roster row (`standards/ADDONS.md:38`) | Clients **`Forever`**; launcher entries `Enabled · Locked (the mats bar) · Test mode · Show window (the Mats tree) · Mats bar`; skin preview `test`; `none` |
| Deviation-ID prefix | **`TC-`** (first audit of this repo; no prior `docs/audits/`) |
| LibKa0s vendored | `v1.125.0 + 46b24638`, a pre-release commit on LibKa0s `feat/2026-12-04-tradecraft-libs`. Intentional until plan milestone M10 (re-vendor from the tag). Recorded as Info and **not** filed. |

## Gate (run today, all through `~/.claude/dev-copilot/bin/ka0s-bounded`)

| Check | Result |
|---|---|
| `KA0S_KIT_CLIENT=forever lua tests/run.lua` | **434 passed, 0 failed, 1 skipped, 435 total**, exit 0. The skip is the kit's diagnostics opt-out case, which does not apply because the addon keeps the default. |
| `luacheck .` | **0 warnings / 0 errors in 90 files**, exit 0 |
| `lizard -C 15 -w core modules settings defaults locales` | no output, exit 0 (clean) |
| `bash tests/_kit/run-automated-tests.sh --suite complexity --no-bundle` | pass: 0 warnings, 1925 funcs, max CCN 15, 13701 NLOC; runner note: *"newest bundle 20261204-043257 measured 3095787, 46 commit(s) behind HEAD"* |

## Section walk

**Layout (layout).** It uses the modular `core/ defaults/ locales/ modules/ settings/` tree plus `tools/seeds/` (the generator, its test and its rulings) and `media/logos/`. There are 90 authored `.lua` files (`git ls-files '*.lua'` minus `libs/` and `tests/_kit/`). The largest is `modules/TreeView.lua` at 647 lines, so nothing is in the 1000–1500 band or over the cap. The hub carries `### Files over the 1500-line cap` reading "Nothing is over the cap". `Bindings.xml` is at the root and is not listed in the TOC or in `.pkgmeta`.

**TOC (toc-file, clients-§9).** `## Interface: 16001`, `## AllowLoadGameType: camelot` and `## ExcludeLoadGameType: standard` (lines 1-3). The fields are in the mandated order. `## IconTexture` names `media\logos\tradecraft.logo.128.tga`, whose header reads type 2, 128×128, 32 bpp. `X-Curse-Project-ID` is absent with the "not published" comment in its position, which is compliant. ForeverDB and ForeverDB_Full are in `## OptionalDeps` and not in `## Dependencies`. The TOC lists `libs\LibKa0s\LibKa0s.xml` once, after Ace3. Load-bearing positions are annotated throughout, and a header comment declares unmarked lines conventional. `test_toc_paths` (kit) is declared and green.

**Libraries (library-stack).** Ace3 subset, LibSharedMedia, LDB and LibDBIcon, and LibKa0s. The vendored payload diffs clean against `46b24638` (both `libs/LibKa0s` and `tests/_kit`). The only line is `Only in <src>/LibKa0s/media: sounds`, the declared-none sound subset (no `LibKa0s sounds:` line), which is compliant. The icon subset is exactly the 14 declared names plus `CREDITS.txt` and `LICENSE-open-iconic.txt`.

**Patterns (architecture, events-frames-taint, compat).** `NS.Compat` is in `core/Compat.lua` (47 shims by documentation-§3's grep). The bus catalog is strict, with 10 messages declared once in `core/Bus.lua` and no `Ka0s_` literal at a call site outside it (tests excepted). All events go through one dispatcher (`NS.FEATURE_EVENTS`, `NS.SafeRegisterEvent` with `NS.rejectedEvents`). The stand-down calls `addon:UnregisterAllEvents()` and `addon:CancelAllTimers()` (`core/TradeCraft.lua:150-151`), and the bus targets are torn down in `core/Bus.lua:28`. Hooks are all post-hooks (`hooksecurefunc`, `HookScript`) and are cited against `wow-ui-source@7e99107` in `docs/forever-quirks.md`. No `ShowUIPanel`, no `CraftRecipe`, no `:Init(` call, and no Blizzard handler is driven. No `ForeverDB` global read; the only `LoadFull()` call is in `modules/TreeView.lua:74`.

**Settings (options-ui, skinning, launcher).** Pages: General (Master controls composed by `H.MasterControls`, then the Skin tab via `H.AppearanceTab`, then Keybindings via `H.KeybindingsTab`), Recipe list, Mats tree, Mats bar, Tooltips, Shopping and tracker, and Profiles. The minimap row is at `global.minimap.shown` and inverts onto `minimap.hide`. `skipRestoreAll` vetoes it from both resets. The launcher descriptor (`core/LauncherSetup.lua:48-72`) uses the brand label, the full accessor set for the roster's entries, one `extraEntries` row (Mats bar), and `debug`/`debugAtEnable` forwarders. The skin is adopted (`core/SkinSetup.lua`). **Gaps:** the Mats bar page's category order is up/down buttons (TC-02), and the docs name the Skin tab "Appearance" (TC-09).

**Slash (slash-commands).** `NS.COMMANDS` holds 25 verbs (`settings/Slash.lua:32-69`), including `enable`/`disable` through `setAndEcho` on the seam, plus `diagnostics`, `perf`, `skin` and `probe`. The alias is `options → config`. The disabled state is a real stand-down through the Lifecycle latch. `tests/test_disabled.lua` walks all ten slash-commands-§7 steps (`:74`, `:87`, `:96`, `:104`, `:123`, `:159`, `:232`, `:292`, `:309`), with `-- red under:` on steps 3, 6 and 10, `__fireUnconditional` counted per event at step 6, and both hold orders through `T.assertLatchHoldOrder`. It adds an eleventh step for the Professions surfaces (`:407`).

**Debug (debug-logging).** The DebugLog descriptor passes `addonName` (`core/DebugLogSetup.lua:93-94`). The diagnostics run in both forms and stay live while disabled (step 7 dispatches both). The README carries `## Reporting a bug` with bullets.

**Tests (testing, lint).** On kit revision 70 (`tests/_kit/framework.lua:20`). The kit gates are declared in `tests/run.lua`: eol, prose, layout cap, lizard sighted, skin values and switch, client globals, toc paths and the diagnostics contract. `.luacheckrc` excludes only vendored and frozen trees plus `tests/_kit/`, keeps the harness global in `files["tests/"]`, and its ignore list is only `212/self` and `212/event`. **Gap:** no suite calls the kit's glyph guard (TC-08).

**Performance (performance).** `core/PerfSetup.lua` with buckets; `tests/perf.lua`; `docs/performance.md`; `docs/perf-analysis/README.md` (no capture yet). **Gap:** the ForeverDB cost record is missing (TC-05).

**Automated tests (automated-tests).** One bundle, `docs/automated-tests/20261204-043257/`. Its manifest has `"release": "0.1.0"` and `git.sha 3095787` (the scaffold, on `master`), 46 commits behind HEAD, and its `ANALYSIS.md` has no `## Preview and simulation data` (TC-04). `RESULTS.md` has one row with commit and tree cells, and the watch list is empty.

**Packaging (packaging).** `.pkgmeta` ignores the dotfiles, `docs`, `tests`, `_dev`, the logo sources and `*.bak`. **Gap:** `tools` is not ignored although `tools/` exists (TC-01). There is no `externals:` block.

**Line endings (line-endings).** `.gitattributes` is present and byte-identical to the 84-line client-bound canonical body (`* text=auto eol=crlf`, both shebang carve-outs, 20 `binary` lines). Working-tree strays: **0**. The kit gate `test_eol` is green.

**Root doc set (documentation-§1/§2/§7).** `README.md` has a bare `![Standard](…)` badge, no logo image, no library section, no numbered list and no font text. `## Credits` credits Open Iconic. `## Screenshots` holds a placeholder, which is allowed while the addon is unpublished. `/tc skin` is named in Usage. The Forever-only reason is stated (`README.md:8`). `CLAUDE.md` is a stub with `## Standards compliance (read first)`, the provenance line at `:47` and the icons line at `:48`. `DEPENDENCIES.md` is present. **Gaps:** TC-10 and TC-11 (in `DEPENDENCIES.md`) and TC-09 (README).

**`docs/` (documentation-§3).** Tier 1: all six docs are present. Tier 2: `slash-dispatch.md`, `forever-quirks.md`, `debug.md`, `profiles.md`, `compat-layer.md` and `perf-analysis/README.md` are present. `midnight-quirks.md` (Clients is `Forever`), `message-bus.md` (exactly 10 messages, not more than ten), `known-limitations.md` (the section runs 56 lines) and `taint.md` (38 lines) are *Not applicable*, and each N/A trigger checks out. The map has all four tables, and the Verification and record table holds exactly the six required rows. Every `.md` under `docs/` (frozen stores excluded) is registered exactly once, with no dangling rows. No non-canonical or retired filenames. The hub is 275 lines. The `forever-quirks.md` vendored block (`:10`-`:194`) is byte-identical to `forever-quirks` at v2.126.0. Register: `## Documented deviations` is empty ("None.") with a surface-classification note. **Gaps:** the hub's verb count (TC-12).

**Issue store.** `gh issue list --state all`: one issue, #1 "Count bank and alt inventories in Have" (`state:triaged`, `severity:medium`). No `[status]` title prefix and no `docs/pending/LEDGER.md`.

**Shared subsystems.** All are consumed from LibKa0s through setup files with stubs (`core/CoreSetup.lua`, `core/DebugLogSetup.lua`, `settings/OptionsSetup.lua`, `settings/Slash.lua`, `core/PerfSetup.lua`, `core/LifecycleSetup.lua`, `core/WidgetsSetup.lua`, `core/SkinSetup.lua`, `core/ForeverDBSetup.lua`, `core/RecipesSetup.lua`, `core/WaypointSetup.lua`). `test_surface_parity` holds every stub to its library's surface. No hand-rolled console, dispatcher, widget maker or harness was found (#47).

## What was not run

- The events-frames-taint-§9 symbol lookup was **not re-run** against a fresh `wow-ui-source` checkout. The addon's own pins (`wow-ui-source@7e99107`, 2026-12-04, in `docs/forever-quirks.md:208-240`) were read, not re-verified. Rendering and placement can only be confirmed by the owner's in-game smoke pass.
