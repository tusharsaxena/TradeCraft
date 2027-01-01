# 03 — Evidence

Every command ran at `2b7e217` from the repo root unless a row says otherwise. Quotes were copied from the tree by
script when this file was written.

## Checks run

| Check | Command | Result | Scope |
|---|---|---|---|
| Suite | `KA0S_KIT_CLIENT=forever ka0s-bounded lua tests/run.lua --jobs 4` | 1152 passed, 0 failed, 1 skipped, 1153 total, exit 0 | The whole suite, 4 shards |
| Lint | `ka0s-bounded luacheck .` | 0 warnings / 0 errors in 148 files | `.luacheckrc`'s own scope: `tests/` in, `tests/_kit/` and `libs/` out |
| Seed gate | `python3 tools/seeds/test_matcats.py` | 11 tests, OK | `tools/seeds/` |
| Perf budgets | `KA0S_KIT_CLIENT=forever ka0s-bounded lua tests/perf.lua` | `budget: 38 checks, 0 over (factor 2)`, exit 0 | Headless. Not a client measurement |
| Complexity | `ka0s-bounded bash tests/_kit/run-automated-tests.sh --suite complexity --no-bundle` | 0 warnings, highest CCN 15, 40,253 NLOC, 5,153 functions | The runner's own. Newest bundle: 0 warnings, highest 15, 36,210 NLOC, 4,629 functions, 96 commits behind HEAD |
| What changed here | `git diff --stat 5f82d59..HEAD` | 25 files, all `README.md` or under `docs/` | The whole tree |
| What changed in the standard | `git diff 2a41941..e0d5927` in `../WowAddonStandards` | 13 files; one new rule, the save box | `AUDIT.md`, `NEW_ADDON.md`, `standards/` and the root docs |
| Text boxes | `grep -nE '"EditBox"\|InputBoxTemplate\|OnEditFocusLost\|OnEnterPressed\|SaveBox\|SearchBox'` | 1 box: `settings/PageMatsBarItems.lua:298`. The other hits are comments, Blizzard's own auction search box and a member name in the skin stub | The 74 authored files the TOC loads |
| Frame types built | `grep -rhoE 'CreateFrame\("[A-Za-z]+"'` | 17 Button, 1 CheckButton, 44 Frame; no EditBox | `core/`, `modules/`, `settings/` |
| Library copy | `diff -rq --strip-trailing-cr` of the v1.152.0 tag's `LibKa0s/` against `libs/LibKa0s` | 203 lines, all `Only in` the library, all under `media/icons` and `media/sounds` | The whole ship folder at `dab58d1d6a191aa5d500554ff8c73f6e242ff8af` |
| Declared icons | each name on the `LibKa0s icons:` line looked up under `libs/LibKa0s/media/icons` | 25 of 25 present | `CLAUDE.md:52` |
| Test kit copy | the same diff of the tag's `testkit/` against `tests/_kit` | empty | The whole kit, `Kit.VERSION` 84 |
| Forever quirks block | a line diff of the vendored block in `docs/forever-quirks.md` against the standard's section file | 0 lines differ of 307 | The whole block, stamped v2.154.0 |
| Line endings | the line-endings-§7 byte count | 0 files disagree with the pin | All of `git ls-files`, vendored files included |
| File size | `git ls-files '*.lua' \| grep -vE '^(libs/\|tests/_kit/)' \| xargs wc -l` | 0 over 1,500; 4 in the band | Tracked, authored Lua, `tests/` included |
| Packaging | AUDIT.md step 4's checks (a) and (b) | nothing missing | Root entries |
| Re-vendor records | tags in the provenance lines of `git log` against `docs/revendor/` | 28 tags vendored, 28 recorded | Since the first folder |
| Message literals | `grep -rnE '(Send\|Register)Message\("Ka0s_'` | no hit | Authored Lua |
| Client probes | `grep -rnE 'WOW_PROJECT_\|GetBuildInfo'` | no hit in the addon's own code | Outside `libs/` and `tests/` |
| Provenance | `grep -n 'Bundles \[LibKa0s\]' CLAUDE.md README.md` | `CLAUDE.md:51` alone, v1.152.0, with its icons line and `LibKa0s forever: yes` under it | Both root docs |
| Close button | `grep -rn 'MakeCloseButton('` | the wrapper (`core/CoreSetup.lua:149`) and one call to it (`modules/TreeChrome.lua:284`) | `core/`, `modules/`, `settings/` |
| Strata and levels | `grep -rnE 'SetFrameStrata\("\|SetFrameLevel\([0-9]'` | no hit | `core/`, `modules/`, `settings/` |
| Tooltip anchors | `grep -rnE 'SetOwner\(\|ANCHOR_'` | one, the library-absent fallback in `modules/Tooltip.lua:500` | `core/`, `modules/`, `settings/`; comments left out |
| README | H1, badge links and `## Usage` words, headings excluded | `# TradeCraft (Forever)`; the three links resolve; 1,444 words | `README.md` |
| Line numbers in *Fixed by design* | each `file:line` in `docs/settings-panel.md` read back from the tree | 17 found, 16 right, 1 wrong (TC-42) | The whole file |
| Issue store | `gh issue list --state all --limit 200 --json number,title,state,labels` | 8 issues, 1 open | Read only |

**Not run:** anything in the game client. Blizzard's own functions were not looked up again: an earlier audit read them
today at `wow-ui-source@2b3f093` (`docs/audits/2026-12-31-2/03_EVIDENCE.md`), and no hook was added since.

## The disabled state, measured again

**How.** Every registration, unregistration, timer and hook in the 74 authored files the TOC loads was listed with
`grep` and read in place. Then eight firings were added to step 11 of `tests/test_disabled.lua` in a scratch copy
outside the repo, after the step disables TradeCraft with every surface up. Each figure is what that firing added:

```text
AUDIT4 list logging=false timers=0 printed=0 sv=0 shows=0
AUDIT4 follower logging=false timers=0 printed=0 sv=0 shows=0
AUDIT4 form logging=false timers=0 printed=0 sv=0 shows=0
AUDIT4 regen logging=false timers=0 printed=0 sv=0 shows=0
AUDIT4 list logging=true timers=1 printed=0 sv=0 shows=0
AUDIT4 follower logging=true timers=0 printed=0 sv=0 shows=0
AUDIT4 form logging=true timers=0 printed=0 sv=0 shows=0
AUDIT4 regen logging=true timers=0 printed=0 sv=0 shows=0
```

`list` is the recipe list's `OnShow`, `follower` the Professions window closed and shown, `form` the reagent form's
`Init`, `regen` both combat edges.

- **TC-41** is the only one that leaves anything behind: one timer per show of the list, with logging on.
- **The planned fix closes it.** With `running()` added to `noteRowsSoon` in that copy, all eight lines read 0.
- That copy's suite fails 16 cases with the fix and the same 16 without it. The copy is not a git checkout and leaves
  out some docs, which those cases read. All of them pass in the repo.

**What stands down.** `NS.StandDown` (`core/TradeCraft.lua:156`) runs each module's own step, then takes every event off
the addon object, cancels every timer and stands the message bus down. The recipe selection callback, the data addons'
callbacks and the two Professions callbacks are unregistered in those steps, the hover poll's `OnUpdate` is cleared, and
every window is hidden at once. The hooks that stay have no undo; each checks the stand-down.

**The conformance suite.** `tests/test_disabled.lua` covers steps 1 to 10 at lines 127, 142, 153, 161, 180, 216,
320, 380 and 397, with 7b at 274, 11 at 548, 12 at 665 and 13 at 720. Steps 3, 6 and 10 carry `-- red under:` comments, and
step 6 counts the handlers each fire reached (line 207). The one gap is TC-41a.

## Quotes

### The one text box (options-ui-§36, compliant)

`settings/PageMatsBarItems.lua:297-307`

```text
local function nameBox(ctx, scroll)
    local eb = NS.AceGUI:Create("EditBox")
    eb:SetLabel(L["New category name"])
    eb:SetRelativeWidth(0.78)
    eb:SetMaxLetters(BAR.NAME_MAX)
    if eb.DisableButton then eb:DisableButton(true) end
    eb:SetCallback("OnEnterPressed", function(_, _, text) addCategory(ctx, text) end)
    local add = NS.AceGUI:Create("Button")
    add:SetText(L["Add"])
    add:SetRelativeWidth(0.2)
    add:SetCallback("OnClick", function() addCategory(ctx, eb:GetText()) end)
```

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

The case fires the follower's `OnShow` while disabled and counts timers, with logging off, but not the recipe list's:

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
