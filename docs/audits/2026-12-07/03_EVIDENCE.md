# 03 — Evidence: Ka0s TradeCraft at `20d397e` (2026-12-07, standard v2.126.0)

Every `file:line` below was re-read at HEAD `20d397e` while this file was written, and the quoted text is
what is there. Every count names its command and its scope.

## E0. Standard resolution

```
curl -fsSL --connect-timeout 10 --max-time 30 --retry 3 --retry-delay 2 "$RAW/AUDIT.md" -o AUDIT.md
curl ... "$RAW/standards/STANDARDS.md" -o STANDARDS.md          # head: "# Ka0s WoW Addon Standard (v2.126.0, 2026-12-04)"
grep -oE '\(standards/[a-z0-9-]+\.md\)' STANDARDS.md | sort -u   # 32 section files, fetched with xargs -P 8, 0 failures
curl ... "$RAW/standards/ADDONS.md"                               # :38 "| Ka0s TradeCraft | … | Forever | Enabled · Locked (the mats bar) · …"
git -C ../WowAddonStandards status --porcelain                    # (empty)
git -C ../WowAddonStandards rev-parse HEAD                        # e2437dd0c46c44eb3074aa07ab61b180e727b7a0
git -C ../WowAddonStandards ls-remote origin refs/heads/master    # a390e6c323e32aa31d4cff5514ba75afde0bc25d  -> sibling not current, network copy used
dev-copilot-profile                                               # profile=wow kind=addon … reason=toc:## Interface
```

## E1. Gate runs (all through `~/.claude/dev-copilot/bin/ka0s-bounded`)

```
$ KA0S_KIT_CLIENT=forever ka0s-bounded lua tests/run.lua
  FAIL  docs: the hub links every design spec and plan under docs/superpowers
          tests/_kit/asserts.lua:32: not linked: superpowers/plans/2026-12-07-review-sweep.md (expected 0, got 1)
  FAIL  eol: every tracked file carries the terminator .gitattributes declares for it
          eol: 1 tracked file(s) disagree with `git check-attr eol`. …
          docs/superpowers/plans/2026-12-07-review-sweep.md - declared crlf, but 27 of 27 terminators are bare LF
  SKIP  diagnostics contract: an addon that opts out lands the report and leaves logging off — this addon keeps the default …
752 passed, 2 failed, 1 skipped, 755 total
exit 1

$ ka0s-bounded luacheck .
Total: 0 warnings / 0 errors in 121 files
exit 0

$ ka0s-bounded bash tests/_kit/run-automated-tests.sh --suite complexity --no-bundle
  complexity  pass  — 2 warnings (fun rate 0.00), 27056 NLOC / 3506 funcs, avg NLOC 7.2, avg CCN 2.6 (max 24), …
  record:  newest bundle 20261205-144629 measured 3f820d3, 32 commit(s) behind HEAD — its figures describe a tree this one is no longer
exit 0
```

To name the two warnings without writing into this repo, the same runner was run **with** a bundle in a
fresh `git clone` of HEAD under the session scratchpad (`git log -1` there: `20d397e`). Its
`complexity.txt` warning block and `manifest.json`:

```
      13     21    234      1      14 TR.CountText@91-104@./modules/TreeRows.lua
      43     24    511      1      43 rowEnter@409-451@./modules/RecipeList.lua
"warnings": 2, "maxCcn": 24, "bandFiles": 4, "overCapFiles": 0, "blindFiles": 0, "crashedFiles": 0
```

`.luacheckrc` scope (from `RESULTS.md`'s lint note and the file): excludes `libs/`, `docs/audits/`,
`docs/reviews/`, `docs/revendor/`, `_dev/`, `tests/_kit/`; `tests/` is linted. The `0/0` covers 121 files.

## E2. TC-16 — Holdings' third-party callbacks survive the stand-down

- `modules/Holdings.lua:172` `function H:Hook()`
- `modules/Holdings.lua:175` `hooked.loothistory = pcall(lh.RegisterCallback, H, "HoldingsChanged", onChange) or nil`
- `modules/Holdings.lua:179` `local ok1 = pcall(reg.RegisterCallback, reg, "BagCacheUpdate", onChange, H)`
- `modules/Holdings.lua:180` `local ok2 = pcall(reg.RegisterCallback, reg, "MailCacheUpdate", onChange, H)`
- `modules/Holdings.lua:189` `NS.STAND_DOWN[#NS.STAND_DOWN + 1] = function() pending = nil end` — the whole stand-down step
- `modules/Holdings.lua:192` `H:Hook()` — inside the `NS.STAND_UP` step (`:191`)
- `modules/Holdings.lua:165` `pending = NS.addon:ScheduleTimer(bump, H.DEBOUNCE)` — no stood-down check in `H:Changed` (`:163-166`)
- `modules/Holdings.lua:168` `local function onChange() H:Changed() end`
- `modules/Holdings.lua:159` `NS.bus:SendMessage(NS.MSG.HOLDINGS_CHANGED, generation)` — in `bump` (`:155-160`)
- `core/TradeCraft.lua:146` `runAll(NS.STAND_DOWN)`; `:151` `addon:UnregisterAllEvents()`; `:152` `addon:CancelAllTimers()`; `:153` `NS.BusStandDown()` — none reaches Loot History's or Syndicator's registry.

Census (TOC-derived load list, 66 authored `.lua`; `libs/` and `tests/` excluded because the client loads
neither as addon code):

```
loadlist | xargs grep -nE 'Register(Unit)?Event|RegisterMessage|RegisterBucketEvent|RegisterCallback'
  … modules/Holdings.lua:175, :179, :180 (third-party registries) …
loadlist | xargs grep -nE 'Unregister(All)?Events?|UnregisterMessage|UnregisterBucket|UnregisterCallback|CancelTimer|CancelAllTimers|:Cancel\(|SetScript\("OnUpdate", *nil\)'
  core/Bus.lua:28, core/Compat.lua:371-374, core/TradeCraft.lua:151-152, modules/MatsBarBar.lua:89, :225,
  modules/RecipeList.lua:791, modules/RecipeTree.lua:749, modules/TreeCardList.lua:511-512, settings/PageMatsBar.lua:342
  -> no UnregisterCallback for HoldingsChanged / BagCacheUpdate / MailCacheUpdate anywhere
```

Every other registration in the census is an AceEvent event (undone by `UnregisterAllEvents`), a bus
message on a `NS.NewBusTarget()` target (undone by `NS.BusStandDown`), the Recipe tree's EventRegistry
callback (undone at `modules/RecipeTree.lua:749`), the AceDB profile callbacks (setup, not a game event),
or the flyout's `GLOBAL_MOUSE_DOWN` (undone at `modules/MatsBarBar.lua:225`).

**TC-16a.** `grep -n -i 'holding\|syndicator\|loothistory' tests/test_disabled.lua` → no output.
`tests/test_holdings.lua:37` `UnregisterCallback = function(_, event) cbs[event] = nil end,` (and `:57`);
`grep -n -i 'stand\|disabl\|Unregister' tests/test_holdings.lua` hits only those mock lines and the
`disabledIf` cases at `:189-191`.

## E3. TC-17 — the message-bus trigger fired

- `core/Bus.lua:56` `NS.MSG = Bus.Catalog(addonName, {` … `:87` `})`
- `grep -rnoE '"Ka0s_[A-Za-z]+_[A-Za-z0-9_]+"' --include='*.lua' . | grep -v -e '/libs/' -e '/tests/_kit/' | sort -u -t: -k3`
  (scope: every tracked and untracked `.lua` under the repo except the two vendored trees) → **11** distinct
  names, all in `core/Bus.lua` (`:58`, `:60`, `:63`, `:65`, `:68`, `:70`, `:73`, `:75`, `:79`, `:83`, `:86`).
- `grep -rnE '(Send|Register)Message\("Ka0s_' …` → no output (no literal at a call site).
- `docs/ARCHITECTURE.md:223` `| \`message-bus.md\` | Not applicable | Ten messages, not more than ten |`
- documentation-§3 (fetched `documentation.md:300`): `| \`docs/message-bus.md\` | the addon defines **more than ten** distinct messages |`

## E4. TC-18 — hub prose contradicts the tracker's tier

- `docs/ARCHITECTURE.md:268` `- The **tracker** (\`modules/Tracker.lua\`) is a T1 HUD element, like the mats bar: HUD strata, no`
- `docs/ARCHITECTURE.md:269` `Escape close, not toplevel, moved by its title band …`
- `docs/ARCHITECTURE.md:294` `… The HUD pair (mats bar, tracker) stays \`MEDIUM\`, and the flyout \`HIGH\` (\`HUD_POPUP\`).`
- `core/Constants.lua:56` `STRATA = { HUD = "MEDIUM", HUD_POPUP = "HIGH", WINDOW = "HIGH", TRACKER = "HIGH" },`
- `modules/Tracker.lua:279` `f:SetFrameStrata(LAYERS.STRATA.TRACKER)   -- over the Recipe tree (see TR.Raise)`
- `modules/Tracker.lua:280` `f:SetToplevel(true)                        -- a click on it lifts it among its strata`
- Register row (`docs/ARCHITECTURE.md`, `## Documented deviations`): `| frame-layering-§1 (T1: a HUD at \`MEDIUM\`) | The tracker … sits at \`HIGH\` (\`LAYERS.STRATA.TRACKER\`), toplevel, …`
- frame-layering-§5 (fetched `frame-layering.md:104`): "`docs/ARCHITECTURE.md` points at the table in one line rather than copying it, because a copied tier table goes stale …"

## E5. TC-19 — the shopping window is not a companion

- `modules/ShoppingWindow.lua:455` `companion = true, columns = columns(), actions = true,`
- `modules/ShoppingWindow.lua:440` `if ch and pt then ch.shopPoint = pt end` (the drag-stop save)
- `modules/ShoppingWindow.lua:483` `local pt = ch and ch.shopPoint` (the open-away-from-a-vendor read)
- `modules/Shopping.lua:233` `NS.FEATURE_EVENTS[#NS.FEATURE_EVENTS + 1] = { "MERCHANT_SHOW", "OnShoppingMerchantShow" }` (handler `:261`)
- `settings/Slash.lua:42` `{"shop",        L["Show the shopping list (beside the vendor when one is open)"],`
- standalone-windows (fetched `standalone-windows.md:43`): "**1. Owned.** … no launcher entry, keybind, login, event or lifecycle step opens it. … **2. Bound.** … it keeps no saved position of its own. … A window that fails any test is **not** a companion and carries the gear."
- `grep -n 'Shopping\|shop' docs/ARCHITECTURE.md` in `## Documented deviations` → no row for the shopping window.

## E6. TC-20 — HEAD is red

- Test output in E1.
- `git ls-files --eol docs/superpowers/plans/2026-12-07-review-sweep.md` → `i/lf    w/lf    attr/text=auto eol=crlf`
- `git status --porcelain` during the run → ` M docs/superpowers/plans/2026-12-07-review-sweep.md` (a concurrent session's edit; the audit did not touch it)
- Hub links the earlier plans: `docs/ARCHITECTURE.md:13`, `:17`, `:23`, `:30`, `:42`; `grep -n 'review-sweep' docs/ARCHITECTURE.md` → no output.
- Stray counter (scope: the whole tracked set, no exclusions):

```
git ls-files -z | xargs -0 sh -c 'for p do … done' sh 2>/dev/null | tr -cd "\0" | wc -c   # (AUDIT.md / agent spec, verbatim)
1
```

## E7. TC-21 — complexity drift

- Warned functions: E1. `modules/TreeRows.lua:91` `function TR.CountText(node)`; `modules/RecipeList.lua:409` `local function rowEnter(row)`.
- `sed -n 91,104p modules/TreeRows.lua | grep -o 'or 0' | wc -l` → `8`; `sed -n 409,451p modules/RecipeList.lua | grep -c 'then return end'` → `3`.
- Band census (scope: `layout-§1`'s default denominator, `git ls-files '*.lua' | grep -vE '^(libs/|tests/_kit/)'`, 121 files, `tests/` in; no generated-data exemption is declared in this repo):

```
git ls-files '*.lua' | grep -vE '^(libs/|tests/_kit/)' | xargs wc -l | sort -n | tail
  1002 core/Compat.lua
  1010 modules/RecipeList.lua
  1079 tests/test_shopping.lua
  1116 tests/test_recipe_list.lua
 35431 total
```

- `docs/automated-tests/RESULTS.md:108` `None.` (functions) and `:115` `None.` (band files), under "Current as of `20261205-144629`".
- `docs/ARCHITECTURE.md:298` `Nothing is over the cap. The files in the 1000-1500 band, each with its disposition, are`
- Newest bundle commit vs HEAD: runner note in E1 ("32 commit(s) behind HEAD").

## E8. TC-22 — packaging

```
for e in .[!.]*; do … grep -q "^  - $e\b" .pkgmeta || echo "UNACCOUNTED — $e"; done   # (AUDIT.md, verbatim)
UNACCOUNTED — .git            # exempt by AUDIT.md
UNACCOUNTED — .superpowers
[ -d .superpowers ] … NOT IGNORED — .superpowers
FALSE CLAIM check: no output
find .superpowers  ->  .superpowers  .superpowers/sdd  .superpowers/sdd/.gitignore
git status --porcelain --ignored  ->  !! .superpowers/   (untracked, ignored)
```

## E9. Closures

- **TC-04.** `manifest.json` of `20261204-212117`: `release 0.2.0`, `git.sha b85f5d79…`, suites `{lint: pass, tests: pass, perf: pass, complexity: pass}`, complexity warnings `0`. `git rev-list -n1 v0.2.0` → `488d1a1`; `git diff --name-only b85f5d7 488d1a1` → only `docs/automated-tests/20261204-212117/*`, `docs/automated-tests/RESULTS.md`, `docs/superpowers/plans/2026-12-04-tradecraft-v0.2.0.md`.
- **TC-13.** The register's eight Rule cells: `skinning-§1 / skinning-§9`, `standalone-windows, *Tooltip placement*`, `frame-layering-§1` (twice), `library-stack-§7`, `options-ui-§16`, `skinning-§6`, `localization-§1`. No "Taint (the plan's …)" row.
- **TC-14 / TC-14a.** `docs/ARCHITECTURE.md:184` `## Taint Notes` (pointer, `:186-188`), `:190` `## Known Limitations` (pointer, `:192-194`); `:220` `| \`known-limitations.md\` | Present | …`; `:221` `| \`taint.md\` | Present | …`.
- **TC-15.** `modules/MatsBarSlot.lua:466` `overlay:SetFrameLevel((tonumber(b:GetFrameLevel()) or 0) + C.LAYERS.LEVEL.SLOT_TEXT)`; `core/Constants.lua:57` `LEVEL  = { CONTENT = 2, SLOT_TEXT = 2, OVERLAY = 4, CHROME = 10, HANDLE = 50 },`. `grep -rnE 'SetFrameLevel\(' core modules settings | grep -v 'LEVEL\.'` → `modules/TreeChrome.lua:212`, which passes `level` computed at `:211` as `f:GetFrameLevel() + LAYERS.LEVEL.CHROME`.

## E10. Compliance evidence for checks that filed nothing

- **Vendored LibKa0s.** `git -C ../LibKa0s archive v1.127.0 LibKa0s testkit | tar -x` into the scratchpad, then
  `diff -r <tag>/LibKa0s libs/LibKa0s | grep -v '^Only in <tag>.*media/\(icons\|sounds\)'` → no output;
  `diff -r <tag>/testkit tests/_kit` → no output, rc 0.
- **Icon subset.** `ls libs/LibKa0s/media/icons` → `CREDITS.txt LICENSE-open-iconic.txt` + 21 `.tga`
  (add, cart, chevron-down/left/right/up, clear, close, confirm, copy, dash, external-link, info, lock, move,
  reset, settings, task, transfer, unlock, volume-high) = `CLAUDE.md:49`'s list exactly. No sound line, no
  `media/sounds/` content.
- **Provenance.** `grep -n 'Bundles \[LibKa0s\]' CLAUDE.md README.md` → `CLAUDE.md:48` only.
- **README.** `README.md:5` `![Standard](https://img.shields.io/badge/Ka0s-WoW_Addon_Standard-yellow)` (bare);
  `grep -n 'media/logos\|<img' README.md` → none; numbered-list grep → none; `grep -inE 'font|OFL'` → none;
  `## Reporting a bug` at `:84` between `:72` Troubleshooting and `:92` Issues; `## Credits` `:103`, Open Iconic at `:105`.
- **Line endings.** `.gitattributes:26` `* text=auto eol=crlf`, `:36` `*.sh text eol=lf`, `:37` `*.py text eol=lf`; `grep -c ' binary$'` → 20.
- **Frame layering.** `grep -rn 'SetFrameStrata("' core modules settings` → none; `grep -rnE 'SetFrameLevel\([0-9]'` → none.
- **Close buttons.** `grep -rn 'MakeCloseButton(' --include='*.lua' . | grep -v '/libs/' | grep -v '/tests/'` → `core/CoreSetup.lua:95` `return lib.MakeCloseButton(parent, onClick, addonName)` and `modules/TreeChrome.lua:205` `local close = NS.MakeCloseButton(bar, spec.close)`.
- **Options greps.** `ScrollUp-Up|ScrollDown-Up` in `settings/` → none; `LSM30_` → none; `Create("Keybinding")|SetBinding(|SaveBindings|KeybindListener` → none; `SettingsPanel|HideUIPanel|ToggleGameMenu|OpenToCategory` (comments dropped) → none; `DevTools_Dump|ANCHOR_CURSOR` → none.
- **Tooltip anchors.** `grep -rnE 'SetOwner\(|ANCHOR_|GetCursorPosition'` → `modules/Tooltip.lua:435` `pcall(tip.SetOwner, tip, el, "ANCHOR_RIGHT")   -- no library: the client's own anchor`, and `modules/TreeCardList.lua:480-481` (the scroll bar's cursor read, not a tooltip).
- **Forever quirks block.** Lines `11..193` of `docs/forever-quirks.md` (between `<!-- BEGIN VENDORED: forever quirks catalog v2.126.0 …-->` at `:10` and `<!-- END VENDORED` at `:194`), CR stripped, `diff` against the fetched `forever-quirks.md` → identical.
- **Doc map.** `git ls-files 'docs/*.md' | grep -vE '^docs/(audits|reviews|revendor|superpowers|seed-research|automated-tests/2|perf-analysis/2)'` → 22 files; each appears in exactly one map table (7 Required, 8 Conditional *Present*, 6 Verification, 1 Addon-specific); the two *Not applicable* rows name no file.
- **Module map.** Every `core/`, `modules/`, `settings/`, `defaults/`, `locales/` `.lua` basename appears in `docs/module-map.md` (loop over `git ls-files`, no output).
- **Register re-check.** The `__tip` row's three cited tests resolve: `recipe tree: the dock mark docks and undocks` (1 hit), `the fold mark folds the right pane away to 342 px and back` (1 hit), `PASS  tracker: a title band TradeCraft - Tracker with lock and close marks` (`tests/test_tracker.lua:336`).
- **Issue store.** `gh issue list --state all --limit 200 --json number,title,state,labels` → #4 OPEN `state:untriaged`; #3 CLOSED `state:done`; #2 OPEN `state:triaged`; #1 CLOSED `state:done`. No `[status]` prefix; no `docs/pending/`.
- **Slash.** `settings/Slash.lua:31` `NS.COMMANDS = {` … 25 rows (`help` `:32` … `version` `:69`).
- **Re-vendor store.** Payload walk since `2026-12-04 00:00` → `v1.125.0 v1.127.0`; recorded → `v1.127.0`; `docs/revendor/2026-12-04-v1.127.0/01_DELTA.md:1` `Delta: LibKa0s v1.125.0 -> v1.127.0`. `v1.125.0` is `3095787` (the scaffold).
