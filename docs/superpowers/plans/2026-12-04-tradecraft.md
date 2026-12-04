# Ka0s TradeCraft Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking. The owner opted into multi-agent workflows (ultracode), so each milestone runs as one Workflow: implement → review → fix.

**Goal:** Ship Ka0s TradeCraft v0.1.0, a Forever-only addon that augments the Professions window (mats pips, source badges, docked mats tree), adds a profession mats bar, and provides tooltips, a vendor shopping list and a recipe tracker. It is built on two new LibKa0s capabilities (ForeverDB minor 5, LibKa0s-Recipes-1.0).

**Architecture:** Data lives in LibKa0s (recipe table + reverse indexes, ForeverDB adapter reading Full). TradeCraft keeps a small data core (counts, known recipes, craftability simulation, classification, category seed) that feeds four UI surfaces (recipe-list pips, reagent badges, tree view, mats bar) plus extras. Every Blizzard interaction is a non-writing hook (ScrollBox init callbacks, `hooksecurefunc`, our own frames anchored to Blizzard ones).

**Tech Stack:** Lua 5.1 (WoW Forever, Interface 16001), Ace3, LibKa0s (vendored), the headless test kit (`tests/_kit/`), luacheck, lizard; Python 3 for seed generators (wago.tools `wowf` DB2).

**Spec:** `docs/superpowers/specs/2026-12-04-tradecraft-design.md`; this plan is `docs/superpowers/plans/2026-12-04-tradecraft.md`. Mockup: https://claude.ai/artifact/7mfFNqBde7CF9E3W7fUKBd

## Run ledger (resume from here)

Mark each row when its milestone's last commit lands. Each milestone ends pushed to its branch on origin. **Nothing merges without the owner's go-ahead.**

| # | Status | Repo / branch | Checkpoint evidence |
|---|---|---|---|
| M0a ForeverDB minor 5 | [x] pushed | LibKa0s `feat/2026-12-04-tradecraft-libs` (worktree `#Worktrees/LibKa0s-tradecraft`) | c31e2329, 68e37cfe |
| M0b LibKa0s-Recipes-1.0 | [x] pushed | same | d1736fb1, 51ace474, 46b24638 (5971 pass; `Build()` returns nil when no data registered) |
| M0c Standards text + roster row | [x] pushed | WowAddonStandards `feat/2026-12-04-add-tradecraft` | 30e9b26, 81bb9b3 (v2.126.0) |
| M1 Scaffold + repo + issues | [x] pushed | TradeCraft `feat/2026-12-04-v0.1.0` (master holds the scaffold) | 3095787, 979ebcd, 03b1785, d64be62; issues TradeCraft#1, ItemSearch#8 |
| M2 Data core | [x] pushed | TradeCraft `feat/2026-12-04-v0.1.0` | 78ae53c, d36a047, 8c9ed37, review fix 623dd7b (229 pass; matcats 1.60.1.71139, 412 trade goods) |
| M3 Recipe-list pips + filter | [x] pushed | TradeCraft `feat/2026-12-04-v0.1.0` | 9a80be9 (M2 ledger), 9a26343 (not green alone: prose, fixed by 779acb7), 779acb7, 26f2468, review fix 9cff245 (254 pass; luacheck 0/0; lizard clean; matcats OK) |
| M4 Reagent badges | [x] pushed | TradeCraft `feat/2026-12-04-v0.1.0` | e433969 (M3 ledger), e44cacf, 72e8f10 (ledger), review fix 8e49c7a, f3f91c4 (281 pass; luacheck 0/0; lizard clean; matcats OK); RegisterCallback route ratified by the lead |
| M5 Mats tree (docked + window) | [x] pushed | TradeCraft `feat/2026-12-04-v0.1.0` | 5abc3a3 (M4 ledger, lead ruling), 945c351 (refactor: shared bracket, format, vendor ranking), efa1055, 419fa19 (ledger), review fix 2625170, 2f38798 (ledger) (315 pass; luacheck 0/0; lizard clean; matcats OK) |
| M6 Mats bar | [x] pushed | TradeCraft `feat/2026-12-04-v0.1.0` | 82eea18 (M5 ledger), 3d19cad (tree "used in" mode), 81247ed, de4d334 (ledger), review fix fd52ef3, this ledger commit (345 pass; luacheck 0/0; lizard clean) |
| M7 Tooltips, shopping, tracker, waypoints | [x] pushed | TradeCraft `feat/2026-12-04-v0.1.0` | 41aaf36 (M6 ledger), 254c533, 97c72e7 (ledger), review fix 61ba487, this ledger commit (414 pass; luacheck 0/0; lizard clean) |
| M8 Settings, launcher, skins, test mode, probe, diagnostics, perf | [x] done (unpushed) | TradeCraft `feat/2026-12-04-v0.1.0` | baef7f8 (M7 ledger, settings audit, waypoint row), 603b099 (test-mode samples), 7d70556 (diagnostics, probe), 4418ffd (perf), 1bd6c8c (disabled, help), 3ef028e (ledger), review fix 5d9bd53, this ledger commit (434 pass; luacheck 0/0; lizard clean) |
| M9 Docs, smoke, automated-test bundle, review | [x] done (unpushed) | TradeCraft `feat/2026-12-04-v0.1.0` | 0aca65a (docs), 2a99773 (audit + review bundles), review fixes d529be1, 77ecc72, 022f7c5, 1b717b0, 55d72b2, c403a7f, audit fixes 24995fb, 8d4757b, 7d8529e, e334071, 0064012, 180a201 (ledger), d0998fb (automated-test record 20261204-104810: release 0.1.0, green), this ledger commit (448 pass; luacheck 0/0; lizard clean; max CCN 15, blindFiles 0); Step 5 push and owner hand-off pending |
| M10 Owner go-ahead → merge LibKa0s, tag, re-vendor, merge TradeCraft + standards, tag v0.1.0, cleanup | [x] done, cleanup included | all | LibKa0s: master merge 30c8aeb4, tag v1.127.0 on 3f9fccde (5982 pass). Standards: master merge a390e6c, v2.126.0. TradeCraft: 1d5db51 + 1843016 (owner rulings), bc903ba (re-vendor v1.127.0, bundle `docs/revendor/2026-12-04-v1.127.0/`), 2ac3a38 (Release v0.1.0, bundle 20261204-120620: green, 450/1/451, max CCN 15, blindFiles 0), this ledger commit; merged to master as `Merge feat/2026-12-04-v0.1.0: Ka0s TradeCraft v0.1.0`; annotated tag v0.1.0 on 2ac3a38 |

Resume rule: read this ledger, `git log` on each branch, and the latest workflow journal. Restart at the first unchecked row's first unchecked step.

## Global Constraints

- Forever only: `## Interface: 16001`, `## AllowLoadGameType: camelot`, `## ExcludeLoadGameType: standard`. No `IsRetail()`. Tests run as `KA0S_KIT_CLIENT=forever lua tests/run.lua`.
- ForeverDB only through `LibKa0s-ForeverDB-1.0`. No load at file load, OnInitialize, OnEnable or login. Full loads only via `LoadFull()`, out of combat, when the tree first opens (setting `fullDB` = `tree` | `never`). **A tooltip hover never triggers a load.**
- No GPL or ARR data in any repo or fixture (ForeverDB rows, SkillUpForever, ItemTree, FarmingBar). Seeds come from wago `wowf` DB2. Fixtures use invented ids (990000+).
- Taint rules:
  - never write a field onto a Blizzard frame (use weak-keyed side tables);
  - never call `C_TradeSkillUI.CraftRecipe`;
  - never call `CraftingPage:Init`;
  - never `ShowUIPanel` a Blizzard panel;
  - `issecretvalue` guard on numeric API reads;
  - `IsForbidden()` check in tooltip hooks.
- Conservative defaults for unverified Forever facts: "Open recipe" hidden, Have mats filter dims instead of hides, tooltip hook falls back to `OnTooltipSetItem`. `/tc probe` reports the facts.
- Craft maths uses `madeMin`. Sub-craft depth cap 4, simulation cap 99 crafts, cycle guard.
- Names: brand `Ka0s TradeCraft`, folder `TradeCraft` (`/mnt/d/Profile/Users/Tushar/Documents/GIT/TradeCraft/`), slash `/tc`, alias `tradecraft`, SavedVariables `TradeCraftDB`, `TradeCraftPerfDB`, binding header `BINDING_HEADER_TRADECRAFT`, toggle button `TradeCraftToggleTree`.
- Roster row: `| Ka0s TradeCraft | ../../TradeCraft/ | https://github.com/tusharsaxena/TradeCraft | Forever | Enabled · Locked (the mats bar) · Test mode · Show window (the Mats tree) · Mats bar | test | none |`
- Category order: Herb, Ore, Bar, Stone, Cloth, Leather, Meat, Fish, Egg, Spice, Elemental, Enchant, Parts, Other.
- Classification precedence: unlimited vendor > crafted (`ByMade` non-empty) > gathered (herb/mining node, skinning, fishing, mob drop, container) > unknown.
- Commit gate on every commit:
  - TradeCraft: `KA0S_KIT_CLIENT=forever lua tests/run.lua` and `luacheck .` (0/0).
  - LibKa0s: its green gate (`docs/releasing.md` step 1).
  - Tag gate: the four suites, 0 functions above CCN 15.
- Every LibKa0s file changed bumps its minor (LibKa0s `docs/releasing.md`). The standard's per-addon rules come from the live standard (`WowAddonStandards/standards/STANDARDS.md` and its sections), never re-derived from memory.

## Review Focus

1. **Cyclic or self-referencing recipes** (a recipe whose reagent is made by a recipe needing the first one's output, or one that needs what it makes): evaluation terminates and "+N" stays finite. Test: `test_craftability.lua` "cycle terminates" (M2).
2. **Uncached items** (name or icon nil on first open): rows, tree nodes and bar slots render a placeholder and refresh on `ITEM_DATA_LOAD_RESULT`, with no Lua error. Tests: `test_tree_model.lua` "uncached item", `test_matsbar.lua` "uncached item" (M5, M6).
3. **Combat:** a bag-update storm in combat runs at most one recompute per debounce window. The tree opening in combat never calls `LoadFull`. Tests: `test_counts.lua` "debounce", `test_tree_view.lua` "no Full load in combat" (M2, M5).
4. **Linked or guild profession views** (`IsTradeSkillLinked` / `IsTradeSkillGuild`): no pips, no known-recipe cache writes. Test: `test_recipe_list.lua` "linked view untouched" (M3).
5. **ForeverDB missing / loadfails / reshaped:** badges fall back to recipe table + item class, the tree shows "Source needs ForeverDB", and nothing errors. Tests: `test_classify.lua` per preset (M2), `test_tree_view.lua` "missing preset" (M5).

---

## M0: LibKa0s and standards (worktree, branch from `master`)

The LibKa0s checkout has another session's branch checked out. **Never touch it.** Work in a worktree:

```bash
cd /mnt/d/Profile/Users/Tushar/Documents/GIT/LibKa0s
git worktree add "../#Worktrees/LibKa0s-tradecraft" -b feat/2026-12-04-tradecraft-libs master
```

### Task 0a: ForeverDB minor 5 (Full-aware lookups, vendor stock)

**Files:**
- Modify: `LibKa0s/ForeverDB.lua` (MINOR 4→5)
- Modify: `testkit/mock_foreverdb.lua` (Full fixture rows for drop/vend/odrop/skin, a `vendx` stock row; bump `Kit.VERSION`, re-vendor `tests/_kit/`)
- Create: `docs/api/ForeverDB/version-5-docs.md`, `members-5.json` (via `tools/gen-api-members.lua`)
- Modify: `tests/test_foreverdb_lookups.lua`, `CHANGELOG.md` (Unreleased), `docs/api/CONSUMERS.md` if it lists consumers

**Interfaces:**
- Produces:
  - `ItemSources(id)` → `{creatures, objects, items, vendors, worldMinLevel, origin="full"|"base"}`. When `FullStatus()=="loaded"`, the drop/odrop/idrop/vend rows come from Full and are uncapped. Otherwise base, as today.
  - `vendors` entries become `{id=npcID, limited=bool, stock=n|nil, price=copper|nil}`. **This is a shape change**: check ItemSearch's use. Keep the `vendors[i]` integer form if any consumer indexes it, and add `vendorInfo` alongside instead. The builder picks whichever keeps current consumers green and records the choice.
  - `VendorPrice(item)` and `SkinnedFrom(item)` read Full the same way.
  - `Status().sources` = `"full"|"base"`.

- [ ] Step 1: write failing tests in `tests/test_foreverdb_lookups.lua`:
  - "ItemSources prefers Full rows when Full loaded": the fixture's Full drop row has 3 creatures against base's 1, so expect 3, with `origin=="full"`.
  - "ItemSources falls back to base when Full not loaded": `origin=="base"`.
  - "vendor limited flag from vendx stock": `limited==true`, `stock==5`.
  - "SkinnedFrom reads Full".
- [ ] Step 2: run `lua tests/run.lua`. Expect FAIL on the new cases.
- [ ] Step 3: implement via the existing `fullRow` helper. Bump MINOR to 5. Update the mock and kit version, and re-vendor `tests/_kit/`.
- [ ] Step 4: run the green gate. Expect PASS, and luacheck 0/0.
- [ ] Step 5: write the version-5 docs and members JSON, and the CHANGELOG Unreleased entry.
- [ ] Step 6: commit `feat(ForeverDB): minor 5, Full-aware lookups and vendor stock (TradeCraft)`.

### Task 0b: LibKa0s-Recipes-1.0

**Files:**
- Create: `LibKa0s/Recipes.lua` (major `LibKa0s-Recipes-1.0`, MINOR 1: lazy accessor API)
- Create: `LibKa0s/RecipesForever.lua` (generated data, its own `DATA_MINOR`)
- Create: `LibKa0s/GatherNodes.lua` (from ItemSearch `core/GatherNodes.lua`, its own minor)
- Modify: `LibKa0s/LibKa0s.xml`, `tests/majors.lua`, `tests/run.lua`, `docs/releasing.md` (minor list)
- Create: `tools/seeds/recipes.py`, `tools/seeds/test_recipes.py`, moved from ItemSearch and adapted to emit LibKa0s's file and `madeMin`/`madeMax` (SpellEffect effect 24 `EffectBasePoints` + `EffectDieSides`)
- Create: `docs/seed-research/<date>-forever-recipes/` (fresh freeze on the current `wowf` build) and a `docs/validate-seeds.md` section "The recipe table" (flavor `forever-recipes`)
- Create: `testkit/mock_recipes.lua` (invented fixture) plus a kit bump and re-vendor
- Create: `docs/api/Recipes/version-1-docs.md`, `members-1.json`
- Test: `tests/test_recipes.lua`

**Interfaces (Produces):**

```
local R = LibStub("LibKa0s-Recipes-1.0")
R.Build()          -> string|nil        -- wowf build of the data; nil when no table registered (off WoW Forever)
R.Get(spell)       -> rec|nil           -- { skillLine, skillLines?, min, yellow, gray, made?, madeMin?, madeMax?, name?, taught?, taughtBy?, reagents={[item]=count} }
R.ByReagent(item)  -> {spell,...}       -- empty table when none (shared, read-only)
R.ByMade(item)     -> {spell,...}       -- recipes whose made == item
R.GatherNode(name) -> {prof=, skill=}|nil
R.Count()          -> integer           -- number of recipes
```

All are built lazily on the first call, then the builder is let go (ItemSearch's pattern).

- [ ] Step 1: failing tests in `tests/test_recipes.lua`, using the mock fixture:
  - "Get returns reagents and madeMin/madeMax";
  - "ByMade reverse index";
  - "ByReagent";
  - "GatherNode by name";
  - "lazy: nothing built before first call";
  - "Enchanting recipe with no made is absent from ByMade".
- [ ] Step 2: run. Expect FAIL.
- [ ] Step 3: move the generator. Freeze the current `wowf` build into the bundle. Generate `RecipesForever.lua`. Implement `Recipes.lua`. Add the files to `LibKa0s.xml` and the majors list.
- [ ] Step 4: `python3 tools/seeds/test_recipes.py` (generator drift gate), then the green gate. Expect PASS.
- [ ] Step 5: docs/api, validate-seeds section, CHANGELOG, `docs/releasing.md` minor list, CLAUDE.md module inventory.
- [ ] Step 6: commit `feat(Recipes): LibKa0s-Recipes-1.0, recipe table and gather nodes moved from Item Search`. Push the branch.

### Task 0c: Standards text and roster row

**Files:** `WowAddonStandards/standards/ADDONS.md` (roster row from Global Constraints), `standards/standards/clients.md` §11 and `standards/standards/library-stack.md` (adapter reads Full when loaded; Recipes module listed), `standards/CHANGELOG.md` and a standard version bump, following that repo's CLAUDE.md ripple rules. Branch `feat/2026-12-04-add-tradecraft`.

- [ ] Step 1: make the edits, following WowAddonStandards' CLAUDE.md (version bump, changelog, context pack regeneration if it requires one).
- [ ] Step 2: run that repo's checks (its scripts/), if any.
- [ ] Step 3: commit and push the branch.

---

## M1: Scaffold

### Task 1: Scaffold TradeCraft and create the repo

- [x] Step 1: confirm `GIT/Craftmaster` is empty, then `rmdir` it (the owner asked for the new folder `GIT/TradeCraft/`, which must not exist yet).
- [x] Step 2: run `/dev-copilot:wow-new-addon TradeCraft "Recipe mats, sources and a mats bar for WoW Forever's Professions window"`. Answer client **Forever**. Use the slash, names and roster row from Global Constraints. LibKa0s is vendored from the M0 worktree head, and the CLAUDE.md provenance line names that commit plus "(pre-release, re-vendor from tag before v0.1.0)". Icons declared: `close, copy, clear` plus whatever the tree and bar need.
- [x] Step 3: verify the gate: `KA0S_KIT_CLIENT=forever lua tests/run.lua` and `luacheck .`. Expect green.
- [x] Step 4: commit the spec and this plan into `docs/superpowers/specs/` and `docs/superpowers/plans/`.
- [x] Step 5: `gh repo create tusharsaxena/TradeCraft --public --source . --push`. Then branch `feat/2026-12-04-v0.1.0` for all further work.
- [x] Step 6: file the issues:
  - TradeCraft: bank and alt counts.
  - ItemSearch: adopt LibKa0s-Recipes-1.0.

  Use labels `state:triaged` and `severity:low|medium`, following the dev-copilot issue conventions.

## M2: Data core

**Files:**
- Create: `core/RecipesSetup.lua`
  - `NS.Recipes`: the library or a stub answering every member with empty data.
    The stub matches the library's empty answers exactly: `Build` → nil, `Count` → 0, `Get` and `GatherNode` → nil, `ByReagent` and `ByMade` → an empty list.
  - The ForeverDB setup and its stub come from the scaffold. Its stub must also answer `ItemSources` → nil, `FullStatus` → "missing", `LoadFull` → false,"missing", `Spots` → nil.
- Create: `modules/Counts.lua`, `modules/Known.lua`, `modules/RecipeFacts.lua`, `modules/Craftability.lua`, `modules/Classify.lua`
- Create: `defaults/MatCategories_Forever.lua` (generated), `tools/seeds/matcats.py`, `tools/seeds/test_matcats.py`, `docs/validate-seeds.md`, `docs/seed-research/<date>-forever-matcats/`
- Modify: `core/Bus.lua` (messages below), TOC load order
- Test: `tests/test_counts.lua`, `test_known.lua`, `test_recipe_facts.lua`, `test_craftability.lua`, `test_classify.lua`, `test_matcats.lua`

**Interfaces (Produces):**

```
Bus: NS.Bus.BAGS_CHANGED, KNOWN_CHANGED, RECIPE_SELECTED(recipeID), TRACK_CHANGED, SHOP_CHANGED, FDB_LOADED

NS.Counts:Have(itemID) -> integer          -- bags only, secret-guarded, 0 on nil
NS.Counts:Generation() -> integer          -- bumps once per debounced BAG_UPDATE_DELAYED (0.2 s)

NS.Known:Refresh()                         -- on TRADE_SKILL_LIST_UPDATE / DATA_SOURCE_CHANGED; skips linked/guild views
NS.Known:IsKnown(spellID) -> bool          -- db.char.known[parentSkillLineID][spellID] = true
NS.Known:Professions() -> {parentSkillLineID,...}

NS.RecipeFacts:Get(recipeID) -> { reagents={{item=,count=},...}, made=, madeMin=, madeMax=, skillLine=, name= } | nil
                                -- live GetRecipeSchematic Basic slots win for the open profession, else NS.Recipes.Get
NS.RecipeFacts:MakersOf(itemID) -> {spellID,...}   -- NS.Recipes.ByMade

NS.Craft:Evaluate(recipeID) -> { state="full"|"partial"|"sub"|"none", now=int, extra=int, satisfied=int, total=int }
                                -- memo keyed by (recipeID, NS.Counts:Generation())
NS.Craft:Simulate(recipeID, pool, depth, seen) -> crafts:int  -- internal; pool = {[item]=count}, mutates

NS.Classify:Primary(itemID) -> kind, sub   -- kind "vendor"|"crafted"|"gathered"|"unknown"; sub "herb"|"mining"|"skinning"|"fishing"|"drop"|"container"|nil
NS.Classify:Sources(itemID) -> { {kind=, id=, name=, chance=, price=, limited=, stock=, zone=}, ... } | nil (nil = ForeverDB unavailable)
NS.Classify:Category(itemID) -> catKey      -- one of the 14 Global Constraints keys; seed first, item class fallback, "Other"
```

**Algorithm (Craft:Evaluate / Simulate).** This is the one the tests don't fully determine:

```
now = min over slots of floor(have/count)                      -- bags only
satisfied = #slots with have>=count ; total = #slots
if now>=1 -> state "full", extra = 0 (still compute extra for tooltip? no: keep 0)
else
  pool = copy of have for every item reachable within depth 4
  crafts = 0
  while crafts < 99 and craftOnce(recipe, pool, depth=0, seen={recipe}) do crafts += 1 end
  craftOnce(r, pool, d, seen): for each reagent slot: while pool[item] < count:
        if d >= 4 then return false end
        pick the first known maker m of item not in seen (MakersOf ∩ Known)
        if none return false
        if not craftOnce(m, pool, d+1, seen ∪ {m}) return false
        pool[item] += madeMin(m)
     then subtract every slot's count from pool; return true
  (work on a scratch copy per attempt so a failed attempt doesn't leak consumption)
  state = crafts>0 and "sub" or (any have>0 and "partial" or "none"); extra = crafts
```

- [x] Step 1: failing tests:
  - `test_craftability.lua`: "full ×N"; "partial counts satisfied slots"; "sub +N via known sub-recipe"; "unknown sub-recipe does not count"; "shared reagent not double-counted" (two sub-recipes each need 1 of a held 1 → extra 0 not 1); "uses madeMin"; "cycle terminates"; "depth cap 4"; "memo invalidates on generation bump".
  - `test_counts.lua`: "debounce: 10 BAG_UPDATE_DELAYED in 0.1s → one generation bump"; "secret value → 0".
  - `test_known.lua`: "linked view skipped"; "keyed by parent skill line".
  - `test_recipe_facts.lua`: "live schematic wins"; "falls back to library".
  - `test_classify.lua`: "unlimited vendor beats crafted"; "limited vendor does not win"; "crafted"; "herb node via GatherNode"; "skinning"; "mob drop"; "fishing via category seed"; plus one case per mock_foreverdb preset (missing/loadfails/reshaped → item-class fallback, `Sources` nil).
  - `test_matcats.lua`: "Small Egg → Egg"; "fish → Fish"; "Mild Spices → Spice"; "unknown → Other".
- [x] Step 2: run. Expect FAIL.
- [x] Step 3: implement each module to its signature. `matcats.py` reads ItemSparse class 7 from the frozen `wowf` extract and applies `tools/seeds/matcats_rulings.json` (hand rulings for Fish / Egg / Spice / Parts).
- [x] Step 4: run the gate plus `python3 tools/seeds/test_matcats.py`. Expect PASS.
- [x] Step 5: commit `feat: data core (counts, known recipes, craftability, classification, mat categories)`.

**M2 decisions (builder's calls, recorded here).**

- Debounce: a trailing 0.2 s window. The first `BAG_UPDATE_DELAYED` arms one AceTimer, later ones in the window are absorbed, and the timer bumps the generation inside a `bags` perf bracket. The stand-up also starts a new generation, because the bags may have changed while the addon was down.
- `NS.Known` is keyed by `GetChildProfessionInfo().parentProfessionID`, else `GetBaseProfessionInfo().professionID`. Each refresh replaces that profession's set whole. `Known:Version()` bumps on change, and `Known:Touch()` is the hook for direct writes. Neither is in the interface block; both are internal.
- `NS.RecipeFacts` tries the live schematic only while `IsTradeSkillReady()`. A secret count, or no Basic slot, falls back to the library. Answers are cached until `KNOWN_CHANGED`, and `RF:Invalidate()` is internal. The schematic's field names go to `NS.Probe.Note`.
- `NS.Craft` memo key: (recipe, bag generation, `Known:Version()`), so learning a recipe re-evaluates too. `makeOne` tries each known maker in `ByMade` order until one succeeds (the plan said "the first"). That is a superset: a maker that cannot be made no longer blocks the next one. Each slot is consumed as soon as it is satisfied, so a later slot's sub-craft cannot eat an earlier slot's reagents. Partial needs at least one slot with have > 0.
- `NS.Classify` never loads ForeverDB. It reads the lookups only while `ForeverDB.IsLoaded()` and `Available()` both hold. It loads only through the new `Classify:LoadSources()` (refused in combat), which M4 and M5 call where the player asked for sources. `Sources` is nil both when ForeverDB is unavailable and when it is not loaded yet. The no-ForeverDB badge falls back through the category: Herb → herb; Ore and Stone → mining; Leather → skinning; Fish → fishing. `zone` is left nil for M5 to fill from `Spots`, and nameless objects are dropped.
- Mat categories: `MAT_CATEGORIES` (412 ids) plus `MAT_SUBCLASS` (the subclass fallback, applied through `GetItemInfoInstant`). Both come from `matcats.py`, which runs rules in order: `items` > `skip` > `names` (subclass + regex) > `subclass`. Items that come out Other are not written. The file sits at 441 lines.
- Bus: the four messages that have no sender yet (`RECIPE_SELECTED`, `TRACK_CHANGED`, `SHOP_CHANGED`, `FDB_LOADED`) are declared now, with their payloads documented.
- Kit gap: the kit's AceDB fake has no `char`, so `tests/datacore_env.lua` seeds `NS.db.char` itself. Worth a kit follow-up in LibKa0s.

**M2 review fixes (623dd7b), recorded here.**

- Blocker fixed: a 1:1 recipe cycle (the transmute pairs 17563/17564 and 17565/17566) looped forever when some of the item was held. `NS.Craft` now refuses to consume or make an item already being made on the current path, and gives each simulation a step budget (`Craft.MAX_STEPS` = 5000 multiplied passes). Once the budget runs out, every further attempt fails, so the answer is the best count found so far.
- The simulation is batched. N crafts run as one multiplied pass. A short reagent is made in ceil(short / madeMin) batches. One maker makes the whole shortfall if it can; otherwise each maker is bisected for its share in `ByMade` order. N is found by bisection over 1..99 (try 99, then 1, then halve the gap). On the real table, with everything known and 5,000 of each raw mat, evaluating every recipe dropped from 5.5 s to about 125 ms. `test_craftability` "the real recipe table evaluates every recipe within budget" holds it under 1.5 s.
- `NS.RecipeFacts` gains `Version()`, which bumps on every invalidation. It is part of `NS.Craft`'s memo key. The cache is invalidated when the list turns ready or the data source changes, so the live schematic replaces a library answer cached while no profession was open. The Known debounced pass drives this, because the addon object holds one handler per event. A live yield below 1 is clamped to 1, and schematic field names are noted once per session.
- `NS.Known` refreshes on a trailing 0.2 s debounce inside a new `known` perf bucket, as Counts does.
- Compat has `PlainBool` for the ready, linked, guild and learned flags.
- Classify's category fallback also covers the ForeverDB path.
- The probe lists every data-core read, plus `GetProfessions`.
- Skipped: pruning a dropped profession (review minor). The read it needs, `GetProfessions` plus `GetProfessionInfo` skillLine, is unverified on WoW Forever. The skill list carries each profession twice, and First Aid exists, so a wrong read would wipe valid known sets. That under-counts silently, which goes against the plan's conservative defaults. It is recorded as a Known Limitation, and `GetProfessions` is now a probe fact; M8 decides once the probe has read it.
- Skipped: a `NEW_RECIPE_LEARNED` refresh (review minor, optional part). The event is unverified on WoW Forever, registering an unknown event raises, and the open window's `TRADE_SKILL_LIST_UPDATE` already covers a recipe learned while it is open.
- Debounce delay: 0.2 s (review 2), not 0.5 s (review 1), to match Counts and the design's "about 0.2 s".

## M3: Recipe-list pips and Have mats filter

**Files:** Create `modules/RecipeList.lua`. Test `tests/test_recipe_list.lua` (kit frame mocks for ScrollBox / elementData).

**Interfaces:**
- Consumes: `NS.Craft:Evaluate`, `NS.Bus.BAGS_CHANGED`.
- Produces: `NS.RecipeList:Attach()` (via `EventUtil.ContinueOnAddOnLoaded("Blizzard_Professions")`), `:Repaint()`, `:SetFilter(on:boolean)`, `:IsFilterOn()`.
- Pip colours (bg/fg): full `#1f4d23/#9ff0a6` text `×N`; partial `#4d3a0d/#ffd36a` text `s/t`; sub `#13314d/#9fd0ff` text `+N`; none hidden. Anchored LEFT of `row.Label`. State lives in a weak-keyed table.

- [x] Step 1: failing tests:
  - "pip text per state";
  - "header rows (no recipeInfo) untouched";
  - "no field written to row";
  - "linked view untouched";
  - "repaint on BAGS_CHANGED";
  - "filter dims rows with no pip (default mode)";
  - "disabled → callback no-ops (latch)".
- [x] Step 2: run. Expect FAIL.
- [x] Step 3: implement. The filter chip is our own Button anchored beside `RecipeList.FilterDropdown` (or the search box if that's missing). Dim mode sets the row's alpha through our own overlay texture, not by writing to the row.
- [x] Step 4: gate. Expect PASS.
- [x] Step 5: commit `feat: recipe-list mats pips and Have mats filter`.

**M3 decisions (builder's calls, recorded here).**

- Attach: `RecipeList:Attach()` runs on every stand-up and hands its hook to `EventUtil.ContinueOnAddOnLoaded` once. The client reads (`ProfessionsFrame…RecipeList`, `ScrollUtil.AddInitializedFrameCallback`, `EventUtil`) sit in `NS.Compat` (`RecipeListFrame`, `AddRowInitializer`, `ContinueOnAddOnLoaded`). A missing piece leaves the list bare, with a `[List]` debug line. The list's `OnShow` is a `HookScript` (non-writing) that restarts the filter's pass.
- Pips (carry-over 2): evaluated only in the ScrollBox's init callback and on `ForEachFrame` repaints, so only rows on screen are evaluated, and `NS.Craft`'s memo absorbs repeats. Repaints run on `BAGS_CHANGED`, `KNOWN_CHANGED`, a `list.*` change (row `onChange`), a profile switch (`reloadProfile`) and the stand-up. Each is one `rows` perf bracket.
- Placement (carry-over 3): the pip's RIGHT sits at the Label's LEFT minus 3 px, height 14, so nothing is drawn on the right edge where SkillUpForever puts its text. The dim is our own texture running from the row's left edge to the Label's right end, so the right edge (SkillUpForever's numbers, Blizzard's skill-up mark) stays undimmed and the row's alpha is never touched. Each row's decoration (holder frame at the row's level + `LAYERS.LEVEL.OVERLAY`, pip, fill, text, dim) is kept in a weak-keyed table. Our frames are parented to the row, and no field is written to it. The offsets are in `C.RECIPE_LIST`, and smoke ROWS-1/ROWS-4 check the fit on Forever.
- Colors: the plan's hex pairs became skin owner tokens: `tc.pipFull`/`tc.pipFullBg`, `tc.pipPartial`/`tc.pipPartialBg`, `tc.pipSub`/`tc.pipSubBg`, plus `tc.dim` following `cover.dim`. The fg tokens follow `sem.good`/`sem.statusWarn`/`sem.info`, and the fills follow `card.bg`, so every skin draws them in its own palette. The scaffold's "pip colors with class-color companions" deferred rows are dropped: no color row is stored (schema.md *Deferred rows*). The pip texts are locale keys `×%d`, `%d/%d`, `+%d`.
- Have mats filter state: session only (`NS.State.listFilter`), with no schema row, because it is a view toggle on Blizzard's list as its own filters are. It is off at login and forced off by the stand-down. `SetFilter` refuses (stays off) while stood down.
- Hide mode: `list.filterMode = "hide"` dims too, so nothing reaches into the list's data provider until `/tc probe` (new fact `RecipeList.ScrollBox.GetDataProvider`) and the owner's smoke run confirm a safe path. The setting's tooltip now says so. This follows the plan's conservative default.
- The full pass (carry-over 2): the chip's count (`Have mats (N)`, learned recipes with a pip) comes from a pass over `GetAllRecipeIDs` filtered by `GetRecipeInfo().learned`. It runs as AceTimer slices of at most `C.RECIPE_LIST.SLICE_MS` = 2 ms (`debugprofilestop`), each a `filter` perf bracket, and starts 0.25 s after its trigger (past the data core's 0.2 s debounces). Triggers are the filter turning on, the list shown, `TRADE_SKILL_DATA_SOURCE_CHANGED`, `BAGS_CHANGED` and `KNOWN_CHANGED`. Each trigger cancels the running pass, so passes never stack. The dim itself needs no pass, because rows are dimmed as they paint. The pass also warms the memo.
- Chip: our own Button parented to the RecipeList, LEFT at the `FilterDropdown`'s RIGHT + 4 (`FilterButton`, then `SearchBox`, as fallbacks; with none, above the list's top-right). It is painted with `S.Button`, and its label uses `S.StateButtonLabel` (accent while on). The tooltip goes through LibKa0s-Tooltip-1.0 `ShowLines(…, "chrome")` / `HideFor`. The chip hides on a linked view and while stood down.
- Diagnostics: `integrations` gains `recipe list: attached= filter= passCount=`. The probe gains `ScrollUtil.AddInitializedFrameCallback`, `EventUtil.ContinueOnAddOnLoaded`, `RecipeList.FilterDropdown` and `RecipeList.ScrollBox.GetDataProvider`.
- Tests: the kit has no ScrollBox mock, so `tests/test_recipe_list.lua` builds a fake Professions window with a recorded `GetPoint` (the kit's frames answer GetPoint with themselves). `tests/datacore_env.lua` passes `opts.mock` through. Review Focus 4's "linked view untouched" is in it and checks three things: no pip, no evaluation, no known-cache write.

**M3 review fixes (9cff245), recorded here.**

- Major fixed (both reviews): the chip is repainted on every `TRADE_SKILL_DATA_SOURCE_CHANGED`, filter on or off, so it hides when the open window switches to a linked or guild view and comes back on your own. `SetFilter(true)` is refused (returns false, state unchanged) on a linked or guild view.
- Major fixed (review 2; minor in review 1): the filter's work runs only while the list is shown. `passWanted` and the row half of `Repaint` check `list:IsVisible()` (pcall-guarded); the chip is still repainted. The list's `OnShow` repaints the rows and restarts the pass.
- Found while citing the source (review 2's citation minor): Retail's live `ScrollUtil.AddInitializedFrameCallback` calls back `(owner, frame, elementData)` (wow-ui-source@7e99107 `ScrollUtil.lua:26-28`), not `(frame, elementData)` as M3 assumed, so on that shape no pip would ever have painted. `onRowInit` drops a leading owner (`RL`) and reads both shapes; the fake now calls the live shape by default and one case calls the older one.
- Chip placement (review 2's citation minor, acting on its "change the anchors" branch): the Filter dropdown sits 8 px in from the list's right edge and the SchematicForm starts 2 px past it, so a chip right of the dropdown hung about 80 px over the recipe details, and the search box fills the space to its left. The chip now sits ABOVE the dropdown, right edges aligned (`C.RECIPE_LIST.CHIP_RISE` = 13). The `SearchBox` fallback is gone; with no dropdown the chip sits above the list's top-right.
- Not changed, for the owner: on Retail's layout the space left of the row's Label is the `SkillUps` difficulty icon (`Blizzard_ProfessionsRecipeList.xml:140,178`), so the pip may cover it. Moving it (say, right of Blizzard's `Count`) would contradict this milestone's "Anchored LEFT of row.Label" and push it toward SkillUpForever's right edge (carry-over 3). Smoke row ROWS-1 now asks what WoW Forever draws there; the owner rules from that.
- Unlearned recipes (review 1): a recipe `GetRecipeInfo().learned` reports false paints as "none" (no pip, dimmed under the filter), the rule the chip's count already used, so the dim and the count agree. Chosen over counting unlearned recipes, because a pip on a recipe you cannot craft would mislead.
- Not-ready list (review 1): the pass checks `Compat.TradeSkillReady()` before it reads `GetAllRecipeIDs`, and waits `PASS_DELAY` again up to `C.RECIPE_LIST.READY_TRIES` = 8 times, the chip reading plain "Have mats" meanwhile. Skipped, the optional part: restarting the pass on every `TRADE_SKILL_LIST_UPDATE`. That event fires after every craft, and the craft's own `BAGS_CHANGED` already restarts the pass.
- Pass lifetime (review 1): the stand-down calls `cancelPass()`, and every pass carries a generation (bumped by `cancelPass`, handed to `step` through `ScheduleTimer`), so a stale timer returns at once even if a later stand-down cancels timers selectively.
- Failed hook (review 1): `requested` goes back to false when `Hook` fails, and `OnRecipeListSource` calls `Attach`, so the next stand-up or the next profession opened tries again.
- Wording (review 2): the init callback is registered under `RL` as owner and could be removed; module header, `Compat.AddRowInitializer`, ARCHITECTURE Taint Notes and data-flow now say it stays registered by choice and is latch-gated.
- `list.pips` off with the filter off (review 2): `paintRow` returns before `NS.Craft:Evaluate`, holder hidden.
- Style (review 2): the filter-off branch of `SetFilter` is a multi-line block through a `stopPass()` helper.
- History (review 2): commit 9a26343 was not green on its own (a British spelling in a test line, fixed by 779acb7), and the M3 failing suite landed with the implementation in one commit. Neither is rewritten (the branch history stands until the owner says otherwise). For this fix the new cases were run red against 26f2468's module (12 recipe-list cases failed) before landing green with the code in one commit, because every commit must pass the gate.
- Plan (both reviews): the M8 Recipe list bullet no longer lists pip color rows, pointing at the M3 decision; the owner can overrule it, and schema.md then gets the rows back.
- The fix adds no user-facing string, so `locales/enUS.lua` is unchanged.

## M4: Reagent source badges

**Files:** Create `modules/ReagentBadges.lua`. Test `tests/test_reagent_badges.lua`.

**Interfaces:**
- Consumes: `NS.Classify:Primary`, `NS.Classify:Sources`, `NS.RecipeFacts:Get`.
- Produces: `NS.ReagentBadges:Attach()` (hooks `SchematicForm:Init` plus `AllocationsModified`), `:Refresh(recipeID)`.
- Badge text: `Gathered · <Sub>` (Herb, Mining, Skinning, Fishing, Mob drop, Container), `Vendor · <price>`, `Crafted`.
- Detail line: best source (nearest vendor name and zone; top drop with chance; node name).
- Colors: Gathered `#6fd37a`, Vendor `#f2c14e`, Crafted `#7fbfff`.
- First use triggers the base ForeverDB load (the window is open, so this is an allowed "first use", never in combat). It defers to `PLAYER_REGEN_ENABLED` if needed.
- Also adds the "Mats tree ▸" and "+ Shopping list" buttons, which consume M5/M7 via Bus messages `TREE_OPEN(recipeID)` and `SHOP_ADD(recipeID, qty)` (add both to `core/Bus.lua`).

- [x] Step 1: failing tests:
  - "badge per kind";
  - "pool enumerate guarded by pcall";
  - "re-anchors below Auctionator frame when present";
  - "no load in combat; deferred".
- [x] Steps 2–4: run (FAIL), implement, gate (PASS).
- [x] Step 5: commit `feat: reagent source badges`.

**M4 decisions (builder's calls, recorded here).**

- Tests: `tests/test_reagent_badges.lua` (19 cases at e44cacf by the generated inventory; 26 after the review fix) builds a fake SchematicForm in Retail's shape (wow-ui-source@7e99107) and a wrapping `hooksecurefunc` (the kit's is a no-op). Beyond the four named cases it holds: attaching once through `EventUtil`, the badge's anchor inside its slot, Basic slots only, the detail line, the buttons' messages, `AllocationsModified` in both call shapes, no field written to a Blizzard frame, each `mock_foreverdb` preset falling back (Review Focus 5's badge half), a hover never loading ForeverDB (carry-over 4), the latch, the failed-hook retry, the `badges` bracket and the probe's slot fields. The named cases ran red (21 failing with the bus and perf cases) before the module existed; they landed green with it in one commit, since every commit passes the gate.
- Hooks (carry-over 3): `hooksecurefunc(SchematicForm, "Init", ...)` and `SchematicForm:RegisterCallback(ProfessionsRecipeSchematicFormMixin.Event.AllocationsModified, fn, NS.ReagentBadges)`. That is the form's own CallbackRegistry, the path Auctionator uses and the design names. It adds an entry to the registry's tables, not a field on the frame. A `hooksecurefunc` on `TriggerEvent` was the alternative and was rejected: it would run on every event the form fires. Both stay registered by choice and no-op while stood down. Init is read as `(form, recipeInfo)`, and the callback as `(owner, ...)` or `(...)`. The recipe always comes from the form's `GetRecipeInfo` when the arguments do not name it (carry-over 5).
- Placement (carry-over 3): each badge is our own frame parented to its slot, BOTTOMLEFT on the slot's `Name` BOTTOMLEFT, 6 px down. That spans the slot's bottom 1..13 px, inside the 180 x 50 slot and overlapping the bottom 6 px of Name's box (corrected at the review fix), so no badge can reach Auctionator's frame (under the Reagents block) or ItemTree's header button. The two buttons are our own, parented to the form. They sit TOPLEFT on the BOTTOMLEFT of Auctionator's frame while it shows, else of `OptionalReagents` while it shows, else of `Reagents`. They are re-anchored on every refresh and again on the next frame, because Auctionator builds its frame in its own Init hook, which may run after ours. Offsets are in `C.BADGES`.
- Detail line: shown as the badge's tooltip (LibKa0s-Tooltip-1.0, "chrome"), not as visible text. The slot has no room for a second line. Vendor: unlimited vendors only (any vendor if none is unlimited), the one with a spot on the player's map first (`Spots` + `C_Map.GetBestMapForUnit`), then the cheapest; the zone is the player's map, else the vendor's lowest map id, named by `C_Map.GetMapInfo`. The badge's price is that vendor's. Gathered: the top source of the subtype's kind (object for herb and mining, drop, skinning, container) with its chance (the library's 0..1 scale, shown as a percent); fishing reads "Caught by fishing". Crafted: the first maker in `ByMade` order, by name. With no sources it reads "Source needs ForeverDB".
- Unknown items (nothing places them) carry no badge. Money is formatted by the module as "1g 2s 3c" through locale keys. A `|T|t` chevron replaces "▸", which is outside the glyph-safe set.
- ForeverDB (carry-over 4): the first refresh with a recipe calls `Classify:LoadSources()`, once a session. That is the player selecting a recipe with the window open, an explicit action. In combat the call is not made and is marked pending. `PLAYER_REGEN_ENABLED` (a new `NS.FEATURE_EVENTS` row) makes it and repaints, but only if the recipe details are still visible; otherwise the next selection does it. The stand-up repaints only while the form is visible, so `/tc enable` with the window closed loads nothing. The detail line reads `Classify:Sources`, which never loads.
- Colors (carry-over 2): `tc.badgeGathered` #6fd37a → `sem.good`, `tc.badgeVendor` #f2c14e → `sem.statusWarn`, `tc.badgeCrafted` #7fbfff → `sem.info`. They are skin owner tokens, so there is no settings row and no badge on/off row (the plan names none).
- Bus: `TREE_OPEN(recipeID)` and `SHOP_ADD(recipeID, qty)` were added. The button sends qty 1, and nothing receives either until M5 and M7. `RECIPE_SELECTED` keeps waiting for its sender at M5, because the Init hook here does not send it, to keep M4 to its interface.
- Probe (carry-over 5): ten new presence facts (the form, `Reagents`, `reagentSlotPool`, `Init`, `RegisterCallback`, the event, `hooksecurefunc`, Auctionator's frame, `C_Map.GetBestMapForUnit`, `C_Map.GetMapInfo`). Also a `Reagent slot fields` line that the first painted slot fills (`Name`, `Button`, `GetReagentSlotSchematic` by type), since a slot's fields are not globals. Diagnostics `integrations` gains `reagent badges: attached= recipe= loadPending=`.
- Perf: a `badges` bucket, one bracket per refresh.
- Linked and guild views get badges too. Classifying an item writes nothing, unlike the pips' known-recipe cache.
- Smoke: BADGES-1..5. Kit note: kit frames answer any unknown key with a function, so the probe case reads `Button=` loosely.

**M4 review fixes (both reviews green, no blocker or major; every minor fixed except where noted).**

- Coalescing (review 1): `AllocationsModified` only re-anchors the buttons while the form's recipe is the one painted (badges depend on the item and ForeverDB, not on allocations); a changed recipe queues one repaint on the next frame, however many callbacks arrive. The test case "AllocationsModified repaints" now changes the form's recipe before firing, since a same-recipe callback no longer repaints. Skipped, the optional part: a per-item memo of (kind, sub, text). With the same-recipe short cut a repaint runs only on Init or a recipe change, and a memo would need its own invalidation on every ForeverDB state change.
- Error guard (review 1): both hook bodies, the coalesced repaint and the `FDB_LOADED` / regen repaint run under pcall; a failure goes to `NS.Debug("Badges", ...)`.
- Staleness (review 1): `NS.SkinPaint(RB, recolor)` recolors every badge on a skin switch (colors only, no ForeverDB read), and a bus listener on `NS.MSG.FDB_LOADED` repaints the recipe on screen while the form is visible.
- Rare drops (review 1): a chance under 0.05% reads `<0.1%` (ForeverDB's step is 0.01%).
- Nearest vendor (review 1): implemented rather than reworded. `Compat.PlayerMapPosition` reads `C_Map.GetPlayerMapPosition`, and among the vendors with a spot on the player's map the one whose nearest spot is closest wins; with no position they tie and the cheapest wins; off-map vendors come after, cheapest first.
- Duplication (review 1 nit): `NS.PerfBracket(key, fn)` in `core/PerfSetup.lua`, built over load-time upvalues (performance-§2), replaces the copies in RecipeList and ReagentBadges; the buttons pass `NS.Skin.Button` to `NS.SkinPaint` directly.
- Geometry (review 2): the text was wrong, not the layout. The badge spans the slot's bottom 1..13 px and overlaps the bottom 6 px of Name's box; making it fit under Name would leave it 7 px high, too small for its font. The comment in `C.BADGES`, the module header, ARCHITECTURE Known Limitations and this plan now say so, and smoke row BADGES-1 checks a two-line and a three-line reagent name.
- Forbidden frames (review 2): `Compat.Field` (a pcall'd field read) and `Compat.Forbidden`; `Compat.SchematicForm()` answers nil for a forbidden form, a forbidden slot is skipped, and every field read off the form or a slot goes through `Field`.
- Hover test (review 2): the case now hovers out of combat with ForeverDB unloaded and asserts no load, then that the next selection loads once.
- **For the lead to ratify (reviews 1 and 2 agree):** the `AllocationsModified` hook is `form:RegisterCallback` on the form's own CallbackRegistry, not a `hooksecurefunc`, which departs from carry-over 3's wording. Kept, because the plan's interface names an AllocationsModified hook, Auctionator takes the same path, and the `hooksecurefunc` alternative on `TriggerEvent` would run on every event the form fires. Review 1's fallback (drop the callback and rely on Init plus the next-frame re-anchor) is not taken, but the callback now does very little, so dropping it later is a one-line change. Evidence the client isolates callbacks: the new probe fact `secureexecuterange`, and smoke row BADGES-4 (change an allocation, craft, no `ADDON_ACTION_BLOCKED`, no taint log). ARCHITECTURE Taint Notes and forever-quirks.md record that isolation rests on the client's registry.
- **Lead ruling (recorded at the start of M5):** keep `Compat.OnAllocationsModified` on the form's own CallbackRegistry (`form:RegisterCallback`), as Blizzard's source and Auctionator do. The route is ratified; carry-over 3's `hooksecurefunc` wording does not bind this callback. BADGES-4 still records the client's isolation.
- Conflict between the reviews: none in substance. Review 1 offered dropping the callback; review 2 asked to keep it and probe it. Probing it was chosen, as above.
- History (review 2): again the failing cases and the fix landed in one commit, because every commit passes the gate. The seven new cases were run red against 72e8f10's module (7 failing) before the code changed. No history is rewritten.
- Counts: review 2 read the suite as 21 cases and the plan said 20; the generated inventory at 72e8f10 said 19 (16 `test()` calls plus 3 per-preset cases). It is now 26, 281 passing in all.

## M5: Mats tree

**Files:**
- Create `modules/TreeModel.lua`, `modules/TreeView.lua`, `modules/TreePanel.lua` (docked), `modules/TreeWindow.lua` (standalone, Show window, binding target `TradeCraftToggleTree`), `Bindings.xml` entry.
- Test `tests/test_tree_model.lua`, `tests/test_tree_view.lua`.

**Interfaces:**

```
NS.TreeModel:Build(root, qty) -> node      -- root = {recipeID=} or {itemID=}
  node = { key=, itemID=, recipeID=?, name=, icon=, have=, need=, kind=, sub=, known=bool, note=, children={node...}, cached=bool }
  -- crafted node: children = its recipe's reagents scaled by ceil(short/madeMin); depth cap 4; cycle guard
NS.TreeModel:Rollup(node) -> { gather={{itemID=,n=}...}, buy={{itemID=,n=,cost=}...}, craftNow=int, afterSub=int }
NS.TreeView:Create(parent) -> view; view:SetRoot(root, qty); view:Select(key); view:SetQty(n)
NS.TreePanel:Attach()      -- docks to ProfessionsFrame's right edge; collapse tab; follows RECIPE_SELECTED
NS.TreeWindow:Toggle(), :ShowItem(itemID)  -- standalone; launcher Show window; /tc tree [item]; Alt+click item link (HandleModifiedItemClick hook)
```

- **First open:** `NS.ForeverDB.LoadFull()` when `profile.tree.fullDB == "tree"`, out of combat. Retry on `PLAYER_REGEN_ENABLED`, then send `FDB_LOADED` and refresh.
- **Source list:** from `NS.Classify:Sources`. Rates from Era data carry "≈". Waypoint actions call `NS.Waypoint:To(source)` (M7).
- **Footer actions:** "Track ×N" sends `TRACK_ADD(recipeID, qty)`; "+ Shopping list" sends `SHOP_ADD`.

- [x] Step 1: failing tests:
  - "scaling by qty";
  - "crafted node expands via madeMin";
  - "satisfied child collapsed by default";
  - "cycle guard";
  - "depth cap";
  - "uncached item placeholder then refresh on ITEM_DATA_LOAD_RESULT";
  - "rollup gather/buy totals";
  - "no Full load in combat";
  - "missing preset shows needs-ForeverDB note";
  - "panel never writes to ProfessionsFrame".
- [x] Steps 2–4: run (FAIL), implement, gate (PASS).
- [x] Step 5: commit `feat: mats tree (docked panel and standalone window)`.

**M5 decisions (recorded at the end of M5).**

- Tests: `test_tree_model.lua` (9 cases) and `test_tree_view.lua` (the rest of Step 1's list plus the Review Focus cases "uncached item", "no Full load in combat" and "missing preset", per preset) were written first and run red (24 tree cases failing) before the modules existed. `test_disabled` 6 now skips EventRegistry callback rows (kind "callback", no target: not a game event; disabled 9 checks the stand-down unregisters it), and `test_test_mode` reads the sample's first tree row instead of the old placeholder text.
- Refactor first (945c351): carry-over 5's shared bracket already existed as `NS.PerfBracket`; every remaining hand copy now uses it, and the badges' money / chance formatting (`core/Format.lua`, later also `SubLabel`) and vendor ranking (`Classify:RankVendors` / `BestVendor`) moved out so the tree reuses them.
- Model: `qty` counts crafts of a recipe root (items for an item root), clamped 1..99. A crafted child expands through the first known maker in ByMade order, else the first maker, noted "not learned" (the design lists unknown sub-recipes). It makes ceil(short / madeMin) batches; a held crafted node lists ceil(need / madeMin), so the player can still see how it is made, and the view folds it. Reagents sit at depth 0; expansion stops at min(`tree.depth`, 4) (`capped`), and an item or recipe already on the path is listed but not expanded (`cycle`). Node keys are paths, so the same item under two parents keeps its own fold state. The plan's node shape gains `satisfied`, `depth`, `cycle`, `capped`, `root`, and the root carries `qty` and `pending` (uncached ids).
- Rollup: a satisfied node contributes nothing; an expanded node passes its shortfall to its children; a vendor leaf goes to `buy` with cost = best vendor price × n (nil when unknown), every other short leaf (gathered, unknown, capped or cyclic crafted) to `gather`. `craftNow` / `afterSub` are `NS.Craft:Evaluate`'s `now` / `extra`.
- Uncached items: name "Loading item <id>", the question-mark icon (134400), `C_Item.RequestLoadItemDataByID`; `ITEM_DATA_LOAD_RESULT` is a FEATURE_EVENTS row that rebuilds only a view whose root's `pending` names the item, once, on the next frame.
- "≈": drawn as "~", because U+2248 fails the kit's glyph guard (no skin face draws it). ForeverDB has no per-row predicted flag, so every rate carries it while `FullStatus()` is not "loaded" (base data). **For the owner:** the exact Era/predicted distinction needs a ForeverDB field.
- `tree.showPredicted` adds the yield ("makes 2-3") to a crafted node's note.
- First open: a view loads only when it has a root and its host is on screen: `Classify:LoadSources()` and, with `tree.fullDB` "tree", `ForeverDB.LoadFull()` then `FDB_LOADED(ok, reason)`, once a session each. In combat both wait for `PLAYER_REGEN_ENABLED` (a pending flag, dropped on stand-down). A view with no root (the bare Show window) loads nothing.
- Rows: LibKa0s has no list widget, so a simple pooled frame list reused by index, as many rows as fit (at least 14), mouse-wheel scroll, toggle and select as sibling buttons in a click-less row frame. Source lines pool the same way; a line's click calls `NS.Waypoint:To` only once M7 provides it.
- Panel: our own panel and tab parented to ProfessionsFrame, anchored at its right edge plus `Compat.RightEdgeTabs` (the widest shown child starting at that edge, pcall/secret guarded), re-read on the panel's own OnShow. Collapse is session-only; the tab mirrors the existing `chevron-right` icon by texcoord (no new icon). `TREE_OPEN` uncollapses the docked panel on that recipe when the dock is on and the window shown, else opens the standalone window (`ShowRecipe`). The EventRegistry callback (owner `NS.TreePanel`) is registered on every stand-up and unregistered on stand-down; it reads the first table argument carrying `recipeID`, so both callback shapes work.
- Alt+click: `Compat.PostHookGlobal("HandleModifiedItemClick")` (pcall'd `hooksecurefunc`), once, on the first stand-up; Alt alone with `tree.altClick` on, never with Shift or Ctrl; latch-gated.
- Settings: the Mats tree page's rows re-apply the panel and the window on change; `reloadProfile` re-applies the panel. No new schema rows (collapse, qty and folds are session state).
- Perf: one `tree` bucket for both hosts, one bracket per rebuild. Probe gains `EventRegistry`, `OnRecipeSelected`, `HandleModifiedItemClick` and the two `C_Item` reads; diagnostics gains a `tree panel` line. Smoke: TREE-5..11, pending sign-off.

**M5 review fixes (both reviews green; every major and minor fixed except where noted; 2625170).**

- Stock pool: `TreeModel:Build` hands bag stock out once from one pool (seeded lazily from `NS.Counts:Have`, depth first, as `NS.Craft` does); a node's `have` is now its share, min(need, left), so the rows read "2/2" for a held reagent rather than "10/2". A held node's display-only children read a scratch copy. Test "shared reagent across two parents is counted once" (gather X = 2) and "a held node's display-only children consume no stock".
- Item loads: each uncached id is requested once a session (`TreeModel` keeps `requested` / `failed`, cleared on stand-down); `ITEM_DATA_LOAD_RESULT` with success not true marks the id failed ("Unknown item <id>", no longer in `pending`) and queues no rebuild. The placeholder turns to "Unknown item" at the next natural rebuild, not at once (the reviewers' test asks for no rebuild).
- Deferred loads: a base-only load redraws the open views directly (no `FDB_LOADED`, whose payload stays Full's); `View:Refresh` asks `EnsureSources` while its host is on screen (the view itself is skipped by the redraw it causes, so no double build), which covers the reopen after combat. Both scratch scenarios are tests.
- Panel: the tab's and the panel's OnShow re-anchor at once and on the next frame (`ScheduleTimer` 0); the panel's OnShow repaints the tree (a `painted` flag stops `ApplySettings` building it a second time when the client fires OnShow inside `SetShown`); the same recipe re-fired rebuilds in place keeping folds; `TREE_OPEN` builds once. `Compat.RightEdgeTabs` counts a child that ends past the edge and starts within 8 px of it.
- Footer: an item root sends its maker at ceil(qty / madeMin) crafts and the label shows that count; both buttons are off while that maker is unlearned. **Skipped in part:** a recipe root is not gated on `known` (the player picked it in the Professions window, and planning an unlearned recipe's mats is a fair use of the shopping list); M7 may revisit.
- Perf: the roll-up and its text are computed once per rebuild and the selected node's source lines once per rebuild and selection; `sourceNote` passes its `Sources` answer to `vendorPrice`. `TW.Refresh` no longer brackets (the view does); test mode's `ShowNode` paint is bracketed instead, so the `tree` bucket still sees the window.
- Rows past the fit hide after the pane shrinks; the source pane has its own mouse-wheel offset (chosen over a "+N more" line, since the rest stays reachable).
- `/tc tree`: an id or an item link (`Compat.ItemFromLink`); a word naming no item prints "Usage: /tc tree <item id or item link>" and leaves the window; no argument shows the window on what it had.
- Strings: joins route through `%s · %s`, `%s · not learned`, `%s (%s)`, `%s %s`, `To buy: %d (%s)`, `%d in stock`, and the stepper's `-` / `+`. The two-space indent of a source line is layout, not language, and stays.
- Alt+click: while `MerchantFrame` is shown a click with no item location (the merchant's own buttons) opens nothing; a bag item (it carries a location) still opens. `MerchantFrame` joins the read globals; forever-quirks and TREE-10 record it.
- `footButton` no longer overrides the Button's `GetText`; the suite reads `.Text`.
- Process: this fix ran the full gate (eol included) before its commit; no hook was added (tooling outside the milestone).
- Not touched: the README test badge still reads 281 (stale since M4); M9 owns the README.

## M6: Mats bar

**Files:** Create `modules/MatsBar.lua` (model + host frame, lock/move/scale via Master controls), `modules/MatsBarBar.lua` (bar + flyout layout), `modules/MatsBarGrid.lua` (grid layout). Test `tests/test_matsbar.lua`.

**Interfaces:**

```
NS.MatsBar.Model() -> { {key=catKey, total=int, top={itemID=,n=}, items={{itemID=,n=},...}}, ... }  -- held only, profile order, hidden items removed, empty cats dropped
NS.MatsBar.SetLayout("bar"|"grid"); NS.MatsBar.Refresh()   -- on BAGS_CHANGED, debounced through Counts (dot form, as the module is written; SetLayout also takes the colon form)
```

- Non-secure buttons:
  - click opens `NS.TreeWindow:ShowItem(itemID)` in "used in" mode (`NS.Recipes.ByReagent`);
  - Shift+click links the item via `ChatEdit_InsertLink`;
  - Alt+click adds the item to `profile.bar.hidden`.
- **Bag scan:** iterate `C_Container.GetContainerNumSlots/GetContainerItemInfo` for bags 0–4 (plus the reagent bag if the client has one). Keep only items whose `Classify:Category` isn't nil (trade goods / class 7, or present in the seed).

- [x] Step 1: failing tests:
  - "held-only model";
  - "category order from profile";
  - "top item is most-held";
  - "hidden items excluded";
  - "layout switch rebuilds without leaking frames (Pool)";
  - "uncached item";
  - "test mode sample data".
- [x] Steps 2–4: run (FAIL), implement, gate (PASS).
- [x] Step 5: commit `feat: profession mats bar (bar + flyout, grid)`.

**M6 decisions (recorded at the end of M6).**

- Tests: the scaffold's `tests/test_mats_bar.lua` was renamed to the plan's `tests/test_matsbar.lua` and extended (27 cases): Step 1's seven, Review Focus 2's "uncached item" for the bar (placeholder icon, one request, one repaint on `ITEM_DATA_LOAD_RESULT`, a failed load raising nothing), the flyout (header, hint, up/down, hover grace, click mode), the grid's sort, the three clicks (in combat too), the rescan on `BAGS_CHANGED`, the stand-down, and two cases that render the Mats bar page's own tab through `H.__panelFor("bar")`. Three used-in cases went into `test_tree_model` / `test_tree_view`. All were run red first (22 failing) before the code existed. The suite is 338; the README badge (stale at 281 since M4) moved with each test commit (318 at 3d19cad, 338 at 81247ed).
- Commits: the tree's "used in" mode (carry-over 5) is its own commit ahead of the bar, green alone; the bar is the plan's Step 5 commit.
- Model: `Compat.BagItems()` scans `C_Container` over bags 0..4 plus `Enum.BagIndex.ReagentBag` only when defined (unconfirmed on Forever: forever-quirks, a probe fact), stacks summed, secret-guarded per slot. `Classify:MatCategory(item)` answers nil for a non-mat (seed first, else class 7), and `Category` is now `MatCategory or "Other"`. The model is memoized per `Counts:Generation()` and dropped by `ApplySettings` (every `bar.*` row's onChange), so `BAGS_CHANGED` and a setting change rescan; test mode's sample bypasses it (order and hidden do not apply to the sample). `MB.Order()` reads `bar.order`'s valid keys once each and appends any missing key in the default order, so an older or hand-edited list still lists everything.
- Settings: `bar.order` (default the fourteen keys) and `bar.hidden` (default `{}`, itemID = true) are `map` rows in the profile, as the plan's interface says (the design's §8 put hidden items under `char`; the profile keeps the bar's whole look with a profile switch; schema.md records it). New `bar.gridSort` (`count` | `name`, default `count`) for the mockup's "sorted by count or name (setting)". No migration: new keys with defaults.
- Order editor: LibKa0s-Widgets-1.0 has `ReorderList`, but the vendored Options library has no reorderable settings row, and a drag list on a Settings page needs a fixed-stride AceGUI widget of the addon's own (CharacterLedger's `settings/BoxList.lua`, ~290 lines). Per carry-over 3's fallback, a simple up/down list: one Flow line per category (`%d. %s`, Move up, Move down, the ends disabled), drawn by a host tab keyed by the two map rows' group ("Order and hidden mats", `RenderTabbedSchema`'s `opts.tabs`); a click writes through `MB.MoveCategory` and redraws the page on the next frame (never inside AceGUI's own callback). Hidden mats: `O.IdList` (kind `item`, candidates the mats in the bags), Remove calls `MB.UnhideItem`, Add `MB.HideItem`. The page's Defaults resets both rows.
- Layouts and pools: three pools on the host (category buttons, grid slots, grid labels) and one for the flyout's slots, through `NS.Pool` (LibKa0s-Pool-1.0, or the library's documented local copy when LibKa0s is absent, so the degraded bar still draws). Every refresh releases every pool and the active layout acquires; `MB.PoolSizes()` is the suite's leak check. Orientation: the bar runs as a row or a column; the grid's rows become columns on a vertical bar (names above). A slot's state lives in a weak-keyed side table on our own buttons.
- Flyout: a child of the bar frame (so it takes the bar's scale and opacity and hides with it), `BackdropTemplate` with the skin's Panel, header `%s · %d items · %d total` (`item` when one), slots five to a row at the bar's icon size, the mockup's hint line. Direction: up when the button's center (in screen units) is in the lower half, down in the upper half (dropped past the label when labels show); on a vertical bar right or left by horizontal half; unreadable geometry opens up. `bar.flyout` "hover": opens on entering a category, closes `FLY_GRACE` (0.3 s) after the pointer is over none of button, flyout and its slots; "click": a plain click toggles it, Shift or Alt on a category act on its top item. In hover mode a click on a category acts on its top item. A rebuild while open re-opens it on the same category's new button, or closes it if that category went.
- Clicks: plain → `TreeWindow.ShowItem(item, "usedIn")`; Shift → `Compat.InsertLink(Compat.ItemLink(item))` (`ChatFrameUtil.InsertLink`, else `ChatEdit_InsertLink`, both existence-checked; no link while the item is uncached); Alt → `MB.HideItem` and one chat line saying where to unhide it. Nothing protected, so no combat gate. Item tooltips go through LibKa0s-Tooltip-1.0's `ShowLines` (name, held count, category, the hint), above the slot; category buttons draw no tooltip (the flyout's header says the same).
- Used in (carry-over 5): `TreeModel:Build({ itemID, usedIn = true })` is the item's root plus one row per `ByReagent` recipe, known first then ascending, each with the recipe's name, its product's icon, the per-craft count against the bags (`have/need`, satisfied when the bags cover one craft), "not learned" when unknown; rows never expand and the roll-up is empty. The view's root count reads "Held: N", the footer "Used in N recipes · K known" and Track / Shopping stay off (no recipe root). Selecting a row lists its product's sources as any node does.
- Diagnostics' state line gains the bar's layout and how many categories, buttons and grid slots it drew; `/tc probe` gains `C_Container.GetContainerItemInfo`, `Enum.BagIndex.ReagentBag`, `C_Item.GetItemInfo`, `ChatEdit_InsertLink` and `ChatFrameUtil.InsertLink`. Smoke: BAR-5..12, pending sign-off. `.luacheckrc` reads `C_Container`, `ChatEdit_InsertLink`, `ChatFrameUtil`.
- Review fixes (two reviews, no blockers; one major, the rest minor, all fixed): the combat-start edge (events-frames-taint-§2): `OnMatsBarCombat(event)` records the last edge and `visibleNow` reads `InCombatLockdown() or edge`, so "In combat" / "Out of combat" flip at PLAYER_REGEN_DISABLED itself (the test fires the event with lockdown still false); `SetLayout` takes both call forms and its docstring names the real entry points (the Layout row, `/tc set bar.layout`), no `/tc bar layout` sub-verb was added; the flyout is sized to its measured header and wrapped hint, not the slot grid alone; bar labels are one step wide and one line, grid column labels a column step; slots answer left clicks only; a used-in row's per-craft amount falls back to the library record and, when neither names it, is flagged `unknownNeed`, never satisfied, reads "?"; singular "Used in 1 recipe" in the root note and the footer; Shift-click prints why it could not link (item loading: asked for; no chat box open); the NS.Pool fallback comment no longer claims a line count. Click-mode flyout: closes on a second click, a plain mat click, or a click on the bar's body; Escape, moving away and clicks elsewhere on screen leave it open by intent (a HUD has no global click capture; smoke BAR-6 says so). Category visibility (spec §6.5) is deferred, not built: empty categories collapse away and Alt-click hides single mats; spec §6.5 and §8 are amended to what shipped. History note: 3d19cad (used-in mode) moved module-map but its data-flow and smoke lines landed in 81247ed; left as is rather than rewriting history.
- Not done here: the perf scenario "bar refresh with 200 items" is M8's (Step 1 there); the README's prose (it still says the docked tree comes later) is M9's.

## M7: Tooltips, shopping list, tracker, waypoints

**Files:**
- Create `core/WaypointSetup.lua` (`NS.Waypoint` = LibKa0s-WaypointArrow wrapper plus stub; `:To(source)` picks the nearest spot on the current continent from `NS.ForeverDB.Spots`).
- Create `modules/Tooltip.lua`, `modules/Shopping.lua`, `modules/ShoppingWindow.lua`, `modules/Tracker.lua`.
- Tests `tests/test_tooltip.lua`, `test_shopping.lua`, `test_tracker.lua`, `test_waypoint.lua`.

**Interfaces:**

```
NS.Shopping:Add(recipeID, qty) / :Remove(itemID) / :List() -> {{itemID=,n=,for={recipeID...}}}   -- db.char.shopping; vendor-kind leaves only
NS.Shopping:OnMerchantShow() -> matches {{itemID=,n=,index=,price=,available=}}                   -- GetMerchantNumItems/GetMerchantItemID/GetMerchantItemInfo
NS.ShoppingWindow:Show(matches); Buy button -> BuyMerchantItem(index, min(n, available)) per checked row. ONLY on click.
NS.Tracker:Add(recipeID, qty) / :Remove(recipeID) / :Progress(recipeID) -> {{itemID=,have=,need=,kind=}}  -- leaves from TreeModel:Rollup; toast via LibKa0s-Toast when craftable
NS.Tooltip:Attach()   -- TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, ...) if present, else GameTooltip:HookScript("OnTooltipSetItem")
```

Tooltip lines (the source line only when `NS.ForeverDB.IsLoaded()` and not `InCombatLockdown()`):

```
TradeCraft
<badge> · <best source>
Used in N of your recipes
Held: n · Bar category: X
```

Shift shows every source.

- [x] Step 1: failing tests:
  - "tooltip never triggers a load";
  - "IsForbidden skip";
  - "shopping only vendor leaves";
  - "merchant match caps at available";
  - "BuyMerchantItem never called without click";
  - "tracker progress and toast once";
  - "waypoint nearest spot; stub when library missing".
- [x] Steps 2–4: run (FAIL), implement, gate (PASS).
- [x] Step 5: commit `feat: item tooltip block, shopping list, tracker and waypoints` (254c533).

**M7 decisions (recorded at the end of M7).**

- Tests: four new suites, written and run red before the code: `test_waypoint` (8), `test_tooltip` (14), `test_shopping` (15), `test_tracker` (12), every Step 1 name among them, plus Review Focus 2's "uncached item" for the shopping window and the tracker and Review Focus 5's ForeverDB presets (missing, loadfails, reshaped) for the tooltip and the list. Two kit skin-switch surfaces (the shopping window, the tracker) joined `Kit.skinSwitch`. `tests/datacore_env.lua` now gives each case a `char` table copied from the defaults. The suite is 398; the README badge moved from 345.
- Commits: one green feature commit (code, tests and docs together, as M3–M6 did) rather than per-feature increments: the TOC, `core/Compat.lua`, the locale table, the constants and the generated `docs/test-cases.md` (itself a gated freshness check) are shared by all four features, so a split commit would not be green alone without hunk-level staging. Its subject differs from Step 5's wording.
- Tooltip: through LibKa0s-TooltipBlock-1.0 (`NewBlock`, `HookType("Item")`, `Guard`, `Marked`/`Mark`, keyed `AppendRows`, `ReleaseAll` on stand-down), attached once from a stand-up step; GameTooltip `OnTooltipSetItem` HookScript fallback only after `HasScript`. A block only for an item that is a mat (`Classify:MatCategory`) or a reagent of some recipe. The badge dot is "•" (the mockup's "●" fails the glyph guard). Without ForeverDB loaded: Crafted (the recipe table) and "Sources: open the mats tree"; in combat: Crafted, used-in and held only. "Used in N of your recipes" counts known recipes, names the first two by id order, "+K". Shift (with `tooltip.shiftDetail`) lists every source, vendors ranked by `Classify:RankVendors`, the rest by chance, twelve at most then "+N more".
- Shopping: `Add` may call `Classify:LoadSources()` (the click is the player's ask; it refuses in combat), then stores the roll-up's buy list (vendor leaves' shortfall at add time) merged per item in `char.shopping`. The match reads `C_MerchantFrame.GetItemInfo` (price per item = price / stackCount; -1 stock is unlimited) plus `GetMerchantItemID` / `GetMerchantItemMaxStack`, all in `core/Compat.lua`; the plan's `GetMerchantItemInfo` is not read. Buy: refused stood down, in combat and with no merchant; one `BuyMerchantItem` per ticked row of a snapshot, the slot re-read (found again by id if moved), qty min(n, stock, maxStack); what one purchase cannot cover stays listed. Unticks last for one merchant visit. Auto-open only when the merchant sells a listed item (`shop.autoOpen`); `MERCHANT_CLOSED` and Later close it. New verb `/tc shop`.
- Tracker: `Progress` comes from a new `TreeModel:Leaves(node)` (every satisfied or non-expanding node, summed per item), not `Rollup` (which only lists what is missing). Craftable is `Craft:Evaluate` now + extra ≥ qty; `done` is stored so a reload does not toast again, and clears below the line. Tracking again sets the count. Bars are our own textures (track + fill width) painted with `NS.Skin.BarTexture` in the leaf's badge token, since a StatusBar's fill failed the kit's skin-switch check. Lock and point per character (`char.trackerLocked`, `char.trackerPoint`); the close mark is session-only. New verb `/tc track`.
- Waypoint: `Pick` reads `ForeverDB.Spots` only while loaded; nearest on the player's instance through `C_Map.GetWorldPosFromMapPos`, else the lowest map's first spot flagged `far` (one chat line). The arrow is built on the first target, its drag lasts the session; no settings rows (M8 may add some).
- Diagnostics gains shopping, tracker, tooltip-mode and waypoint lines; `/tc probe` gains `GameTooltip`, `C_MerchantFrame.GetItemInfo`, `GetMerchantItemMaxStack`, `BuyMerchantItem`, `C_Map.GetWorldPosFromMapPos`. Smoke: TOOLTIP-1..4, SHOP-1..5, TRACK-1..4, WAY-1..2, pending sign-off. The README's prose now describes the tooltip, the list, the tracker and waypoints.

**M7 review fixes (recorded with the fix commit).** Two reviews, both gate-green on 97c72e7. Every major and every minor but one is fixed:

- Shopping (major, both reviews): an entry keeps the gross vendor-leaf need of every add (`need`); what is left (`n`) is need less the bags, reconciled on every read and on `BAGS_CHANGED`, so one held stack counts once across adds (KIT + BLADE_KIT with 3 ore held lists 1; KIT twice with 2 held lists 4). An entry whose `n` falls to 0 from above leaves; one covered from its first add stays at 0, out of sight, so a later add still counts that stack. A recipe crafted from held mats is not taken off (Remove or Clear does): recorded in the module header and schema.md. An unlearned sub-recipe is no longer looked through (its vendor mats are no use).
- Buy (major, both reviews): `Shopping:Bought` is gone. The list lowers only on what the bags show arrived, so a refused buy leaves the row. Before each buy, `Compat.Money()` caps the qty at what the money left pays for (one chat line when short). Buy stays off after a click until `SHOP_CHANGED` or `BUY_SETTLE` (1.5 s), so a second click cannot double-buy before the bags update. The review's "single SHOP_CHANGED across the loop" falls out: the loop sends none.
- Tracker lock (major): the `tracker.locked` profile row (default false, a Tracker-tab control), written through `NS.SetByPath`; `char.trackerLocked` dropped (M7 never shipped, so no migration).
- Tooltip (major plus minors): lines memoized per item, Shift, combat, ForeverDB-loaded, Shift-detail setting and bag generation, dropped on `KNOWN_CHANGED`, `FDB_LOADED`, `ZONE_CHANGED_NEW_AREA` and the stand-down (64 entries at most); one `RankVendors` per build feeds the badge, "Nearest" and the Shift list; `tooltip` and `tracker` perf buckets (the block's `perf`/`perfKey`, `NS.PerfBracket` in the fallback and the tracker's bag/known handler). The recipe index is warmed out of combat on the stand-up's next frame; a combat fill before it is built writes no used-in or Crafted line. The library-absent fallback skips `ShoppingTooltip%d` comparison tooltips.
- Merchant (minors): `MERCHANT_UPDATE` coalesced to one pass next frame (repaint when shown, else the visit's auto-open; once a visit, reset on `MERCHANT_SHOW`/`MERCHANT_CLOSED`). `Compat.MerchantItem` returns `stack` and stock in items (`numAvailable * stackCount`); a buy rounds up to whole bundles, capped at whole bundles of maxStack. Unverified on Forever: forever-quirks note and smoke SHOP-7. `SW.Show` takes both call forms (the callers use the plan's colon form); sold rows sort first before the 12-row cut. An add in combat or without ForeverDB says so instead of "Nothing to buy".
- Small ones: `tc.badgeUnknown` skin token (follows `sem.unknown`) for unknown tracker leaves; `TreeModel:IsFailed` and "Unknown item %d" in the window and the tracker; per-recipe stock documented; the tracker skips its re-check with nothing tracked; the waypoint probes each map once and skips a map on another instance; it reads the library's `MapWorldPos`/`PlayerWorldPos`, Compat's copy kept for the stub (module-map says why); ARCHITECTURE classifies the tracker as a T1 HUD element and the shopping window as a MerchantFrame companion (not standalone windows), with a note that the owner may turn them into deviation rows.
- Skipped: the process finding (test-first visible in history) asks for no code change; M8 will commit each suite with its feature or record the deviation in the ledger first. The fix commit is one green commit for the same reason as 254c533 (shared Compat, locales, constants and the gated test-cases.md).
- Conflicts: none of substance. Both reviews asked for the buy fix; the stronger option (reconcile on the bags) was taken over the optimistic decrement plus reset path.
- Note: lizard misparses a Lua identifier named `it` (it never closes the function), so the merchant record is `offer` in the shopping modules.

## M8: Settings, launcher, skins, test mode, probe, diagnostics, perf

**Files:** `settings/*` (schema rows per page), `defaults/Profile.lua`, `locales/enUS.lua`, `core/LauncherSetup.lua` (menu: Enabled · Locked · Test mode · Show window · extra "Mats bar"), `core/SkinSetup.lua`, `modules/TestMode.lua`, `modules/Probe.lua`, `modules/Diagnostics.lua`, `core/PerfSetup.lua` (buckets `bags`, `rows`, `tree`, `bar`), `tests/perf.lua`.

**Settings pages, in order:**
- General: Master controls, Appearance (skin), Keybindings. The skin picker is General's Appearance tab, before Keybindings (skinning-§3), not a page of its own (amended at the M1 review).
- Recipe list:
  - `list.pips` (bool, default true);
  - `list.filterMode` (`dim`|`hide`, default `dim`);
  - no pip color rows: the pip colors are skin owner tokens (M3 decisions, Colors). The owner may overrule this, in which case schema.md's *Deferred rows* gets them back.
- Mats tree:
  - `tree.dock` (bool, true);
  - `tree.depth` (1–4, default 4);
  - `tree.fullDB` (`tree`|`never`, default `tree`);
  - `tree.showPredicted` (bool, true);
  - `tree.altClick` (bool, true).
- Mats bar:
  - `bar.enabled` (true);
  - `bar.layout` (`bar`|`grid`, default `bar`);
  - `bar.orientation`;
  - `bar.iconSize` (default 46);
  - `bar.spacing`;
  - `bar.labels`;
  - `bar.counts`;
  - `bar.flyout` (`hover`|`click`);
  - `bar.order` (drag list);
  - `bar.hidden` (list).
- Tooltips:
  - `tooltip.enabled`;
  - `tooltip.shiftDetail`.
- Shopping and tracker:
  - `shop.autoOpen` (true);
  - `tracker.toast` (true).
- Profiles.

**Test mode** (session-only, ends on combat): sample bar data and the standalone tree with sample data (mockup values).

**`/tc probe`** writes to the debug console through `NS.DebugLog:Report` (debug-logging-§15; one chat pointer line):
- `ProfessionsFrame` presence;
- `C_TradeSkillUI.OpenRecipe`;
- `TooltipDataProcessor`;
- `Enum.CraftingReagentType.Basic`;
- the schematic field names for the selected recipe;
- whether `RecipeList` exposes a filter/data-provider hook;
- the events seen this session.

- [x] Step 1: failing tests:
  - "every schema row has defaults + enUS";
  - "launcher menu order";
  - "disabled = fully off (test_disabled 10 steps)";
  - "test mode ends on combat";
  - "probe output lists all facts";
  - "diagnostics sections";
  - perf scenarios for bag storm, tree build of 4 levels, and bar refresh with 200 items.
- [x] Steps 2–4: run (FAIL), implement following the live standard sections, gate (PASS).
- [x] Step 5: commit `feat: settings, launcher, skins, test mode, probe, diagnostics, perf` (as five increments, see below).

**M8 decisions (recorded at the end of M8).**

- Audit, not rebuild. The launcher (menu order and handlers), the skin seam, combat ending test mode and test_disabled's ten steps were already in place and already tested from M1 to M7. Their Step 1 cases already existed ("launcher: the menu is Enabled, Locked, Test mode, Show window, Mats bar…", "test mode: refused in combat, and combat ends it", "disabled 1–10"), so they were kept. Every new case was run red before its code, except two characterization cases: test_disabled step 11 and the `/tc help` verb list. Both pinned code that already worked, so each was mutation-checked instead: the recipe list's stand-down hide removed, the tooltip's stand-down gate removed, and a verb renamed. Each mutation turned the case red.
- Commits: five increments, each green on its own, in place of Step 5's single `feat:` commit, with subjects that differ from it. This follows the M7 review's process note. Each increment's tests ship in the same commit as its code, because the generated test-cases.md and the README badge are gated.
- Settings: two new schema cases. One checks the plan's page list row by row and in page order. The other checks each stored row's default against the defaults tree, and each label and desc against enUS. One new row, `waypoint.arrow` (bool, default true, Shopping and tracker page, Waypoints group). When it is off, "To" prints the spot as one chat line (map name and coordinates) and builds no arrow, and turning it off clears any arrow already up. `tracker.locked` was already on that page.
- Test mode follows the mockup's values. Where the mockup and the seed disagree, the seed wins. Rough Stone stays under Stone. The mockup's Ruined Pelt (4865) is not a trade good, so it became Ruined Leather Scraps (2934). The bar sample has 13 categories of real ids. The tree sample is Bronze Tube ×3, with Bronze Bar 2/6 over Copper and Tin bars and ores, and Weak Flux 0/3 from a vendor. The tracker shows the same sample under a HUD test strip (`dock = "hud"`), since preview-mode requires every positionable display to have one; it is session-only and nothing is tracked for real. The tooltip block returns the mockup's Mild Spices lines while test mode is on, and the memo key includes the test-mode flag.
- Probe: every fact the plan names was already present. The M7 hooks (TooltipDataProcessor.AddTooltipPostCall, Enum.TooltipDataType.Item, MerchantFrame, C_AddOns.IsAddOnLoaded) were added. Events are now counted once, in the addon's one `OnFeatureEvent` dispatcher, instead of per module, so every registered event is counted however many modules handle it. `GetProfessions` has been a probe fact since M2. The dropped-profession prune still waits on a reading of it in game (M9 smoke).
- Diagnostics: new `recipes:` line (library, build, indexed, count), a `caches` section (known, lines, tooltip memo, shopping, tracked) and a `coexisting` section (TomTom, Auctionator, ForeverDB, ForeverDB_Full, SkillUpForever, ItemTree, TradeSkillMaster, Skillet, EllesmereUI, ElvUI, read through `Compat.AddOnLoaded`). "indexed" comes from the tooltip's warm flag because the library's built state is private. The report never builds the index or loads ForeverDB, and a test pins both.
- Perf: the audit found one M2–M7 hot path outside every bucket, the shopping list. It now has a `shop` bucket covering the BAGS_CHANGED reconcile, the MERCHANT_SHOW auto-open and the coalesced MERCHANT_UPDATE pass. `NS.PerfBracket` now passes the key it found to `Note` as the observed parent (`false` at top level, per performance-§3), so the bags-nested subscribers show up as mixed instead of being summed. Nothing declares a `within`. tests/perf.lua runs each scenario off and on, each on its own instance: the plan's bag storm, four-level tree build and 200-item bar refresh, plus a tooltip refill storm and a Have mats full pass. It also has a zero-overhead pin that exits 1 when an off-capture bracket allocates more than the bare call. One gated case runs it with `--iters 1` as a smoke of the runner, never as a timing.
- `/tc help`: every verb was already there; a slash case now pins the M8 list (tree, bar, shop, track, probe, perf, diagnostics, skin, config, test, enable, disable) and checks each description is printed.
- Not done here: in-game smoke for WAY-3, TEST-1, COMBAT-1 and the new probe and diagnostics lines (M9's smoke pass), and a full-length perf run recorded into an automated-test bundle (M9).

**M8 review fixes (5d9bd53).** Two reviews, both gate-green on 3ef028e, no blockers. Both majors and every minor are fixed:

- Perf (major, review 1): `both()` makes one untimed call in each capture state before it times that state, and alternates which state goes first scenario by scenario, so the one-time costs (frames, pools, item caches, the first bag scan) no longer land in the Off row. At default iterations the Off and On bytes now match within a few bytes. The chain fixture is a root plus four levels (990900..990904) as its comment says. New `recipeIndexBuild` row: the real WoW Forever table's lazy index build, with `__built` cleared and the data file's builder put back before each build. The library drops the builder after its one build, so clearing `__built` alone counts 0 recipes. docs/performance.md lists it.
- Tooltip test marker (major, review 2, preview-mode anti-pattern #97): the sample block's second row reads "Test mode: sample data" (`gtip.muted`), right under the brand. The test-mode case checks the marker is there and gone afterwards. Smoke TEST-1 names it.
- Tooltip sample names (minor): the two recipes are named through `Compat.ItemName` on their products (6888, 724), with the English name as the fallback, as the tree sample does. The vendor and Goldshire stay English literals: the client has no name read for an NPC by name, and Goldshire is a subzone with no uiMapID. Smoke LOC-1 records both.
- Tracker in test mode (minor, review 1): `TR.Toggle` does nothing while test mode is on. The close mark and `/tc track` leave the sample up, print nothing, and keep the player's own choice for when test mode ends. Refusing was chosen over letting the close mark hide the sample, because preview-mode wants every positionable display shown in test mode. Two cases pin it.
- Tracker strip (minor, review 2): the case asserts the strip is built and shown, then tracks one real recipe after test mode ends and asserts the strip is hidden.
- Diagnostics `indexed` (minor, both reviews): the field is now `tooltipWarm=`, and the count reads `unknown` until the tooltip is warm, never "not built". Both reviews offered a host-side flag set by wrapping `NS.Recipes`. It was not taken: the suites read the library table through `NS.Recipes` (`rawget(R, "__built")` in test_craftability), and the surface-parity gate holds the stand-in to the library's own surface, so a wrapper would break both. It would also add a call to every badge and tooltip lookup. A new case builds the index outside the tooltip and checks the line. docs/debug.md says what the field measures.
- Waypoint (minors, both reviews): `NS.Waypoint:ApplySettings()` clears any arrow when `waypoint.arrow` is off. The row's onChange and `reloadProfile` both call it, so a profile switch, copy or reset clears it too. Two cases cover it: turning the row off with an arrow up, and switching to a profile where the row is off. Each was mutation-checked.
- test_disabled step 11 (minor): a spy on `NS.Probe.Seen`, the one dispatcher's first call, shows that none of the six feature events dispatches after the stand-down, and that one does once the addon stands up again. Mutation-checked: without `UnregisterAllEvents` the step fails.
- Nit: the Tooltip.lua memo comment is re-wrapped at 100 columns.
- Skipped: none. Conflicts: none. On the diagnostics flag the reviews offered the same two options, and the rename was taken for the reason above.

## M9: Docs, smoke, automated tests, review

- [x] Step 1: write the docs set the standard requires:
  - README (with the Forever-only reason, and a `## Screenshots` section between the description and Usage before the first CurseForge publish: documentation-§1 item 4, a MUST once published);
  - CLAUDE.md stub;
  - DEPENDENCIES.md;
  - `docs/` trio, Tier 1, `forever-quirks.md` (catalog block + TradeCraft quirks: hooks, taint, conservative defaults), `debug.md`, Tier 2 as triggered;
  - `validate-seeds.md`, `test-cases.md`, `performance.md`, `perf-analysis/README.md`;
  - `smoke-tests.md` with feature themes ROWS, BADGES, TREE, BAR, TOOLTIP, SHOP, TRACK, PROBE.
    Include row `PROBE-YIELD`: on WoW Forever, craft Heavy Dynamite (spell 3946; LibKa0s-Recipes says madeMin 1, madeMax 5) several times and record the counts, or check the recipe's in-game yield text. It is the in-game check of the yield formula in LibKa0s `docs/validate-seeds.md` (round(base × (1 ± Variance/2))); report the result back to LibKa0s if it disagrees.

  Run a de-AI pass on the prose.
- [x] Step 2: `/dev-copilot:wow-automated-tests`. Expect all four suites green, CCN ≤ 15, `blindFiles=0`.
- [x] Step 3: `/dev-copilot:wow-standards-audit`. Fix the deviations it reports.
- [x] Step 4: `/dev-copilot:review`. Fix the confirmed findings.
- [ ] Step 5: commit and push. Hand the owner the in-game smoke checklist and the merge go-ahead request.

**Steps 1, 3 and 4: outcomes (2026-12-04).**

- Step 1 landed in 0aca65a (the docs pass). The audit and review bundles, `docs/audits/2026-12-04/` and `docs/reviews/2026-12-04/`, are committed as they were written (2a99773). Both read standard v2.126.0 from the local `#Worktrees/WowAddonStandards-tradecraft` worktree at 81bb9b3 and measured 434 passed at 0aca65a.
- Review (Step 4): one major and five minor findings, all fixed test-first.
  - F-001 (major), d529be1: `NS.Craft:Possible(recipeID)` is the memoized count of crafts possible with sub-crafts (`extra` when now is 0, else the simulated total, never below now). The tracker's ready check and the tree footer's "after sub-crafts: +N" (Possible - now) read it. `Evaluate` and the pips are unchanged.
  - F-002, 77ecc72: the roll-up and the tracker's leaves stop at an unlearned maker's node, which matches the shopping list. Two older cases that leaned on the old walk now learn their makers.
  - F-003, 022f7c5: an add refused in combat is queued and replayed once on `PLAYER_REGEN_ENABLED` (a `FEATURE_EVENTS` row). The stand-down clears the queue.
  - F-004, 1b717b0: `LAYERS.STRATA.HUD_POPUP` (HIGH) is set once on the flyout. It listens for `GLOBAL_MOUSE_DOWN` only while open, so a press outside the flyout and its category button closes it. This reverses M6's "a click elsewhere leaves it open" (smoke BAR-6 is updated).
  - F-005, 55d72b2: the two Tooltips descriptions now match the block as drawn.
  - F-006, c403a7f: `reloadProfile` calls `NS.Tracker.Refresh`. The test marks `skin.pickerSeen` in both profiles, because the first-run picker's test-mode preview would otherwise repaint the tracker and hide the bug.
- Audit (Step 3): 12 roots (TC-01 to TC-12) and 2 dependents.
  - Fixed: TC-01, 05, 09, 10, 11 and 12 (24995fb). TC-01 is `tools` in `.pkgmeta`. TC-05 is the `## Data addons` section of `performance.md`: ForeverDB about 12 MB per clients-§11, ForeverDB_Full about 20 MB of Lua per Ka0sAddonsCommonTasks' Item Search round-3 spec, and the memory each adds unmeasured. TC-09 is the Skin tab wording. TC-10 removes the cited line range. TC-11 sets a Python 3.7 floor in both places. TC-12 is 25 verbs.
  - TC-02, 8d4757b: the category order is a ReorderList drag list. `MoveCategoryTo(from, to)` writes the whole order, and the controller is canceled before every render.
  - TC-03 and TC-03a, 7d8529e: slot tooltips use the body placement beside the bar (and beside the bar plus the open flyout for a flyout slot). Smoke row BAR-13 checks it.
  - TC-07, e334071, shopping window: its total is the library Footer's status line (`NS.MakeFooter`), with Buy and Later in a row above the divider. Smoke row SHOP-2 checks it.
  - TC-08, 0064012: `test_locale` runs `T.assertDisplayGlyphs` plus a falsifiability case.
- Not fixed, with reasons:
  - TC-04 and TC-04a (the release record) are Step 2 itself. The audit and the plan put Step 2 after these fixes, at a clean HEAD, so it runs next. Its ANALYSIS.md must carry `## Preview and simulation data`. Leave the 20261204-043257 bundle untouched.
  - TC-06 (no lock mark on the Mats tree window) is left for the owner. The standard's remedy is either a lock mark that drives the one `/tc lock` seam, which locks the mats bar, not this window, or a waiver row dated by the owner's ruling. Neither can be decided here, and CLAUDE.md says a deviation is the owner's call. The audit's suggested row: `| standalone-windows (Which marks a window owes) | The Mats tree window carries settings · close, no lock | A browser the player opens and closes; it has no locked state, and the roster's Locked entry is the mats bar's | <owner ruling date> | The window gains a pinned or locked mode |`.
  - TC-07, the Mats tree's footer, is only half done. The shopping half is fixed. The tree's band stays host-built (two-line roll-up, stepper, Track, + Shopping list) because the library Footer's hairline runs LibKa0s-Core's pixel watch, which post-hooks `SetScale` on every ancestor. For the docked panel that writes a key onto ProfessionsFrame, which the Global Constraints forbid and `tree panel: panel never writes to ProfessionsFrame` pins. The owner chooses: a register row for the tree's footer, or a library change so the watch stops at a frame the addon does not own.
- Open for the owner: whether the Mats tree window and the shopping window should be HIGH (opened on demand, frame-layering-§1 T4) rather than MEDIUM (the review's F-004 note). Also, LibKa0s master is already at v1.126.0 and the tradecraft branch does not contain it, so M10 Step 1's "rebase first" applies.
- Gate at 0064012: 448 passed, 0 failed, 1 skipped (the kit's diagnostics opt-out case); luacheck 0/0 over 90 files; lizard -C 15 clean. README badge 448/448, `docs/test-cases.md` regenerated in each test-adding commit.

**Step 2: outcome (2026-12-04).** d0998fb records bundle `docs/automated-tests/20261204-104810/`, the 0.1.0 release run (`--release 0.1.0`, `KA0S_KIT_CLIENT=forever`) at a clean 180a201. All four suites pass: lint 0/0 over 90 files, 448 passed / 1 skipped / 0 failed of 449, 18 perf scenarios, max CCN 15 with 0 warnings, blindFiles 0, crashedFiles 0. Verdict green. Its ANALYSIS.md carries `## Preview and simulation data` (Current), which closes TC-04 and TC-04a. The 20261204-043257 bundle is untouched. M10's re-vendor changes `libs/` and `tests/_kit/`, so the bump re-runs the battery.

**Owner rulings on the open questions (2026-12-04).** The three items left for the owner above are answered, and applied on `feat/2026-12-04-v0.1.0` before M10:

- TC-06, the Mats tree window's lock mark: **waived**. A Documented deviations row in `docs/ARCHITECTURE.md` (standalone-windows, *Which marks a window owes*): the window carries settings · close and no lock, because it is a browser the player opens and closes with no locked state, and the roster's *Locked* entry is the mats bar's. Re-check trigger: the window gains a pinned or locked mode.
- TC-07, the Mats tree's footer: **a register row**, not a library change now. The roll-up footer stays host-built (standalone-windows, *The footer*), because LibKa0s-Widgets Footer's hairline runs LibKa0s-Core's pixel watch, which post-hooks `SetScale` on every ancestor and would write onto ProfessionsFrame for the docked panel. The library change is filed as [LibKa0s#132](https://github.com/tusharsaxena/LibKa0s/issues/132) ("Pixel watch: stop at frames the host addon does not own"; enhancement, state:triaged, severity:medium), and the row's re-check trigger is that issue shipping.
- Strata: **HIGH** for the standalone Mats tree window (`modules/TreeWindow.lua`) and the shopping window (`modules/ShoppingWindow.lua`), windows opened on demand (frame-layering-§1 T4). `LAYERS.STRATA.WINDOW` is now `HIGH` (one window kind, one key). The docked panel stays parented to ProfessionsFrame and keeps its strata. Test-first: `tree window: HIGH strata, ...` and `shopping: the window is HIGH strata, ...`, both red at MEDIUM. Smoke rows TREE-12 and SHOP-8 check it in game.
- Gate after the rulings: 450 passed, 0 failed, 1 skipped; luacheck 0/0; lizard -C 15 clean; README badge 450/450, `docs/test-cases.md` regenerated.

## M10: Release (owner go-ahead only)

- [x] Step 1: merge LibKa0s `feat/2026-12-04-tradecraft-libs` to `master`, rebasing first if master moved. Tag the next free `v1.1xx.0` via `/dev-copilot:bump-version` and LibKa0s `docs/releasing.md`. Push.
- [x] Step 2: `/dev-copilot:wow-revendor-libka0s` in TradeCraft from the new tag. Gate.
- [x] Step 3: merge the WowAddonStandards branch (bump the LibKa0s reference if needed). Merge TradeCraft `feat/...` to `master`. `/dev-copilot:bump-version 0.1.0`. Tag. Push.
- [x] Step 4: cleanup (2026-12-04: all run branches deleted locally and on origin; both worktrees and #Worktrees/tradecraft-run removed; no stashes created):
  - delete the run's branches, local and remote;
  - `git worktree remove "#Worktrees/LibKa0s-tradecraft"`;
  - drop any stashes this run created;
  - remove `#Worktrees/tradecraft-run`.

**Step 1: outcome (2026-12-04).** LibKa0s `feat/2026-12-04-tradecraft-libs` rebased onto master's v1.126.0 (140dffd6) and renumbered to v1.127.0 (3ff7acc0, 5fc0ec5f pointers, 3f9fccde release record, bundle 20261204-115349: green, 5982 passed / 4 skipped, both kit profiles). Merged to master as 30c8aeb4 ("Merge feat/2026-12-04-tradecraft-libs: v1.127.0, ForeverDB key 5, Recipes key 1.1.1, DebugLog key 23.16.1.5, kit 70 (TradeCraft M0)"). Annotated tag v1.127.0 on 3f9fccde. All three pushed.

**Step 2: outcome (2026-12-04).** bc903ba re-vendors both payloads whole from the v1.127.0 tag. Against the vendored 46b24638 bytes, only Feed (4 → 5) and WidgetsHeader (3 → 4) moved, plus one DebugLogDiagnostics comment; the kit stays at revision 70. The provenance line reads a plain `v1.127.0`, the icon declaration is kept (16 files), the 362 undeclared sound files are pruned, `tests/test_vendor_sync.lua` is back to the kit default pattern, and the pre-release notes are gone from DEPENDENCIES.md, ARCHITECTURE.md, module-map.md and testing.md. Bundle `docs/revendor/2026-12-04-v1.127.0/`: no blockers, no adoption this run, candidates deferred (WidgetsHeader `SetTint`, Feed as a module), no issues filed. Gate: luacheck 0/0 in 90 files; 450 passed, 0 failed, 1 skipped.

**Step 3: outcome (2026-12-04).** The WowAddonStandards branch was already merged (a390e6c, v2.126.0) and needed no LibKa0s bump here. 2ac3a38 is the 0.1.0 release: the TOC, `NS.version` and the mock already read 0.1.0, so the bump dates the README Version History row 2026-12-04 and records bundle `docs/automated-tests/20261204-120620/` (`--release 0.1.0`, forever profile, clean bc903ba). The release gate holds on its manifest: lint 0/0 in 90 files, 450 passed / 1 skipped / 0 failed, 18 perf scenarios, complexity pass with 0 functions over CCN 15 (max 15), blindFiles 0, crashedFiles 0. The preview re-look carries the owner's "Current" from 20261204-104810 (no commit since touched `modules/TestMode.lua`). The feature branch merges to master as "Merge feat/2026-12-04-v0.1.0: Ka0s TradeCraft v0.1.0", and the annotated tag v0.1.0 ("Release 0.1.0") sits on 2ac3a38, the release commit, as the sibling addons tag theirs. Branch, master and tag pushed. Step 4 is left for the orchestrator.
