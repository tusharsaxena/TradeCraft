# Proposed changes: Ka0s TradeCraft v0.2.0 review, 2026-12-04

Standard resolved: **Ka0s WoW Addon Standard v2.126.0 (2026-12-04)**. I fetched it over the network
from `raw.githubusercontent.com/tusharsaxena/WowAddonStandards/master` (`STANDARDS.md` and the 32
section files it links). I used no sibling checkout.

Finding IDs refer to `01_FINDINGS.md`. No change below targets `libs/` or `tests/_kit/`.

## HLD

### Theme A: test mode never moves a stored preference (F-001)

**Rationale.** Test mode is session-only (preview-mode, first MUST bullet), and the plan's M2 decision
says "test mode never moves `tree.open`". The sample window is test mode's own surface, so every way it
closes while test mode put it up has to be quiet, not just test mode's exit.

**Chosen.** `onWindowHide` already knows when to stay quiet (`quiet`, an ancestor's hide, the host's
hide). Add one more case: a hide while test mode put the window up. The window has to know this, so
`RT.Show({ quiet = true })` records it in a file-local `testShown` flag. Any player show
(`setOpen(true)`) clears it, and so does the window's hide.

**Rejected alternatives:**
- Gate `onWindowHide` on `NS.IsTestMode()` alone. That would also swallow a real close of a tree the
  player opened before test mode started (`openedForTest == false`), which should be remembered.
- Have test mode snapshot `tree.open` and restore it on exit. That is a second writer of the row (the
  plan names `modules/RecipeTree.lua` as its one writer), and restoring from a snapshot is what
  performance-§6 warns against.

**Trade-off:** one more file-local flag in `RecipeTree.lua`. In exchange, the invariant lives where the
write is.

### Theme B: the release record measures the tree that gets tagged (F-002)

**Rationale.** automated-tests-§3 gates the tag on the release record. A record five commits behind,
with the vendor-sync comparisons skipped, leaves both the D6 restore and the tip unevaluated.

**Chosen.** No code change. At the owner's merge go-ahead, `/dev-copilot:bump-version` (or the release
record run it owns) runs at the tip with `../LibKa0s` checked out at v1.127.0, so `test_vendor_sync`
compares instead of skipping. The record is regenerated, never hand-edited (measure-rules).

**Rejected:** editing `manifest.json` or `RESULTS.md` to name the tip. That is a hand-edited
measurement, which is worse than a stale one.

### Theme C: cheaper dormant paths and measured new paths (F-003, F-004)

- Reorder `refillExtras` so the cheapest exits run first: stood down, then an empty side table, then the
  forbidden check and owner read.
- Add two offline scenarios: the Mats tree on a used-in root, and `treeBuild4` with a mocked Auctionator
  (performance-§9). The second is measured as a separate arm, so `treeBuild4` stays comparable with
  earlier runs.

### Theme D: conventions and names (F-005 to F-008)

These are small, local, behavior-free changes, plus one upstream kit request.

### Upstream change-set (separate; none of it lands in this repo's `libs/`)

| Finding | Owning repo / file | Fix | Minor bump | Consumer step |
|---|---|---|---|---|
| F-009 | LibKa0s, `LibKa0s/WidgetsHeader.lua` | A public `btn:SetTip(text)` (or a `tip` function read on hover) on a header mark | `WidgetsHeader` minor +1 | Re-vendor the whole `libs/LibKa0s/` here as its own commit, then replace `dock.__tip = …` with `dock:SetTip(…)` and retire the register row |
| F-010 | LibKa0s, `LibKa0s/Tooltip.lua` | Keep the placement record (`__ka0sTip`) in a weak-keyed side table, not on the tooltip | Tooltip minor +1 | Re-vendor here, then retire the `__ka0sTip` register row |
| F-005 (kit half) | LibKa0s, `testkit/` (the frame mock) | OnShow/OnHide propagation on Show/Hide, `IsVisible` walking parents, recorded anchors and the movable flag, as opt-in kit fidelity | Kit revision +1 | Re-vendor `tests/_kit/`, then drop the overlap from `tests/tree_env.lua` |

## LLD

### C-1 (F-001): a quiet hide for test mode's own window

**File:** `modules/RecipeTree.lua`.

```lua
-- file locals
local testShown = false   -- test mode put the window up (RT.Show{quiet}); a hide of it writes nothing

-- RT.Show(opts)
    f:Show()
    if opts and opts.quiet then
        if not wasShown then testShown = true end   -- read wasShown = f:IsShown() before f:Show()
    else
        testShown = false
        setOpen(true)
    end

-- onWindowHide()
    NS.TreeNav.CloseMenu(view)
    if quiet or frame:IsShown() then return end
    if testShown then testShown = false return end   -- test mode's sample window, closed by the player
    ...
```

**Risk:** a window test mode opened, then reused by a player action (for example `/tc show` while the
sample is up), has to clear `testShown`. Clearing it in the non-quiet branch of `RT.Show` covers that,
and so does `ShowRecipe`/`ShowItem`/`PinRecipe`, which all go through `RT.Show()`. `RT.StandDown` hides
quietly already.

**Tests (move the count):** add to `tests/test_recipe_tree.lua`:
- "recipe tree: closing test mode's sample window writes no tree.open". Test mode on with the tree
  closed, then `Frame():Hide()`, then test mode off, then assert `tree.open` is still true and the tree
  docks on the next host show. Add `-- red under:` for the current code.
- "recipe tree: a player show during test mode makes its close count again". Test mode on, then
  `RT.Show()`, then `Frame():Hide()`, then assert `tree.open` is false.

The inventory moves 579 → 581. Regenerate `docs/test-cases.md` with
`KA0S_KIT_CLIENT=forever lua tests/run.lua --list` and update the README badge in the **same** commit
(measure-evidence, testing).

### C-2 (F-002): the release record at the tip (no code)

At release: check out `../LibKa0s` at v1.127.0, then run the release record through
`/dev-copilot:bump-version`. Expected result: `tests` reads `579/1/580` before C-1 lands, or `581/1/582`
after it. The single skip is the diagnostics-contract opt-out. `test_vendor_sync`'s two cases should
pass, not skip.

### C-3 (F-003): the dormant refill path

**File:** `modules/Tooltip.lua`, `refillExtras` (`:346`).

```lua
local function refillExtras(tip, itemID)
    if filling or next(extrasFor) == nil or NS.IsStoodDown() or type(itemID) ~= "number" then return end
    if Compat.Forbidden(tip) then return end
    ...
```

`next` on the weak table allocates nothing. **Risk:** none. The stand-down already resets `extrasFor`.
**Measure:** extend `tooltipRefill` with a foreign-owner arm (a tooltip owned by a frame that is not
ours). Its api/iter should drop by the `GetOwner` and forbidden calls. Compare the two arms within one
run.

### C-4 (F-004): two offline scenarios

**File:** `tests/perf.lua`.
- `matsTreeBuild`: `NS.MatsTree.ShowItem(<fixture mat used by N fixture recipes>)`, then `Refresh`,
  Off and On.
- `treeBuild4Auction`: the `treeBuild4` fixture with a mock `Auctionator.API.v1` answering a fixed
  price.

Scenarios are not test cases, so the badge and `docs/test-cases.md` do not move (testing-§7).
`docs/performance.md`'s scenario table gains two rows in the same commit.

### C-5 (F-005): name the kit follow-up

**File:** `tests/tree_env.lua`, header comment only. Name the LibKa0s kit issue that carries the frame
fidelity upstream. The kit half is in the upstream table above. No behavior change.

### C-6 (F-006): a named level

**Files:** `core/Constants.lua` (`C.LAYERS.LEVEL`) and `modules/MatsBarSlot.lua:237`.
- Add a `SLOT_TEXT = 2` member to `LAYERS.LEVEL`, with the stack comment "over the icon edge's holder at
  +1".
- Use `LAYERS.LEVEL.SLOT_TEXT` at `MatsBarSlot.lua:237`.

The stack comment in `Constants.lua` gains the slot row. frame-layering-§5 shaped this change.

### C-7 (F-007): names

- In `modules/TreeCard.lua`, rename the local alias `TC` to `Card`, so `TC` means `NS.TreeChrome`
  everywhere.
- Rename `RT.Hook` to `RT.BuildFollower`. Its callers are `RT.Attach` in the same file, plus the suites:
  grep `RecipeTree.Hook(` in `tests/` and update them in the same commit.
- Leave `NS.TreeChrome`'s name as it is. It is the chrome the trees introduced, and renaming a namespace
  member three windows read is churn without a defect. Add one header line saying it is also the
  shopping list's chrome.

### C-8 (F-008): one lock rule for both drags

**File:** `modules/RecipeTree.lua`, `dragStop`. Add `if locked() then return end` after
`StopMovingOrSizing`, the same as `MatsTree.lua:113`. **Test:** extend the existing lock case in
`test_recipe_tree.lua` to assert that `tree.point` is unchanged after a drag stop while locked. That is
an assertion inside an existing case, so the count does not move.

## Standards conformance (per change)

| Change | Conformance |
|---|---|
| C-1 | `tree.open` keeps one writer (plan, architecture-§5) and its writes still go through `NS.SetByPath`. Test mode stays session-only (preview-mode). A snapshot-restore was rejected (performance-§6) |
| C-2 | Regeneration belongs to release (automated-tests-§3/§4). No hand edit |
| C-3 | Moves the stood-down exit earlier on an irremovable hook (slash-commands-§7). No second teardown path |
| C-4 | Ungated scenarios, not counted as cases (performance-§9, testing-§7) |
| C-5 | No `tests/_kit/` edit. The gap goes upstream (testing-§1, library-stack-§5) |
| C-6 | frame-layering-§5: a named `LAYERS.LEVEL` member |
| C-7 | No new deviation. The binding button name, the schema paths and the SavedVariables are untouched (the plan's permanent names) |
| C-8 | No new deviation |
| Upstream | Additive library members, each with a minor bump and a whole-folder re-vendor, never a local patch (library-stack-§7, the vendored-code rule) |

## Expected watch-list movement

None. None of the changes touch a function near CCN 15, or `tests/test_matsbar.lua` (1103 lines). The
next release's regeneration confirms this.
