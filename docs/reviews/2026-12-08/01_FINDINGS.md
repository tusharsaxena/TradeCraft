# Findings: principal review, 2026-12-08

**Verdict: minor issues.** Nothing is Critical or High. The gate is green. Two Medium findings: the recipe-list row profit re-ranks every reagent's vendors on every row paint, and no offline scenario measures that path. The shopping list also quietly takes its depth from the Recipe tree's display setting, and a scratch repro confirms it.

**Resolved scope:** `all`, the whole addon at `8457237` (branch `feat/2026-12-08-collection-sweep`, clean tree). That covers the authored Lua under `core/`, `modules/`, `settings/`, `defaults/`, `locales/` and `tests/` (but not `tests/_kit/`), the TOC, the docs they cite, and the descriptor and stub seams onto `libs/`. The reading focused on code the 2026-12-07 sweep touched (`20d397e..8457237`: Holdings, Shopping, RecipeList, TreeRows, CompatMerchant, ShoppingWindow) and on paths the last bundle did not cover: the row profit, the card list scroll bar, Diagnostics and the shopping list's tree walk.

Profile: `wow`, kind `addon` (detector run in this session; no calling-command profile line to compare). Clients: `forever` (`roster_clients.py TradeCraft`), so every Lua run used the Forever kit profile. The standards cross-check used the sibling checkout `../WowAddonStandards` at `969d90b`, **v2.127.0 (2026-12-07)**. All three guardrail checks passed: the porcelain status was empty, and `HEAD` equaled `ls-remote origin refs/heads/master` (`969d90b`).

## Measurement run

Every run went through `~/.claude/dev-copilot/bin/ka0s-bounded` from the repo root, with `KA0S_KIT_CLIENT=forever`. Output went to a session scratch path, never into the repo.

| Suite | Result | Command / detail |
|---|---|---|
| luacheck | **pass**: 0 warnings / 0 errors in 79 files | `ka0s-bounded luacheck .` |
| Headless suite | **pass**: 772 passed, 0 failed, 1 skipped (773) | `KA0S_KIT_CLIENT=forever ka0s-bounded lua5.1 tests/run.lua`. The skip is the declared one: `diagnostics contract: an addon that opts out lands the report and leaves logging off`. |
| Test-case inventory | **pass, no drift** | `KA0S_KIT_CLIENT=forever ka0s-bounded lua5.1 tests/run.lua --list` to scratch, then `diff <(tr -d '\r' < docs/test-cases.md) <(tr -d '\r' < $scratch/list.md)` gave empty output. |
| Offline perf runner | **ran** (exit 0) | `KA0S_KIT_CLIENT=forever ka0s-bounded lua5.1 tests/perf.lua`. The zero-overhead pin holds: `bracketOff` 0.0 B/iter, `bracketAbsent` 0.0 B/iter. For orientation within this run: `rowsOff` 391,684 B and 3800 API calls per 200-row repaint, `rowsHoldingsMissOn` 267,929 B and 4211 calls, `barRefresh200Off` 103,413 B, `recipeIndexBuild` 1,274,017 B once. No scenario loads ForeverDB (F-001). |
| Complexity (sighted, kit rev 70) | **pass** (non-gating): 0 warnings, max CCN 15, 3580 functions, 27,654 NLOC, no blind files, no crashed files | `KA0S_KIT_CLIENT=forever ka0s-bounded bash tests/_kit/run-automated-tests.sh --suite complexity --no-bundle` |
| `make test` | **not applicable** | There is no root `Makefile`. |
| Vendor sync | **pass** | `libs/LibKa0s/` diffed against `git -C ../LibKa0s archive v1.127.0 LibKa0s` (the tag `CLAUDE.md:48` names). The only difference is the pruned `media/icons/*` and `media/sounds/callout`, which the `LibKa0s icons:` line and the absent `LibKa0s sounds:` line account for. `tests/_kit/` against `testkit/` at the same tag: identical. LibKa0s's own newest tag is `v1.128.0`, so the addon is one behind, which is a re-vendor question and not a fault. |
| Cross-addon, roster | 21 rows | `$@` was derived from `../WowAddonStandards/standards/ADDONS.md` (`echo $#` printed 21, TradeCraft included). |
| Cross-addon, class 1 (slash tokens) | **clean** | 40 roots, `cut -f1 roots \| uniq -d` printed nothing. TradeCraft registers `tc` and `tradecraft`. No raw `SLASH_*` assignment in any addon's TOC load list. |
| Cross-addon, class 2 (vendored minors) | **2 distinct lines** (non-finding) | 19 addons vendor v1.124.1 (`Feed:4 ForeverDB:4`, no `Recipes`). TradeCraft (v1.127.0) and LootHistory (v1.128.0) have `Feed:5 ForeverDB:5 Recipes:1`. A re-vendor sweep is in progress, and LibStub takes the higher minor. |
| Cross-addon, class 3 (payload bytes) | **latent only** | Reference: TradeCraft. Against LootHistory, `FeedModel.lua` (MODEL_MINOR 7 vs 8) and `FeedRow.lua` (ROW_MINOR 6 vs 7) differ, each with a bumped per-file minor. Against AbsorbTracker (v1.124.1), every differing Lua file carries a different per-file or major minor. `LibKa0s.xml` differs too, but it is the per-copy file list and has no minor. No file has the same minor with different bytes. |
| Cross-addon, class 4 (`## Interface:`) | **clean** | One Retail value (`120105`) and one Forever value (`16001`). TradeCraft's TOC carries `16001` alone with the Forever gating pair (`AllowLoadGameType: camelot`, `ExcludeLoadGameType: standard`), as a `forever` addon should. |

These committed artifacts disagree with today's run:

- **`docs/automated-tests/RESULTS.md`, newest bundle `20261207-095823`** (commit `fa17fed`). The runner reports it as 7 commits behind HEAD. It records tests `770/1/771`, 3568 functions and 27,564 NLOC. Today's run gives 772/1/773, 3580 functions and 27,654 NLOC. The watch list is still empty, which agrees with today. The record is stale, not non-compliant: it regenerates at release.
- **`docs/test-cases.md`** and the README `Tests` badge (`772/772_passing`, `README.md:6`) agree with today's run.
- **`docs/performance.md`** carries no figures, so it cannot drift. Its scenario table (`docs/performance.md:70-80`) lists every scenario the runner prints.

---

## Medium

### F-001: Every recipe-list row paint re-prices each reagent from ForeverDB and re-ranks its vendors, with no memo, and no offline scenario measures it `[perf]` (unverified cost)

- **Where:**
  - `modules/RecipeList.lua:725` (`showProfit(d)`): runs from `paintRow`, which runs for every row the ScrollBox initializes (every scroll) and for every row on screen at each `RL:Repaint`. That repaint fires on `BAGS_CHANGED`, `KNOWN_CHANGED` and `HOLDINGS_CHANGED` (`modules/RecipeList.lua:987-989`).
  - `modules/RecipeList.lua:667` (`local p = NS.GetSetting("list.pips") == true and NS.RecipeCard.Profit(d.recipeID) or nil`). The hover tooltip calls it again (`modules/RecipeList.lua:453`, `profitLines(lines, d.recipeID)`).
  - `modules/RecipeCard.lua:270` (`local k = costs(card, facts)`), which calls `modules/RecipeCard.lua:229` (`local unit, source = NS.Prices.Unit(r.item)`) once per reagent.
  - `modules/Prices.lua:21-22` (`src = src or NS.Classify:Sources(itemID)` / `local v = type(src) == "table" and NS.Classify:BestVendor(src)`).
  - `modules/Classify.lua:261` (`local out, src = {}, fdb().ItemSources(itemID)`): a fresh sources table per call. `modules/Classify.lua:195-196` (`NS.Compat.PlayerMap()` / `NS.Compat.PlayerMapPosition(here)`): a C_Map read and a Vector2D per call. `modules/Classify.lua:169` (`fdb().Spots("npc", id)`) per vendor, `modules/Classify.lua:205` (`table.sort(ranked, function(a, b)`): a new comparator closure per call. `modules/Classify.lua:214` (`NS.Compat.MapName(zone)`): a `C_Map.GetMapInfo` table per vendor.
- **Problem:** Nothing between the row and ForeverDB caches anything. `RC.Profit` has no memo, unlike `NS.Craft:Evaluate`, which is keyed on generations. So with ForeverDB loaded, each row paint builds every reagent's source list, reads the player's map position, walks every vendor's spots, sorts them and resolves map names, just to show one number. The answer does not depend on the bags. It depends only on ForeverDB, Auctionator's scan and the player's map, so the bag-driven repaints redo identical work.
- **Impact:** Recipe-list scrolling and every debounced bag, known-recipe or holdings repaint cost far more once ForeverDB is loaded than before. In a bag storm with the Professions window open, that is up to five repaints a second of the full on-screen row set.
- **Reachability:** Any player with ForeverDB installed and the default `list.pips = true` (`defaults/Profile.lua:30`), from the first recipe they select in a session. The reagent badges load ForeverDB there (`modules/ReagentBadges.lua` header, *FOREVERDB*).
- **Evidence:** read from the code, and the cost is **unverified**. The `rows`, `rowsHoldings` and `rowsHoldingsMiss` scenarios (`tests/perf.lua:305`, `local function rowsScenario(name, iters, withHoldings, miss)`) install no ForeverDB fake. In those scenarios `Prices.Vendor` returns at `Classify:Sources`' `not sourcesReady()` guard, so today's 3800 calls per 200-row repaint leave this path out entirely. The suite has no case over profit-paint cost, which is expected, because perf is not a gate.
- **Fix direction:** memoize the row profit per recipe, keyed on what it reads (`FDB_LOADED`, Auctionator's scan, the zone). Prove the change with a `rows` scenario that has the ForeverDB fake loaded (performance-§9).

### F-002: The shopping list's vendor mats depend on the Recipe tree's *Sub-recipe depth* display setting `[correctness]`

- **Where:**
  - `modules/Shopping.lua:154` (`local root = NS.TreeModel:Build({ recipeID = recipeID }, qty)`): the add walks the Recipe tree's own model.
  - `modules/TreeModel.lua:325` (`local ctx = { maxDepth = depthCap(), pending = {}, pool = {} }`) and `modules/TreeModel.lua:80` (`local d = tonumber(NS.GetSetting and NS.GetSetting("tree.depth")) or NS.Craft.MAX_DEPTH`): the model is capped at `tree.depth`.
  - `modules/TreeModel.lua:184-185` (`elseif depth >= ctx.maxDepth then` / `node.capped = true`): a crafted node at the cap gets no children.
  - `modules/Shopping.lua:106` (`if node.kind == "crafted" and (node.satisfied or node.known == false) then return end`) and `:112` (`if node.kind == "vendor" and node.itemID and (node.need or 0) > 0 then`): a capped crafted node is neither looked through nor a vendor leaf, so it adds nothing.
  - `settings/Pages.lua:60` (`M.slider("tree.depth", P.tree.depth, 1, 4, 1, L["Sub-recipe depth"],`): the setting sits on the Recipe tree page as a display knob.
- **Problem:** An add drops the vendor mats of any known sub-recipe that sits at or below the depth the player chose for drawing the tree. This happens silently, with no line saying the list was cut short. The Recipe tree's own roll-up (`TM:Rollup`) lists a capped crafted node as something to fetch. The shopping walk drops it, so the two disagree. `NS.Craft` uses its own `MAX_DEPTH = 4`, so the pips and the shopping list also disagree about how deep "makeable" goes.
- **Impact:** A player who sets *Sub-recipe depth* below a recipe's chain length gets an incomplete shopping list. The add may print "Nothing to buy from a vendor for %s." (`modules/Shopping.lua:166`) for a recipe whose deeper mats are sold by vendors. The player then leaves the vendor short.
- **Reachability:** Only a player who lowers *Sub-recipe depth* from its default of 4 and then adds a recipe whose known sub-recipe chain reaches that depth. At the default of 4, only chains five levels deep are cut, and that is rare.
- **Evidence:** a scratch repro was run on a `git archive HEAD` copy, never in the repo. It adds a recipe `Fixture Deep` whose one reagent is `Fixture Shell` (shell → casing → ore, both sub-recipes learned) and adds it once at each depth. The result was `FAIL REPRO: ... ore to buy at tree.depth 1 (0) vs tree.depth 4 (2)`. The run's 13 other failures are git-dependent kit cases (`eol`, `prose`, `layoutcap`, `toc paths`, `client globals`, `skin values`, `glyphs`) that cannot pass in a copy with no `.git`.
- **Coverage:** no case in `tests/test_shopping.lua` sets `tree.depth`, so the inventory claims nothing over this path.
- **Fix direction:** build the shopping walk at `NS.Craft.MAX_DEPTH` regardless of `tree.depth`, or have the walk treat a capped crafted node as its own line. Do not reuse the display setting.

## Low

### F-003: Dragging the card list's scroll bar repaints the whole card every frame, even when the offset has not moved `[perf]`

- **Where:** `modules/TreeCardList.lua:509` (`self:SetScript("OnUpdate", follow)`), then `modules/TreeCardList.lua:473-474` (`view.cardScroll = math.floor(frac * maxOff + 0.5)` / `view:PaintDetail()`).
- **Problem:** `TCL.ScrollTo` repaints unconditionally. `View:PaintDetail` is the whole right pane (`NS.TreeCard.Paint`: header, skill bar, prices, sources). So a held mouse button repaints it at the display's frame rate whether or not the row offset changed.
- **Impact:** A brief frame-time cost while a player holds the scroll thumb. Nothing persists.
- **Reachability:** Any player dragging the Sources / Used in list's scroll bar in the Recipe tree's card pane, for as long as the button is held.
- **Fix direction:** return early from `TCL.ScrollTo` when the new `cardScroll` equals the current one.

### F-004: `/tc diagnostics` claims to read without acting, but it reconciles (and may shrink) the stored shopping list and can arm a Holdings timer `[design]`

- **Where:** `modules/Diagnostics.lua:8` (`-- Read state, never act: no hold, no event, no timer.`). `modules/Diagnostics.lua:33` (`#NS.Shopping:List()`) calls `modules/Shopping.lua:213` (`reconcile(list)`), which rewrites each entry's `n` and `bagsN` and can `table.remove` (`modules/Shopping.lua:92`) without sending `SHOP_CHANGED`. `modules/Diagnostics.lua:127` (`tostring(H:Source())`) can register Loot History or Syndicator callbacks and arm a debounced bump (`modules/Holdings.lua:67`, `H:Changed()`) when the source changed since the last read.
- **Problem:** The report's stated contract is false. Running it can write `db.char.shopping`, register third-party callbacks and schedule a timer. The removal is the same one the next `BAGS_CHANGED` would make, but it happens with no `SHOP_CHANGED`, so an open shopping window keeps stale rows until its next refresh.
- **Impact:** Small: no data is lost that the next bag change would not remove anyway. But a diagnostic that changes the state it reports on can mislead a bug hunt.
- **Reachability:** Any player who runs `/tc diagnostics` (a documented reserved verb) while standing up.
- **Fix direction:** have the report read the stored list's size and the source through side-effect-free accessors (`#store()`, Holdings' `current()`), or correct the comment.

### F-005: The shopping window's − button can still delete an entry the bags do not cover, on a stale bank count `[correctness]`

- **Where:** `modules/Shopping.lua:193` (`entry.n = need > 0 and outstanding(entry) or 0`) and `:195` (`if entry.n == 0 then table.remove(list, i) end`). `outstanding` subtracts `NS.Holdings:Owned`.
- **Problem:** C01 (2026-12-07) set the rule that only the bags remove an entry and the bank and alts only hide one. `SetNeed` keeps the older rule. A − that brings `need` down to what the bags plus bank plus alts hold deletes the entry, and the 2026-12-07 verifier noted that the data addon's bank count can lag a withdraw by one callback. `docs/known-limitations.md:45` documents the − removal, but not the stale-count case.
- **Impact:** Right after a bank withdraw, a − click can remove an entry that is still short in the bags. Turning *Count the bank and alts* off afterwards does not bring it back.
- **Reachability:** Any player with Loot History or Syndicator and `list.elsewhere` on, who clicks − in the shopping window within the data addon's refresh window after a bank withdraw.
- **Fix direction:** remove on `bagsLeft == 0` only, as `reconcile` does, and let `n == 0` with `bagsN > 0` hide the entry.

### F-006: The row re-hook test cannot tell "the client reset the row's scripts" from "another addon hooked it after us", so hooks can stack `[design]` (unverified)

- **Where:** `modules/RecipeList.lua:610-613` (`local ok, now = pcall(row.GetScript, row, "OnEnter")`, `if not ok or (d.hooked ~= nil and now == d.hooked) then return end`, `pcall(row.HookScript, row, "OnEnter", rowEnter)`).
- **Problem:** If any other addon `HookScript`s a recipe row after TradeCraft, `GetScript` returns a new wrapper. The next row init then hooks `rowEnter` and `rowLeave` a second time. If that addon re-hooks on change too, the two ping-pong and add one hook pair per init each. `RL.Rehooks()` counts the cases but nothing caps them.
- **Impact:** Duplicate tooltip builds per hover. In the ping-pong case the per-row hook chain also keeps growing for the session.
- **Reachability:** Only a player running another addon that `HookScript`s Professions recipe rows during their init. No roster addon is known to, so this is **unverified**. `/tc probe`'s rehook count is the in-game evidence.
- **Fix direction:** keep a weak-keyed set of rows already hooked and guard the hook body with a per-row generation, so a script reset is detected without reading `GetScript` identity.

### F-007: Five perf brackets allocate a closure on every call, capture on or off `[perf]`

- **Where:** `modules/RecipeList.lua:939` (`bracket("rows", function() box:ForEachFrame(paintRow) end)`), `modules/ReagentBadges.lua:349` (`bracket("badges", function() paint(recipeID) end)`), `modules/TreeView.lua:676` (`bracket("tree", function() self:Paint() end)`), `modules/TreeView.lua:696` (`bracket("tree", function()`) and `modules/Tooltip.lua:379` (the library-absent fallback, `bracket("tooltip", function() write(tip, id) end)`).
- **Problem:** performance-§2 says a dormant bracket costs "no call, ... no allocation". `NS.PerfBracket` itself is gated (`core/PerfSetup.lua:25-26`), but these call sites build a fresh closure to hand it before the gate is read. Counts, Known, Shopping and the Have mats pass pass a named upvalue function and allocate nothing.
- **Impact:** One small closure per repaint. That is negligible next to the work, but it breaks the zero-overhead claim, which `bracketOff` pins only for an empty, pre-built function.
- **Reachability:** Every player, on each repaint of the recipe rows, the badges and the tree.
- **Fix direction:** hoist each body into a file-level function that reads its arguments from upvalues set just before the call, the shape `modules/Shopping.lua:314-317` already uses.

## Upstream

### F-008: LibKa0s publishes no skin-token color escape, so TradeCraft hand-rolls one `[upstream]` (LibKa0s, `Skin.lua`)

- **Where:** `core/SkinSetup.lua:162` (`function NS.SkinEscape(token, text)`). Its own comment says "LibKa0s publishes no escape helper ... so this builds its own".
- **Problem:** A rounded, clamped `|cff…|r` escape for a skin token is generic Ka0s chrome. Every consumer that writes colored inline text needs it, and each builds its own copy (the 2026-12-07 C12 fix consolidated three local copies into this one).
- **Impact:** None at runtime. It is one more local copy that can drift from the library's color resolution.
- **Reachability:** A maintenance note; no runtime effect.
- **Fix direction:** *upstream, not a local edit.* Add an additive `Escape(token, text)` member to LibKa0s-Skin-1.0 in the LibKa0s repo, bump `Skin.lua`'s minor, release, then re-vendor the whole folder here as its own commit and point `NS.SkinEscape` at it (keeping the local body as the degradation stub). Per the owner's 2026-12-08 instruction, this is recorded here for review rather than filed as an issue.

---

**Non-findings checked this pass:** the cross-addon pass (above). Holdings stands down and hooks a late source, as C02 and C04 intended, and the new cases are falsifiable (`-- red under:` comments present). The `ForeverDB` degradation stub answers every member the addon calls (`Available`, `IsLoaded`, `Status`, `FullStatus`, `LoadFull`, `ItemSources`, `SkinnedFrom`, `Spots`, `Object`). The scoped source has no literal strata or level calls, no raw `print` outside the library-absent printer, no interface-number or `WOW_PROJECT_*` reads, no named frames other than the binding button, and no `setmetatable` on a widget. The only `OnUpdate` is the scroll-drag one (F-003), and it is cleared on mouse-up and hide. Merchant buys run only from the Buy click, refused in combat. The `HandleModifiedItemClick` post-hook drives no Blizzard handler (events-frames-taint-§10).
