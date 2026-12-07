# 01 — Current state: Ka0s TradeCraft (standards audit, 2026-12-07)

The third audit of this repo. The two 2026-12-04 bundles (`docs/audits/2026-12-04/`, v0.1.0, and
`docs/audits/2026-12-04-v0.2.0/`, the v0.2.0 release candidate) are frozen and not touched. This run
measures the tree after v0.2.0 shipped: rounds 3 to 5d of the Recipe tree, the window redo, the bank
and alt counts (#1, #3), and the review-sweep plan commit.

## Run facts

| Fact | Value |
|---|---|
| Repo | `TradeCraft`, brand `Ka0s TradeCraft`, slash `/tc` (alias `/tradecraft`) |
| Branch / HEAD | `review/2026-12-07-sweep` at `20d397e` ("docs: plan for the 2026-12-07 review sweep"). `## Version: 0.2.0`. Tag `v0.2.0` is at `488d1a1`; HEAD is 91 commits past it (`git rev-list --count v0.2.0..HEAD`). |
| Working tree | Clean at the start of this run, except one file a concurrent session is editing while the audit runs: `docs/superpowers/plans/2026-12-07-review-sweep.md` (shown ` M` in `git status`). No addon file was modified by this audit. |
| Range since the v0.2.0 audit | `500702d..HEAD`: 102 commits, 151 files, +33056 / -4314. Lua/TOC/XML alone: 80 files, +14241 / -3598. |
| Standard audited against | **v2.126.0 (2026-12-04)** |
| Standard source | **Network fetch** of `raw.githubusercontent.com/tusharsaxena/WowAddonStandards/master`: `AUDIT.md`, `standards/STANDARDS.md`, all 32 section files on its Sections list (fetched in parallel with bounded `curl`, none failed), `standards/ADDONS.md`. The sibling `../WowAddonStandards` was **not** used: it has no local changes, but its `HEAD` `e2437dd` is not `origin/master` `a390e6c`, so the currency check fails. |
| Playbook | `AUDIT.md` from the same fetch; agent spec `dev-copilot` 2.13.1 `wow-standards-audit` |
| Kind | **Addon**. `dev-copilot-profile`: `profile=wow kind=addon reason=toc:## Interface`. A root `.toc` exists and `ADDONS.md:38` lists the repo. The detector and the kind table agree. Measured against every section. |
| Roster row (`standards/ADDONS.md:38`) | Clients **`Forever`**; launcher entries `Enabled · Locked (the mats bar) · Test mode · Show window (the Mats tree) · Mats bar`; skin preview `test`; `none` |
| Deviation-ID prefix | **`TC-`**, reused. New findings continue from `TC-16`. |
| LibKa0s vendored | **v1.127.0** (`CLAUDE.md:48`), test kit revision **70** (`tests/_kit/framework.lua:20`) |

## Gate (run today, every command through `~/.claude/dev-copilot/bin/ka0s-bounded`)

| Check | Result |
|---|---|
| `KA0S_KIT_CLIENT=forever lua tests/run.lua` | **752 passed, 2 failed, 1 skipped, 755 total**, exit 1. **Red.** Both failures are about the review-sweep plan file from HEAD's commit: the docs suite's "the hub links every design spec and plan under docs/superpowers" (not linked: `superpowers/plans/2026-12-07-review-sweep.md`), and the EOL gate (that file's working copy has 27 of 27 terminators as bare LF against a declared `crlf`). The skip is the kit's diagnostics opt-out case, which does not apply (the addon keeps the default). TC-20. |
| `luacheck .` | **0 warnings / 0 errors in 121 files**, exit 0 |
| `bash tests/_kit/run-automated-tests.sh --suite complexity --no-bundle` | `pass`, **2 warnings**, 27056 NLOC / 3506 funcs, avg CCN 2.6, **max CCN 24**. Runner note: "newest bundle 20261205-144629 measured 3f820d3, 32 commit(s) behind HEAD". The same invocation **with** a bundle, run in a throwaway clone of HEAD under the scratchpad (never in this repo), named the two: `TR.CountText` CCN 21 (`modules/TreeRows.lua:91-104`) and `rowEnter` CCN 24 (`modules/RecipeList.lua:409-451`); `blindFiles` 0, `crashedFiles` 0, `bandFiles` 4, `overCapFiles` 0. TC-21. |

## Section walk

**Layout (layout).** Same modular tree (`core/ defaults/ locales/ modules/ settings/`, plus `tools/seeds/`
and `media/logos/`). `modules/MatsTree.lua` is gone (round 3 R4 retired the used-in window); new modules:
`Holdings`, `MatsBarItems`, `ReagentCard`, `TrackerRows`, `TreeCardBar`, `TreeCardList`, `TreeReopen`, and
the settings pages `PageMatsBar`, `PageMatsBarItems`. The default census (`git ls-files '*.lua' | grep -vE
'^(libs/|tests/_kit/)'`, `tests/` in) counts **121 files, 35431 lines**. Nothing is over 1500. **Four**
files are in the 1000-1500 band: `core/Compat.lua` 1002, `modules/RecipeList.lua` 1010,
`tests/test_shopping.lua` 1079, `tests/test_recipe_list.lua` 1116. The hub's `### Files over the
1500-line cap` (`docs/ARCHITECTURE.md:296-300`) reads "Nothing is over the cap" and defers the band to
`RESULTS.md`, whose band table still reads "None." from the 2026-12-05 run (TC-21). `Bindings.xml` is at
the root and not in the TOC.

**TOC (toc-file, clients-§9).** `## Interface: 16001`, `## AllowLoadGameType: camelot`, `## ExcludeLoadGameType:
standard` on lines 1-3. `## OptionalDeps` gained `LootHistory` and `Syndicator` (the bank and alt
counts). `libs\LibKa0s\LibKa0s.xml` once, after Ace3. `X-Standard` present; the `X-Curse-Project-ID` slot
holds the "not published" comment (compliant). `## IconTexture` names `media\logos\tradecraft.logo.128.tga`,
whose header reads type 2, 128 x 128, 32 bpp. Every TOC comment path resolves (`test_toc_paths` green).
New lines carry position comments; `modules\Holdings.lua` sits inside the data-core block, whose comment
names Counts, Known and RecipeFacts but not Holdings (it reads only `core/` at load, so conventional; not filed).

**Libraries (library-stack).** `diff -r` of the `v1.127.0` tag's `LibKa0s/` against `libs/LibKa0s/` prints
only `Only in <tag>/…/media/icons` lines (undeclared icons) and `Only in <tag>/…/media/sounds: callout`
(no sound line, so `none`); nothing else. `diff -r` of the tag's `testkit/` against `tests/_kit/` is empty.
The icon folder holds exactly the 21 declared names plus `CREDITS.txt` and `LICENSE-open-iconic.txt`. The
`LibKa0s icons:` line sits directly under the provenance line (`CLAUDE.md:48-49`).

**Patterns (architecture, events-frames-taint, compat, frame-layering).** The bus now has **11** messages
(`core/Bus.lua:56-87`; `HOLDINGS_CHANGED` is new) and no `Ka0s_` literal outside it; every tail is
PascalCase. Events go through `NS.FEATURE_EVENTS` and `NS.SafeRegisterEvent` (`core/TradeCraft.lua:137`).
The stand-down (`core/TradeCraft.lua:143-154`) runs every `NS.STAND_DOWN` step, the Recipe tree and mats
bar stand-downs, then `UnregisterAllEvents`, `CancelAllTimers`, `NS.BusStandDown()`. **New since v0.2.0:
`modules/Holdings.lua` registers callbacks on two third-party registries (Loot History's
`HoldingsChanged`, Syndicator's `BagCacheUpdate` / `MailCacheUpdate`) and never unregisters them**, and
its handler arms an AceTimer with no stood-down gate (TC-16). Frame levels all read `LAYERS.LEVEL`; the
v0.2.0 `+ 2` literal now reads `LEVEL.SLOT_TEXT` (`modules/MatsBarSlot.lua:466`; TC-15 closed). No
`SetFrameStrata("…")` literal, no absolute `SetFrameLevel`. The tracker is `HIGH` and toplevel by a
ratified register row, but the hub's prose in two places still says `MEDIUM` and not toplevel (TC-18).

**Settings (options-ui, skinning, launcher).** Seven pages (General, Recipe list, Recipe tree, Mats bar,
Tooltips, Shopping and tracker, Profiles). The Mats bar page moved to its own files with four tabs
(Layout, Look, Items, Order); its Order tab is a drag list. No `ScrollUp-Up` art, no `LSM30_` names, no
`Create("Keybinding")` / `SetBinding(` / `SaveBindings`, no `SettingsPanel` / `HideUIPanel` /
`OpenToCategory` calls in host code. The hand-written border block on the Mats bar Look tab is a ratified
register row (options-ui-§16, 2026-12-05).

**Windows (standalone-windows).** One close wrapper (`core/CoreSetup.lua:95`) and one host caller
(`modules/TreeChrome.lua:205`, the degraded branch). The Recipe tree (primary) and the tracker (HUD
display) carry lock, settings and close. **The shopping window is built as a companion
(`companion = true`, no settings mark, `modules/ShoppingWindow.lua:455`), but since round 5 it keeps a
saved position (`char.shopPoint`) and opens from `/tc shop` and on `MERCHANT_SHOW`, so it fails the
companion tests and owes the gear or a waiver row** (TC-19). Tooltip anchors: one `ANCHOR_RIGHT`, inside
the library-absent fallback (`modules/Tooltip.lua:435`); no `ANCHOR_CURSOR`.

**Slash (slash-commands).** `NS.COMMANDS` holds 25 verbs (`settings/Slash.lua:31-70`), matching the hub
and `slash-dispatch.md`. The disabled state is a real stand-down through the Lifecycle latch, and
`tests/test_disabled.lua` walks the ten steps plus an eleventh (`:74`, `:87`, `:96`, `:104`, `:123`, `:159`,
`:232`, `:292`, `:309`, `:407`), with `-- red under:` comments on steps 2-3, 6, 8, 9 and 10. The suite
installs no Loot History or Syndicator registry, so TC-16 is invisible to it (TC-16a).

**Debug (debug-logging).** Descriptor and diagnostics unchanged in shape; `modules/Diagnostics.lua` gained
shopping and tracker lines. The kit's diagnostics contract is green.

**Tests (testing, lint, localization-§7).** Kit gates declared and green apart from the two cases above.
`.luacheckrc` excludes `libs/`, `docs/audits/`, `docs/reviews/`, `docs/revendor/`, `_dev/`, `tests/_kit/`
(not bare `tests/`); new `read_globals` are commented (`LootHistory`, `Syndicator`, `GetCursorPosition`,
…). Non-ASCII in shipped string code: `·`, `×`, `…`, `›`, `«`, `§` (comments mostly), all inside the
kit glyph guard's safe set, which runs in `tests/test_locale.lua`.

**Performance (performance).** `tests/perf.lua` scenarios recorded in the last bundle; no in-game capture
under `docs/perf-analysis/`. Loot History and Syndicator are not *external data addons* in clients-§11's
sense (they carry behavior; a Ka0s addon and a bag addon), so §11's record does not bind them; they are
optional suites under library-stack-§6, read through `Compat.LootHistoryAPI` / `Compat.SyndicatorAPI`.

**Automated tests (automated-tests, preview-mode).** Seven bundles. The v0.2.0 release record
`20261204-212117` (`"release": "0.2.0"`, all four suites `pass`, 0 CCN warnings) measured `b85f5d7`; the
tag commit `488d1a1` differs from it only under `docs/` (the record itself and the plan), so TC-04 is
closed. Two later non-release runs (`20261205-023503`, `20261205-144629`). HEAD is 32 commits past the
newest; at HEAD two functions exceed CCN 15 and four files sit in the band with no disposition (TC-21).

**Packaging (packaging).** `.pkgmeta` ignores the named dev entries and `tools`. A root `.superpowers/`
directory now exists (untracked, git-ignored by its own `sdd/.gitignore`) and has no `.pkgmeta` line
(TC-22). `.pytest_cache` is self-ignoring and owes none.

**Line endings (line-endings).** `.gitattributes`: `* text=auto eol=crlf` (`:26`), `*.sh text eol=lf`
(`:36`), `*.py text eol=lf` (`:37`), 20 `binary` lines; the kit confirms the canonical body. Stray counter
over the whole tracked set: **1** — the plan file being edited concurrently (TC-20).

**Root doc set (documentation-§1/§2/§7).** README: bare badge (`README.md:5`), no logo image, no library
inventory, no numbered list, no font text, `/tc skin` in Usage (`:40`), `## Reporting a bug` between
Troubleshooting and Issues (`:84`), `## Credits` naming Open Iconic (`:103-105`). `CLAUDE.md`:
`## Standards compliance (read first)`, provenance line `:48`, icons line `:49`.

**`docs/` (documentation-§3).** Tier 1: all six present. Tier 2: `slash-dispatch.md`, `forever-quirks.md`,
`debug.md`, `profiles.md`, `perf-analysis/README.md`, `compat-layer.md`, `known-limitations.md`, `taint.md`
present (the last two spilled since v0.2.0, so TC-14 and TC-14a are closed). `midnight-quirks.md` is
correctly *Not applicable* (Clients `Forever`). **`message-bus.md` is marked *Not applicable* with "Ten
messages", but the catalog now holds 11** (TC-17). The map has its four tables; the 22 live `.md` files
under `docs/` outside the frozen stores are each registered once, and no row is dangling. The hub is 300
lines; no mandated section is past ~60 lines. The `forever-quirks.md` vendored block (`:11-193`,
stamped v2.126.0) is byte-identical to `forever-quirks` v2.126.0. The register has eight rows; the v0.2.0
row whose Rule cell named no rule is gone (TC-13 closed).

**Register and issue store.** Eight `## Documented deviations` rows, each with a real `filename-§N`, a
dated decision and a trigger; none has fired, and the three test names the `__tip` row cites resolve to
passing cases. `gh issue list --state all`: #1 and #3 `state:done`, #2 `state:triaged`, #4
`state:untriaged`; no `state:will-not-do`, so no missing-row case. No `docs/pending/`.

**Shared subsystems.** Consumed from LibKa0s through setup files with stubs; `test_surface_parity` green.
No hand-rolled console, dispatcher, widget maker or harness (#47). The reagent card list's scroll bar
(`modules/TreeCardList.lua:489-515`) is host-drawn, but v1.127.0 publishes no scroll-bar widget, so it is
not #47.

## What was not run

- The full four-suite record was **not** produced in this repo (audit is read-only). The complexity suite's
  bundled run happened only in a scratch clone, to name the warned functions.
- events-frames-taint-§9's `wow-ui-source` symbol lookup was **not run**. The new hooks are `HookScript`
  on frame scripts (`OnEnter`, `OnLeave` on recipe rows; `OnHide` on GameTooltip; `modules/RecipeList.lua:220`,
  `:599-600`), which every frame has, so no missing-symbol raise is possible; the older global hooks were not
  re-verified.
- Rendering, placement and live behavior are the owner's in-game smoke (`docs/smoke-tests.md`).
