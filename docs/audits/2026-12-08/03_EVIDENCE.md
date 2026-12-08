# 03 — Evidence: Ka0s TradeCraft at `8457237` (2026-12-08, standard v2.127.0)

Every command below was run from the repo root on 2026-12-08. Every `file:line` was re-read before it
was written here, and the cited text is quoted beside it. Counts state their scope.

## E0. Standard source and kind

```
$ git -C ../WowAddonStandards status --porcelain          # (empty)
$ git -C ../WowAddonStandards rev-parse HEAD
969d90b85ff0d81d1f0e1d3cd3eb2d8ef96cd27f
$ git -C ../WowAddonStandards ls-remote origin refs/heads/master
969d90b85ff0d81d1f0e1d3cd3eb2d8ef96cd27f	refs/heads/master
$ head -1 ../WowAddonStandards/standards/STANDARDS.md
# Ka0s WoW Addon Standard (v2.127.0, 2026-12-07)
$ dev-copilot-profile
profile=wow
kind=addon
$ grep -n 'Ka0s TradeCraft' ../WowAddonStandards/standards/ADDONS.md
38:| Ka0s TradeCraft | `../../TradeCraft/` | … | Forever | Enabled · Locked (the mats bar) · Test mode · Show window (the Mats tree) · Mats bar | test | none |
```

## E1. Gate

```
$ KA0S_KIT_CLIENT=forever ~/.claude/dev-copilot/bin/ka0s-bounded lua tests/run.lua
…
  PASS  holdings: the stand-down unregisters both sources' callbacks, a callback fired while disabled arms nothing, the stand-up registers again
…
  SKIP  diagnostics contract: an addon that opts out lands the report and leaves logging off — this addon keeps the default …
…
772 passed, 0 failed, 1 skipped, 773 total
exit 0

$ ~/.claude/dev-copilot/bin/ka0s-bounded luacheck .
Total: 0 warnings / 0 errors in 126 files
exit 0

$ ~/.claude/dev-copilot/bin/ka0s-bounded bash tests/_kit/run-automated-tests.sh --suite complexity --no-bundle
TradeCraft 0.2.0 — automated tests — 20261208-013954
  complexity  pass  — 0 warnings (fun rate 0.00), 27654 NLOC / 3580 funcs, avg NLOC 7.2, avg CCN 2.5 (max 15), avg tokens 68.0 (recorded, non-gating)
  verdict: green
  record:  newest bundle 20261207-095823 measured fa17fed, 7 commit(s) behind HEAD — its figures describe a tree this one is no longer

$ ~/.claude/dev-copilot/bin/ka0s-bounded lua tests/run.lua --list > <scratch>/list.md; diff docs/test-cases.md <scratch>/list.md
(no output; exit 0)

$ git status --short        # after all of the above
(empty)
```

Newest bundle manifest (`docs/automated-tests/20261207-095823/manifest.json`, read with `python3 -I`):
`release None`, `git.sha fa17fed…`, `dirty False`; suites `lint pass 0`, `tests pass`, `perf pass`,
`complexity pass, warnings 0, blindFiles 0, crashedFiles 0`. `tests/_kit/framework.lua:20`:
`Kit.VERSION = 70`.

## E2. TC-23 — callback registrations left registered while stood down

Load-list scope (TOC-derived, authored Lua only, `libs/` excluded): 67 files, from

```
loadlist() { find . -maxdepth 1 -name '*.toc' -exec cat {} + | tr -d '\r' | grep -v '^#' | grep -iE '\.lua[[:space:]]*$' \
  | sed 's|\\|/|g; s/[[:space:]]*$//' | grep -v '^libs/' | sort -u; }
loadlist | xargs grep -nE 'Register(Unit)?Event|RegisterMessage|RegisterBucketEvent|RegisterCallback|EventRegistry|AddTooltipPostCall|hooksecurefunc|HookScript'
loadlist | xargs grep -nE 'Unregister(All)?Events?|UnregisterMessage|UnregisterBucket|UnregisterCallback|CancelTimer|CancelAllTimers|:Cancel\(|SetScript\("OnUpdate", *nil\)'
```

The TOC loads no authored `.xml` (its five `.xml` lines are all under `libs\`). Callback registrations
found, and their undo:

| Registration | Registry | Undone at stand-down? |
|---|---|---|
| `core/TradeCraft.lua:187`, `:191`, `:195` `db.RegisterCallback(addon, "OnProfileChanged"/"OnProfileCopied"/"OnProfileReset", …)` | AceDB | Survives by rule (slash-commands-§7, *What MUST survive*) |
| `modules/Holdings.lua:203` `pcall(lh.RegisterCallback, H, "HoldingsChanged", onChange)`; `:211-212` `reg.RegisterCallback, reg, "BagCacheUpdate"/"MailCacheUpdate", onChange, H` | Loot History (CallbackHandler), Syndicator (CallbackRegistryMixin) | **Yes**: `:222` `if hookedLH then pcall(hookedLH.UnregisterCallback, H, "HoldingsChanged") end`, `:224-225`; stand-down `:233-237` `pending = nil` / `H:Unhook()` |
| `modules/RecipeTree.lua:755` `registered = Compat.RegisterCallback(RT.SELECTED_EVENT, selectionCallback, RT)` | `EventRegistry` | **Yes**: `:750` `if registered then Compat.UnregisterCallback(RT.SELECTED_EVENT, RT) end` |
| `modules/ReagentBadges.lua:420` `if not Compat.OnAllocationsModified(f, onAllocations, RB) then` | the SchematicForm's own CallbackRegistry | **No** |
| `modules/RecipeList.lua:899` `if type(sb) ~= "table" or not NS.Compat.AddRowInitializer(sb, onRowInit, RL) then` | the recipe list ScrollBox's CallbackRegistry (via `ScrollUtil`) | **No** |

Quoted evidence:

- `core/Compat.lua:269` `function Compat.OnAllocationsModified(form, fn, owner)`; `:274`
  `return (pcall(form.RegisterCallback, form, event, fn, owner))`.
- `core/Compat.lua:183` `function Compat.AddRowInitializer(scrollBox, fn, owner)`; `:188`
  `SU.AddInitializedFrameCallback(scrollBox, fn, owner, false)`; its doc comment `:179-180` "registered
  under `owner`; the caller keeps it and gates it itself".
- `modules/ReagentBadges.lua:12-13` "Both stay registered by choice: while the addon is stood down they
  return at once (the Lifecycle latch)."
- `modules/ReagentBadges.lua:484-488` the stand-down step: `hideAll()` / `showButtons(false)` — no
  unregister.
- `modules/ReagentBadges.lua:389-390` `local function onAllocations()` / `if not running() then return end`
  (the gate: dispatch still reaches Lua).
- `modules/RecipeList.lua:1005` "(the row initializer stays registered and no-ops)"; stand-down
  `:1007-1019` clears the filter, cancels the pass, hides decorations — no unregister.
- `docs/forever-quirks.md:334-336` "`Interface/AddOns/Blizzard_SharedXML/Shared/Scroll/ScrollUtil.lua:21-30`
  (`AddInitializedFrameCallback` registers through `RegisterCallback(…, owner)`, so it could be removed
  by owner; …" — the addon's own reading of `wow-ui-source@7e99107`.
- The rule, `standards/standards/slash-commands.md` *What MUST stand down*: "**Every callback
  registration on a registry that offers an unregister is UNREGISTERED too** (v2.127.0), and
  re-registered on stand-up, exactly like an event: `EventRegistry:RegisterCallback`, a
  `CallbackRegistryMixin`, …" and "An addon **MUST NOT** generalize this carve-out to anything that has a
  real unregister".

Timers (same load list): every timer is `NS.addon:ScheduleTimer` (AceTimer: `modules/Counts.lua:59`,
`modules/Holdings.lua:191`, `modules/ReagentBadges.lua:354`, `:380`, …; `loadlist | xargs grep -n ScheduleTimer`, comments dropped: 20 lines, one of them `TreeReopen`'s `type(NS.addon.ScheduleTimer)` guard), taken by
`addon:CancelAllTimers()` (`core/TradeCraft.lua:152`). `grep -nE 'C_Timer'` over the load list: no hit.
The only `OnUpdate` is the card list's scroll-bar drag, cleared on mouse-up and hide
(`modules/TreeCardList.lua:511-512`).

## E3. TC-23a — the conformance suite cannot see TC-23

- `tests/test_disabled.lua:402` `function form.RegisterCallback(_, _, fn, owner) P.alloc[#P.alloc + 1] = { fn = fn, owner = owner } end`
  — no `UnregisterCallback` on the form mock.
- `tests/test_disabled.lua:406` `m.ScrollUtil = { AddInitializedFrameCallback = function(_, cb) P.inits[#P.inits + 1] = cb end }`
  — records nothing a stand-down could remove.
- `tests/test_disabled.lua:477` `for _, cb in ipairs(P.inits) do cb(nil, r2, n2) end` and `:480`
  `for _, a in ipairs(P.alloc) do a.fn(a.owner, P.form) end` — both driven after the stand-down,
  expecting the gate.
- `tests/test_disabled.lua:546` `assertEqual(next(held), nil, "a data addon's callback left registered")`
  — `held` holds only the two data addons' registrations.
- By contrast, the data addons' callbacks are in the baseline: `:120-121` `assertTrue(sources["loothistory|HoldingsChanged"] ~= nil and sources["syndicator|BagCacheUpdate"] ~= nil … "the baseline misses the data addons' callbacks")`.

## E4. TC-24 — `docs/forever-probes.md`

```
$ ls docs/forever-probes.md
ls: cannot access 'docs/forever-probes.md': No such file or directory
$ grep -n 'forever-probes' docs/ARCHITECTURE.md
(no output)
$ awk 'NR>320 && /\*Measured:\* not/ {print NR}' docs/forever-quirks.md | tr '\n' ' '
351 373 391 398 419 425 437 443 446 448 460 462 470 476
$ awk 'NR>320 && /^- \*\*/' docs/forever-quirks.md | wc -l
14
```

Scope: `docs/forever-quirks.md` lines after 320, the addon's own section (`:320` `## TradeCraft-specific
quirks`, after `:318` `<!-- END VENDORED -->`). Fourteen bullets, fourteen "*Measured:* not" endings (each
reads "not yet", some wrapping onto the next line).

- `docs/forever-quirks.md:322-323` "None measured yet. TradeCraft hangs off WoW Forever's Professions
  window, and the facts it rests on / are open probes until someone reads them in game with `/tc probe`".
- `docs/ARCHITECTURE.md:198` `### Conditional (documentation-§3, Tier 2)`; rows `:200-211`, none for
  `forever-probes.md`.
- The rule, `standards/standards/documentation.md:299`: "`docs/forever-probes.md` | the roster's
  **Clients** value includes **Forever** **and** the addon carries at least one **unanswered** WoW Forever
  probe … The own section of `docs/forever-quirks.md` cites the sheet rather than carrying the probes
  inline …".

## E5. TC-25 — top-level lint `ignore`

- `.luacheckrc:7` `ignore = { "212/self", "212/event" }` (top level; the only `files[...]` stanza is
  `:58` `files["tests/"] = {`).

What it suppresses (the same config minus that one line, written to the scratchpad, never the repo):

```
$ tr -d '\r' < .luacheckrc | grep -v '^ignore = ' > <scratch>/luacheckrc.noignore
$ ~/.claude/dev-copilot/bin/ka0s-bounded luacheck . --config <scratch>/luacheckrc.noignore --formatter plain > <scratch>/noignore.txt
$ wc -l < <scratch>/noignore.txt
88
$ grep -oE '\(W[0-9]+\)' <scratch>/noignore.txt | sort | uniq -c
     88 (W212)
$ grep -oE "argument '[a-z_]+'" <scratch>/noignore.txt | sort | uniq -c
      2 argument 'event'
     86 argument 'self'
$ cut -d: -f1 <scratch>/noignore.txt | sort -u | wc -l
21
$ grep -c 'libs/\|tests/_kit' <scratch>/noignore.txt
0
```

Top files: `modules/Shopping.lua` 10, `modules/Holdings.lua` 8, `modules/TreeModel.lua` 7,
`modules/RecipeList.lua` 7, `modules/Tracker.lua` 6, `modules/ReagentBadges.lua` 6, `modules/Known.lua` 6.
First hit: `core/Database.lua:56:12: (W212) unused argument 'self'`. Scope: the same tree `luacheck .`
covers today (126 files, the six `exclude_files` paths out).

The rule, `standards/standards/lint.md:44`: "**MUST NOT** carry a top-level `ignore` at all (v2.127.0).
… the three addons scaffolded from the template (Ka0s Item Search, Ka0s Character Ledger, Ka0s
TradeCraft) still carried it".

## E6. TC-26 — `.pkgmeta`

AUDIT.md's packaging block, run verbatim (with `tr -d '\r'` before each `grep`, because `.pkgmeta` is
CRLF: `file .pkgmeta` → "with CRLF line terminators"):

```
(a)
NOT IGNORED — CLAUDE.md
NOT IGNORED — DEPENDENCIES.md
(b)
(c)
```

`.pkgmeta:5` `ignore:`; `:6-17` the entries (`.luacheckrc`, `.pkgmeta`, `.gitignore`, `.gitattributes`,
`.superpowers`, `docs`, `tests`, `tools`, `media/logos/*.png`, `media/logos/*.jpg`, `_dev`, `"*.bak"`).
`.pytest_cache` and `.superpowers` are untracked and git-ignored, so (b) skips them.
`TradeCraft.toc:15` `# X-Curse-Project-ID: not published on CurseForge yet`.
The rule, `standards/standards/packaging.md:46`: "**MUST** ignore every root doc that is not for players —
**`CLAUDE.md` and `DEPENDENCIES.md`** (v2.127.0) … the three addons scaffolded from the template (Ka0s
Item Search, Ka0s Character Ledger, Ka0s TradeCraft) shipped both to players".

## E7. TC-27 — TOC annotations

- `TradeCraft.toc:55-56` `# Conventional: NS.Compat, the client reads, called inside functions only.` /
  `core\Compat.lua`.
- `TradeCraft.toc:57-58` `# Conventional: the compat family's merchant file, extending NS.Compat; directly
  after its root (compat).` / `core\CompatMerchant.lua`.
- `TradeCraft.toc:82-84` `# Conventional: NS.Waypoint (LibKa0s-WaypointArrow-1.0, …), called by the Recipe
  tree's source lines at call time; appends a stand-down and a stand-up step.` / `core\WaypointSetup.lua`.
- `core/Compat.lua:22-23` `NS.Compat = NS.Compat or {}` / `local Compat = NS.Compat` (the producer).
- `core/CompatMerchant.lua:11` `local Compat = NS.Compat` (no `or {}`); `:15` `function Compat.MerchantOpen()`
  — a file-scope index of the same-section producer.
- `core/WaypointSetup.lua:28` `local Compat = NS.Compat`; `:32` `local mapWorldPos = WA and WA.MapWorldPos
  or Compat.MapWorldPos`; `:33` `local playerWorldPos = WA and WA.PlayerWorldPos or Compat.PlayerWorldPos`
  — file-scope indexes of the same-section producer.
- Scope of the sweep: every file in the `# Core` section (21 lines) grepped for
  `^local [A-Za-z_]+ *= *NS\.Compat\b|^NS\.Compat\.|^function (NS\.)?Compat\.`; hits only in
  `core/Compat.lua`, `core/CompatMerchant.lua`, `core/WaypointSetup.lua`. Other same-section file-scope
  reads were not re-derived this cycle (the 2026-12-07 audit read them).
- The rule, `standards/standards/toc-file.md` §5: "(a) A file-scope read the section order does not already
  fix. The file reads, as it loads, something published by an earlier file **in the same `#` section** …"
  and "A line whose position is **load-bearing MUST** carry a comment saying so, at the line, naming
  **what resolves at load**".

## E8. Closures (TC-16 … TC-22)

- TC-16: `modules/Holdings.lua:218-227` `function H:Unhook()` … `if hookedLH then pcall(hookedLH.UnregisterCallback, H, "HoldingsChanged") end` … `hookedLH, hookedReg, hooked = nil, nil, {}`; `:233-237` the stand-down calls it; `:190` `if pending or NS.IsStoodDown() then return end`.
- TC-17: `docs/ARCHITECTURE.md:211` `| `message-bus.md` | Present | 11 messages, more than ten (2026-12-07) |`; `docs/message-bus.md:1` `# Message bus — Ka0s TradeCraft`.
- TC-18: `grep -n 'MEDIUM' docs/ARCHITECTURE.md` hits only the two register rows (`:242`, `:243`) and the window-strata paragraph's docked fallback (`:287`, "MEDIUM when unreadable"); no claim that the tracker is `MEDIUM`. `core/Constants.lua:56` `STRATA = { HUD = "MEDIUM", HUD_POPUP = "HIGH", WINDOW = "HIGH", TRACKER = "HIGH" },`.
- TC-19: `modules/ShoppingWindow.lua:457-458` "-- The settings mark opens the Shopping and tracker page (C06: not a companion, below)." / `settings = function() NS.OpenOptionsPanel("shop") end,`; `grep -rn 'companion\s*=' --include='*.lua' . | grep -v '/libs/' | grep -v '^./tests/'` → only `modules/TreeChrome.lua:199` (`companion = spec.companion`, a pass-through).
- TC-20: E1 (772/0/1); E9 stray count 0; `docs/ARCHITECTURE.md:46` links `superpowers/plans/2026-12-07-review-sweep.md`.
- TC-21: E1 (0 warnings, max 15); `docs/automated-tests/RESULTS.md` band table: `modules/RecipeList.lua` 1024 **Peel next**.
- TC-22: `.pkgmeta:10` `  - .superpowers   # agent tooling: dev-only (packaging)`.

## E9. Line endings (whole tracked set, no exclusions)

```
$ tr -d '\r' < .gitattributes | grep -n '^\* text=auto eol=\(crlf\|lf\)$'
26:* text=auto eol=crlf
$ tr -d '\r' < .gitattributes | grep -nE '^\*\.(sh|py) text eol=lf$'
36:*.sh text eol=lf
37:*.py text eol=lf
$ tr -d '\r' < .gitattributes | grep -c ' binary$'
20
$ git ls-files -z | xargs -0 sh -c 'for p do … done' sh 2>/dev/null | tr -cd "\0" | wc -c     # the agent spec's (e), verbatim
0
$ wc -l < .gitattributes
84
```

Kit gate `test_eol` declared (`tests/run.lua:213`) and green.

## E10. Packaging-adjacent, layout, census

```
$ git ls-files '*.lua' | grep -vE '^(libs/|tests/_kit/)' | wc -l
126
$ git ls-files '*.lua' | grep -vE '^(libs/|tests/_kit/)' | xargs wc -l | sort -n | tail -3
    937 core/Compat.lua
   1024 modules/RecipeList.lua
  36234 total
```

Scope: tracked authored Lua, `tests/` in, `libs/` and `tests/_kit/` out (layout-§1's denominator). One
file in the 1000-1500 band; none over 1500; no declared generated-data exemption is in this set
(`defaults/MatCategories_Forever.lua` is under 1000).

## E11. Vendored library and kit

```
$ git -C ../LibKa0s archive v1.127.0 LibKa0s testkit | tar -x -C <scratch>/lib
$ diff -r <scratch>/lib/LibKa0s libs/LibKa0s | grep -v 'media/icons'
Only in <scratch>/lib/LibKa0s/media/sounds: callout
$ diff -r <scratch>/lib/testkit tests/_kit ; echo $?
0
$ diff -r <scratch>/lib/LibKa0s libs/LibKa0s | grep 'media/icons' | grep -v '^Only in <scratch>'
(no output)
$ ls libs/LibKa0s/media/icons
CREDITS.txt LICENSE-open-iconic.txt add.tga cart.tga chevron-down.tga chevron-left.tga chevron-right.tga chevron-up.tga clear.tga close.tga confirm.tga copy.tga dash.tga external-link.tga info.tga lock.tga move.tga reset.tga settings.tga task.tga transfer.tga unlock.tga volume-high.tga
$ grep -n 'Bundles \[LibKa0s\]' CLAUDE.md README.md
CLAUDE.md:48:Bundles [LibKa0s](https://github.com/tusharsaxena/LibKa0s) v1.127.0 (MIT).
```

`CLAUDE.md:49` `LibKa0s icons: add, cart, chevron-down, … unlock, volume-high.` (21 names, matching the
21 `.tga` files). Re-vendor store: payload walk since `2026-12-04 00:00` reads `v1.125.0`, `v1.127.0`;
`docs/revendor/2026-12-04-v1.127.0/01_DELTA.md:1` `Delta: LibKa0s v1.125.0 -> v1.127.0`. Nothing unrecorded.

## E12. Other v2.127.0 checks (compliant)

- `probe`: `settings/Slash.lua:64` `{"probe",       L["Print what this client offers TradeCraft"], function() NS.Probe.Run() end},`;
  `modules/Probe.lua:169` `return NS.DebugLog:Report("Probe", "probe", function(out)`;
  `TradeCraft.toc:9` `## SavedVariables: TradeCraftDB, TradeCraftPerfDB`.
- Chat as the player: `git ls-files '*.lua' | grep -vE '^(libs/|tests/)' | xargs grep -nE 'SendChatMessage|macrotext'` → no output (exit 1).
- Clients (Forever): `grep -nE 'WOW_PROJECT_|GetBuildInfo|IsRetail\(|ClientKey\(\) *== *"retail"|clients *= *\{ *"retail"'` over authored Lua → only `tests/test_loadorder.lua:66`, `:70` (the static guard's own needles).
- ForeverDB global read grep (AUDIT.md clients-§11 form, `libs/` and `tests/` excluded) → only `NS.ForeverDB.` setup-seam calls (`core/WaypointSetup.lua:47-48`, `modules/ReagentCard.lua:41`, `modules/Tooltip.lua:276`, `modules/TreeView.lua:86`), the allowed library lookups.
- Vendored quirks block: `sed -n '11,317p' docs/forever-quirks.md | tr -d '\r'` vs `tr -d '\r' < ../WowAddonStandards/standards/standards/forever-quirks.md` → identical; `:10` `<!-- BEGIN VENDORED: forever quirks catalog v2.127.0 (source: WowAddonStandards) -->`, `:318` `<!-- END VENDORED -->`.
- Map coverage: `git ls-files 'docs/*.md'` minus the frozen stores = 23 files; map rows 7 + 9 present + 6 + 1 = 23, none dangling.
- Frame layering: `grep -rn 'SetFrameStrata("'` (core modules settings) → none; `SetFrameLevel\([0-9]` → none; relative: `modules/MatsBar.lua:459`, `modules/TreeChrome.lua:94`, `:249`, each on the band owner.
- Close wrapper: `core/CoreSetup.lua:95` `return lib.MakeCloseButton(parent, onClick, addonName)`; host caller `modules/TreeChrome.lua:205` `local close = NS.MakeCloseButton(bar, spec.close)`.
- Settings greps (`ScrollUp-Up`, `LSM30_`, keybinding writes, `SettingsPanel|HideUIPanel|ToggleGameMenu|OpenToCategory`, `DevTools_Dump`, `stockDefault`, `EllesmereUIDB`, `tooltipPlace`, `onRightClick`) → no host hits.
- Tooltip: `modules/Tooltip.lua:447` `if type(Tip.PlaceBeside) == "function" then return Tip.PlaceBeside(tip, el, group) end`; `:435` `pcall(tip.SetOwner, tip, el, "ANCHOR_RIGHT")   -- no library: the client's own anchor`.
- Launcher extras: `core/LauncherSetup.lua:63-66` `extraEntries   = {` / `{ label   = NS.L["Mats bar"],` … `onClick = function() runVerb("bar") end },`.

## E13. Register and issues

```
$ gh issue list --state all --limit 200 --json number,title,state,labels
4  OPEN    enhancement,severity:low,state:untriaged   Find a new name for the addon (replace TradeCraft)
3  CLOSED  enhancement,severity:low,state:done        Count the bank and same-server alts in the recipe list's mats pip
2  OPEN    enhancement,severity:low,state:triaged     Port TradeCraft to Retail when a ForeverDB-like data source exists for Retail
1  CLOSED  enhancement,severity:medium,state:done     Count bank and alt inventories in Have
$ ls docs/pending
ls: cannot access 'docs/pending': No such file or directory
```

Register: `docs/ARCHITECTURE.md:236` `## Documented deviations`, rows `:240-247` (eight). No
`state:will-not-do` issue, so no missing-row case.
