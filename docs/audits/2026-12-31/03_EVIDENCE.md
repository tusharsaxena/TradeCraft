# 03 — Evidence

Every command ran at `fe345d0` from the repo root unless a row says otherwise. Every quote below was copied from
the tree by script when this file was written.

## Checks run

| Check | Command | Result | Scope |
|---|---|---|---|
| Suite | `KA0S_KIT_CLIENT=forever ka0s-bounded lua tests/run.lua --jobs 4` | 1095 passed, 0 failed, 1 skipped, 1096 total, exit 0 | The whole suite, 4 shards |
| Lint | `ka0s-bounded luacheck .` | 0 warnings / 0 errors in 147 files | `.luacheckrc`'s own scope |
| Seed gate | `python3 tools/seeds/test_matcats.py` | 11 tests, OK | `tools/seeds/` |
| Perf budgets | `ka0s-bounded lua tests/perf.lua` | `budget: 37 checks, 0 over (factor 2)`, exit 0 | Headless. Not a client measurement |
| Complexity | `ka0s-bounded bash tests/_kit/run-automated-tests.sh --suite complexity --no-bundle` | pass, 0 warnings, highest CCN 15, 38,335 NLOC, 4,950 functions | The runner's own. Newest bundle: 0 warnings, highest 15, 36,210 NLOC, 4,629 functions, and the same three files in the band |
| Library copy | `diff -rq --strip-trailing-cr` of the v1.151.1 tag's `LibKa0s/` against `libs/LibKa0s` | 202 icon lines and `media/sounds/callout`, every one `Only in` the library | The whole ship folder. Line endings are the next row but one |
| Test kit copy | the same diff of the tag's `testkit/` against `tests/_kit` | empty | The whole kit, `Kit.VERSION` 84 |
| Line endings | the line-endings-§7 byte count | 0 files disagree with the pin | All of `git ls-files`, vendored files included |
| File size | `git ls-files '*.lua' \| grep -vE '^(libs/\|tests/_kit/)' \| xargs wc -l` | 0 over 1,500; 3 in the band | Tracked, authored Lua, `tests/` included |
| Packaging | AUDIT.md step 4's checks (a) and (b) | nothing printed | Root entries |
| Re-vendor records | tags in the provenance lines of `git log` against `docs/revendor/` | 27 tags vendored, none unrecorded | Since the first folder |
| `SetTip` | `grep -n 'SetTip' libs/LibKa0s/*.lua` | no hit | The vendored library's top-level files |
| Issues | `gh issue list --state all --limit 200` | 8 issues, 1 open | The whole store |

The library was read with `git archive` of the tag (`9c695040eeac9f87a2e699f183d5bbecc56bcfad`), so no sibling
checkout was changed. **Not run:** anything in the game client.

## The disabled state, measured again

**How.** Every registration, unregistration, timer and stand-down step in the 74 files the TOC loads was listed with
`grep` and matched by hand. Two cases were then added to a scratch copy outside the repo and run in its suite.

**What stands down.** The addon's events (`UnregisterAllEvents`), its timers (`CancelAllTimers`), its messages (the bus
record), the recipe selection callback, the data addons' callbacks, the recipe row and `AllocationsModified` callbacks
already registered, the hover poll and every window. The hooks with no undo (`Init`, `HandleModifiedItemClick`,
`OnShow`, the tooltip and menu callbacks) check the stand-down.

**What does not.** The two cases printed:

```text
AUDIT A stoodDown	true	professionTabs	false	popups	1	regs	1	timers	0	svwrites	0
AUDIT A2 profile change while disabled: stoodDown	true	professionTabs	false	popups	1
AUDIT B after disable: stoodDown	true	regs	2	waiting	3
AUDIT B window loaded: rowInit	1	AllocationsModified	1	timers	0	sv	0	printed	0
AUDIT B chip shown	false	buttons	false	false	tab	nil
AUDIT B list OnShow: timers	0	chip	false
AUDIT B enabled: rowInit	1	alloc	1
AUDIT B disabled again: rowInit	0	alloc	0
```

- **A (TC-28).** `enabled` false and `profession.owner = "tradecraft"` before the login, Profession Tabs on. The login
  turned it off and showed one popup. The one registration left is LibKa0s-ForeverDB's loader frame, waiting for the first
  `PLAYER_ENTERING_WORLD`. In B the two left are that frame and LibKa0s-Stepper's idle frame. Both belong to the
  library, and the suite treats them so (`tests/test_disabled.lua`, `bringUp`). `svwrites` counts TradeCraft's
  own stored tree, not EllesmereUI's.
- **B (TC-40).** Login enabled, then disabled, then the three callbacks waiting for Blizzard_Professions run. One row
  callback and one `AllocationsModified` callback are registered on a stood-down addon.

**In the game's own code.** `Blizzard_Professions.toc` carries `## LoadOnDemand: 1`, so the window's addon loads on
the first open. `ScrollUtil.AddInitializedFrameCallback` registers on the ScrollBox's callback registry, which has an
unregister (`wow-ui-source@2b3f093`, branch `forever`:
`Interface/AddOns/Blizzard_Professions/Blizzard_Professions.toc`,
`Interface/AddOns/Blizzard_SharedXML/Shared/Scroll/ScrollUtil.lua:21-29`). Two hooked names were confirmed at the same
commit: `HandleModifiedItemClick` (`Blizzard_ItemButton/Mainline/ItemButtonTemplate.lua:372`) and the form's `Init`
(`Blizzard_ProfessionsTemplates/Blizzard_ProfessionsRecipeSchematicForm.lua:361`).

**The conformance suite.** `tests/test_disabled.lua` covers steps 1 to 10 at lines 127, 142, 153, 161, 180, 216, 320, 380
and 397, with 7b at 274 and 11 at 548. Steps 3, 6 and 10 carry `-- red under:` comments, and step 6 asserts that each
fired event reached a handler. The gaps are TC-28a and TC-40a.

## Counts behind the findings

- TC-29: `EllesmereUIDB` is read or written at three code lines outside `libs/` and `tests/`: `core/Compat.lua:66`,
  `:75` and `:85`. `docs/ARCHITECTURE.md`'s register has no row that names it.
- TC-31: `grep -c 'pre-release' docs/ARCHITECTURE.md` prints 0. `docs/pre-release-checklist/` holds `2026-12-26/`,
  `2026-12-31/` and `attempt.json`.
- TC-33: `grep -n 'MatsBarHeader' tests/perf_budgets.lua tests/perf.lua` prints nothing.
- TC-34: the root `CLAUDE.md` provenance line names v1.151.1. The perf run printed 37 checks.
  `docs/perf-analysis/` holds the capture `20261210-122656`.
- TC-35: `grep -rnoE '(core|modules|settings|tests|defaults|libs/LibKa0s)/[A-Za-z_]+\.lua:[0-9]+' docs/*.md CLAUDE.md README.md DEPENDENCIES.md`
  prints two lines, both in `docs/known-limitations.md`. It covers the live pages, not the frozen stores.
- `options-ui-§36`: `git ls-files` without `libs/`, `tests/_kit/` and the frozen stores under `docs/`, searched with
  `grep -l '§36'`, gives 10 files.

## Quotes

### TC-28

`core/TradeCraft.lua:224-234`

```text
function addon:OnEnable()
    NS.Launcher:Register()
    NS.SyncEnabledHold()
    if not NS.IsStoodDown() then
        NS.RegisterRuntime()
        runAll(NS.STAND_UP)
    end
    NS.MatsBar.ApplySettings()
    NS.ProfessionChoice.Login()   -- EllesmereUI's restyle read for the session, the choice written back (R9-TC4)
    NS.MaybeShowSkinPicker()
end
```

`modules/ProfessionChoice.lua:73-102`

```text
function PC.Apply(owner)
    owner = owner or PC.Owner()
    local wrote = false
    if Compat.EllesmereProfessionsAvailable() and owner ~= "ask" then
        local on = owner == "ellesmere"
        wrote = Compat.SetEllesmereTabs(on)
        if wrote then
            NS.Debug("List", "EllesmereUI Profession Tabs %s for profession.owner %s", on and "on" or "off", owner)
            StaticPopup_Show(PC.POPUP, on and L["on"] or L["off"])
        end
    end
    if NS.RecipeList and NS.RecipeList.Repaint then NS.RecipeList:Repaint() end
    return wrote
end

--- The login (OnEnable): read whether EllesmereUI's restyle runs this session, then write the
--- profile's choice back (the owner's ruling: per profile, re-applied).
function PC.Login()
    Compat.CaptureEllesmere()
    PC.Apply()
end

--- A profile switch, copy or reset: the chooser down unanswered, the new profile's choice written back,
--- and a new profile not yet answered is asked again at the window's next open.
function PC.ProfileChanged()
    dismissed, pending = false, false
    if NS.ProfessionChooser then NS.ProfessionChooser.Hide(true) end
    PC.Apply()
end

```

`core/Compat.lua:84-89`

```text
function Compat.SetEllesmereTabs(on)
    local db = EllesmereUIDB
    if type(db) ~= "table" or Compat.EllesmereTabs() == (on == true) then return false end
    if on then db.professionTabs = nil else db.professionTabs = false end
    return true
end
```

### TC-40

`modules/RecipeList.lua:1112-1127`

```text
function RL:Hook()
    if box then return true end
    local l = NS.Compat.RecipeListFrame()
    local sb = l and l.ScrollBox
    if type(sb) ~= "table" or not NS.Compat.AddRowInitializer(sb, onRowInit, RL) then
        NS.Debug("List", "recipe list not found: pips not attached")
        return false
    end
    box, list = sb, l
    rowInitHooked = true
    buildChip()
    buildWatcher(l)
    arm()
    if type(l.HookScript) == "function" then l:HookScript("OnShow", onListShow) end
    if listShown() and NS.ProfessionChoice then NS.ProfessionChoice.MaybeAsk() end   -- hooked while open
    NS.Debug("List", "recipe list attached")
```

`modules/ReagentBadges.lua:429-445`

```text
function RB:Hook()
    if form then return true end
    local f = Compat.SchematicForm()
    if not f or not Compat.PostHook(f, "Init", onInit) then
        NS.Debug("Badges", "schematic form not found: badges not attached")
        return false
    end
    form = f
    allocHooked = Compat.OnAllocationsModified(f, onAllocations, RB)
    if not allocHooked then
        NS.Debug("Badges", "AllocationsModified unavailable: badges follow Init only")
    end
    buildButtons()
    NS.SkinPaint(RB, recolor)
    NS.Debug("Badges", "schematic form attached")
    return true
end
```

`modules/RecipeList.lua:1309-1315`

```text
NS.STAND_UP = NS.STAND_UP or {}
NS.STAND_UP[#NS.STAND_UP + 1] = function()
    RL:Attach()
    if box and not rowInitHooked then rowInitHooked = NS.Compat.AddRowInitializer(box, onRowInit, RL) end
    RL:Repaint()
    arm()
end
```

`modules/ReagentBadges.lua:501-511`

```text
NS.STAND_DOWN[#NS.STAND_DOWN + 1] = function()
    hideAll()
    showButtons(false)
    if form and allocHooked and Compat.OffAllocationsModified(form, RB) then allocHooked = false end
end
NS.STAND_UP = NS.STAND_UP or {}
NS.STAND_UP[#NS.STAND_UP + 1] = function()
    RB:Attach()
    if form and not allocHooked then allocHooked = Compat.OnAllocationsModified(form, onAllocations, RB) end
    if form and call(form, "IsVisible") == true then RB:Refresh(recipeOf()) end
end
```

### TC-40a

`tests/test_disabled.lua:464-464`

```text
    m.EventUtil = { ContinueOnAddOnLoaded = function(_, fn) return fn() end }
```

### TC-29

`core/Compat.lua:66-67`

```text
    local db = EllesmereUIDB
    if type(db) ~= "table" or db.reskinProfessions == false then return false end
```

`core/Compat.lua:75-76`

```text
    local db = EllesmereUIDB
    return not (type(db) == "table" and db.professionTabs == false)
```

`core/Compat.lua:85-87`

```text
    local db = EllesmereUIDB
    if type(db) ~= "table" or Compat.EllesmereTabs() == (on == true) then return false end
    if on then db.professionTabs = nil else db.professionTabs = false end
```

### TC-30

`modules/ProfessionChooser.lua:144-144`

```text
    if frame then frame:Hide() end
```

`modules/ProfessionChooser.lua:216-216`

```text
        title = C.BRAND_SHORT, close = function() f:Hide() end,
```

`modules/ProfessionChooser.lua:255-255`

```text
    frame:Show()
```

`modules/ProfessionChooser.lua:264-273`

```text
function PCW.Hide(silent)
    if not (frame and frame:IsShown()) then return end
    quiet = silent == true
    frame:Hide()
    quiet = false
end

--- Whether the chooser is on screen.
--- @return boolean
function PCW.IsShown() return frame ~= nil and frame:IsShown() == true end
```

### TC-31

`docs/ARCHITECTURE.md:283-293`

```text
Frozen and generated material is out of the map and named once per directory, in documentation-§3's
own list (v2.129.0): `docs/audits/`, `docs/reviews/`, `docs/automated-tests/<run>/`,
`docs/perf-analysis/<run>/`, `docs/revendor/<date>-v<tag>/`, `docs/seed-research/<date>-<flavor>/`,
`docs/test-sim/<date>/`, `docs/settings-rework/<date>/`, `docs/settings/<date>/`,
`docs/debug-coverage/<date>/`, `docs/superpowers/` and
`docs/investigations/`. The kit's US-English gate skips the same stores itself (kit revision 73), so
this repo declares no prose waiver. `docs/audits/`, `docs/reviews/`, `docs/automated-tests/<run>/`,
`docs/perf-analysis/<run>/`, `docs/revendor/<date>-v<tag>/`, `docs/settings-rework/2026-12-09/`,
`docs/settings/2026-12-30/`, `docs/debug-coverage/2026-12-30/`,
`docs/test-sim/2026-12-09/`, `docs/test-sim/2026-12-14/`, `docs/test-sim/2026-12-16/`, `docs/test-sim/2026-12-26/`, `docs/test-sim/2026-12-30/`, `docs/superpowers/`,
`docs/seed-research/2026-12-04-forever-matcats/` and `docs/seed-research/2026-12-30-forever-matcats/` exist today.
```

### TC-32

`modules/MatsBarHeader.lua:3-4`

```text
-- docs/superpowers/specs/2026-12-30-matsbar-header-trainers-design.md, mockup A): a thin title bar
-- inside the bar, over both layouts, "Mats" at its left and a Character | Account switch at its right,
```

`modules/MatsBarHeader.lua:115-115`

```text
    Tip.ShowLines(b, b.word, { tipBody(b.side) }, "body", { skin = addonName, group = NS.MatsBar.Frame() })
```

### TC-33

`modules/MatsBarHeader.lua:84-93`

```text
function MH.Pick(side)
    if not sides[side] or NS.IsStoodDown() then return false end
    local lit, available = MH.State()
    if side == lit or (side == "account" and not available) then return false end
    local ok = NS.SetByPath("bar.account", side == "account") == true
    -- the rebuild re-opened an open flyout and dropped its close timer: start it again, since the
    -- pointer is on the switch and nothing else would (a no-op with no flyout, or one opened by click)
    NS.MatsBarBar.Hover(sides[side], false)
    return ok
end
```

`tests/perf_budgets.lua:453-455`

```text
        NS.SetByPath("bar.layout", "grid")
        B:repaint("barRelayout200", function() NS.MatsBar.Refresh() end,
            spec("barRelayout200", { iters = 10, counters = k }))
```

### TC-34

`DEPENDENCIES.md:16-18`

```text
  player installs no separate library addon. `## OptionalDeps:` names the vendored libs for load
  ordering, not as things to download. LibKa0s is vendored from its v1.145.0 tag (the root
  `CLAUDE.md` provenance line).
```

`docs/performance.md:93-94`

```text
**Frame budgets (performance-§13).** Before that table, `tests/perf.lua` runs `tests/perf_budgets.lua`:
36 checks through the kit's `tests/_kit/perf_budget.lua`, each printing one `budget:` line, and the run
```

`docs/performance.md:184-185`

```text
shape is unchanged (*Data addons* above, *Frame budgets*). In-game captures live in
[perf-analysis/README.md](perf-analysis/README.md); none has been taken.
```

### TC-35

`docs/known-limitations.md:208-211`

```text
  `RecipeTree.Refresh` though nothing changed: about 98 `GetLocale` calls (62 before the round) from
  LibKa0s Skin's font resolution (`libs/LibKa0s/Skin.lua:770`) for every font set on a repaint, and
  about 20 `CreateColor` calls (none before) from `NS.Compat.SetGradient` re-applying the skill bar's
  gloss (`modules/TreeCardBar.lua:86`). The caching has not landed (checked 2026-12-13): the bar
```

`libs/LibKa0s/Skin.lua:778-779`

```text
  if not (entry and entry.langmask and type(GetLocale) == "function") then return false end
  local group = LOCALE_GROUP[GetLocale()] or "western"
```
