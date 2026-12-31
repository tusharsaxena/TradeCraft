# 03 — Evidence

Every command ran at `5f82d59` from the repo root unless a row says otherwise. Quotes were copied from the tree by
script when this file was written.

## Checks run

| Check | Command | Result | Scope |
|---|---|---|---|
| Suite | `KA0S_KIT_CLIENT=forever ka0s-bounded lua tests/run.lua --jobs 4` | 1152 passed, 0 failed, 1 skipped, 1153 total, exit 0 | The whole suite, 4 shards |
| Lint | `ka0s-bounded luacheck .` | 0 warnings / 0 errors in 148 files | `.luacheckrc`'s own scope: `tests/` in, `tests/_kit/` and `libs/` out |
| Seed gate | `python3 tools/seeds/test_matcats.py` | 11 tests, OK | `tools/seeds/` |
| Perf budgets | `ka0s-bounded lua tests/perf.lua` | `budget: 38 checks, 0 over (factor 2)`, exit 0 | Headless. Not a client measurement |
| Complexity | `ka0s-bounded bash tests/_kit/run-automated-tests.sh --suite complexity --no-bundle` | 0 warnings, highest CCN 15, 40,253 NLOC, 5,153 functions | The runner's own. Newest bundle: 0 warnings, highest 15, 36,210 NLOC, 4,629 functions, 88 commits behind HEAD |
| Library copy | `diff -rq --strip-trailing-cr` of the v1.152.0 tag's `LibKa0s/` against `libs/LibKa0s` | 203 lines, all `Only in` the library, all under `media/icons` and `media/sounds` | The whole ship folder at `dab58d1d6a191aa5d500554ff8c73f6e242ff8af` |
| Test kit copy | the same diff of the tag's `testkit/` against `tests/_kit` | empty | The whole kit, `Kit.VERSION` 84 |
| Forever quirks block | a line diff of the vendored block in `docs/forever-quirks.md` against the standard's section file | 0 lines | The whole block, stamped v2.153.1 |
| Line endings | the line-endings-§7 byte count | 0 files disagree with the pin | All of `git ls-files`, vendored files included |
| File size | `git ls-files '*.lua' \| grep -vE '^(libs/\|tests/_kit/)' \| xargs wc -l` | 0 over 1,500; 4 in the band | Tracked, authored Lua, `tests/` included |
| Packaging | AUDIT.md step 4's checks (a) and (b) | nothing missing; `.pytest_cache` and `.superpowers` are untracked and git-ignored | Root entries |
| Re-vendor records | tags in the provenance lines of `git log` against `docs/revendor/` | 28 tags vendored, 28 recorded | Since the first folder |
| Message literals | `grep -rnE '(Send\|Register)Message\("Ka0s_'` | no hit | Authored Lua |
| Provenance | `grep -n 'Bundles \[LibKa0s\]' CLAUDE.md README.md` | `CLAUDE.md:51` alone, v1.152.0, with its icons line and `LibKa0s forever: yes` under it | Both root docs |
| Close button | `grep -rn 'MakeCloseButton('` outside `libs/` and `tests/` | the wrapper (`core/CoreSetup.lua:149`) and one call to it (`modules/TreeChrome.lua:284`) | Authored Lua |
| Strata and levels | the frame-layering greps | no strata literal, no absolute level; four levels, all from `LAYERS.LEVEL` | `core/`, `modules/`, `settings/` |
| Tooltip anchors | `grep -rnE 'SetOwner\(\|ANCHOR_'` | one, the library-absent fallback in `modules/Tooltip.lua:500` | `core/`, `modules/`, `settings/` |
| README | `awk` word count of `## Usage`, headings excluded | 1,444 words; the longest sub-section 299 | `README.md` |
| Line numbers in *Fixed by design* | each `file:line` in `docs/settings-panel.md` read back from the tree | 17 found, 16 right, 1 wrong (TC-42) | Lines 319 to 336 of that file |
| Issue store | `gh issue list --state all --limit 200 --json number,title,state,labels` | 8 issues, 1 open | Read only |

**Not run:** anything in the game client. Blizzard's own functions were not looked up again: the audit before this one
read them today at `wow-ui-source@2b3f093` (`docs/audits/2026-12-31-2/03_EVIDENCE.md`), and no hook was added since.

## The disabled state, measured again

**How.** Every registration, unregistration, timer and hook in the 74 authored files the TOC loads was listed with
`grep` and matched by hand. Two cases were then added to a scratch copy outside the repo and run in its suite. The first
disables TradeCraft with every surface attached, then fires each entry point with logging off and with it on. The second
holds the wait-for-addon callbacks until after the disable. Each figure is what that one step added:

```text
AUDIT list OnShow (logging off)          timers 0 printed 0 sv 0 shows 0
AUDIT follower OnHide+OnShow (logging off) timers 0 printed 0 sv 0 shows 0
AUDIT form Init (logging off)            timers 0 printed 0 sv 0 shows 0
AUDIT entry points (logging off)         timers 0 printed 0 sv 0 shows 0
AUDIT holdings callbacks (logging off)   timers 0 printed 0 sv 0 shows 0
AUDIT combat edge (logging off)          timers 0 printed 0 sv 0 shows 0
AUDIT diagnostics report (logging off)   timers 0 printed 0 sv 0 shows 0
AUDIT list OnShow (logging on)           timers 1 printed 0 sv 0 shows 0
AUDIT follower OnHide+OnShow (logging on) timers 0 printed 0 sv 0 shows 0
AUDIT form Init (logging on)             timers 0 printed 0 sv 0 shows 0
AUDIT entry points (logging on)          timers 0 printed 0 sv 0 shows 0
AUDIT holdings callbacks (logging on)    timers 0 printed 0 sv 0 shows 0
AUDIT combat edge (logging on)           timers 0 printed 0 sv 0 shows 0
AUDIT diagnostics report (logging on)    timers 0 printed 0 sv 0 shows 0
AUDIT after the timers fire: 0
AUDIT late load: waits 3 rowInit 0 alloc 0 timers 0 printed 0 sv 0
AUDIT late load, then the list shows: timers 1
```

- **TC-41** is the only step that leaves anything behind: one timer per show of the list, with logging on, which wakes
  and does nothing.
- **TC-40** is gone: a window that loads after the disable leaves neither callback registered.
- The holdings row shows only that nothing was left to call: the disable had emptied that registry.
- That copy's suite also failed the line-ending check, because its files were not checked out by git. The check
  passes in the repo.

**What stands down.** The addon's events and timers (`UnregisterAllEvents`, `CancelAllTimers`), its messages, the
recipe selection callback, the data addons' callbacks, the two Professions callbacks, the hover poll and every window.
The hooks that stay have no undo. Fired while disabled, they drew, printed and saved nothing; TC-41 is the one that arms a timer.

**The conformance suite.** `tests/test_disabled.lua` covers steps 1 to 10 at lines 127, 142, 153, 161, 180, 216,
320, 380 and 397, with 7b at 274, 11 at 548, 12 at 665 and 13 at 720. Steps 3, 6 and 10 carry `-- red under:` comments, and
step 6 counts the handlers each fire reached (line 207). The one gap is TC-41a.

## Quotes

### TC-41

`modules/RecipeList.lua:1144-1159`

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

`modules/RecipeList.lua:1345-1351`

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

### TC-42

`docs/settings-panel.md:320`

```text
| Buttons under the reagents | `modules/ReagentBadges.lua:318` | shown | They are how a player opens the tree and fills the shopping list | A player asks to hide them | 2026-12-31, settings/2026-12-30 |
```

`modules/ReagentBadges.lua:318-321`

```text
end

local function buildButtons()
    treeBtn = makeButton(L["Recipe tree ›"], B.TREE_W, function()
```

`git show b501808:modules/ReagentBadges.lua | sed -n 318p` prints `local function buildButtons()`, so the line was right
until `5f82d59` added two lines above it.

### TC-40, closed

`modules/ReagentBadges.lua:483-489`

```text
    form = f
    if running() then
        allocHooked = Compat.OnAllocationsModified(f, onAllocations, RB)
        if not allocHooked then
            NS.Debug("Badges", "AllocationsModified unavailable: badges follow Init only")
        end
    end
```

`modules/RecipeList.lua:1170-1177`

```text
    local on = running()
    if type(sb) ~= "table" or (on and not NS.Compat.AddRowInitializer(sb, onRowInit, RL)) then
        NS.Debug("List", "recipe list not found: pips not attached")
        return false
    end
    box, list = sb, l
    readParts()
    rowInitHooked = on
```
