# Proposed changes: Ka0s TradeCraft review, 2026-12-04

**Standard:** Ka0s WoW Addon Standard **v2.126.0**, read from the sibling worktree
`#Worktrees/WowAddonStandards-tradecraft` @ `81bb9b3` (clean tree). The task named that source
because GitHub `main` is one version behind and lacks TradeCraft's roster row. No network fetch
was made.

## HLD

### Theme A: one "crafts possible" answer for every reader (F-001)

`NS.Craft:Evaluate` answers the pip's question ("what does this row show?"), so it skips the
simulation when the bags already make one craft. The tracker and the tree footer ask a different
question ("can I make N?"). Give them their own memoized answer instead of overloading `extra`.

- **Chosen:** add `Craft:Possible(recipeID)`, the total crafts possible with sub-crafts: `extra` when
  `now == 0` (Evaluate already simulated), else the simulated total (never below `now`). It is
  memoized under the same four-part key as `Evaluate`. The tracker's `craftable` and `TreeModel`'s `crafts()` read it. `Evaluate`'s shape and
  the pip stay exactly as they are.
- **Rejected:** always simulating inside `Evaluate`. That costs a bisection for every pip row with
  `now ≥ 1`, which is most rows on a stocked character. The `haveMatsPass` perf scenario would move
  for no visible gain.
- **Rejected:** `now + Simulate(...)`. The simulation pool starts from the whole bags, so its total
  already includes the direct crafts, and adding `now` would double-count.

### Theme B: the footer and the tracker agree with the shopping list about unlearned makers (F-002)

The shopping list's rule ("an unlearned sub-recipe's mats are no use to a player who cannot make
it") is the deliberate one, and it is tested. Apply the same leaf rule in `TreeModel`'s `walk` and
`leafWalk`: an expanded crafted node with `known == false` counts as a leaf. Its own shortfall goes to
gather (it can only be obtained, not made). Its children stay drawn in the tree for reading. This keeps
the display ("not learned" in the note) and changes only the roll-up and the tracker's progress.

- **Rejected:** listing those mats on the shopping list instead. That reverses a tested, documented
  decision (`modules/Shopping.lua:6-9`).

### Theme C: say what happens (F-003, F-005)

- F-003: either queue the add (one pending `{recipeID, qty}` list replayed on `PLAYER_REGEN_ENABLED`,
  cleared by the stand-down) or change the line to say it was not added. Queueing matches what the
  same button's sibling paths do (the badges and the tree defer their loads), so it is the
  recommended option. If it is chosen, the queue's replay goes through the shared dispatcher (a
  `FEATURE_EVENTS` row), so the stand-down's `UnregisterAllEvents` takes it down with everything else
  (slash-commands-§7).
- F-005: reword the two tooltip rows to describe the block and the Shift list as drawn. That is a
  locale-only change.

### Theme D: layering and profile hygiene (F-004, F-006)

- F-004: add `HUD_POPUP = "HIGH"` to `C.LAYERS.STRATA`, set it once on the flyout at build
  (frame-layering-§1 T3, §4 "set once at construction"), and register a `GLOBAL_MOUSE_DOWN` dismissal
  that ignores presses inside the flyout and on its own category button (frame-layering-§4; no
  full-screen catcher). Register it only while the flyout is open, so a disabled addon holds nothing.
- F-006: call `NS.Tracker.Refresh()` from `reloadProfile`.

## Upstream change-set

None. No finding lands in `libs/` or `tests/_kit/`.

## LLD

### C-1 (F-001): `modules/Craftability.lua`, `modules/Tracker.lua`, `modules/TreeModel.lua`

```lua
-- Craftability.lua
local possible = {}   -- recipeID -> total crafts; reset in Evaluate's key check beside `memo`
--- How many crafts of recipeID are possible now, sub-crafts included (the tracker's and the
--- footer's question; the pip keeps Evaluate). Memoized per bag/known/facts version.
function Craft:Possible(recipeID)
    local e = Craft:Evaluate(recipeID)   -- refreshes the memo key first
    local p = possible[recipeID]
    if p == nil then
        if e.now >= 1 then
            -- the pool starts from the whole bags, so the total already includes the direct crafts
            p = math.max(e.now, Craft:Simulate(recipeID, {}, 0, { [recipeID] = true }))
        else
            p = e.extra                  -- Evaluate already simulated: extra is the total
        end
        possible[recipeID] = p
    end
    return p
end
```

Tracker: `craftable` becomes `NS.Craft:Possible(entry.recipeID) >= entry.qty`. TreeModel `crafts()`
returns `now, Possible - now` so the footer's "+N" reads the sub-craft gain. Simulation is capped at
`MAX_CRAFTS = 99`, which equals `C.TREE.QTY_MAX`, so the cap never hides a reachable count.

- **Risk:** none to the pip. The extra simulation runs only for tracked recipes and the open tree's
  root. This is not the recipe-list hot path.
- **Tests:** new cases "tracker: ×3 with one direct craft and a known sub-recipe toasts" (red under:
  `now + extra`), "craft: Possible counts sub-crafts when now ≥ 1", and "tree footer: after sub-crafts
  reads the gain when now ≥ 1". The pass count moves by 3: `docs/test-cases.md` and the README
  `[tests]` badge move in the same commit.
- **Perf:** `haveMatsPass` and `barRefresh200` must not move, because the pip path is untouched. Name
  `tests/perf.lua`'s `treeBuild4` as the scenario to compare.

### C-2 (F-002): `modules/TreeModel.lua` `walk` and `leafWalk`

```lua
-- walk: an unlearned maker's node is a leaf for the roll-up (its mats are display only)
if #(node.children or {}) > 0 and node.known ~= false then ... recurse ... end
-- leafWalk: the same guard beside `not node.satisfied`
```

- **Tests:** "rollup: an unlearned sub-recipe's mats are not to buy" (red under the current walk). The
  existing shopping case stays. The pass count moves by 1, with the inventory and badge in the same
  commit.
- **Risk:** the footer's "To gather" now counts the unlearned crafted reagent itself. That matches
  what the player must obtain.

### C-3 (F-003): `modules/Shopping.lua`

A `deferred` list. `refused()` appends `{recipeID, qty}` only when `InCombatLockdown()` is true. A
`{ "PLAYER_REGEN_ENABLED", "OnShoppingRegen" }` row replays and clears it. The stand-down step clears
it. The chat line stays as worded, because it becomes true.

- **Tests:** "shopping: an add refused in combat lands when combat ends" and "…is dropped by the
  stand-down". Pass count +2, with the inventory and badge in the same commit.

### C-4 (F-004): `core/Constants.lua`, `modules/MatsBarBar.lua`

`STRATA = { HUD = "MEDIUM", HUD_POPUP = "HIGH", WINDOW = "MEDIUM" }`, with the layers comment block
updated to list the flyout as T3. In `build()` the flyout's strata becomes
`SetFrameStrata(LAYERS.STRATA.HUD_POPUP)`. In `BL.Open`, register `GLOBAL_MOUSE_DOWN` on a
module-local event frame, and in `BL.Close`, unregister it. The handler closes unless
`fly:IsMouseOver()` or `open.button:IsMouseOver()` is true.

- **Tests:** "flyout: an outside press closes it in click mode, a press inside does not" and "flyout
  strata is HUD_POPUP". test_disabled's registration-set survey must still read empty after the
  stand-down (the event is held only while open, and `BL.Close` runs in `MB.StandDown`). Pass count
  +2.
- **Note:** the Mats tree window and the shopping window are `WINDOW = "MEDIUM"`. frame-layering-§1
  gives an on-demand T4 window `HIGH`. Whether those two are "persistent" or "on demand" is an owner
  ruling. This review does not propose moving them.

### C-5 (F-005): `settings/Pages.lua` (and `locales/enUS.lua` keys)

- `tooltip.enabled` desc: "Add a TradeCraft block to item tooltips: the item's source, the recipes it
  is used in and how many you hold."
- `tooltip.shiftDetail` desc: "Hold Shift over an item to list every source: vendors first, then drops,
  nodes and containers."

The `test_locale` and `test_schema` desc checks pick up the new keys. The count is unchanged.

### C-6 (F-006): `core/TradeCraft.lua` `reloadProfile`

Add `NS.Tracker.Refresh()` after `NS.Waypoint:ApplySettings()`.

- **Tests:** "tracker: a profile switch repaints the lock mark", shaped like the waypoint
  profile-switch case. Pass count +1.

## Standards conformance (per change)

| Change | Conformance |
|---|---|
| C-1 | Internal API only. No new event, frame or SV. It keeps the data core's memo discipline. |
| C-2 | No settings or SV change. The display still lists unknown sub-recipes, as the design asks. |
| C-3 | Registered through the one `FEATURE_EVENTS` dispatcher, so the stand-down unregisters it (slash-commands-§7, anti-pattern #85 avoided). Nothing is stored. |
| C-4 | Shaped by frame-layering-§1 (T3 one strata above the HUD root, set once) and §4 (a `GLOBAL_MOUSE_DOWN` dismissal, no full-screen catcher, anti-pattern #104). It adds a named `LAYERS` key, not a literal (frame-layering-§5). |
| C-5 | Locale strings through `L[...]` in `locales/enUS.lua` only (localization). |
| C-6 | Reuses the existing refresh. No second teardown path. |

Each test-adding change moves `docs/test-cases.md` (regenerated by `--list`) and the README badge in
the same commit. RESULTS.md is regenerated at release, never by these changes.
