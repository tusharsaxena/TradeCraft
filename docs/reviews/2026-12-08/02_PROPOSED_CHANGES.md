# Proposed changes: principal review, 2026-12-08

**Standard resolved:** Ka0s WoW Addon Standard **v2.127.0 (2026-12-07)**, read from the sibling checkout `../WowAddonStandards` at `969d90b`. That checkout's tree was clean and its HEAD equaled origin `master`, so all three guardrail checks passed. This document is a guardrail on the remediation, not a compliance audit.

Finding IDs refer to `01_FINDINGS.md`. No change here targets a path under `libs/` or `tests/_kit/`.

## HLD

### Theme A: price a recipe once per input change, not once per row paint (F-001)

**Rationale.** The row profit is a pure function of the recipe facts, ForeverDB's sources and vendor spots, Auctionator's last scan, and the player's map. None of those change on a bag update, yet every bag, known-recipe and holdings repaint recomputes the profit, as does every ScrollBox init. `NS.Craft` already shows the house pattern for this: a memo keyed on the generations its answer depends on.

**Change.** Add a profit memo in `modules/RecipeCard.lua`, keyed on a *price generation* that bumps on `FDB_LOADED` (ForeverDB widening), `ZONE_CHANGED_NEW_AREA` (the nearest-vendor rank) and the facts version. Add one `rows` offline scenario with the ForeverDB fake loaded, so the claim has a number behind it.

**Alternatives rejected.**
- Caching inside `Classify:RankVendors`. The Recipe tree's source lines and the tooltip need the live rank on a zone change too, so one memo at the consumer with an explicit key is simpler to invalidate.
- Dropping the row profit while ForeverDB loads. That is a UX regression the owner asked for (round 5b).
- Throttling repaints. It hides the cost instead of removing it, and it delays the pips.

**Trade-offs.** Auctionator publishes no change callback through the API TradeCraft reads (`Compat.AuctionPrice`). A memo would show an Auctionator price from before a fresh scan until the next key change. Keying in a coarse time component (for example, the Professions window's show) bounds the staleness to one visit. Note this in `docs/known-limitations.md`.

### Theme B: the shopping list walks the full makeable depth (F-002)

**Rationale.** `tree.depth` is a display preference on the Recipe tree page. The shopping list's question is "what do I buy to make this?", and `NS.Craft` already answers the sibling question ("can I make this?") at `Craft.MAX_DEPTH = 4`, whatever the display depth.

**Change.** Let `TM:Build` take an optional `maxDepth` override (`opts.maxDepth`, clamped to `NS.Craft.MAX_DEPTH`). `SH:Add` passes `NS.Craft.MAX_DEPTH`. As a second guard, a capped crafted node in `vendorNeeds` is reported once in the add's chat line ("deeper mats not listed"), never silently dropped.

**Alternatives rejected.**
- Reading `tree.depth` in the shopping list on purpose and documenting it. That couples a display knob to a purchase list, and the player has no way to discover the coupling.
- Building the shopping walk as a second tree model. That duplicates the stock-allocation rules, which are the part most likely to drift.

### Theme C: diagnostics read without acting (F-004)

**Change.** `modules/Diagnostics.lua` reads the stored list size and Holdings' source through side-effect-free accessors: a new `SH:StoredCount()` returning `#store()`, and a new `H:CurrentSource()` exposing the existing local `current()`. Nothing reconciles, hooks or arms a timer from the report.

### Theme D: one removal rule for the shopping list (F-005)

**Change.** `SH:SetNeed` follows `reconcile`'s rule. It removes the entry only when the bags alone cover the new need (`bagsLeft == 0`) or the need is 0 or less. Otherwise it stores `n`/`bagsN`, and the entry hides at `n == 0`. `docs/known-limitations.md:45` loses the "the window's − down to what is held, the bank and alts included" clause.

### Theme E: small hygiene (F-003, F-006, F-007)

- F-003: `TCL.ScrollTo` returns early when `cardScroll` is unchanged.
- F-006: a weak-keyed `hookedRows` set plus a re-hook only when `GetScript("OnEnter")` no longer contains our hook. That cannot be read reliably, so do it instead as a per-row `d.hookGen` stamped by our own hook body: if a hover reaches `rowEnter` through the hook, the hook is alive, and no re-hook is needed. See LLD.
- F-007: hoist the five bracket bodies into file-level functions.

## Upstream change-set

| Finding | Owning repo | File | Change | Minor bump | Then, in TradeCraft |
|---|---|---|---|---|---|
| F-008 | LibKa0s | `LibKa0s/Skin.lua` (LibKa0s-Skin-1.0) | Add an additive `lib.Escape(token, text, owner)`: the token as the owner's skin draws it, each channel clamped and rounded, alpha dropped, `tostring(text)` for a token the skin leaves alone. | `Skin.lua`'s minor +1, released as a LibKa0s tag | A re-vendor of the whole `libs/LibKa0s/` folder as its own commit (`/dev-copilot:wow-revendor-libka0s`). Then point `NS.SkinEscape` at the member, with the current body kept as the library-absent stub. |

Per the owner's 2026-12-08 instruction, this upstream suggestion is **recorded in this bundle for review, not filed as an issue**.

## LLD

### C-1 (F-001): profit memo plus a ForeverDB-loaded rows scenario

- **Files:** `modules/RecipeCard.lua` (`RC.Profit`), `modules/RecipeList.lua` (no change at the call sites), `tests/perf.lua`, `docs/performance.md`, `tests/test_recipe_card.lua` (new case).
- **Sketch:**

```lua
-- modules/RecipeCard.lua
local profitMemo, profitKey = {}, nil
local priceGen = 0                      -- bumps on FDB_LOADED and ZONE_CHANGED_NEW_AREA (bus target / feature event)
function RC.Profit(recipeID)
    local key = priceGen .. ":" .. NS.RecipeFacts:Version()
    if key ~= profitKey then profitMemo, profitKey = {}, key end
    local p = profitMemo[recipeID]
    if p == nil then p = computeProfit(recipeID); profitMemo[recipeID] = p end   -- the current body
    return p
end
```

  Wire `priceGen` the way `modules/Tooltip.lua` already drops its memo on `FDB_LOADED` and `ZONE_CHANGED_NEW_AREA`, and add a stand-down step that clears it. The table key is built once per call, but a string concat per row is still cheaper than re-ranking. Better still, compare the two numbers directly, as `Craft:Evaluate` does with `memoGen`/`memoKnown`, to avoid the allocation.
- **Tests:** add a case to `tests/test_recipe_card.lua`: "a second Profit of the same recipe reads no ForeverDB sources; FDB_LOADED re-reads", with a spy on the fixture's `ItemSources` call count (`-- red under:` a memo with no key, or no memo). The pass count moves from 772 to 773, so `docs/test-cases.md` and the README `Tests` badge move **in the same change** (testing-§7).
- **Perf:** add `rowsFdb` to `tests/perf.lua` (`rowsScenario` with `FDBK.install(... preset = "present")` and `Classify:LoadSources()`), and add its row to `docs/performance.md`'s scenario table. Today's `rowsOff` (391,684 B and 3800 calls per 200 rows) is the no-ForeverDB baseline. Expect `rowsFdb` before the memo to be far above it and after the memo to come close to it, compared within one run.
- **Risk:** a stale Auctionator price for one visit (see the HLD trade-off).
- **Standards:** performance-§9 (the offline runner measures the hot path the fix claims to cheapen). No new bucket: the work stays inside `rows`.

### C-2 (F-002): shopping walk at the full depth

- **Files:** `modules/TreeModel.lua` (`TM:Build`), `modules/Shopping.lua` (`SH:Add`, `vendorNeeds`), `tests/test_shopping.lua`, `locales/enUS.lua` (one new line if the capped note ships).
- **Sketch:**

```lua
-- modules/TreeModel.lua
function TM:Build(root, qty, opts)
    local cap = opts and tonumber(opts.maxDepth)
    local ctx = { maxDepth = cap and math.max(1, math.min(math.floor(cap), NS.Craft.MAX_DEPTH)) or depthCap(),
                  pending = {}, pool = {} }
    ...
-- modules/Shopping.lua
local root = NS.TreeModel:Build({ recipeID = recipeID }, qty, { maxDepth = NS.Craft.MAX_DEPTH })
```

- **Tests:** add "shopping: the list's vendor mats do not depend on the Recipe tree's display depth", the scratch repro from `01_FINDINGS.md` F-002 written as a case (`-- red under:` `SH:Add` building at `tree.depth`). +1 case, so the inventory and badge move in the same change.
- **Risk:** existing callers of `TM:Build` pass two arguments and are unaffected.
- **Standards:** no new setting row. The schema stays as is (architecture-§5).

### C-3 (F-004): side-effect-free diagnostics reads

- **Files:** `modules/Diagnostics.lua`, `modules/Shopping.lua` (`SH:StoredCount`), `modules/Holdings.lua` (`H:CurrentSource`), `tests/test_diagnostics.lua`.
- **Sketch:** `out:add(TAG, "shopping items=%d ...", NS.Shopping:StoredCount(), ...)` and `tostring(H:CurrentSource())`. `H:Active()` in the same line also calls `H:Source()`. Replace it with `NS.GetSetting("list.elsewhere") ~= false and H:CurrentSource() ~= nil`.
- **Tests:** add a diagnostics case: running the report with a listed entry the bags now cover leaves `db.char.shopping` unchanged and arms no timer (`-- red under:` the report calling `SH:List()`). +1 case.
- **Standards:** debug-logging-§14 (the report reads state). The library's markers and section pcall are untouched.

### C-4 (F-005): `SetNeed` removes on the bags alone

- **Files:** `modules/Shopping.lua:187-198`, `docs/known-limitations.md:45`, `tests/test_shopping.lua` (the existing `SetNeed` cases stay as they are; add one).
- **Sketch:**

```lua
entry.need = need
entry.n = need > 0 and outstanding(entry) or 0
entry.bagsN = need > 0 and bagsLeft(entry) or 0
if need <= 0 or entry.bagsN == 0 then table.remove(list, i) end   -- the bags remove; bank/alts hide
```

- **Tests:** add "shopping: − down to what the bank and alts cover hides the entry; turning Count the bank and alts off shows it again" (`-- red under:` the `entry.n == 0` removal). +1 case. The existing "SetNeed down to what the bags hold takes the item off" stays green, because the bags alone cover it there.
- **Risk:** a hidden entry the player meant to drop. **Remove** still drops it, so nothing is unreachable.

### C-5 (F-003): early return on an unchanged scroll offset

- **File:** `modules/TreeCardList.lua:470-475`.

```lua
local off = math.floor(frac * maxOff + 0.5)
if off == view.cardScroll then return end
view.cardScroll = off
view:PaintDetail()
```

- **Tests:** add a case in `tests/test_tree_view.lua` that counts `PaintDetail` across two `ScrollTo` calls at the same fraction (`-- red under:` the unconditional paint). +1 case.

### C-6 (F-006): hook liveness from our own body

- **File:** `modules/RecipeList.lua:604-617` (`hookRow`).
- **Sketch:** keep `hookRow`'s `GetScript` comparison for the first hook, but on a mismatch, re-hook only if the row has **not** called `rowEnter` through the hook since its last init. To know that, our hook wrapper sets `d.hookSeen = true`, the init clears it, and a mismatch with `hookSeen` still true means another addon wrapped a live chain, so skip. Cap re-hooks per row at a small constant as a backstop, and report the cap in `/tc probe`.
- **Tests:** add a `tests/test_recipe_list_tip.lua` case where a second hooker wraps the row after TradeCraft and the row is re-initialized three times. `rowEnter` must run once per hover (`-- red under:` today's identity test). +1 case.
- **Risk:** this is unverified in-game (no roster addon is known to hook these rows), so it waits behind its smoke row.

### C-7 (F-007): pre-built bracket bodies

- **Files:** `modules/RecipeList.lua:939`, `modules/ReagentBadges.lua:349`, `modules/TreeView.lua:676`, `modules/TreeView.lua:696`, `modules/Tooltip.lua:379`.
- **Sketch:** `local function repaintRows() box:ForEachFrame(paintRow) end` at file level, then `bracket("rows", repaintRows)`. For the per-instance TreeView bodies, use a file-level `local paintTarget` set immediately before `bracket("tree", paintCurrent)`, then cleared.
- **Tests:** none new. The existing bucket-reach cases (`tests/test_perf.lua`, `tests/test_recipe_list.lua`, `tests/test_reagent_badges.lua`, `tests/test_tree_view.lua`) must stay green.
- **Standards:** performance-§2 ("no allocation" with capture off).

## Movement the next release regeneration should confirm

- Pass count: 772 → 778 if C-1 through C-6 each add their one case (C-7 adds none). `docs/test-cases.md` and the README badge move with each case's commit, never deferred.
- Complexity: `hookRow` (C-6) and `TM:Build` (C-2) gain a branch each and should stay under CCN 15. Today's sighted run shows no function above 15. Confirm at release; do not run lizard into the repo.

## Standards conformance (per change)

- **C-1:** no new bucket and no new schema row. The memo is invalidated on bus messages already in `NS.MSG` (`FDB_LOADED`) and a feature event added through `NS.FEATURE_EVENTS`, so the stand-down takes it down (slash-commands-§7).
- **C-2:** no new deviation. The rejected alternative (keeping `tree.depth` and documenting it) would not violate a rule, but it fails the reviewer's coherence bar.
- **C-3:** keeps debug-logging-§14's report a pure read.
- **C-4:** keeps the single write path (the stored list is written only inside `modules/Shopping.lua`).
- **C-5, C-6, C-7:** local hygiene with no new deviation. C-6 adds no hook of a Blizzard function. It keeps `HookScript` on our own decorated rows only (events-frames-taint-§9 does not apply: no Blizzard symbol is hooked).
- **F-008:** the upstream entry is additive (library-stack-§5: no edit under `libs/`; re-vendor the whole folder).
