# 03 — Evidence

Every command ran at `b501808` from the repo root unless a row says otherwise. Quotes were copied from the tree by
script when this file was written.

## Checks run

| Check | Command | Result | Scope |
|---|---|---|---|
| Suite | `KA0S_KIT_CLIENT=forever ka0s-bounded lua tests/run.lua --jobs 4` | 1148 passed, 0 failed, 1 skipped, 1149 total, exit 0 | The whole suite, 4 shards |
| Lint | `ka0s-bounded luacheck .` | 0 warnings / 0 errors in 148 files | `.luacheckrc`'s own scope: `tests/` in, `tests/_kit/` and `libs/` out, no top-level `ignore` |
| Seed gate | `python3 tools/seeds/test_matcats.py` | 11 tests, OK | `tools/seeds/` |
| Perf budgets | `ka0s-bounded lua tests/perf.lua` | `budget: 38 checks, 0 over (factor 2)`, exit 0 | Headless. Not a client measurement |
| Complexity | `ka0s-bounded bash tests/_kit/run-automated-tests.sh --suite complexity --no-bundle` | 2 warnings, highest CCN 19, 40,067 NLOC, 5,129 functions | The runner's own. Newest bundle: 0 warnings, highest 15, 36,210 NLOC, 4,629 functions |
| Complexity, by name | the same suite with a bundle, in the scratch copy | `memoLines` 19, `TT.Lines` 17; `blindFiles` 0, `crashedFiles` 0 | The scratch copy holds the added audit case, so its totals are 4 functions higher |
| Library copy | `diff -rq --strip-trailing-cr` of the v1.152.0 tag's `LibKa0s/` against `libs/LibKa0s` | 203 lines, all `Only in` the library: 202 under `media/icons` and `media/sounds/callout` | The whole ship folder at `91c9a84ebf0be5514cc4064ef49c265c5ed29db3` |
| Test kit copy | the same diff of the tag's `testkit/` against `tests/_kit` | empty | The whole kit, `Kit.VERSION` 84 |
| Line endings | the line-endings-§7 byte count | 0 files disagree with the pin | All of `git ls-files`, vendored files included |
| File size | `git ls-files '*.lua' \| grep -vE '^(libs/\|tests/_kit/)' \| xargs wc -l` | 0 over 1,500; 4 in the band | Tracked, authored Lua, `tests/` included |
| Packaging | AUDIT.md step 4's check (a), and the root dot-entries by hand | nothing missing; `.pytest_cache` is untracked and git-ignored | Root entries |
| Re-vendor records | tags in the provenance lines of `git log` against `docs/revendor/` | 28 tags vendored, none unrecorded | Since the first folder |
| Message literals | `grep -nE '(Send\|Register)Message\("Ka0s_'` | no hit | Authored Lua |
| Provenance | `grep -n 'Bundles \[LibKa0s\]' CLAUDE.md README.md` | `CLAUDE.md:51` alone, v1.152.0, with its icons line and `LibKa0s forever: yes` under it | Both root docs |
| README | `awk` word count of `## Usage`, headings excluded | 1,444 words; the longest sub-section 295 | `README.md` |
| Issue store | `gh issue list --state all --limit 200 --json number,title,state,labels` | 8 issues, 1 open | Read only |

**Not run:** anything in the game client.

## The disabled state, measured again

**How.** Every registration, unregistration, timer and hook in the 74 files the TOC loads was listed with `grep` and
matched by hand. One case was then added to a scratch copy outside the repo and run in its suite. The case keeps the
wait-for-addon callbacks, disables TradeCraft, then runs them and fires the list's `OnShow`. It printed:

```text
AUDIT B disabled                                true  waiting 3
AUDIT B window loaded: rowInit                  1     alloc 1  timers 0  sv 0  printed 0
AUDIT C list shown, logging off: timers         0
AUDIT C list shown, logging on: timers          1
AUDIT C shown again: timers                     2
AUDIT C fired: timers                           0     sv 0  printed 0
AUDIT B enabled: rowInit                        1     alloc 1
AUDIT B disabled again: rowInit                 0     alloc 0
```

- **B (TC-40).** One row callback and one `AllocationsModified` callback on a stood-down addon.
- **C (TC-41).** One timer per show of the list, with logging on. They wake and do nothing.
- That copy's suite also had 16 failures in the checks that read `git ls-files`, because its files were not yet
  tracked. They say nothing about the addon: the same checks pass in the repo.

**What stands down.** The addon's events and timers (`UnregisterAllEvents`, `CancelAllTimers`), its messages, the
recipe selection callback, the data addons' callbacks, the two Professions callbacks when they were registered before
the disable, the hover poll and every window. The tracker's new combat events go through the same event table.
No other feature-path `ScheduleTimer` call was found reachable while disabled; the settings panel's own is setup.

**What a login while disabled does now (TC-28, closed).** Step 12 of `tests/test_disabled.lua` logs in disabled
with EllesmereUI's option on, and asserts no write, no popup and no printed line; enabling then writes once.

**In the game's own code**, read at `wow-ui-source@2b3f093` (branch `forever`, its head today):
`Blizzard_Professions.toc:3` is `## LoadOnDemand: 1`, so the window's addon loads on the first open.
`ScrollUtil.AddInitializedFrameCallback` (`Blizzard_SharedXML/Shared/Scroll/ScrollUtil.lua:21`) registers on the
ScrollBox's callback registry, which has an unregister. The hooked names are still there:
`HandleModifiedItemClick` (`Blizzard_ItemButton/Mainline/ItemButtonTemplate.lua:372`) and the form's `Init`
(`Blizzard_ProfessionsTemplates/Blizzard_ProfessionsRecipeSchematicForm.lua:361`).

**The conformance suite.** `tests/test_disabled.lua` covers steps 1 to 10 at lines 127, 142, 153, 161, 180, 216,
320, 380 and 397, with 7b at 274, 11 at 548 and 12 at 665. Steps 3, 6 and 10 carry `-- red under:` comments. The gaps
are TC-40a and TC-41a.

## Quotes

### TC-40

`modules/RecipeList.lua:1164-1183`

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
    readParts()
    rowInitHooked = true
    buildChip()
    buildWatcher(l)
    arm()
    if type(l.HookScript) == "function" then l:HookScript("OnShow", onListShow) end
    if listShown() and NS.ProfessionChoice then NS.ProfessionChoice.MaybeAsk() end   -- hooked while open
    NS.Debug("List", "recipe list attached")
    return true
end

```

`modules/ReagentBadges.lua:473-490`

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

The stand-up already registers each one when its flag is false:

`modules/RecipeList.lua:1371-1377`

```text
NS.STAND_UP = NS.STAND_UP or {}
NS.STAND_UP[#NS.STAND_UP + 1] = function()
    RL:Attach()
    if box and not rowInitHooked then rowInitHooked = NS.Compat.AddRowInitializer(box, onRowInit, RL) end
    RL:Repaint()
    arm()
end
```

`modules/ReagentBadges.lua:551-555`

```text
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

### TC-41

`modules/RecipeList.lua:1144-1160`

```text
-- The client lays a list's rows after its show or its new data source, so the line waits for them.
local function noteRowsSoon()
    if NS.State.debug then NS.addon:ScheduleTimer(noteRows, LIST.PASS_DELAY) end
end

-- ── attaching ───────────────────────────────────────────────────────────────────────────────

-- The list came on screen: rows that went stale while it was hidden, then the pass.
local function onListShow()
    RL:Repaint()
    restartPass()
    arm()
    noteRowsSoon()
    -- R9-TC4: the first open of the window on a profile that has not chosen asks who styles the rows.
    if running() and NS.ProfessionChoice then NS.ProfessionChoice.MaybeAsk() end
end

```

The other caller checks first, so it is not part of the finding:

`modules/RecipeList.lua:1342-1348`

```text
function NS.addon:OnRecipeListSource()
    if not running() then return end
    RL:Attach()
    paintChip()
    noteRowsSoon()
    if NS.State.listFilter then restartPass() end
end
```

### TC-41a

`tests/test_disabled.lua` fires the follower's `OnShow` while disabled and counts timers, but not the recipe list's:

`tests/test_disabled.lua:613-621`

```text
    -- the Professions window closed and shown again, and a data addon's callback fired, while stood down: no
    -- timer armed. Read before m.__fireTimers() below, which would empty the queue and hide it.
    -- red under: RT.OnHostShown's ScheduleTimer without the running() gate (modules/RecipeTree.lua)
    for i = #m.__timers, 1, -1 do m.__timers[i] = nil end
    local follower = TC.RecipeTree.Follower()   -- this mock's Show runs no OnShow: fire its scripts
    follower:__fire("OnHide")
    follower:__fire("OnShow")
    for _, fn in ipairs(heldFns) do fn("HoldingsChanged", "Me") end
    assertEqual(#m.__timers(), 0, "a timer armed while stood down")
```
