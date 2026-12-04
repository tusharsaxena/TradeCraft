# Review findings: Ka0s TradeCraft v0.2.0 (release candidate), 2026-12-04

**Verdict: minor issues.** No Critical or High finding. Two Medium (one functional, one a release-record
gap) and eight Low, two of which are upstream. Nothing in the code blocks the merge. Three things should
happen before the merge and the tag: fix F-001 (small, with a test), regenerate the release record at the
tip with `../LibKa0s` present (F-002), and run the in-game smoke. The project's own
`docs/smoke-tests.md:624` says "no client run has been recorded yet; the owner runs them on WoW Forever
before the merge".

**Resolved scope:** `branch`. This is `feat/2026-12-04-v0.2.0-feedback` @ `500702d` against `master`
(merge-base `f508291`), with `git diff master...HEAD`: 38 commits, 112 files, +14563/-2030. I read the
new and rewritten modules in full: `RecipeTree`, `MatsTree`, `TreeNav`, `TreeRows`, `TreeChrome`,
`TreeView`, `TreeCard`, `RecipeCard`, `Prices`, `MatsBarSlot`, the `Tooltip` item-tooltip seam, the
`Compat` additions, `ShoppingWindow`'s chrome move, the lifecycle wiring in `core/TradeCraft.lua`, the
settings rows and the degradation stubs (`core/WidgetsSetup.lua`, `core/SkinSetup.lua`,
`core/RecipesSetup.lua`). I checked them against the v0.2.0 spec and plan (owner rulings 1-9). `libs/`
and `tests/_kit/` are vendored, so they were not reviewed as this addon's code. Profile check:
`dev-copilot-profile` printed `profile=wow kind=addon reason=toc:## Interface`. TradeCraft is not in the
roster that `roster_clients.py` reads (it printed "addon TradeCraft is not in the roster"). `CLAUDE.md`
declares it Forever-only, so every Lua run used `KA0S_KIT_CLIENT=forever`.

**Standards cross-check:** I fetched the Ka0s WoW Addon Standard **v2.126.0 (2026-12-04)** over the
network: `STANDARDS.md` plus the 32 section files its index links. Fix directions below stay inside it.

## Measurement run

Every run went from the repo root through `~/.claude/dev-copilot/bin/ka0s-bounded`. Output went to the
session scratchpad. Nothing was written into the repo except this bundle.

| Suite | Result | Command |
|---|---|---|
| luacheck | **pass**: 0 warnings / 0 errors in 103 files | `ka0s-bounded luacheck .` |
| Headless suite | **pass**: 577 passed, 0 failed, 3 skipped, 580 total. Two skips are `test_vendor_sync`'s comparisons ("./../LibKa0s checkout absent — the vendored payload was NOT compared"). The third is the kit's diagnostics-contract opt-out case, which does not apply to this addon | `KA0S_KIT_CLIENT=forever ka0s-bounded lua5.1 tests/run.lua` |
| Fresh `--list` inventory | **pass**: Total 579, Skipped 1. Identical to the committed `docs/test-cases.md` (empty `diff` after CR-normalization). The README badge `Tests-579%2F579_passing` agrees | `KA0S_KIT_CLIENT=forever ka0s-bounded lua5.1 tests/run.lua --list` |
| Offline perf | **ran** (exit 0), 18 scenarios. The zero-overhead pin held: `bracketOff` and `bracketAbsent` both allocate 0.0 bytes per call. `treeBuild4Off` (which paints the live recipe card) took 0.294 ms, 68 API calls and 4376.9 bytes per iteration. `recipeIndexBuild` took 5.80 ms and 1.91 MB per build. Timings are for orientation only | `KA0S_KIT_CLIENT=forever ka0s-bounded lua5.1 tests/perf.lua` |
| Sighted complexity | **pass**: 0 warnings, 2617 functions, 18990 NLOC, average CCN 2.4, **max CCN 15** (at the threshold, not over). Kit revision 70, so the run is sighted, and the console reported no blind or crashed files | `KA0S_KIT_CLIENT=forever ka0s-bounded bash tests/_kit/run-automated-tests.sh --suite complexity --no-bundle` |
| `make test` | not applicable (no root `Makefile`) | — |
| Vendor sync (`diff -r libs/LibKa0s ../LibKa0s/LibKa0s`, `tests/_kit` vs `../LibKa0s/testkit`) | **skipped**: this worktree has no `../LibKa0s` sibling, and I was told to work only in this directory. The D6 icon restore (`500702d`) has therefore **not been verified** byte for byte in this review (see F-002) | — |
| Cross-addon pass (4 classes) | **skipped**: the sibling addons are not beside this worktree, and I was told to work only in this directory. A skip, not a clean result | — |

**Committed artifacts compared with today's run:**

- `docs/test-cases.md` matches the fresh inventory.
- `docs/automated-tests/RESULTS.md` and its newest bundle `20261204-203759` measured `9181b09`. The
  runner says so itself: "newest bundle 20261204-203759 measured 9181b09, 5 commit(s) behind HEAD". The
  five commits include the `libs/LibKa0s/media/icons/` restore. The complexity figures agree with today's
  run (18990 NLOC, 2617 functions, max 15). See F-002.
- `docs/performance.md` describes the scenarios, not figures, so nothing in it is stale.

**Census, file sizes** (default scope: `git ls-files '*.lua' | grep -vE '^(libs/|tests/_kit/)' | tr '\n' '\0' | xargs -0 wc -l`):
one file is in the 1000–1500 band, `tests/test_matsbar.lua` at 1103 lines, and none is over the cap. The
watch list already dispositions it ("accepted, case count rather than tangle; split ... before 1300"), so
it is not a finding.

---

## Medium

### F-001 `[correctness]` `[ux]` Closing test mode's sample Recipe tree remembers the player's tree as closed

- **Where:** `modules/RecipeTree.lua:246-254` (`onWindowHide`: `if quiet or frame:IsShown() then return end`
  … `setOpen(false)`), with `core/TradeCraft.lua:116-117`
  (`openedForTest = not NS.RecipeTree.IsShown()` / `if openedForTest then NS.RecipeTree.Show({ quiet = true }) end`).
- **Problem:** test mode opens the Recipe tree quietly, so the open writes nothing. But the window's own
  close mark, and Escape (the frame is in `UISpecialFrames`, `modules/RecipeTree.lua:274`), take the
  non-quiet path. With the sample window floating, that path writes `tree.open = false`. Only test mode's
  own exit (`core/TradeCraft.lua:93`, `Hide({ quiet = true })`) is quiet.
- **Impact:** the player never closed their own tree, yet the docked Recipe tree stops coming back with
  the Professions window until they click `Recipe tree ›` again. This breaks the plan's M2 invariant that
  "test mode never moves `tree.open`", and preview-mode's rule that test mode is session-only.
- **Reachability:** any player who turns test mode on (`/tc test`, the General checkbox or the launcher
  entry) while the tree is closed, then dismisses the sample window with Escape or its close mark instead
  of turning test mode off. The first-run skin picker previews through test mode
  (`core/SkinSetup.lua:161`, `enter = function() if not NS.IsTestMode() then NS.ToggleTestMode() end end`),
  so the tree's close mark reaches this on a fresh profile too. Whether Escape on the picker reaches it
  depends on `UISpecialFrames` order and the library picker's hide hook, which I did not verify.
- **Evidence:** a scratch repro used the suite's own fixture (`tests/tree_env.lua`) and was run through the
  bounded runner, writing nothing to the repo. It turned test mode on, called `Frame():Hide()` (Escape),
  then turned test mode off. It printed `tree.open after closing the sample window: false`, and after the
  Professions window opened, `Recipe tree shown with Professions afterwards: false`.
- **Coverage:** no case covers this path. `test_recipe_tree.lua` pins the quiet show and hide, and
  `test_test_mode.lua` never reads `tree.open`. The inventory is silent rather than asleep.

### F-002 `[tests]` The v0.2.0 release record does not describe the tip, and the D6 restore was never verified by a recorded run

- **Where:** `docs/automated-tests/20261204-203759/manifest.json`
  (`"git": { "sha": "9181b096e1f79b4c941d27d17445cea5d3e35f41", ...}`,
  `"tests": { ... "skipped": 3, "total": 580 ...}`), and commit `500702d`, which adds
  `libs/LibKa0s/media/icons/{chevron-left,external-link,transfer}.tga` after the record.
- **Problem:** the release record was measured at `9181b09`. The branch then gained `688364b`, `2254d11`,
  `0792145`, `479a9a3` and `500702d`, and the last of these writes three files under `libs/`. The record's
  three skips include both `test_vendor_sync` comparisons, so the claim that the files were "copied byte
  for byte from LibKa0s v1.127.0" (the `500702d` message) has no recorded measurement behind it. Today's
  run could not check it either (no sibling).
- **Impact:** the tag would land on a tree that no release record measured, and the one gate that proves
  the vendored payload matches its provenance tag was NOT EVALUATED, under `RESULTS.md`'s own rule: "at
  the release gate it is NOT EVALUATED rather than passed".
- **Reachability:** the release gate and the tag, not players. A wrong byte in a `.tga` would draw a
  broken dock, swap or back mark for every player.
- **Note:** this is not "the record is wrong". The record is true of `9181b09`. The fix is a fresh
  release-record run, never a hand edit.

---

## Low

### F-003 `[perf]` `[disabled-state]` The item-tooltip refill check runs on every game item tooltip, stood down included, before its cheapest exit

- **Where:** `modules/Tooltip.lua:346-347`
  (`local function refillExtras(tip, itemID)` / `if filling or type(itemID) ~= "number" or Compat.Forbidden(tip) then return end`),
  called from `:357` (the processor post call) and `:377` (the script fallback), both after the block's
  own `wanted()` gate.
- **Problem:** the hooks cannot be removed, so this function runs for every `GameTooltip` item fill in
  the game, including after `/tc disable`. It runs a forbidden check and a `pcall(GetOwner)` before it
  looks up the `extrasFor` table, which is empty unless one of our elements owns the tooltip.
- **Impact:** a small, constant cost on every bag hover, including while the addon is disabled, where
  slash-commands-§7 expects the dormant path to be as close to free as an irremovable hook allows.
  Unmeasured: the `tooltipRefill` scenario drives our own fill, not a foreign item hover.
- **Reachability:** any player, every item tooltip, enabled or disabled.

### F-004 `[perf]` `[tests]` No offline scenario covers the Mats tree build, or the recipe card with Auctionator present

- **Where:** `tests/perf.lua:184` (`both(NS, "treeRefresh", 1000, function() NS.RecipeTree.Refresh() end)`,
  test mode's static sample) and `:213-215` (`treeBuild4`, which does paint the live recipe card, with
  Auctionator absent). No scenario calls `NS.MatsTree`.
- **Problem:** the Mats tree's used-in build and paint run inside the `tree` bracket on every
  `BAGS_CHANGED` and `KNOWN_CHANGED` while the window is open. That includes `TR.CanText` →
  `NS.Craft:Possible` per painted row (`modules/TreeRows.lua:120`, memoized per bag generation). The
  card's per-reagent `Compat.AuctionPrice` pcall only runs with Auctionator loaded. Neither path has a
  number.
- **Impact:** a perf claim about either path would be an assertion. No regression is known.
- **Reachability:** any player with the Mats tree open, or with Auctionator and the Recipe tree open,
  on each bag change.

### F-005 `[tests]` The Recipe tree suites carry their own frame-fidelity mock beside the kit's

- **Where:** `tests/tree_env.lua:51` (`local function decorate(f)`). It installs Show and Hide that fire
  OnShow and OnHide down the tree, `IsVisible` that walks the parents, recorded anchors, and the movable
  flag on every `CreateFrame`.
- **Problem:** this is frame behavior the kit's mock should own. The plan says a missing mock shape "is
  a kit follow-up in LibKa0s, never a `tests/_kit/` edit", and keeping it local is correct. But no
  upstream follow-up is named, so every consumer that docks a window will write its own copy.
- **Impact:** test-only maintainability. Two definitions of client frame semantics could drift apart.
- **Reachability:** the test suite only.

### F-006 `[layering]` A literal frame level in the mats-bar slot

- **Where:** `modules/MatsBarSlot.lua:237`
  (`overlay:SetFrameLevel((tonumber(b:GetFrameLevel()) or 0) + 2)`).
- **Problem:** frame-layering-§5 wants every `SetFrameLevel` argument to name a `LAYERS.LEVEL` member.
  Every other level call in the addon does (`TreeRows.lua:302` `C.LAYERS.LEVEL.CHROME`,
  `MatsBarBar.lua:76` `LAYERS.LEVEL.OVERLAY`). The comment explains the `+2`: above the icon edge's
  holder at `+1`.
- **Impact:** it draws correctly today, so this is a layering-by-accident risk only.
- **Reachability:** none at runtime. This is convention drift.

### F-007 `[naming]` Module names that say less than they do, and one alias used for two modules

- **Where:** `modules/TreeChrome.lua:32-33` (`NS.TreeChrome = NS.TreeChrome or {}` / `local TC = NS.TreeChrome`)
  is also the shopping list's chrome. `modules/TreeCard.lua:37` (`local TC = NS.TreeCard`) uses the same
  `TC` alias for a different module. `modules/RecipeTree.lua:470` (`function RT.Hook()`) builds the
  follower frame and hooks nothing. `RT.HookItemClicks` (`:544`) is the one real hook.
- **Impact:** a reader moving between files has to re-learn what `TC` means. A reader of `RT.Hook`
  may look for a hook that the taint notes say does not exist.
- **Reachability:** comment and naming only.

### F-008 `[correctness]` The Recipe tree's drag stop saves its point while locked, where the Mats tree's does not

- **Where:** `modules/RecipeTree.lua:218-223` (`dragStop`: `if placed == "floating" then savePoint() end`),
  next to `modules/MatsTree.lua:113` (`if locked() then return end`).
- **Problem:** with `tree.locked` on, `dragStart` returns early, but `dragStop` still writes `tree.point`.
  The point it writes is the unchanged one, so the result is the same. The two windows still answer the
  same lock differently.
- **Impact:** none today. It would become a real write if the lock ever stopped `StartMoving` some other
  way.
- **Reachability:** a player who drags a locked floating Recipe tree. No visible effect.

---

## Upstream (do not land in this repo)

### F-009 `[upstream]` LibKa0s-Widgets-1.0: HeaderButtons publishes no tooltip setter on a mark

- **Where (consumer):** `modules/RecipeTree.lua:184` (`if dock then dock.__tip = dockTip() end`). It
  writes `WidgetsHeader`'s private field. This is ratified as a row in `docs/ARCHITECTURE.md`'s
  *Documented deviations* (library-stack-§7).
- **Owner:** LibKa0s, `LibKa0s/WidgetsHeader.lua` (the mark's `__tip` read on hover).
- **Problem and impact:** a host that needs a state-dependent mark tooltip has to write a `__` member.
  The register row's re-check trigger depends on a public `btn:SetTip` that nobody has asked for yet.
- **Reachability:** every hover of the dock mark. It works today, and a library rename would break it
  silently. The register row says the suite case would turn red if that happened.
- **Remedy:** add `btn:SetTip(text)` (or a tip function) in LibKa0s, bump `WidgetsHeader`'s minor, then
  re-vendor the whole folder here as its own commit. This is not a local edit.

### F-010 `[upstream]` LibKa0s-Tooltip-1.0 stores its placement record on GameTooltip

- **Where (consumer):** every `Tip.PlaceOr` / `Tip.PlaceBeside` / `Tip.ShowLines` call (for example
  `modules/Tooltip.lua` `place`). This is ratified in `docs/ARCHITECTURE.md`'s *Documented deviations*
  (the `__ka0sTip` row, whose trigger reads "to be raised with LibKa0s by the owner").
- **Owner:** LibKa0s, `LibKa0s/Tooltip.lua`.
- **Problem and impact:** the library writes a field onto a Blizzard frame. TradeCraft's plan forbids
  that for its own code, and only the library can keep the record in a weak-keyed side table instead.
- **Reachability:** every TradeCraft tooltip. GameTooltip is not protected, so there is no taint today.
- **Remedy:** keep the record in a weak-keyed table in the library, bump the Tooltip minor, then
  re-vendor here. This is not a local edit.

---

## Checked and not raised

- **Taint:** nothing new is written onto a Blizzard frame, and no Blizzard handler is driven from addon
  code. The follower is a child of ProfessionsFrame, created and never hooked. `Compat.OpenRecipe` is a
  C API under pcall, refused in combat, behind a kill switch (`C.NAV.SHOW_IN_PROFESSIONS`), and only on
  NAV-6's in-game check.
- **Degradation stubs** answer every member the new code calls. `NS.Widgets` has
  ContextMenu/CloseMenu/Bar/BarStyle. The `NS.Skin` facade has ListRow/IconBorder/HudFont/HudFontSize/
  HudTextColor/HudLabelColor/BarBorder/TitleBar/SortHeaderBar/Header. `NS.Recipes` has Get/ByReagent/
  ByMade.
- **Disabled state:** both new windows, the shared row menu, the new feature events
  (`GET_ITEM_INFO_RECEIVED` and the shared `ITEM_DATA_LOAD_RESULT` dispatch) and the EventRegistry
  selection callback all stand down in `NS.StandDown`.
- **Skill-up math:** `RC.SkillUpChance` returns 1 at or below yellow and 0 at or above gray, and never
  divides by zero when gray ≤ yellow. Profit is withheld while any reagent is unpriced, and the auction
  value is net of the cut.
- **Line endings:** every new authored file is `i/lf w/crlf`, and the `.tga` files are `binary`.
- **Lint config:** the `.luacheckrc` diff only re-points comments and adds the real globals the new code
  reads (`GetTime`, `C_Spell`, `Spell`, `Auctionator`).
