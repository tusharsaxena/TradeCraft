# Findings: principal review, 2026-12-07

**Verdict: minor issues, with one High functional bug.** The shopping list can delete an entry that is still short after a bank withdraw, and a scratch repro reproduces it. Nothing is Critical. The green gate is red at HEAD on one docs case.

**Resolved scope:** `all`, the whole addon at `20d397e` (branch `review/2026-12-07-sweep`). That covers authored Lua under `core/`, `modules/`, `settings/`, `defaults/`, `locales/` and `tests/` (excluding `tests/_kit/`), plus the TOC, the docs they cite, and the descriptor and stub seams onto `libs/`. Most of the reading went to code added since the last review bundle (`3def647`, 2026-12-04): bank and alt counts, rounds 3 to 5d, the tree's right pane, the side button and the shopping and tracker quantity controls.

Profile: `wow`, kind `addon` (detector run in this session). The standards cross-check used a network fetch of WowAddonStandards `master`, **v2.126.0 (2026-12-04)**. The sibling checkout was not used because its HEAD `e2437dd` is not origin `master` `a390e6c`.

## Measurement run

All runs went through `~/.claude/dev-copilot/bin/ka0s-bounded` from the repo root. Output was written to a session scratch path, never into the repo.

| Suite | Result | Command / detail |
|---|---|---|
| luacheck | **pass**: 0 warnings / 0 errors in 121 files | `ka0s-bounded luacheck .` |
| Headless suite, run 1 | **fail**: 753 passed, 1 failed, 1 skipped (755) | `KA0S_KIT_CLIENT=forever ka0s-bounded lua tests/run.lua`. The failing case is `docs: the hub links every design spec and plan under docs/superpowers`, with message `not linked: superpowers/plans/2026-12-07-review-sweep.md`. The skip is the declared diagnostics-contract skip. |
| Headless suite, run 2 (alone, minutes later) | **fail**: 752 passed, 2 failed, 1 skipped | Same command. The extra failure is `eol: every tracked file carries the terminator .gitattributes declares for it` on `docs/superpowers/plans/2026-12-07-review-sweep.md` ("declared crlf, but 27 of 27 terminators are bare LF"). That file went from clean to ` M` between the runs: the orchestrating session edited it while this review ran. It is an in-flight working-tree state, not a defect at HEAD, but it **will** red the gate if committed as is (see F-002). |
| Test-case inventory | **pass, no drift** | `KA0S_KIT_CLIENT=forever ka0s-bounded lua tests/run.lua --list` to scratch, then `diff` against `docs/test-cases.md` with CRs stripped gave empty output. Total 754, Skipped 1. |
| Offline perf runner | **ran** (exit 0) | `KA0S_KIT_CLIENT=forever ka0s-bounded lua tests/perf.lua`. The zero-overhead pin holds: `bracketOff` and `bracketAbsent` both allocate 0.0 bytes/iter. For orientation only: `barRefresh200` 103,385 B/iter, `bagStorm` 60,124 B/iter, `recipeIndexBuild` 1,274,017 B once. |
| Complexity (sighted, kit rev 70) | **pass** (non-gating): 2 warnings, max CCN 24, 3506 functions, 27,056 NLOC, no blind files, no crashed files | `KA0S_KIT_CLIENT=forever ka0s-bounded bash tests/_kit/run-automated-tests.sh --suite complexity --no-bundle`. The warned functions came from the runner's shadow plus the fixed lizard invocation in scratch: `rowEnter@409-451 modules/RecipeList.lua` CCN 24 and `TR.CountText@91-104 modules/TreeRows.lua` CCN 21. |
| `make test` | **not applicable** | There is no root `Makefile`. |
| Vendor sync | **pass** | `libs/LibKa0s/` was diffed against `git -C ../LibKa0s archive v1.127.0 LibKa0s` with `diff -rq --strip-trailing-cr`. They are identical except for `media/icons/*` and `media/sounds/callout` that are absent here, which is the pruning the `CLAUDE.md` icon list records. `tests/_kit/` against `testkit/` at the same tag: identical. |
| Cross-addon, class 1 (slash tokens) | **clean** | 20 roster rows plus TradeCraft give 40 roots, with no duplicate from `cut -f1 roots \| uniq -d`. TradeCraft registers `tc` and `tradecraft`. Raw `SLASH_*` assignments in TradeCraft's TOC load list: none. |
| Cross-addon, class 2 (vendored minors) | **3 distinct lines** (non-finding) | 19 addons vendor v1.124.1, 1 vendors v1.126.0, TradeCraft vendors v1.127.0. A re-vendor sweep is in progress. LibStub takes the highest minor, and TradeCraft's copy is the newest. |
| Cross-addon, class 3 (payload bytes) | **skipped** | Three tags are in use, so a byte-identity diff between consumers measures the sweep, not an edit. TradeCraft's own copy was checked against its tag above. |
| Cross-addon, class 4 (`## Interface:`) | **clean** | Forever slot `16001` × 18 and Retail slot `120105` × 3. TradeCraft's TOC has `16001`. |
| Roster | **gap** | `roster_clients.py TradeCraft` prints "addon TradeCraft is not in the roster" (F-013). |

These committed artifacts disagree with today's run:

- **README `Tests` badge** (`754/754_passing`, `README.md:6`). Today's run at HEAD passes 753 of 754, because of F-002's docs case.
- **`docs/automated-tests/RESULTS.md` / newest bundle `20261205-144629`.** Its `manifest.json` stamp is commit `3f820d3`, which the runner reports as 32 commits behind HEAD. Its watch list says "None". The fresh run warns on two functions (F-005). The record is stale, not non-compliant: it regenerates at release.
- **`docs/performance.md`** carries no figures, so there is nothing to drift. It lists no scenario for the Holdings-active recipe-row paint (F-011).

---

## High

### F-001: A bank withdraw (or turning Count the bank and alts on) silently deletes shopping-list entries `[correctness]`

- **Where:**
  - `modules/Shopping.lua:80-82` (`if n == 0 and (tonumber(e.n) or 0) > 0 then table.remove(list, i)`)
  - `modules/Shopping.lua:67-70` (`return math.max(0, need - NS.Holdings:Owned(entry.itemID))`)
  - `modules/Shopping.lua:301` (the `BAGS_CHANGED` reconcile)
  - `modules/Holdings.lua:100-101` (`local key = source .. ":" .. generation` / `if key ~= cacheKey then cache, cacheKey = {}, key end`)
  - `modules/Holdings.lua:163-166` and `:186`: Holdings' `BAGS_CHANGED` handler only *arms* a 0.2 s timer, so the holdings cache keeps the old bank count until it fires.
- **Problem:** The reconcile removes an entry whenever its outstanding count falls to 0 "from above". Outstanding includes the bank and alt counts. On `BAGS_CHANGED`, the bag count is fresh but the Holdings cache is still from the previous generation. So the moment after a bank withdraw, the same items are counted twice, in the bags and in the bank, and the entry is removed. The later holdings bump corrects the numbers, but the entry is already gone. The settings switch has the same effect deterministically: `settings/Pages.lua:40` (`onChange = function() NS.Holdings:Changed(); listChanged() end`) turns on counting, which pushes covered entries to 0 from above and deletes them. Turning the switch back off does not bring them back.
- **Impact:** A list the player built is lost (`db.char.shopping`), and the vendor trip then misses mats that are still needed.
- **Reachability:** Any player with Ka0s Loot History or Syndicator installed and the default `list.elsewhere = true` (`defaults/Profile.lua:30`). It is hit when they withdraw a listed reagent from the bank while it is still short, or when they turn *Count the bank and alts* back on.
- **Evidence:** a scratch repro was run on a `git archive HEAD` copy, never in the repo. The added case puts 3 ore in the bank and 2 in the bags with 6 needed (n = 1). It then withdraws the 3 (bank 0, bags 5, data addon already correct) and fires `BAG_UPDATE_DELAYED` and the timers. The result was `FAIL REPRO: a bank withdraw does not take an entry off that is still short — still 1 ore short after the withdraw, so the entry stays`. The control case `shopping: with Loot History, what the bank and alts hold is not left to buy` PASSES on the same copy.
- **Coverage:** that suite covers the subtraction but no case covers removal on a holdings-driven drop, so the inventory claims nothing over this path.
- **Fix direction:** Only the bags may take an entry off. Holdings may lower the shown `n` but never remove. The Holdings cache must also not outlive a bag generation. See C-1.

## Medium

### F-002: The green gate is red at HEAD, because the sweep's own plan was committed unlinked `[tests]` `[docs]`

- **Where:** `tests/test_docs.lua:213` (`test("docs: the hub links every design spec and plan under docs/superpowers", ...)`). Commit `20d397e` added `docs/superpowers/plans/2026-12-07-review-sweep.md` without a link in `docs/ARCHITECTURE.md`. That file currently links plans up to `2026-12-06-tradecraft-recipe-tree-round5.md` at `docs/ARCHITECTURE.md:42`.
- **Problem:** A commit landed without the `CLAUDE.md` gate (`0 failed`). The working-tree edit of the same file in progress is LF on disk under a `crlf` pin, which reds the `eol` case as well.
- **Impact:** Every later commit on this branch starts from a red gate, and the README badge overstates the pass count.
- **Reachability:** Developers and the commit gate only, with no runtime effect. Capped at Medium.

### F-003: While disabled, Holdings keeps its data-addon callbacks registered and keeps arming timers `[correctness]` (slash-commands-§7)

- **Where:**
  - `modules/Holdings.lua:172-183`: `H:Hook()` registers Loot History's `HoldingsChanged` and Syndicator's `BagCacheUpdate` / `MailCacheUpdate`.
  - `modules/Holdings.lua:188-189`: the stand-down step only clears `pending`.
  - `modules/Holdings.lua:163-166`: `H:Changed()` has no stood-down check.
- **Problem:** Both registries have a real unregister: Loot History's CallbackHandler `UnregisterCallback` (`LootHistory/modules/HoldingsAPI.lua:191`) and Syndicator's `CallbackRegistry`. Neither is called at stand-down. Each change event from the data addon therefore arms an AceTimer on a disabled addon, which then bumps the generation and sends `HOLDINGS_CHANGED`. §7 requires that every registration the addon owns is unregistered, not gated, and that every timer is canceled.
- **Impact:** A disabled TradeCraft keeps waking on every Loot History or Syndicator holdings change. The player cannot see it, but it is exactly the cost §7 exists to remove.
- **Reachability:** Any player with Loot History or Syndicator who disables TradeCraft (`/tc disable` or the panel checkbox), on every loot or bag change their data addon reports.
- **Coverage:** `tests/test_disabled.lua` installs no holdings source, so its registration-set assertion never sees these registrations.

### F-004: A data addon not ready at enable is never hooked for the session, and the owned-crafts memo ignores a change of source `[correctness]` (unverified timing)

- **Where:**
  - `modules/Holdings.lua:191-192`: `H:Hook()` is called only from the stand-up step. Its only other caller is `tests/test_holdings.lua:150`.
  - `modules/Holdings.lua:177-178`: no `reg` is returned while Syndicator's `IsReady()` is false (`core/Compat.lua:890`).
  - `modules/Craftability.lua:235-236`: the memo key is `NS.Counts:Generation(), NS.Holdings:Generation(), NS.Known:Version(), NS.RecipeFacts:Version()`, with no source.
- **Problem:**
  - If Syndicator reports `IsReady() == false` when TradeCraft's `OnEnable` runs, its cache-update callbacks are never registered, and later Syndicator updates never bump the generation.
  - When the source starts answering mid-session, `Holdings:Elsewhere` notices, because its key includes the source. `Craft:Owned` keeps the answers it made with no source until the next bag change.
- **Impact:** The recipe-list hint, the row tooltip's `With …` line, the tree chip and the footer's Fetch can show stale bank and alt counts until the bags next change.
- **Reachability:** Players using Syndicator (not Loot History), if Syndicator becomes ready after TradeCraft's `OnEnable`. Whether it does depends on Syndicator's own init order and the shared PLAYER_LOGIN dispatch, and was **not verified**. Loot History loads alphabetically earlier and is enabled first by AceAddon, so it is probably unaffected.

### F-005: Two functions are above CCN 15 that the committed record does not list `[complexity]`

- **Where:**
  - `modules/RecipeList.lua:409-451` (`local function rowEnter(row)`), CCN 24, 43 NLOC.
  - `modules/TreeRows.lua:91-104` (`function TR.CountText(node)`), CCN 21, 13 NLOC.
- **Problem:** Both arrived after the newest record (`20261205-144629` @ `3f820d3`, watch list "None"). They come from round 5b to 5d's tooltip and the bank/alt chip.
  - `TR.CountText`'s CCN is mostly dense defaulting (`node.have or 0` six times, plus `and`/`or` selects). The decisions themselves are few.
  - `rowEnter` has real branching: guards, the per-reagent fit loop, the bar, profit, the owned line and the min-width relayout.
- **Impact:** These are the two functions most likely to break in the next tooltip change, and `rowEnter` mixes measuring, line building and GameTooltip mutation.
- **Reachability:** Maintainers only, with no runtime effect.

## Low

### F-006: Opening the Professions window while disabled arms an AceTimer `[correctness]` (slash-commands-§7)

- **Where:** `modules/RecipeTree.lua:596` (`if shown then NS.addon:ScheduleTimer(function() NS.TreeReopen.Update() end, 0) end`) inside `RT.OnHostShown`. It is reached from the follower's `OnShow` (`modules/RecipeTree.lua:660`), which stays scripted while the addon is stood down.
- **Problem:** `hostShown` and `TR.Wanted` both refuse while stood down, but the zero-delay timer is armed unconditionally.
- **Impact:** One wasted timer per Professions-window open on a disabled addon, which §7 forbids.
- **Reachability:** Any player who disabled TradeCraft and then opens a profession.

### F-007: If the data addon cannot say who "me" is, the current character's bags count again as "alts" `[correctness]`

- **Where:**
  - `modules/Holdings.lua:60-66`: a failed `HolderInfo` gives `info = {}`, so `isCurrent` is false and the holder's bags, bank and mail go to `alts`.
  - `modules/Holdings.lua:78-87`: a failed `GetCurrentCharacter` gives `me = nil`, so every character is an alt.
- **Problem:** The current character's bags are already counted by `NS.Counts`, so they are counted twice.
- **Impact:** Inflated hint, Fetch and shopping numbers, which feeds F-001's removal.
- **Reachability:** Only when the data addon raises or answers nil on its identity read. This was not observed with either addon.

### F-008: Three hand-rolled color-escape builders, and one of them does not round or clamp `[design]`

- **Where:**
  - `modules/RecipeList.lua:325-330` (`local function tinted(token, text)`)
  - `modules/TreeCard.lua:83-88` (`local function tint(token, text)`)
  - `modules/TreeRows.lua:102` (`("|cff%02x%02x%02x%s|r"):format(r * 255, g * 255, b * 255, chip)`)
- **Problem:** The first two are byte-for-byte the same helper. The third truncates rather than rounds and does not clamp.
- **Impact:** The chip's color can be one step off the tooltip's for the same token. It is also a third place to fix when the escape changes.
- **Reachability:** Every player with a holdings source who sees the tree chip. The visual difference is at most one color step.

### F-009: Locale format keys used as separators `[locale]`

- **Where:** `modules/RecipeList.lua:355` (`table.concat(parts, L["%s · %s"]:format("", "")) .. L["%s · %s"]:format("", "")`).
- **Problem:** The code formats a two-slot key with empty strings to get `" · "`, and appends a trailing separator the same way.
- **Impact:** A translator who reorders `%s · %s` changes the separator in a way nobody intended. It is also unreadable.
- **Reachability:** enUS only today: `locales/enUS.lua` is the only locale. No runtime effect now.

### F-010: The *Count the bank and alts* tooltip does not name the source as the design says `[ux]`

- **Where:** `settings/Pages.lua:37-38` (a static desc: "...through Ka0s Loot History (recommended) or Syndicator..."). The spec, `docs/superpowers/specs/2026-12-06-bank-alt-counts-design.md:57-58`, says "its tooltip names the source or recommends installing Loot History".
- **Problem:** The tooltip never says which data addon is actually answering.
- **Impact:** A player with both data addons cannot tell which one is counting without running `/tc probe`.
- **Reachability:** Any player who hovers the setting.

### F-011: The Holdings-active row paint and the row tooltip have no offline scenario `[perf]` (unverified)

- **Where:**
  - `modules/RecipeList.lua:667` (`showHint`: `owned, marks = RL.Owned(d.recipeID)`, on every row init).
  - `modules/Craftability.lua:235` (`table.concat` builds a fresh memo key on every `Craft:Owned` call).
  - `tests/perf.lua` has no Holdings or Loot History scenario (`grep -n 'holding\|Owned\|elsewhere' tests/perf.lua` prints nothing).
- **Problem:** Every scrolled row now runs `Craft:Evaluate`, then `Craft:Owned` with a string allocation, then Holdings reads that pcall into the data addon per holder. None of this is measured. `haveMatsPass` and `bagStorm` run with no holdings source.
- **Impact:** The scroll cost with Loot History installed is an assertion, not a number.
- **Reachability:** Any player with a holdings source, on every recipe-list scroll.

### F-012: `docs/scope.md` still lists bank and alt counts as out of scope `[docs]`

- **Where:** `docs/scope.md:46` (`- **Count the bank or alts.** Counts are the character's bags only (TradeCraft#1).`), under the doc's does-not list.
- **Problem:** The feature shipped in `2c7c3d5`, and `docs/known-limitations.md:35-41` describes it.
- **Impact:** The scope doc contradicts the README and the limitations doc.
- **Reachability:** Doc text only, with no runtime effect.

## Upstream (does not land in this repo)

### F-013: TradeCraft is missing from the standard's roster `[upstream]` (WowAddonStandards, `standards/ADDONS.md`)

- **Where:** the *In-scope addons* table in WowAddonStandards `standards/ADDONS.md`. Its 20 rows do not include TradeCraft. `python3 <plugin>/scripts/roster_clients.py TradeCraft` prints `addon TradeCraft is not in the roster`.
- **Problem:** The repo's `CLAUDE.md` declares roster Clients `Forever` (clients-§9), but the roster has no such row. Collection tooling that reads Clients from the roster (the Forever-profile switch, the cross-addon pass) cannot resolve this addon.
- **Impact:** Collection-wide passes skip TradeCraft unless someone adds it by hand, as this review did.
- **Reachability:** Tooling and reviewers only, with no runtime effect.
- **Remedy:** Add the row in the WowAddonStandards repo and release the standard. This is **not** a local edit in TradeCraft.
