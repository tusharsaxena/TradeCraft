# 03 — Evidence: Ka0s TradeCraft v0.2.0 RC (2026-12-04, standard v2.126.0)

Every `file:line` below was re-read at HEAD `500702d` before it was written, and is quoted as it stands. Each count gives its command and its scope. `B` = `~/.claude/dev-copilot/bin/ka0s-bounded`.

## Mechanical runs

```
$ KA0S_KIT_CLIENT=forever B lua tests/run.lua                                   (exit 0)
577 passed, 0 failed, 3 skipped, 580 total
  SKIP  libs/LibKa0s is the LibKa0s release CLAUDE.md says this addon bundles — ./../LibKa0s checkout absent — the vendored payload was NOT compared
  SKIP  tests/_kit is the test kit that shipped with that release — ./../LibKa0s checkout absent — the vendored payload was NOT compared
  SKIP  diagnostics contract: an addon that opts out ... this addon keeps the default
$ B luacheck .                                                                  (exit 0)
Total: 0 warnings / 0 errors in 103 files
$ B bash tests/_kit/run-automated-tests.sh --suite complexity --no-bundle      (exit 0)
  complexity  pass  — 0 warnings (fun rate 0.00), 18990 NLOC / 2617 funcs, avg NLOC 6.6, avg CCN 2.4 (max 15) ...
  record:  newest bundle 20261204-203759 measured 9181b09, 5 commit(s) behind HEAD — its figures describe a tree this one is no longer
$ B lizard -C 15 -w core modules settings defaults locales                     (no output, exit 0)
```

The test inventory at HEAD matches the release record's: the sorted case names from today's run were diffed against `docs/automated-tests/20261204-203759/tests.txt` and the diff is empty. `docs/test-cases.md` is byte-identical (CR-stripped) to the bundle's `test-cases.md`.

## Standard source

```
$ curl -fsSL ... $RAW/AUDIT.md, standards/STANDARDS.md, standards/ADDONS.md, + 32 section files (xargs -P 8)  → all saved, no FAIL
$ head -1 standards/STANDARDS.md        → # Ka0s WoW Addon Standard (v2.126.0, 2026-12-04)
$ grep -n TradeCraft standards/ADDONS.md → 38:| Ka0s TradeCraft | ... | Forever | Enabled · Locked (the mats bar) · Test mode · Show window (the Mats tree) · Mats bar | test | none |
$ git -C ../WowAddonStandards rev-parse HEAD            → e2437dd0c46c...
$ git -C ../WowAddonStandards ls-remote origin refs/heads/master → a390e6c323e3...   (differs, so the sibling was not used)
```

## Vendored library drift (library-stack-§7; #45, #48), done by hand because the worktree has no sibling

```
$ git -C /…/GIT/LibKa0s archive v1.127.0 LibKa0s testkit | tar -x -C <scratch>/lk     (tag 99e639ec)
$ diff -rq <scratch>/lk/LibKa0s libs/LibKa0s | grep -v media/icons
Only in <scratch>/lk/LibKa0s/media: sounds        # no `LibKa0s sounds:` line = none: compliant
$ diff -rq <scratch>/lk/LibKa0s/media/icons libs/LibKa0s/media/icons | grep -v '^Only in <scratch>'
(empty)
$ diff -rq <scratch>/lk/testkit tests/_kit
(empty)
$ ls libs/LibKa0s/media/icons → CREDITS.txt LICENSE-open-iconic.txt + 17 .tga (exactly the declared names)
```

- `CLAUDE.md:47`: `Bundles [LibKa0s](https://github.com/tusharsaxena/LibKa0s) v1.127.0 (MIT).`
- `CLAUDE.md:48`: `LibKa0s icons: chevron-down, chevron-left, chevron-right, chevron-up, clear, close, confirm, copy, external-link, info, lock, move, reset, settings, transfer, unlock, volume-high.`
- `grep -n 'Bundles \[LibKa0s\]' README.md` → none. The `^## (Libraries|…)` grep on README → none. `README.md:5`: `![Standard](https://img.shields.io/badge/Ka0s-WoW_Addon_Standard-yellow)` (bare).
- `tests/_kit/framework.lua:20`: `Kit.VERSION = 70`.

## Line endings (line-endings), whole tracked set

```
$ tr -d '\r' < .gitattributes | grep -nE '^\* text=auto eol=|^\*\.(sh|py) text eol=lf$'
26:* text=auto eol=crlf / 36:*.sh text eol=lf / 37:*.py text eol=lf
$ tr -d '\r' < .gitattributes | grep -c ' binary$'   → 20
$ (agent-spec stray counter, run as written, over `git ls-files -z`)  → 0
```

## Census: layout-§1 (scope: `git ls-files '*.lua' | grep -vE '^(libs/|tests/_kit/)'`; `tests/` in, vendored out)

```
$ ... | wc -l → 103
$ ... | xargs wc -l | sort -n | tail
  792 core/Compat.lua … 845 tests/test_shopping.lua, 1103 tests/test_matsbar.lua, 24808 total
```

One file is in the 1000-1500 band and none is over the cap. `RESULTS.md` band row: `| 1000–1500 (on notice) | tests/test_matsbar.lua | 1103 | newly crossed (v0.2.0's M7); accepted, case count rather than tangle; split the slot and tooltip cases into their own suite before 1300 |`.

## TC-04: release record behind the release tree

```
$ sed -n 9,10p docs/automated-tests/20261204-203759/manifest.json
  "release": "0.2.0",
  "git": { "sha": "9181b096e1f79b4c941d27d17445cea5d3e35f41", "branch": "feat/2026-12-04-v0.2.0-feedback", "dirty": false },
$ git log --oneline -- docs/automated-tests/20261204-203759
0792145 fix(review): M8 Version History wording, test-count and vendor-sync notes
688364b Release v0.2.0
$ git rev-list --count 9181b09..HEAD   → 5
$ git log --oneline 9181b09..HEAD
500702d fix(icons): restore external-link, transfer and chevron-left from the v1.127.0 tag (D6)
479a9a3 docs(plan): record the M8 review-fix commit in the run ledger
0792145 fix(review): M8 Version History wording, test-count and vendor-sync notes
2254d11 docs(plan): mark M8 bump, release record and push in the run ledger
688364b Release v0.2.0
$ git diff --stat 9181b09..HEAD -- ':!docs'
 CLAUDE.md | 2 +-   README.md | 3 ++-   TradeCraft.toc | 2 +-   core/Constants.lua | 12 +-
 core/Namespace.lua | 2 +-   libs/LibKa0s/media/icons/{chevron-left,external-link,transfer}.tga (new)
 tests/test_mats_tree.lua | 2 +-   tests/test_recipe_tree.lua | 7 +-   tests/test_tree_chrome.lua | 5 +-   tests/wow_mock.lua | 2 +-
$ git tag → v0.1.0   (no v0.2.0)
```

- `core/Constants.lua` at HEAD: `C.ICONS_PENDING = {}` (it was `{ ["external-link"] = true, ["transfer"] = true, ["chevron-left"] = true }` at `9181b09`).
- The manifest's figures (lint 0/0 over 103, tests 577/3/580, complexity 0 warnings, 2617 funcs, 18990 NLOC, max CCN 15, `blindFiles` 0, `crashedFiles` 0) are reproduced at HEAD by the runs above. `perf` was not re-run.
- automated-tests-§6: "MUST produce a full four-suite bundle as part of every release, in the same change that bumps the version ... before the tag."

## TC-13: register row with no standard rule

- `docs/ARCHITECTURE.md:334`: `| Taint (the plan's Global Constraints: no field is ever written onto a Blizzard frame) | Placing GameTooltip through LibKa0s-Tooltip-1.0 (`PlaceOr` / `PlaceBeside`, …`
- `docs/ARCHITECTURE.md:173-181` already reasons it as a taint note: "LibKa0s-Tooltip-1.0's placer keeps its own private `__ka0sTip` record on the tooltip it places (library-owned, read by its `Replace`), as v0.1.0's `ShowLines` path already did: a register row below."
- documentation-§3: "**Rule** is a `filename-§N` reference into this standard — not a paraphrase, because a paraphrase cannot be checked against the rule it claims to deviate from."
- The other two rows cite `frame-layering-§1` (`:333`) and `library-stack-§7` (`:335`), which is compliant.

## TC-14 / TC-14a: hub sections past the spill threshold

```
$ awk '/^## /{if(n)print n, c; n=$0; c=0; next}{c++}END{print n,c}' docs/ARCHITECTURE.md   (lines after each heading)
## Overview 62 / ## Module Map 10 / ## Settings Schema 6 / ## Message Bus 19 / ## Slash Commands 3
## Event Subscriptions 17 / ## Taint Notes 70 / ## Known Limitations 76 / ## Documentation map 51 / ## Documented deviations 43
$ (same, on git show 0aca65a:docs/ARCHITECTURE.md)
## Taint Notes 37 / ## Known Limitations 55
```

- Headings: `docs/ARCHITECTURE.md:129` `## Taint Notes`, `:200` `## Known Limitations`, `:277` `## Documentation map`. Each section has 2 blank lines, so Taint Notes has 68 content lines and Known Limitations 74.
- `:303`: `` | `known-limitations.md` | Not applicable | Known Limitations is under 60 lines | ``
- `:304`: `` | `taint.md` | Not applicable | Taint Notes is under 60 lines | ``
- `ls docs/taint.md docs/known-limitations.md` → neither exists.
- Overview (62) is past 60 too, but documentation-§3 says Overview never spills, so it is not filed.

## TC-15: literal frame level

- `modules/MatsBarSlot.lua:236-237`: `    overlay:SetAllPoints(b)` / `    overlay:SetFrameLevel((tonumber(b:GetFrameLevel()) or 0) + 2)`
- `core/Constants.lua:55`: `    LEVEL  = { CONTENT = 2, OVERLAY = 4, CHROME = 10, HANDLE = 50 },`
- `grep -rnE 'SetFrameLevel\([^)]*\+ *[0-9]' core modules settings | grep -v LAYERS` → the single hit above.
- Every other site reads `LAYERS.LEVEL.*` (for example `modules/MatsBarBar.lua:76`, `modules/TreeView.lua:467`, `modules/TreeRows.lua:302`).

## Closures (re-measured, not inherited)

- **TC-01:** `.pkgmeta:12`: `  - tools            # the seed generator, its test and rulings (layout-§1): dev-only`.
- **TC-02:** `settings/Pages.lua:149`: `    local list = W.ReorderList({`. `:154`: `if NS.MatsBar.MoveCategoryTo(from, to) then paintOrder(t) end`.
- **TC-03:** `modules/Tooltip.lua:430`: `if type(Tip.PlaceOr) == "function" then return Tip.PlaceOr(tip, el, "body", group) end`. `modules/MatsBarSlot.lua:165`: `NS.Tooltip.ShowItem(b, i.itemID, function(wrote) return SL.TooltipExtras(i, wrote) end, tipGroup(b))`. `modules/TreeRows.lua:288` and `modules/ShoppingWindow.lua:152` pass `"body"` with a group. The only remaining `"chrome"` uses are on Blizzard's Professions frame (`modules/ReagentBadges.lua:194`, `modules/RecipeList.lua:215`), which the rule does not bind, as in v0.1.0.
- **TC-03a:** `docs/smoke-tests.md:230`: `- **BAR-13. Tooltip placement.** In the grid layout, point at a mat → its tooltip (the game's item`.
- **TC-04a:** `docs/automated-tests/20261204-203759/ANALYSIS.md:64` `## Preview and simulation data`, `:66` `- **Answer:** Refreshed, …`.
- **TC-05:** `docs/performance.md:83` `## Data addons`, `:91-92` ForeverDB "about 12 MB" / ForeverDB_Full "about 20 MB of Lua in 7 files", memory "unmeasured until an in-game capture records it".
- **TC-06:** `tests/test_tree_chrome.lua:63`: `assertEqual(table.concat(hb.order, ","), "swap,dock,lock,settings,close")`. `tests/test_mats_tree.lua:65`: `test("mats tree: the marks are back, forward, swap, lock, settings, close", function()`.
- **TC-07:** `core/WidgetsSetup.lua:35`: `    local foot = NS.Widgets.Footer(parent, { owner = addonName })`. `grep -rn 'buildFooter\|FOOT_H' modules core` → none.
- **TC-08:** `tests/test_locale.lua:154`: `test("glyphs: every display string uses only characters every shipped skin face draws (localization-§7)", function()`. `:160` is the falsification case.
- **TC-09:** `grep -n -i 'Appearance tab' README.md docs/*.md` → none. `README.md:36` "… on the Skin tab of the General settings page."
- **TC-10:** live-doc sweep. Scope: `git ls-files '*.md'` minus `libs/`, `tests/_kit/`, `docs/{audits,reviews,revendor,superpowers,seed-research}/`, `docs/automated-tests/<run>/`, `docs/perf-analysis/<run>/`, `docs/test-cases.md` and `RESULTS.md` (21 files). Pattern `\b[A-Za-z_/.-]+\.(lua|toc|md|py|xml):[0-9]+` with `wow-ui-source@` / `@<sha>` lines removed. Result: **8 hits, all Blizzard paths in `docs/forever-quirks.md:210-240`** under that doc's `wow-ui-source@7e99107` pin. No in-repo hit.
- **TC-11:** `DEPENDENCIES.md:53` "… its docstring states the same 3.7 floor". `tools/seeds/matcats.py:42`: `Python 3.7+ (for `from __future__ import annotations`) and its standard library only.`
- **TC-12:** `tr -d '\r' < settings/Slash.lua | grep -oE '^\s*\{ *"[a-z]+"' | wc -l` → 25. `docs/ARCHITECTURE.md:109`: "`/tc` and `/tradecraft`, 25 verbs over one dispatcher".

## Compliance evidence for the other checks

- **Register and issue store.** `gh issue list --state all --limit 200 --json …` → `1 OPEN Count bank and alt inventories in Have [enhancement,severity:medium,state:triaged]`. No `state:will-not-do` issue, so no decline is missing its row. No `docs/pending/`.
- **Documentation map.** `git ls-files 'docs/*.md'` minus the frozen stores (20 files) was compared against the map's backticked rows with `comm`. Map-only: `known-limitations.md`, `message-bus.md`, `midnight-quirks.md`, `taint.md` (the N/A rows). File-only: none. Duplicates: none.
- **Forever quirks block.** `diff <(sed -n 11,193p docs/forever-quirks.md | tr -d '\r') <(tr -d '\r' < forever-quirks.md@v2.126.0)` → identical. `:10` `<!-- BEGIN VENDORED: forever quirks catalog v2.126.0 (source: WowAddonStandards) -->`, `:194` `<!-- END VENDORED -->`. There is no `docs/midnight-quirks.md` (Clients `Forever`), which is correct.
- **Bus.** `grep -c 'Ka0s_TradeCraft_' core/Bus.lua` → 10. `(Send|Register)Message("Ka0s_` over `core modules settings defaults locales` → none.
- **Registration census (TOC load list, 58 files).** Only the ones v0.2.0 added are new: `modules/RecipeTree.lua:570` `Compat.RegisterCallback(RT.SELECTED_EVENT, selectionCallback, RT)` → `:565` `Compat.UnregisterCallback(RT.SELECTED_EVENT, RT)`. `modules/MatsBarBar.lua:183` `fly:RegisterEvent(MOUSE_DOWN)` → `:192` `fly:UnregisterEvent(MOUSE_DOWN)` in `BL.Close`, called from `MB.StandDown` (`modules/MatsBar.lua:479-481`). Bus messages are torn down by `core/Bus.lua:28-29`.
- **Disabled suite.** `tests/test_disabled.lua` cases `:74` (1), `:87` (2-3), `:96` (4), `:104` (5), `:123` (6), `:159` (7), `:232` (8), `:292` (9), `:309` (10), `:407` (11, the addon's own).
- **Windows.** `modules/MatsTree.lua:121-124,145` and `modules/RecipeTree.lua:258-261,274`: `SetFrameStrata(LAYERS.STRATA.WINDOW)`, `SetToplevel(true)`, `SetClampedToScreen(true)`, `tinsert(UISpecialFrames, WIN.NAME)`. The docked placement uses `modules/RecipeTree.lua:144` `frame:SetFrameStrata(Compat.FrameStrata(pf))` (register row `:333`).
- **README checks.** `grep -nE '^[[:space:]]*[0-9]+[.)][[:space:]]' README.md` → none. `grep -inE 'font|OFL' README.md` → none. No `![…](media…)` or `<img`. `/tc skin` is at `README.md:36`, inside `## Usage` (`:18`).
- **Hard-coded texture census** (scope: `git ls-files '*.lua'` minus `libs/` and `tests/`): `core/Constants.lua:23-24` (the logo paths) and `modules/MatsBarSlot.lua:36` `local WHITE = "Interface\\Buttons\\WHITE8X8"` (a skin-colored solid fill, `:94-101`).
- **Glyph set.** `tests/_kit/glyphs.lua:125` includes `{ 0x2039, 0x203A }`.
