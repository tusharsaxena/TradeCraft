# Proposed changes: 2026-12-07 review

Standard: **Ka0s WoW Addon Standard v2.126.0 (2026-12-04)**, from a network fetch of `master` (`raw.githubusercontent.com/tusharsaxena/WowAddonStandards/master`). The sibling checkout `../WowAddonStandards` was at `e2437dd`, not origin `master` `a390e6c`, so it was not used.

Nothing below targets `libs/` or `tests/_kit/`.

## HLD

### Theme A: Only the bags take a shopping entry off; holdings only lower the count (F-001, F-007)

- **Rationale.** The shopping list is player data. The bank and alt counts come from another addon on its own schedule, and they can be stale in either direction for a moment. A count from a second source may lower what is shown, but it should never delete something.
- **Rejected alternative 1: make Holdings drop its cache on `BAGS_CHANGED`.** On its own this still depends on (a) the order CallbackHandler dispatches subscribers in, which is `pairs` order and not guaranteed, and (b) the data addon having already rescanned. It is kept as a defense in depth (C-1b), keyed on the bag generation so that order does not matter. It is not the fix.
- **Rejected alternative 2: stop subtracting holdings in the shopping list.** That reverses an owner decision (spec §5, "Fetch, not buy").

### Theme B: Holdings stands down and comes back like every other module (F-003, F-004, F-006)

- **Rationale.** slash-commands-§7 says every registration with a real unregister is unregistered at stand-down and every timer is canceled.
- **Shape.** Holdings gets a symmetric `Unhook()` in its existing `NS.STAND_DOWN` step. This is the one latch path and not a parallel teardown, per anti-patterns #85 and slash-commands-§7, *The capability to stand down already exists*. Hooking also becomes lazy, so a source that becomes ready later gets hooked on its first read. That closes F-004 without polling.
- **The follower timer (F-006).** It is gated at the arm site, because the follower is the addon's own frame, which §7 lets it keep while it is idle.

### Theme C: The tooltip and chip code get smaller and share one color escape (F-005, F-008, F-009)

- **Shape.** Extract named helpers that each remove a decision from the parent function. They are not `part2`-style splits (anti-patterns #52).
- **The color escape.** One file-local helper per file is replaced by a single `NS.SkinEscape(token, text)` beside `NS.SkinColor` in `core/SkinSetup.lua`. It has three consumers with the same semantics and no per-consumer flags, so the extraction test in anti-patterns #55 passes.
- **Library option.** LibKa0s publishes no escape helper (`modules/TreeCard.lua:81-82` says so). An additive `Skin` member upstream would be the collection-wide answer. That is optional, is not required for this fix, and is noted only.

### Theme D: Docs, UX text and measurement catch up (F-002, F-010, F-011, F-012)

## Upstream change-set

| Finding | Owning repo | File | Change | Follow-up here |
|---|---|---|---|---|
| F-013 | WowAddonStandards | `standards/ADDONS.md` (*In-scope addons*) | Add the TradeCraft row, Clients `Forever`, path `../../TradeCraft/`, and release the standard | None in TradeCraft's files. Re-run the cross-addon pass after the release. |

## LLD

### C-1: The shopping reconcile removes only on bag coverage (F-001, F-007)

**C-1a, `modules/Shopping.lua`.**

- Split "outstanding" into two reads. `n` is still `need - Holdings:Owned`, for display and buying.
- Removal needs **the bags alone** to have covered the entry from above. Today's rule, quoted:
  ```lua
  if n == 0 and (tonumber(e.n) or 0) > 0 then table.remove(list, i)
  ```
- The new rule:
  ```lua
  local bagsLeft = math.max(0, need - NS.Counts:Have(e.itemID))
  if bagsLeft == 0 and (tonumber(e.bagsN) or need) > 0 then table.remove(list, i)
  elseif n ~= e.n or bagsLeft ~= e.bagsN then e.n, e.bagsN, moved = n, bagsLeft, true end
  ```
- `e.bagsN` is a new per-entry field in `db.char.shopping`. When it is absent on a stored entry, it reads as `need`, so no migration step is needed. An entry at `n == 0` with `bagsN > 0` stays stored and hidden, which is the existing "0 and out of sight" state.
- `SH:SetNeed`'s `−` removal (line 181) keeps its rule, because it is a player action.

**C-1b, `modules/Holdings.lua`.** The cache key becomes `source .. ":" .. generation .. ":" .. NS.Counts:Generation()`, so no Holdings answer outlives a bag generation, whatever order subscribers run in.

**C-1c, `modules/Holdings.lua` (F-007).**

- When `HolderInfo` fails, skip that holder instead of counting it as an alt.
- When Syndicator's `GetCurrentCharacter` fails, return `0, 0` (an unknown "me").

**Tests**, in `tests/test_shopping.lua` and `tests/test_holdings.lua`:

- `shopping: a bank withdraw does not take off an entry still short`: the scratch repro from 01. Red under: the old removal rule.
- `shopping: turning Count the bank and alts on hides a covered entry and turning it off shows it again`.
- `holdings: an unreadable holder or an unknown current character counts nothing elsewhere`.

These add **3 cases**. `docs/test-cases.md` (regenerated with `--list`) and the README `Tests` badge move in the same commit.

**Risk.** The list now keeps hidden entries that it removed before. The memory cost is negligible. *Clear* still empties the list.

### C-2: Make the gate green (F-002)

- `docs/ARCHITECTURE.md`'s documentation map, beside line 42, gets a link to `[docs/superpowers/plans/2026-12-07-review-sweep.md](superpowers/plans/2026-12-07-review-sweep.md)`.
- The plan file must reach disk as CRLF (`rm <path> && git checkout -- <path>` after staging, or an editor that honors `.gitattributes`). The `eol` case states this repair itself.
- No case count changes.

### C-3: Holdings stands down (F-003)

**`modules/Holdings.lua`:**

```lua
function H:Unhook()
    local lh = NS.Compat.LootHistoryAPI()   -- may be nil now: keep the table we hooked
    if hooked.loothistory and hookedLH and type(hookedLH.UnregisterCallback) == "function" then
        pcall(hookedLH.UnregisterCallback, H, "HoldingsChanged")
    end
    if hooked.syndicator and hookedReg and type(hookedReg.UnregisterCallback) == "function" then
        pcall(hookedReg.UnregisterCallback, hookedReg, "BagCacheUpdate", H)
        pcall(hookedReg.UnregisterCallback, hookedReg, "MailCacheUpdate", H)
    end
    hooked, hookedLH, hookedReg = {}, nil, nil
end
```

- `H:Hook()` keeps the tables it registered on, in `hookedLH` and `hookedReg`. The stand-down step becomes `pending = nil; H:Unhook()`.
- **Test** in `tests/test_disabled.lua` or `tests/test_holdings.lua`: with both fakes installed, disable and assert that both registries hold zero TradeCraft entries by name. Then fire Loot History's callback and assert zero armed timers and zero `HOLDINGS_CHANGED`. Then enable and assert the registrations are back. Red under: the stand-down step that leaves the hooks. This adds **+1 case**, and the inventory and badge move with it.

### C-4: Lazy hook and a source-aware owned memo (F-004)

- **`modules/Holdings.lua`.** `H:Source()` calls `H:Hook()` when it finds a source that is not hooked yet and the addon is standing up. `Hook` is idempotent. It also remembers the last source seen: a change of source arms `H:Changed()`, so the generation bumps once.
- **`modules/Craftability.lua:235`.** Nothing changes beyond that. The generation bump covers `Craft:Owned`'s key.
- **Test:** Syndicator not ready at enable, ready later. A read hooks it, and its `BagCacheUpdate` then bumps the generation. Red under: the hook only at stand-up. This adds **+1 case**.

### C-5: Smaller `rowEnter` and `TR.CountText` (F-005)

**`modules/RecipeList.lua`:**

- Extract `reagentTipLines(recipeID, inner, body)`, the per-reagent fit loop.
- Extract `tipWiden(tip, width)`, the min-width relayout and `Tip.Replace`.
- `rowEnter` keeps the guards and the composition.

**`modules/TreeRows.lua`:**

- Extract `elsewhereChip(bank, alts)`, which returns `""` with nothing elsewhere and uses `NS.SkinEscape` (C-8).
- Read `have` and `need` once into locals at the top, so the six `or 0`s become two.

**Behavior is pinned** by the existing cases `recipe list: the row tooltip is one width, the profit under the skill bar…` and the tree chip cases in `tests/test_tree_view.lua` and `tests/test_recipe_tree.lua`. No case is added, so there is no count movement. The next release's complexity run should confirm both are under CCN 15 (a note for the release, not a task now).

### C-6: No timer from the follower while stood down (F-006)

**`modules/RecipeTree.lua:596`.** Change it to `if shown and running() then …`. **Test:** in `tests/test_disabled.lua`'s step 6 block, show the follower while disabled and assert zero armed timers. Red under: the ungated arm. This adds **+1 case**.

### C-7: Folded into C-1c (F-007)

F-007's fix lives in C-1c, because it touches the same Holdings reads.

### C-8: One color escape (F-008)

- **`core/SkinSetup.lua`** gets `NS.SkinEscape(token, text)`, the `TreeCard` body (clamped and rounded).
- `modules/RecipeList.lua` drops `tinted`, `modules/TreeCard.lua` drops `tint`, and the `modules/TreeRows.lua:102` inline code is replaced. All three call the new helper.
- The TOC is unchanged: `core\SkinSetup.lua` already loads before every module.
- No case is added. The existing color assertions cover it.

### C-9: Real separator keys (F-009)

- **`locales/enUS.lua`** gets `L[" · "] = true`, a separator key. The standard's locale rules allow a short punctuation key, and `test_locale` pins that it exists.
- **`modules/RecipeList.lua:355`** becomes `table.concat(parts, L[" · "]) .. L[" · "]`.
- If `test_locale`'s glyph check rejects a leading space, use `L["%s · "]:format(…)` instead. No count movement.

### C-10: The setting's tooltip names the source (F-010)

- **`settings/Pages.lua:37-38`.** If the row maker accepts a function `desc` (check `settings/RowMakers.lua` first), answer one of three lines: "Counting through Ka0s Loot History.", "Counting through Syndicator.", or the current recommendation when there is no source.
- If it does not, record the spec drift in the spec instead. Do not hand-roll a tooltip on the row (options-ui-§13).
- Each new string needs its enUS key.

### C-11: Measure the Holdings row paint (F-011)

**`tests/perf.lua`:** add a `rowsHoldingsOff/On` scenario: the `rows` repaint over 200 visible recipe rows with a Loot History fake answering. Scenarios are not test cases (testing-§7), so the inventory and badge do not move. The result should be cited in `docs/performance.md`'s scenario table, with no figures written into it.

### C-12: Scope doc (F-012)

**`docs/scope.md:46`:** remove the "Count the bank or alts" does-not bullet, or reword it to what is still out of scope: "Read another addon's SavedVariables: bank and alt counts come only through Loot History's or Syndicator's public API".

## Count movement (reconciled)

C-1 adds 3 cases, C-3 adds 1, C-4 adds 1 and C-6 adds 1, for **+6**. The inventory goes from 754 to **760** run cases (still 1 skipped), and the README badge reads `760/760` once C-2 has made the gate green. Each commit that adds cases regenerates `docs/test-cases.md` and moves the badge in the same commit.

## Standards conformance

| Change | Conformance notes |
|---|---|
| C-1 | savedvariables-§1: an additive per-entry field, read with a default, so there is no schema step. No foreign SavedVariables are read (library-stack-§6). |
| C-2 | `documentation` (hub links every spec and plan) and line-endings-§2. |
| C-3, C-6 | slash-commands-§7 (unregister, not gate; cancel timers), built into the existing `NS.STAND_DOWN` latch path and not a second teardown (anti-patterns #85). |
| C-4 | No polling and no `OnUpdate`. The hook is made on first read (performance-§2 spirit). |
| C-5 | Named helpers, no per-call tables built inside a hot function (anti-patterns #52). |
| C-8 | An addon-local helper, because the library has no such member. No library subsystem is re-implemented. The upstream additive member is optional (the vendored rule). |
| C-9, C-10 | Localization: each new string is an enUS key, with no concatenated translated fragments. |
| C-11 | performance-§9: scenarios stay out of the gate and the inventory. |
| C-12 | `documentation`. |
| Rejected | Patching Loot History's or Syndicator's timing from TradeCraft, or reading their SavedVariables directly. library-stack-§6 forbids the latter. |
