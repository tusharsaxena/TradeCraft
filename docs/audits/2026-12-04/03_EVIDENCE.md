# 03 — Evidence: Ka0s TradeCraft (2026-12-04, standard v2.126.0)

Every `file:line` below was re-read before writing and is quoted as it stands at HEAD `0aca65a`. Each count gives its command and its scope.

## Mechanical runs (all through `~/.claude/dev-copilot/bin/ka0s-bounded`)

```
$ KA0S_KIT_CLIENT=forever ka0s-bounded lua tests/run.lua
...
434 passed, 0 failed, 1 skipped, 435 total            (exit 0)
  SKIP  diagnostics contract: an addon that opts out ... this addon keeps the default
$ ka0s-bounded luacheck .
Total: 0 warnings / 0 errors in 90 files              (exit 0)
$ ka0s-bounded lizard -C 15 -w core modules settings defaults locales
(no output)                                            (exit 0)
$ ka0s-bounded bash tests/_kit/run-automated-tests.sh --suite complexity --no-bundle
  complexity  pass  — 0 warnings (fun rate 0.00), 13701 NLOC / 1925 funcs, avg NLOC 6.3, avg CCN 2.4 (max 15) ...
  record:  newest bundle 20261204-043257 measured 3095787, 46 commit(s) behind HEAD
```

`.luacheckrc` scope: `exclude_files = { "libs/", "docs/audits/", "docs/reviews/", "docs/revendor/", "_dev/", "tests/_kit/" }`, and `ignore = { "212/self", "212/event" }` (the template's two). The harness global is in `files["tests/"]`. This matches lint.

## Vendored library drift (library-stack-§7; anti-patterns #45, #48)

```
$ git -C "#Worktrees/LibKa0s-tradecraft" archive 46b24638 LibKa0s testkit | tar -x -C <scratch>/lk
$ diff -rq <scratch>/lk/LibKa0s libs/LibKa0s | grep -v media/icons
Only in <scratch>/lk/LibKa0s/media: sounds          # declared none: compliant
$ diff -rq <scratch>/lk/LibKa0s/media/icons libs/LibKa0s/media/icons | grep -v '^Only in <scratch>'
(empty)
$ diff -rq <scratch>/lk/testkit tests/_kit
(empty)
```

Ref: `CLAUDE.md:47` reads `Bundles [LibKa0s](https://github.com/tusharsaxena/LibKa0s) v1.125.0 + 46b24638 (pre-release, re-vendor from tag before v0.1.0) (MIT).`, and `CLAUDE.md:48` reads `LibKa0s icons: chevron-down, chevron-right, chevron-up, clear, close, confirm, copy, info, lock, move, reset, settings, unlock, volume-high.`. `grep -n 'Bundles \[LibKa0s\]' README.md` finds nothing.

## Line endings (line-endings)

```
$ tr -d '\r' < .gitattributes | grep -n '^\* text=auto eol=\(crlf\|lf\)$'   → 26:* text=auto eol=crlf
$ tr -d '\r' < .gitattributes | grep -nE '^\*\.(sh|py) text eol=lf$'      → 36:*.sh ..., 37:*.py ...
$ tr -d '\r' < .gitattributes | grep -c ' binary$'                          → 20
$ diff <(tr -d '\r' < .gitattributes) <client-bound canonical body, line-endings-§5>  → identical (84 lines)
$ (agent-spec stray counter over `git ls-files -z`, whole tracked set)       → 0
```

## TC-01: packaging

```
$ tr -d '\r' < .pkgmeta     (ignore: list, lines 5-15)
  - .luacheckrc / .pkgmeta / .gitignore / .gitattributes / docs / tests /
  - media/logos/*.png / media/logos/*.jpg / _dev / "*.bak"
$ (AUDIT.md packaging check (a)-(c), CR stripped)
NOT IGNORED — tools
UNACCOUNTED — .git            # .git is the documented never-listed entry
$ git ls-files tools
tools/seeds/matcats.py
tools/seeds/matcats_rulings.json
tools/seeds/test_matcats.py
```

## TC-02: options-ui-§18, #75

- `settings/Pages.lua:101`: `    for _, b in ipairs({ { L["Move up"], -1, i > 1 }, { L["Move down"], 1, i < n } }) do`
- `settings/Pages.lua:107`: `            if NS.MatsBar.MoveCategory(key, b[2]) then redrawSoon(ctx) end`
- `settings/Pages.lua:133-134`: `-- The tab: the category order (a simple up/down list; the vendored LibKa0s-Options-1.0 has no` / `-- reorderable settings row) and the Hidden mats list ...`
- `libs/LibKa0s/WidgetsReorder.lua:1`: `-- LibKa0s-Widgets-1.0 — ReorderList: drag a row of a list to a new position, and the row box every`
- `docs/schema.md:72`: `` engine): `NS.MatsBar.MoveCategory` writes the order from the Mats bar page's up/down list, and ``
- `modules/MatsBar.lua:348`: `function MB.MoveCategory(key, delta)`
- No register row: `docs/ARCHITECTURE.md` → `## Documented deviations` reads "None."

## TC-03 / TC-03a: tooltip placement

- `modules/MatsBar.lua:193`: `-- An item slot's tooltip (LibKa0s-Tooltip-1.0, above the slot): the name, the count and the hint.`
- `modules/MatsBar.lua:199`: `    Tip.ShowLines(self, name, lines, "chrome", { skin = NS.Skin })`
- `modules/MatsBar.lua:243`: `    b:SetScript("OnEnter", onEnter)` (slot buttons, bar and flyout)
- The standard's terms table (standalone-windows, *Tooltip placement*): on a HUD display "a bar, an icon, a cell of an icon grid" is a body element, and the group is "the whole display … never the single bar or icon hovered".
- `grep -n -i 'point at\|hover' docs/smoke-tests.md` turns up BAR-6 (`:124`, flyout content) and BAR-12 (`:145`, combat) and no placement check for a slot tooltip.
- Out of scope, so not filed: `modules/RecipeList.lua:210-216` (Have mats chip) and `modules/ReagentBadges.lua:189-195` (badge), both on Blizzard's Professions frame.

## TC-04 / TC-04a: release record

```
$ sed -n 9,10p docs/automated-tests/20261204-043257/manifest.json
  "release": "0.1.0",
  "git": { "sha": "3095787682d9e48ce726dbcea28e283ade4006f2", "branch": "master", "dirty": false },
$ git rev-list --count 3095787..HEAD          → 46
$ grep -n '^## ' docs/automated-tests/20261204-043257/ANALYSIS.md
8:## Headline / 16:## Suites / 48:## What moved / 61:## Complexity watch list / 77:## Actions
```

The bundle's tests are 160/1/161 and its complexity is 655 funcs, max CCN 14. Today the suite is 434/1/435 and the complexity run measures 1925 funcs, max CCN 15.

## TC-05: clients-§11

- `docs/performance.md:92-95`: "ForeverDB is loaded at most twice a session, each out of combat … ForeverDB_Full on the first tree opened (unless `tree.fullDB` is "never"). A tooltip hover never loads it."
- `grep -n -i 'disk\|unmeasured\|memory\|12 MB' docs/performance.md` finds nothing.

## TC-06: window marks

- `modules/TreeWindow.lua:67`: `-- The title-bar marks (standalone-windows, *Title-bar controls*): settings · close, the library's`
- `modules/TreeWindow.lua:71`: `    local hb = NS.Widgets.HeaderButtons(bar, {` (fields `owner`, `frame`, `makeClose`, `close`, `settingsTip`; no `extras`)
- `standards/ADDONS.md:38`: `Show window (the Mats tree)`, so the window is primary.
- `grep -n 'lock' modules/TreeWindow.lua` turns up no lock extra. The register is empty.

## TC-07: footers

- `modules/TreeView.lua:375`: `local function buildFooter(view)`. Line `:377` is `foot:SetHeight(TREE.FOOT_H)` and `:392-396` build `F.rollup` (the status line "To gather: n · To buy: n").
- `modules/ShoppingWindow.lua:266-267`: `local function buildFooter(f)` / `    f.total = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")`, plus Buy and Later at the bottom edge.
- `grep -rnE 'Footer\(' core modules settings`: no `W.Footer` call. The vendored tag is past `LibKa0s v1.103.0`.

## TC-08: glyph guard

```
$ grep -rln -i 'glyph' tests/*.lua     → (empty)
$ grep -n glyphs tests/_kit/framework.lua
244:dofile(kitFolder() .. "glyphs.lua")(Kit)   -- Kit.assertDisplayGlyphs and its siblings (kit revision 45)
$ grep -rnP '[^\x00-\x7F]' --include='*.lua' core modules settings locales   (string hits only: · × • — )
```

All the characters found are in localization-§7's safe set, so there is no MUST finding.

## TC-09: Skin tab name

- `settings/General.lua:146`: `    H.AppearanceTab({ owner = addonName, get = NS.SkinChoice, set = NS.WriteSkinChoice }),`
- `libs/LibKa0s/OptionsAppearance.lua:56`: `-- Minor 3 (LibKa0s#63): the tab is labeled "Skin" (its key stays "Appearance")`
- `README.md:36`: "… The same picker is on the Appearance tab of the General settings page."
- `docs/module-map.md:58`: "landing spec, Master controls, the Appearance and Keybindings tabs"
- `docs/settings-panel.md:30`: "- **Appearance** (tab): the library's skin tab (skinning-§3) …"
- `docs/ARCHITECTURE.md:255`: "Appearance tab before Keybindings, and the scaffold follows the standard, so no row is needed."

## TC-10 / TC-11: DEPENDENCIES.md

Sweep scope: every tracked `.md` (`git ls-files '*.md'`), excluding `libs/`, `tests/_kit/`, the frozen stores (`docs/audits|reviews|revendor|superpowers|seed-research/`, `docs/automated-tests/<run>/`, `docs/perf-analysis/<run>/`) and the generated `docs/test-cases.md` and `RESULTS.md`. Pattern `\b[A-Za-z_/.-]+\.(lua|toc|md|py|xml):[0-9]+`, with pinned citations (`wow-ui-source@`, `@<sha>`) removed. **9 hits.** 8 are the Blizzard paths in `docs/forever-quirks.md:208-240`, under the pin "Checked against Retail's source at wow-ui-source@7e99107" (pinned, so compliant). **1 is in-repo and unpinned:**

- `DEPENDENCIES.md:49`: "| `python3` | 3.7 or later (standard library only; `from __future__ import annotations`) | … | `tools/seeds/matcats.py:45-58` imports only the standard library …"
- `tools/seeds/matcats.py:42`: `Python 3.8+ and its standard library only.`
- `tools/seeds/matcats.py:45` is `from __future__ import annotations` and `:58` is `from pathlib import Path`, so the range is accurate today. It is still a present-tense line citation.

## TC-12: verb count

```
$ tr -d '\r' < settings/Slash.lua | sed -n 28,72p | grep -oE '^\s*\{"[a-z]+"' | wc -l   → 25
  help config skin show hide toggle tree bar shop track lock unlock test enable disable
  list get set reset resetall debug probe diagnostics perf version
```

- `docs/ARCHITECTURE.md:85`: "`/tc` and `/tradecraft`, 24 verbs over one dispatcher"
- `docs/ARCHITECTURE.md:215`: "| `slash-dispatch.md` | Present | Eight verbs or more in `NS.COMMANDS` (24 as measured on 2026-12-04) |"

## Compliance evidence for the other checks (summary)

- **Documentation map coverage.** `git ls-files 'docs/*.md'` minus the frozen stores was diffed against the map's backticked rows. The only rows without a file are the four *Not applicable* rows (`known-limitations.md`, `message-bus.md`, `midnight-quirks.md`, `taint.md`). No orphans and no duplicates.
- **Forever quirks block.** `sed -n 11,193p docs/forever-quirks.md` diffed against `standards/standards/forever-quirks.md` is identical. `:10` reads `<!-- BEGIN VENDORED: forever quirks catalog v2.126.0 (source: WowAddonStandards) -->` and `:194` reads `<!-- END VENDORED -->`.
- **Bus.** `grep -c 'Ka0s_TradeCraft_' core/Bus.lua` gives 10. `grep -rnE '(Send|Register)Message\("Ka0s_' … (libs, tests/_kit excluded)` finds nothing.
- **Compat count.** `cat core/Compat*.lua | grep -cE '^\s*function\s+[A-Za-z_][A-Za-z0-9_]*\.'` gives 47.
- **ForeverDB (clients-§11).** The AUDIT.md grep for a `ForeverDB` global or `LoadAddOn` finds nothing. The only `LoadFull()` call is at `modules/TreeView.lua:74`. `## OptionalDeps` includes `ForeverDB, ForeverDB_Full` (TOC `:10`).
- **Client branches.** `grep -rnE 'WOW_PROJECT_|GetBuildInfo|IsRetail|ClientKey\(\) *== *"retail"|clients *= *\{ *"retail"' core modules settings defaults locales` finds nothing.
- **Close buttons.** `grep -rn 'MakeCloseButton(' … | grep -v /libs/ | grep -v /tests/` finds the one wrapper (`core/CoreSetup.lua:95`) and three wrapper calls (`modules/ShoppingWindow.lua:258`, `modules/Tracker.lua:271`, `modules/TreeWindow.lua:77`).
- **Frame layering.** Every `SetFrameStrata`/`SetFrameLevel` reads `LAYERS` (`core/Constants.lua:41`). Levels are relative to the band owner. There is no absolute level, and both movable windows call `SetToplevel(true)` (`modules/TreeWindow.lua:143`, `modules/ShoppingWindow.lua:279`).
- **Disabled state.** `tests/test_disabled.lua` cases `:74` (1), `:87` (2-3, `-- red under:` at `:88`), `:96` (4), `:104` (5), `:123` (6: combat event by name at `:136`, red-under at `:137`, `__fireUnconditional` reach at `:150-151`), `:159` (7: every `NS.COMMANDS` row through `OnSlash`, both diagnostics forms at `:188`), `:232` (8: launcher Left/Right and the binding under disabled and under the perf hold), `:292` (9), `:309` (10: `T.assertLatchHoldOrder`, red-under at `:310`).
- **TGA.** `od` gives byte 2 = 2, width and height 128, depth 32.
- **Over-cap census.** `git ls-files '*.lua' | grep -vE '^(libs/|tests/_kit/)' | xargs wc -l` covers 90 files. The largest is `modules/TreeView.lua` at 647 lines, with no generated-data exemption declared or needed (`defaults/MatCategories_Forever.lua` is 441 lines).
