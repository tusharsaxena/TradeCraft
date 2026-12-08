# 01 — Current state: Ka0s TradeCraft (standards audit, 2026-12-08)

The fourth audit of this repo. The bundles `docs/audits/2026-12-04/`, `docs/audits/2026-12-04-v0.2.0/`
and `docs/audits/2026-12-07/` are frozen and not touched. This run measures the tree after the
2026-12-07 review sweep (C01-C16, C18) merged and the quirks block was restamped, against standard
**v2.127.0**, which landed the 2026-12-07 harvest. Several v2.127.0 changes name this addon by name
(TC-16 callbacks, the `.pkgmeta` doc lines, the top-level lint `ignore`, the `probe` verb), so most of
the new findings come from the standard moving, not from the code.

## Run facts

| Fact | Value |
|---|---|
| Repo | `TradeCraft`, brand `Ka0s TradeCraft`, slash `/tc` (alias `/tradecraft`) |
| Branch / HEAD | `feat/2026-12-08-collection-sweep` at `8457237` ("CS-00: restamp the vendored quirks catalog block(s) to standard v2.127.0"). `## Version: 0.2.0`. |
| Working tree | Clean at the start of this run (`git status --short` empty). At the end the only untracked entries were this folder and `docs/reviews/2026-12-08/`, which a concurrent review run wrote, not this audit. The audit wrote only this folder. |
| Range since the 2026-12-07 audit | `20d397e..HEAD`: 15 commits, 68 files, +9699 / -1463 (the review sweep and the restamp). |
| Standard audited against | **v2.127.0 (2026-12-07)** |
| Standard source | **Sibling checkout** `../WowAddonStandards` at `969d90b85ff0d81d1f0e1d3cd3eb2d8ef96cd27f`. All three currency checks passed: `git status --porcelain` empty; `git rev-parse HEAD` = `969d90b…`; `git ls-remote origin refs/heads/master` = `969d90b…`. Read: `AUDIT.md`, `standards/STANDARDS.md` (its v2.127.0 changelog entry), the section files the checks below cite, `standards/ADDONS.md`. |
| Playbook | `AUDIT.md` from the same checkout; agent spec `dev-copilot` 2.13.1 `wow-standards-audit` |
| Kind | **Addon**. `dev-copilot-profile`: `profile=wow kind=addon`. A root `TradeCraft.toc` exists and `standards/ADDONS.md:38` lists the repo. Detector and kind table agree; measured against every section. |
| Roster row (`standards/ADDONS.md:38`) | Clients **`Forever`**; launcher entries `Enabled · Locked (the mats bar) · Test mode · Show window (the Mats tree) · Mats bar`; skin preview `test`; sim `none` |
| Deviation-ID prefix | **`TC-`**, reused. New findings continue from `TC-23`. |
| LibKa0s vendored | **v1.127.0** (`CLAUDE.md:48`), test kit revision **70** (`tests/_kit/framework.lua:20`). LibKa0s `v1.128.0` exists (it carries kit revision 71); not vendored, which is a scheduling fact, not a finding. |

## Gate (run today, every command through `~/.claude/dev-copilot/bin/ka0s-bounded`)

| Check | Result |
|---|---|
| `KA0S_KIT_CLIENT=forever lua tests/run.lua` | **772 passed, 0 failed, 1 skipped, 773 total**, exit 0. **Green.** The skip is the kit's diagnostics opt-out case, which does not apply (the addon keeps the default). |
| `luacheck .` | **0 warnings / 0 errors in 126 files**, exit 0. Scope: `.luacheckrc:6` excludes `libs/`, `docs/audits/`, `docs/reviews/`, `docs/revendor/`, `_dev/`, `tests/_kit/` (not bare `tests/`). **But `.luacheckrc:7` carries a top-level `ignore = { "212/self", "212/event" }`, which suppresses 88 W212 warnings across 21 files** (TC-25). |
| `bash tests/_kit/run-automated-tests.sh --suite complexity --no-bundle` | `pass`, **0 warnings**, 27654 NLOC / 3580 funcs, avg CCN 2.5, **max CCN 15**, verdict green. Runner note: "newest bundle 20261207-095823 measured fa17fed, 7 commit(s) behind HEAD". |
| `lua tests/run.lua --list` vs `docs/test-cases.md` | identical (`diff` exit 0); README badge `Tests-772%2F772_passing` matches (the skip is excluded from both figures, testing-§5). |

## Section walk

**Layout (layout).** Modular tree `core/ defaults/ locales/ modules/ settings/`, plus `tools/seeds/`,
`media/logos/`, root `Bindings.xml` (not in the TOC). New since the last audit: `core/CompatMerchant.lua`
(the merchant reads split out of `core/Compat.lua`, C05). Default census (`git ls-files '*.lua' | grep -vE
'^(libs/|tests/_kit/)'`, `tests/` in): **126 files, 36234 lines**. Nothing over 1500. **One** file in the
1000-1500 band: `modules/RecipeList.lua` 1024, dispositioned *Peel next* in `RESULTS.md`. The hub's
`### Files over the 1500-line cap` (`docs/ARCHITECTURE.md:293-296`) reads "Nothing is over the cap";
`test_layout_cap` is declared from the kit (`tests/run.lua:215`).

**TOC (toc-file, clients-§9).** `## Interface: 16001`, `## AllowLoadGameType: camelot`,
`## ExcludeLoadGameType: standard` on lines 1-3. `libs\LibKa0s\LibKa0s.xml` once after Ace3.
`X-Standard` present; `# X-Curse-Project-ID: not published on CurseForge yet` (compliant).
`## IconTexture` names `media\logos\tradecraft.logo.128.tga` (header verified 2026-12-07: type 2,
128 x 128, 32 bpp; file unchanged since). `## OptionalDeps` lists `ForeverDB`, `ForeverDB_Full`,
`LootHistory`, `Syndicator`. `test_toc_paths` green. **Two Core lines labeled `Conventional` are
load-bearing**: `core\CompatMerchant.lua` (TOC `:57-58`) and `core\WaypointSetup.lua` (`:82-84`) both
read `NS.Compat`, published by `core\Compat.lua` in the same `# Core` section, at file scope (TC-27).

**Libraries (library-stack).** `diff -r` of the `v1.127.0` tag's `LibKa0s/` (via `git archive`) against
`libs/LibKa0s/` prints only `Only in <tag>/…/media/icons` lines and `Only in <tag>/…/media/sounds:
callout`; `diff -r` of the tag's `testkit/` against `tests/_kit/` is empty. The icon folder holds the 21
declared names plus `CREDITS.txt` and `LICENSE-open-iconic.txt`; no `media/sounds/` (no sound line, so
`none`). `LibKa0s icons:` directly under the provenance line (`CLAUDE.md:48-49`).

**Patterns (architecture, events-frames-taint, compat, frame-layering).** Bus: 11 messages
(`core/Bus.lua:56-87`), every literal inside the catalog, every tail PascalCase. Events through
`NS.FEATURE_EVENTS` and `NS.SafeRegisterEvent` (`core/TradeCraft.lua:137`); the flyout's
`GLOBAL_MOUSE_DOWN` now goes through `NS.SafeRegisterEvent` too (`modules/MatsBarBar.lua:218`, C18).
Stand-down `core/TradeCraft.lua:143-154`. Holdings now unregisters both data addons' callbacks at
stand-down (`modules/Holdings.lua:218-237`), so TC-16 is closed. **New under v2.127.0's callback
bullet: two Blizzard callback-registry registrations stay registered while stood down by design — the
SchematicForm's `AllocationsModified` callback (`modules/ReagentBadges.lua:420`, comment `:12`) and the
recipe list ScrollBox's `OnInitializedFrame` callback (`modules/RecipeList.lua:899`, comment
`:1005`)** (TC-23). No `C_Timer.After` anywhere in the load list; every timer is AceTimer, which
`CancelAllTimers` takes. No `SetFrameStrata("…")` literal; relative `SetFrameLevel` calls read the band
owner (`modules/MatsBar.lua:459`, `modules/TreeChrome.lua:94`, `:249`). No `SendChatMessage` or
`macrotext` in addon code, so events-frames-taint-§11 has no instance.

**Settings (options-ui, skinning, launcher).** Seven pages unchanged in shape. No `ScrollUp-Up`,
`LSM30_`, `Create("Keybinding")` / `SetBinding(` / `SaveBindings`, `SettingsPanel` / `HideUIPanel` /
`OpenToCategory`, `DevTools_Dump`, `stockDefault` or `EllesmereUIDB` in host code. Launcher
`extraEntries` holds one entry, *Mats bar* (`core/LauncherSetup.lua:63-67`), matching the roster.

**Windows (standalone-windows).** One close wrapper (`core/CoreSetup.lua:95`) and one host caller
(`modules/TreeChrome.lua:205`). The shopping window now carries the settings mark
(`modules/ShoppingWindow.lua:457-458`) and is no longer `companion = true`; TC-19 is closed. Tooltip
placement adopted on `LibKa0s-Tooltip-1.0` (`Tip.PlaceBeside`, `modules/Tooltip.lua:447`); the one
`ANCHOR_RIGHT` is the library-absent fallback (`:435`).

**Slash (slash-commands).** `NS.COMMANDS` holds 25 verbs (`settings/Slash.lua:31-70`). **`probe` is a
top-level entry** (`settings/Slash.lua:64`), its report through `NS.DebugLog:Report`
(`modules/Probe.lua:169`), and it writes no SavedVariables (the TOC's only SVs are `TradeCraftDB`,
`TradeCraftPerfDB`, `TradeCraft.toc:9`): compliant with v2.127.0's slash-commands-§2 `probe` rule.
`tests/test_disabled.lua` (594 lines) walks the ten steps plus an eleventh; its baseline now asserts the
data addons' callbacks (`:118-121`) and step 11 asserts they are gone (`:546`). It does **not** model
an unregister on the SchematicForm or the ScrollBox mocks (`:402`, `:406`) and drives both callbacks
after the stand-down expecting a gated no-op (`:477`, `:480`) — the shape that cannot see TC-23
(TC-23a).

**Debug (debug-logging).** Descriptor and diagnostics unchanged in shape; kit diagnostics contract
green.

**Tests (testing, lint, localization-§7).** Kit gates declared (`tests/run.lua:205-220`: vendor sync,
disabled, eol, layout cap, lizard sighted, skin values, skin switch, toc paths) and green. Lint scope
is correct; the top-level `ignore` is the v2.127.0 finding (TC-25).

**Performance (performance).** `tests/perf.lua` 18 scenarios recorded in `20261207-095823`; harness
wired, no in-game capture under `docs/perf-analysis/` (README present). performance-§12 does not apply.

**Automated tests (automated-tests).** Eight bundles; newest `20261207-095823` at `fa17fed`, clean,
four suites `pass`, 0 CCN warnings, `blindFiles` 0, `crashedFiles` 0, `release` null. HEAD is 7 commits
past it. Drift since that run: NLOC 27564 → 27654, funcs 3568 → 3580, max CCN 15 → 15, warnings 0 → 0,
band set unchanged (`modules/RecipeList.lua` 1024). The two functions TC-21 named are under 15. TC-21 is
closed; the record's age is a release-process fact, not a finding.

**Packaging (packaging).** `.pkgmeta` ignores `.luacheckrc`, `.pkgmeta`, `.gitignore`, `.gitattributes`,
`.superpowers`, `docs`, `tests`, `tools`, `media/logos/*.png|*.jpg`, `_dev`, `*.bak`. **It does not
ignore `CLAUDE.md` or `DEPENDENCIES.md`**, which v2.127.0 makes unconditional (TC-26). The
`.superpowers` line (TC-22's fix) is no longer owed under v2.127.0's widened carve-out (the directory is
untracked and git-ignored) and is not a false claim either.

**Line endings (line-endings).** `.gitattributes`: `* text=auto eol=crlf` (`:26`), `*.sh text eol=lf`
(`:36`), `*.py text eol=lf` (`:37`), 20 `binary` lines, 84 lines (the client-bound body length). Stray
counter over the whole tracked set: **0**. The kit's `test_eol` is green.

**Root doc set (documentation-§1/§2/§7).** README: bare badge (`README.md:5`), no logo image, no
library inventory, no numbered list, no font text, `/tc skin` in Usage (`:40`), `## Reporting a bug`
between Troubleshooting and Issues (`:84`), `## Credits` (`:103`). `CLAUDE.md`:
`## Standards compliance (read first)` (`:6`), provenance `:48`, icons `:49`. `DEPENDENCIES.md` quotes
the runner, not raw `lizard -l lua` (`:101`).

**`docs/` (documentation-§3).** Tier 1: all six present. Tier 2: `slash-dispatch.md`,
`forever-quirks.md`, `debug.md`, `profiles.md`, `perf-analysis/README.md`, `compat-layer.md`,
`known-limitations.md`, `taint.md`, **`message-bus.md` (new; TC-17 closed)** present;
`midnight-quirks.md` *Not applicable* (Clients `Forever`). **`forever-probes.md` is neither present nor
registered, while `docs/forever-quirks.md`'s own section carries fourteen unanswered probes inline,
each ending "*Measured:* not yet"** (TC-24). The map has four tables; the 23 live `.md` files outside the
frozen stores are each registered once, none dangling. Hub 297 lines; no mandated section past ~60.
The `forever-quirks.md` vendored block (`:10-318`, stamped v2.127.0) is byte-identical to
`standards/standards/forever-quirks.md` at v2.127.0 (`diff` empty after CR strip). The hub's strata
prose now points at the register row and `NS.Constants.LAYERS` (TC-18 closed).

**`docs/superpowers/` (documentation-§3, v2.127.0 check (g)).** No store file is dated after the previous
audit's date (2026-12-07). `plans/2026-12-07-review-sweep.md` is dated that same day and was present at
that audit, so it is not read under (g); not filed.

**Register and issue store.** Eight `## Documented deviations` rows (`docs/ARCHITECTURE.md:240-247`),
each with a real `filename-§N`, a dated decision and a trigger; none has fired (the `__tip` row's trigger
is a re-vendor, and none has happened since 2026-12-04). No cited rule changed in v2.127.0 in a way that
touches a row. `gh issue list --state all`: #1, #3 `state:done`; #2 `state:triaged`; #4
`state:untriaged`; no `state:will-not-do`, no `[status]` title prefix, no `docs/pending/`.

**Shared subsystems.** Consumed from LibKa0s through setup files with stubs; `test_surface_parity`
green. No hand-rolled console, dispatcher, widget maker or harness (#47). `NS.SkinEscape`
(`core/SkinSetup.lua:155-167`, new) builds an inline color escape because v1.127.0 publishes none; not #47.

## What was not run

- The full four-suite record was **not** produced (the audit is read-only).
- events-frames-taint-§9's `wow-ui-source` lookup was **not run** this cycle: no hook was added since the
  2026-12-07 audit (the hook greps return the same sites). The ScrollBox callback's removability is taken
  from the addon's own citation of `ScrollUtil.lua:21-30` at `wow-ui-source@7e99107`
  (`docs/forever-quirks.md:334-336`), not re-read here.
- Rendering, placement and live behavior are the owner's in-game smoke (`docs/smoke-tests.md`).
