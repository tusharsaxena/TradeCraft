# 03 — Evidence

Every command ran at `bf0eca0` from the repo root unless a row says otherwise. Every quote below was read
from the tree when this file was written.

## Checks run

| Check | Command | Result | Scope |
|---|---|---|---|
| Suite | `KA0S_KIT_CLIENT=forever ka0s-bounded lua tests/run.lua` | 1085 passed, 0 failed, 1 skipped, 1086 total, exit 0 | The one skip is the diagnostics opt-out case, which does not apply here |
| Lint | `ka0s-bounded luacheck .` | 0 warnings / 0 errors in 145 files | `.luacheckrc`'s own scope |
| Seed gate | `python3 tools/seeds/test_matcats.py` | 11 tests, OK | `tools/seeds/` |
| Perf budgets | `ka0s-bounded lua tests/perf.lua` | `budget: 37 checks, 0 over (factor 2)`, exit 0 | Headless. Not a client measurement |
| Complexity | `ka0s-bounded bash tests/_kit/run-automated-tests.sh --suite complexity --no-bundle` | pass, 0 warnings, highest CCN 15, 38,030 NLOC, 4,881 functions | The runner's own. Newest bundle: 0 warnings, highest 15, 36,210 NLOC, 4,629 functions |
| Library copy | `diff -r` of the v1.150.0 tag's `LibKa0s/` against `libs/LibKa0s` | Only undeclared icons and the undeclared `media/sounds/callout` differ, all `Only in` the library | The whole ship folder |
| Test kit copy | `diff -r` of the tag's `testkit/` against `tests/_kit` | empty | The whole kit |
| Line endings | the line-endings-§7 byte count | 0 files disagree with the pin | All of `git ls-files`, vendored files included |
| File size | `git ls-files '*.lua'` without `libs/` and `tests/_kit/`, line counts | 0 over 1,500; 3 in the band | Tracked, authored Lua, `tests/` included |
| Re-vendor records | tags in `git log` provenance lines against `docs/revendor/` folders | none unrecorded | Since the first folder |
| `SetTip` | `grep -n 'SetTip' libs/LibKa0s/*.lua` | no hit | The vendored library's top-level files |
| Issues | `gh issue list --state all --limit 200` | 8 issues, 1 open | The whole store |

The library's source was read with `git archive` of the tag, so no sibling checkout was changed.
**Not run:** anything in the game client.

## TC-28 reproduced

In a scratch copy outside the repo, one case was added to `tests/test_profession_choice.lua`: choose
`profession.owner = "tradecraft"`, write `enabled` false, set EllesmereUI's `professionTabs` back to nil (the
player turning it on), then call `NS.addon:OnEnable()` (the login). It printed:

```text
AUDIT after login while disabled: stoodDown true professionTabs false new popups 1
```

## The disabled state

`tests/test_disabled.lua` (661 lines) covers the ten steps of slash-commands-§7 plus 7b and 11, with
`-- red under:` comments, and step 6 asserts that each fired event reached a handler. Its cases all start
from an addon that logged in enabled:
`grep -n '^test(' tests/test_disabled.lua` lists 1, 2-3, 4, 5, 6, 7, 7b, 8, 9, 10 and 11, and none calls a
login while disabled (TC-28a).

## Counts behind the findings

- TC-29: `git ls-files '*.lua' | grep -vE '^(libs/|tests/)' | xargs grep -n EllesmereUIDB` finds three code
  lines, `core/Compat.lua:66`, `:75` and `:85`. The other three hits are comments.
- TC-31: `grep -c 'pre-release' docs/ARCHITECTURE.md` prints 0. `docs/pre-release-checklist/` holds
  `2026-12-26/` and `attempt.json`.
- TC-33: `grep -n 'MatsBarHeader' tests/perf_budgets.lua tests/perf.lua` prints nothing.
- TC-34: the root `CLAUDE.md` provenance line names v1.150.0. The perf run above printed 37 checks.
  `docs/perf-analysis/README.md:25` is the row of the capture `20261210-122656`.
- TC-35: two unpinned citations, both in `docs/known-limitations.md`. The sweep:
  `grep -rnoE '(core|modules|settings|tests|defaults|libs/LibKa0s)/[A-Za-z_]+\.lua:[0-9]+' docs/*.md CLAUDE.md README.md DEPENDENCIES.md`.
  It covers the live pages, not the frozen stores under `docs/`.

## Quotes

### TC-28

`core/TradeCraft.lua:221-231`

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

`modules/ProfessionChoice.lua:73-93`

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

`modules/ProfessionChooser.lua:144`

```text
    if frame then frame:Hide() end
```

`modules/ProfessionChooser.lua:216`

```text
        title = C.BRAND_SHORT, close = function() f:Hide() end,
```

`modules/ProfessionChooser.lua:255`

```text
    frame:Show()
```

`modules/ProfessionChooser.lua:264-269`

```text
function PCW.Hide(silent)
    if not (frame and frame:IsShown()) then return end
    quiet = silent == true
    frame:Hide()
    quiet = false
end
```

`modules/ProfessionChooser.lua:273`

```text
function PCW.IsShown() return frame ~= nil and frame:IsShown() == true end
```

`core/WidgetsSetup.lua:56-61`

```text
function NS.FadeShow(frame)
    local F = fader()
    if F then return F.FadeShow(frame, addonName) end
    frame:Show()
    return true
end
```

### TC-31

`docs/ARCHITECTURE.md:283-291`

```text
Frozen and generated material is out of the map and named once per directory, in documentation-§3's
own list (v2.129.0): `docs/audits/`, `docs/reviews/`, `docs/automated-tests/<run>/`,
`docs/perf-analysis/<run>/`, `docs/revendor/<date>-v<tag>/`, `docs/seed-research/<date>-<flavor>/`,
`docs/test-sim/<date>/`, `docs/settings-rework/<date>/`, `docs/superpowers/` and
`docs/investigations/`. The kit's US-English gate skips the same stores itself (kit revision 73), so
this repo declares no prose waiver. `docs/audits/`, `docs/reviews/`, `docs/automated-tests/<run>/`,
`docs/perf-analysis/<run>/`, `docs/revendor/<date>-v<tag>/`, `docs/settings-rework/2026-12-09/`,
`docs/test-sim/2026-12-09/`, `docs/test-sim/2026-12-14/`, `docs/test-sim/2026-12-16/`, `docs/test-sim/2026-12-26/`, `docs/superpowers/` and
`docs/seed-research/2026-12-04-forever-matcats/` exist today.
```

### TC-32

`modules/MatsBarHeader.lua:3-4`

```text
-- docs/superpowers/specs/2026-12-30-matsbar-header-trainers-design.md, mockup A): a thin title bar
-- inside the bar, over both layouts, "Mats" at its left and a Character | Account switch at its right,
```

`modules/MatsBarHeader.lua:115`

```text
    Tip.ShowLines(b, b.word, { tipBody(b.side) }, "body", { skin = addonName, group = NS.MatsBar.Frame() })
```

### TC-33

`modules/MatsBarHeader.lua:84-94`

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

`docs/performance.md:183-185`

```text
loads it. The recipe index is warmed in the idle slot, and the tracker repaints in place when its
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

