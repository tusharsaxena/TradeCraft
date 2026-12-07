# Collated findings — 2026-12-07 review sweep

Sources: `docs/audits/2026-12-07/` (A-TC-*) and `docs/reviews/2026-12-07/` (R-F*). Each finding was
verified by an independent skeptic against the code at 20d397e. LibKa0s v1.127.0 is the newest tag:
no re-vendor needed.

| ID | Sev | Verdict | Title | Sources | Disposition |
|---|---|---|---|---|---|
| C01 | high | Confirmed | A bank withdraw, or turning 'Count the bank and alts' on, silently deletes shopping entries that are still short | R-F001 | Fix — owner: bags remove, holdings hide (option a) |
| C02 | medium | Confirmed | A disabled TradeCraft keeps Loot History and Syndicator callbacks registered and keeps arming timers, and the disabled-state test cannot catch it | A-TC-16, A-TC-16a, R-F003 | Fix |
| C03 | medium | Confirmed | The green gate is red at HEAD: the sweep plan is not linked from the hub, its working copy is LF, and the README badge overstates the pass count | A-TC-20, R-F002 | Fixed in the bundle commit |
| C04 | medium | Confirmed | A data addon that is not ready at enable is never hooked, and the owned-crafts memo ignores a source change | R-F004 | Fix |
| C05 | medium | Confirmed | Two functions are above CCN 15, the test record is 32 commits stale, and four files sit in the 1000-1500 band with no disposition | A-TC-21, R-F005 | Fix |
| C06 | low | Confirmed | The shopping window is built as a companion with no settings mark, but it fails the companion tests | A-TC-19 | Fix — owner: add the settings gear |
| C07 | low | Confirmed | There are 11 bus messages but no docs/message-bus.md, and the docs map says 'Not applicable' | A-TC-17 | Fix |
| C08 | low | Confirmed | The hub's prose says the tracker is MEDIUM and not toplevel, which contradicts the code and the hub's own register row | A-TC-18 | Fix |
| C09 | low | Confirmed | .pkgmeta has no ignore line for the root .superpowers/ tooling directory | A-TC-22 | Fix |
| C10 | low | Confirmed | Opening the Professions window while disabled arms a zero-delay AceTimer | R-F006 | Fix |
| C11 | low | Confirmed | When the data addon cannot identify the current character, its bags are counted again as alts | R-F007 | Fix |
| C12 | low | Confirmed | Three hand-rolled color-escape builders, one of which neither rounds nor clamps | R-F008 | Fix |
| C13 | low | Confirmed | A two-slot locale format key is formatted with empty strings to get a separator | R-F009 | Fix |
| C14 | low | Confirmed | The 'Count the bank and alts' tooltip does not name the active source, as the spec says it should | R-F010 | Fix spec to match code; file a LibKa0s issue for function tooltips |
| C15 | low | Confirmed | There is no offline perf scenario for the recipe-row paint and tooltip when Holdings is active | R-F011 | Fix |
| C16 | low | Confirmed | docs/scope.md still lists bank and alt counts as out of scope | R-F012 | Fix |
| C17 | low | Refuted | TradeCraft is missing from the standard's roster (upstream, WowAddonStandards) | R-F013 | Refuted — upstream roster already lists TradeCraft (local WowAddonStandards clone was 4 behind); no change |
| C18 | nit | Confirmed | The flyout's GLOBAL_MOUSE_DOWN is registered raw rather than through NS.SafeRegisterEvent | A-Info (checked and not filed) | Fix |

## Detail

### C01 — A bank withdraw, or turning 'Count the bank and alts' on, silently deletes shopping entries that are still short

- Files: modules/Shopping.lua:67-70, modules/Shopping.lua:76-88, modules/Shopping.lua:80-82, modules/Shopping.lua:296-302, modules/Holdings.lua:100-101, modules/Holdings.lua:163-166, modules/Holdings.lua:186, settings/Pages.lua:40, defaults/Profile.lua:30
- Finding: reconcile() removes an entry whenever outstanding() drops to 0 from above (Shopping.lua:80-82), and outstanding() subtracts NS.Holdings:Owned, which includes bank and alt counts (:67-70). On BAGS_CHANGED the bag count is fresh, but the Holdings cache key is source..':'..generation (Holdings.lua:100), so the old bank count lives on until the 0.2 s debounced bump. After a withdraw the items are counted twice and the entry is deleted. The HOLDINGS_CHANGED reconcile (:302) and the settings toggle (Pages.lua:40 onChange -> listChanged) delete covered entries the same way, and every time; switching the setting off does not bring them back. The review reproduced it with a scratch test on a git-archive copy. I confirmed every line ref at 20d397e.
- Fix: C-1a: only the bags remove an entry. Track bagsLeft = max(0, need - NS.Counts:Have(itemID)) in a new per-entry field e.bagsN, which defaults to need when absent, so no migration. Remove only when bagsLeft == 0 and (e.bagsN or need) > 0. Holdings only lowers the shown n, so an entry at n==0 with bagsN>0 stays stored and hidden. SH:SetNeed's player removal (:181) is unchanged. C-1b: the Holdings cache key gains NS.Counts:Generation(), so no answer outlives a bag generation. Tests: 'a bank withdraw does not take off an entry still short' (red under the old rule) and 'turning Count the bank and alts on hides a covered entry and off shows it again'. Regenerate docs/test-cases.md and update the README badge in the same commit.
- Verifier notes: C-1a is the fix that carries the weight. Get these details right:
(1) merge() (Shopping.lua:120-131) and SH:SetNeed (:175-186) MUST write e.bagsN = max(0, need - Counts:Have) whenever they set need/n. If they don't, a new entry the bags cover at add time has no bagsN. It then falls back to need (>0) and is deleted on the next reconcile. That breaks the 'covered from its first add stays at 0' rule (header :17-19).
(2) The 'defaults to need when absent, no migration' fallback is wrong for stored entries that already sit at n==0 (bag-covered from first add, kept so they share a stack). With fallback = need > 0 and bagsLeft == 0, the first reconcile after the upgrade deletes them. Fall back to the stored e.n instead (tonumber(e.bagsN) or tonumber(e.n) or 0). That keeps 'falls to 0 from above' semantics with no migration.
(3) C-1b (adding NS.Counts:Generation() to the Holdings cache key) is only a partial fix. The data addon's own bank snapshot (Loot History or Syndicator) can still be stale until its callback fires, so the withdraw double count can come back for one HOLDINGS cycle. C-1a is what stops the deletion. Keep C-1b, but don't rely on it.
(4) Rewrite the module header (:15-21) to say that holdings lower only the shown n and only the bags remove an entry. The test at test_shopping.lua:1061 should still pass. In the toggle test, also assert that SH:List() hides the n==0 entry and that it comes back with n>0 once the setting is off.

### C02 — A disabled TradeCraft keeps Loot History and Syndicator callbacks registered and keeps arming timers, and the disabled-state test cannot catch it

- Files: modules/Holdings.lua:163-166, modules/Holdings.lua:172-183, modules/Holdings.lua:189, modules/Holdings.lua:190-195, core/TradeCraft.lua:143-154, tests/test_disabled.lua, tests/test_holdings.lua:37, tests/test_holdings.lua:57, docs/data-flow.md:45-46
- Finding: H:Hook registers HoldingsChanged on Loot History's API and BagCacheUpdate/MailCacheUpdate on Syndicator's registry (:172-183), and it runs on every stand-up (:192). The stand-down step only clears pending (:189), and NS.StandDown does not reach third-party callback registries. While disabled, each callback runs H:Changed (:163), which has no stood-down check. That arms an AceTimer after CancelAllTimers, and bump then sends HOLDINGS_CHANGED. This violates slash-commands-§7 and anti-pattern #85 (MUST). test_disabled.lua installs no holdings source, so its registration-set assertions cannot go red (testing-§12). The UnregisterCallback mocks in test_holdings.lua (:37, :57) are never asserted.
- Fix: C-3: have H:Hook remember the tables it registered on (hookedLH, hookedReg). Add H:Unhook(), which calls hookedLH.UnregisterCallback(H, 'HoldingsChanged') and hookedReg:UnregisterCallback('BagCacheUpdate'/'MailCacheUpdate', H) under pcall, then resets hooked = {}. The stand-down step becomes pending = nil; H:Unhook(). Add an NS.IsStoodDown() guard at the top of H:Changed as a backstop. Check Loot History's v1 unregister signature before writing the call. Tests: install both fakes in test_disabled.lua before the baseline so steps 1, 3 and 11 read their registries. Add a holdings case asserting that disable leaves zero entries in both registries, that firing a callback arms no timer and sends no message, and that enable re-registers (+1 case). Update the stand-down list in docs/data-flow.md, the inventory and the badge.
- Verifier notes: The proposed fix is correct and fits the standard. Points to watch:

1. **Loot History unregister call.** Register uses a dot call with the owner as the first argument: lh.RegisterCallback(H, event, fn). The unregister is probably lh.UnregisterCallback(H, "HoldingsChanged"). The test fake ignores its first argument, so check the real Ka0s Loot History v1 docs before writing the call. Reuse the remembered API table, not a fresh Compat.LootHistoryAPI() call: that returns nil once IsAvailable goes false, which would leave the callback registered.

2. **Syndicator unregister call.** Syndicator's registry is a CallbackRegistryMixin, so the call is reg:UnregisterCallback(event, owner), with H as the owner. Wrap each call in pcall.

3. **Reset the latch.** H:Unhook must reset `hooked = {}` so that the next stand-up registers again.

4. **Test fakes.** The fakes' UnregisterCallback clears by event alone. For the tests, make them check the owner, or the tests could pass with the wrong owner.

5. **Backstop guard.** Put the NS.IsStoodDown() guard at the top of H:Changed. This also covers BAGS_CHANGED on the bus, which BusStandDown already removes, so that path is not a live bug today.

6. **test_disabled.lua.** Install both fakes before the baseline is captured, or the registration-set diff will not include them. Also assert that firing a callback while disabled arms no timer (M's timer list, if the kit exposes one) and sends no HOLDINGS_CHANGED.

7. **Docs.** Update the stand-down wording in docs/data-flow.md (around line 43, in the holdings paragraph), the test inventory and the test-count badge, which goes up by one case.

### C03 — The green gate is red at HEAD: the sweep plan is not linked from the hub, its working copy is LF, and the README badge overstates the pass count

- Files: tests/test_docs.lua:213, docs/ARCHITECTURE.md:41-42, docs/superpowers/plans/2026-12-07-review-sweep.md, README.md:6
- Finding: Commit 20d397e added docs/superpowers/plans/2026-12-07-review-sweep.md without linking it from docs/ARCHITECTURE.md, which links every earlier plan; the round 5 plan is at :42. That fails 'docs: the hub links every design spec and plan under docs/superpowers' (test_docs.lua:213). The working copy of the plan is bare LF under the repo's eol=crlf pin, which also fails the eol case while it is being edited. Result: 752 passed, 2 failed, 1 skipped. The README badge reads 754/754 passing.
- Fix: C-2: link the plan from the hub's Overview next to the round 5 plan link. Get the plan file to disk as CRLF, either by writing it CRLF or with rm + git checkout -- after commit. Re-run KA0S_KIT_CLIENT=forever lua tests/run.lua to 0 failed before any other commit. The badge then reads true, and it moves with each later case addition.
- Verifier notes: - **Where the link goes:** put it in docs/ARCHITECTURE.md right after the bank and alt counts spec sentence (around line 43-44), or next to the round 5 plan link at :42. It must use the exact form `(superpowers/plans/2026-12-07-review-sweep.md)`, because the test does a plain substring match on `(rel)`.
- **CRLF fix:** the plan already has uncommitted edits (M in git status), so do the rm and `git checkout --` only after those edits are committed, or the edits are lost. Otherwise convert in place, for example with `sed -i 's/$/\r/'` on a file that has no CRLF yet. Check the counts with `tr -dc '\r' < file | wc -c` against `tr -dc '\n'`, not with `file`.
- **Badge:** after the fix the run should read 754 passed, 1 skipped, 755 total. Make sure the badge's convention (passed/total versus passed/run) matches what the docs/test checks expect, and update it whenever cases are added during the sweep.

### C04 — A data addon that is not ready at enable is never hooked, and the owned-crafts memo ignores a source change

- Files: modules/Holdings.lua:172-183, modules/Holdings.lua:191-192, core/Compat.lua:890, modules/Craftability.lua:235-236
- Finding: H:Hook runs only from the stand-up step. SyndicatorAPI returns nil while Syndicator's IsReady() is false (Compat.lua:890). If Syndicator becomes ready after TradeCraft's OnEnable, its cache callbacks are never registered for the session, and its updates never bump the Holdings generation. Holdings:Elsewhere's cache key includes the source, but Craft:Owned's memo key (Craftability.lua:235-236) does not, so the recipe-list hint, the row tooltip's 'With' line, the tree chip and Fetch stay stale until the next bag change. The timing is unverified: it depends on Syndicator's init order.
- Fix: C-4: H:Source() (or the first read) calls H:Hook() when it finds an unhooked source while the addon is standing up, which is safe because Hook is idempotent. It also remembers the last source seen, and a change of source calls H:Changed() so the generation bumps once, which also invalidates Craft:Owned's memo. Respect the stood-down state from C02. Test: Syndicator is not ready at enable and becomes ready later; a read hooks it and BagCacheUpdate then bumps the generation (+1 case). Update the inventory and badge.
- Verifier notes: Traps in the proposed lazy hook in H:Source():
(1) H:Source() runs on every read: Active(), Elsewhere(), /tc probe and diagnostics, and possibly while stood down. Gate both the hook and the H:Changed() arm on `not NS.IsStoodDown()`, or test_disabled's zero-armed-timers checks (and C-6's new one) will catch a leaked ScheduleTimer. CancelAllTimers ran at stand-down and will not run again.
(2) Seed the "last source seen" in the STAND_UP step, which bumps the generation anyway. If it starts as nil, the first read after enable arms a needless bump and an extra HOLDINGS_CHANGED repaint, and existing tests that count `sent` could move.
(3) Keep Source() cheap and free of side effects in the common path: compare to the last source and the hooked flag first, and only then call Hook/Changed.
(4) Arming H:Changed() in the middle of a paint is fine because it is debounced. Do not call bump() synchronously from a read.
A cleaner alternative to weigh: Syndicator's CallbackRegistry exists before IsReady and fires a "Ready" event. Compat could return the registry even while not ready, and Hook could register "Ready" (onChange) along with BagCacheUpdate and MailCacheUpdate at stand-up. That is event-driven and leaves no side effects on reads. It does not cover Loot History turning available later, so the lazy check in Source() is still needed for that.
Test: load the syndicator stub with IsReady false, then Core.new, Hook (or stand-up), then flip IsReady to true. Call H:Source() or H:Owned() and assert the callbacks are registered. Fire BagCacheUpdate, then __fireTimers, and assert generation +1 and sent == 1. Also assert that a source change alone (unready to ready, or Loot History unavailable to Syndicator) bumps once, so the Craft:Owned memo is invalidated. Add one case, regenerate docs/test-cases.md and move the README badge.

### C05 — Two functions are above CCN 15, the test record is 32 commits stale, and four files sit in the 1000-1500 band with no disposition

- Files: modules/RecipeList.lua:409-451, modules/TreeRows.lua:91-104, core/Compat.lua, modules/RecipeList.lua, tests/test_shopping.lua, tests/test_recipe_list.lua, docs/automated-tests/RESULTS.md:108, docs/automated-tests/RESULTS.md:115
- Finding: At HEAD the sighted complexity suite warns on rowEnter (RecipeList.lua:409-451, CCN 24) and TR.CountText (TreeRows.lua:91-104, CCN 21, mostly 'or 0' defaulting plus the chip). The newest record, 20261205-144629 at 3f820d3, is 32 commits behind, and RESULTS.md's watch-list tables both read 'None.' (:108, :115). Four files are in the layout-§1 1000-1500 band: core/Compat.lua 1002, modules/RecipeList.lua 1010, tests/test_shopping.lua 1079, tests/test_recipe_list.lua 1116 (line counts confirmed). This is a MUST at the next tag under automated-tests-§3/§4, performance-§10 and anti-pattern #51. Maintainers only.
- Fix: C-5 / TC-21.1-21.3: extract helpers from rowEnter, either reagentTipLines plus tipWiden or rowTipContext plus reagentTipLines. Extract elsewhereChip(bank, alts) from TR.CountText and read have/need into locals once. Keep behavior pinned by the existing tooltip and tree-chip cases, adding a characterization test first where coverage is thin (testing-§13). Confirm with run-automated-tests.sh --suite complexity --no-bundle: 0 warnings. Then write a disposition for each band file. Make the four-suite record at the end of the sweep or at release so RESULTS.md regenerates.
- Verifier notes: - **Run lizard through the bounded runner.** Use `/home/tushar/.claude/dev-copilot/bin/ka0s-bounded lizard ...`; a hook blocks bare lizard.
- **Gate on the sighted suite, not bare lizard.** Bare lizard is blind past Lua's `#` operator. The last record's ANALYSIS.md says the sighted shadow caught two functions above CCN 15 that bare lizard missed. Use `run-automated-tests.sh --suite complexity` (the sighted shadow) as the gate.
- **The CCN figures differ slightly.** Bare lizard reads `rowEnter` at 25, not 24. Lizard also reports `rowEnter`'s length as 602, which looks like a span misparse, so don't trust its NLOC/length for this function.
- **`TR.CountText`.** Read `have`/`need` into locals once (`local have, need = node.have or 0, node.need or 0`). Move the mark/color/chip assembly into a local `elsewhereChip(bank, alts)`. That alone should drop it well under 15.
- **`rowEnter`.** The reagent loop (the `elsewhereNote` prefix and the `RL.Fit` sizing) and the `SetMinimumWidth`/`Show`/`Tip.Replace` widen block are the natural extractions. Keep the `barLine` index calculation consistent with however many lines the extracted helper adds.
- **Dispositions and RESULTS.md.** The band dispositions belong in RESULTS.md's band table (ARCHITECTURE.md defers to it), and RESULTS.md is regenerated by a new four-suite record. So write the dispositions as part of that record's run, not by hand-editing RESULTS.md. Extracting from `rowEnter` may move `RecipeList.lua` (1010) back under 1000 or deeper into the band; re-count after the refactor.

### C06 — The shopping window is built as a companion with no settings mark, but it fails the companion tests

- Files: modules/ShoppingWindow.lua:8-9, modules/ShoppingWindow.lua:440, modules/ShoppingWindow.lua:455, modules/ShoppingWindow.lua:483, modules/Shopping.lua:233, settings/Slash.lua:42, docs/ARCHITECTURE.md:275
- Finding: The window is built with companion = true (:455), so HeaderButtons draws close alone. It fails the Owned test: it opens on MERCHANT_SHOW (Shopping.lua:233) and directly from /tc shop (Slash.lua:42), not only from a control on its owner. It fails the Bound test: it keeps its own saved position, char.shopPoint (:440, :483), and opens away from any vendor. The standalone-windows rule and anti-pattern #124 (MUST) say a window that fails any test carries the settings mark. The register has no waiver row. The hub's 'companion docked to MerchantFrame' wording (ARCHITECTURE.md:275) and the file header (:8-9) repeat the claim.
- Fix: Default: drop companion = true so the settings mark is drawn, targeting the shopping and tracker page. Extend the shopping window chrome test to expect settings before close, check that the title still clears three marks, and fix the header comment and the hub wording. Alternative: keep it gear-less and add a '## Documented deviations' row (standalone-windows companion rule).
- Verifier notes: One correction to the proposed fix: after the change the shopping window draws settings and close, two marks, not three, because it has no lock (ShoppingWindow.lua:448, "no lock"). The title check should be that `TradeCraft - Shopping List` still clears the settings and close marks at the window's width.

Fix steps:
1. In modules/ShoppingWindow.lua:455, drop `companion = true` and pass `settings = function() NS.OpenOptionsPanel("shop") end`, mirroring the tracker (modules/Tracker.lua:291). Do not rely on the library's default opener, which opens the root panel instead of the Shopping and tracker page.
2. Settings may open while the shopping window (window tier, toplevel) covers the panel. Consider hiding the window first (hideOnSettings, standalone-windows:42), or check this in smoke.
3. Rewrite the header comment at ShoppingWindow.lua:8-9.
4. Rewrite the hub text at ARCHITECTURE.md:275-283: it is no longer a companion. Its marks are settings and close through HeaderButtons, and it is an event- and slash-opened secondary window with a saved position. Line 288's conditional also needs revisiting, since the owner reading has now changed. A reviewer should decide whether the standalone-window placement MUSTs it skipped now need register rows (it already takes tier, toplevel, Escape and a persisted position, so likely none).
5. Sweep the other docs that still say companion: docs/module-map.md, docs/data-flow.md, docs/settings-panel.md, docs/schema.md, docs/test-cases.md, and smoke-tests SHOP-9.
6. Rewrite the test at tests/test_shopping.lua:527-540: expect hb.settings ~= nil and hb.companion ~= true. Assert the order is settings then close, and that clicking settings opens the "shop" page.

The alternative (keep it without the gear and add a register row) is valid only with an owner decision. Do not take it silently.

### C07 — There are 11 bus messages but no docs/message-bus.md, and the docs map says 'Not applicable'

- Files: core/Bus.lua:56-87, docs/ARCHITECTURE.md:223
- Finding: HOLDINGS_CHANGED brought the catalog to 11 messages, past the documentation-§3 Tier 2 trigger of more than ten. The Conditional row still reads '| `message-bus.md` | Not applicable | Ten messages, not more than ten |' (ARCHITECTURE.md:223), which now asserts something false.
- Fix: Write docs/message-bus.md from the hub's ## Message Bus table, with the strict-catalog note and the subscribers. Leave a pointer under the hub heading. Flip the map row to Present with the trigger '11 messages, more than ten (2026-12-07)'. Keep CRLF and run the docs suite.
- Verifier notes: The proposed fix is right and conforms, with three adjustments.
(1) Don't leave two full copies of the 11-row table that can drift apart. documentation-§3's hub rule says mandated sections "summarize and link". Move the full table, the strict-catalog note and the subscriber notes (RecipeFacts on KNOWN_CHANGED, and so on) into docs/message-bus.md. Under the hub's ## Message Bus heading, leave a short summary: 11 messages, the strict LibKa0s-Bus Catalog, and NS.Bus == NS.MSG. Add exactly one link to message-bus.md. Spill carries the naming obligation: sender, payload and consumers then count as named in message-bus.md.
(2) docs/common-tasks.md:22 says "Add its row to `ARCHITECTURE.md`'s Message Bus table and to `test_bus`". Repoint it to docs/message-bus.md, or the next message added will go to the wrong file.
(3) Flip ARCHITECTURE.md:223 to "| `message-bus.md` | Present | 11 messages, more than ten (2026-12-07) |". Also check that the Tier 2 map row and any doc-count claims elsewhere (README, the docs/ARCHITECTURE.md Documentation map prose) still add up.
Use CRLF line endings: ARCHITECTURE.md is CRLF, and new docs should match. tests/test_docs.lua does not check the Documentation map, so the docs suite won't catch a wrong map row. Check the row by hand, then run `KA0S_KIT_CLIENT=forever lua tests/run.lua` and the bounded luacheck.

### C08 — The hub's prose says the tracker is MEDIUM and not toplevel, which contradicts the code and the hub's own register row

- Files: docs/ARCHITECTURE.md:268-269, docs/ARCHITECTURE.md:294, core/Constants.lua:56, modules/Tracker.lua:279-280
- Finding: The hub says the tracker is a T1 HUD element with 'HUD strata, no Escape close, not toplevel' (:268-269) and that 'The HUD pair (mats bar, tracker) stays MEDIUM' (:294). The code sets STRATA.TRACKER = 'HIGH' (Constants.lua:56) and calls SetToplevel(true) (Tracker.lua:279-280), and the frame-layering-§1 register row agrees with the code. frame-layering-§5 (MUST) says the hub should point at the layers table rather than copy it.
- Fix: Replace the strata prose in Surface classification and Window strata with one pointer to the NS.Constants.LAYERS header comment (core/Constants.lua) and to the register row.
- Verifier notes: This is a docs-only fix in docs/ARCHITECTURE.md.
1. In the tracker bullet at lines 268-269, replace "HUD strata, no Escape close, not toplevel" with something like "no Escape close; its strata and toplevel are a Documented deviations row (frame-layering-§1, T1), set in `NS.Constants.LAYERS` (core/Constants.lua)". Keep the bullet's T1 HUD classification, because it explains why it needs no UISpecialFrames entry and no window tier.
2. In the Window strata paragraph at line 294, drop the claim "The HUD pair (mats bar, tracker) stays MEDIUM". Point instead to the LAYERS header comment in core/Constants.lua and the register row at line 254. If the paragraph should still name individual frames, it would read: the mats bar MEDIUM, the tracker HIGH by the register row, the flyout HIGH.
3. Check that nothing else in docs/ still says the tracker is MEDIUM or not toplevel: grep docs/module-map.md, docs/data-flow.md and docs/settings-panel.md for "tracker" with "MEDIUM" or "toplevel". Leave the frozen bundles in docs/audits/ and docs/reviews/ alone.
No code change is needed.

### C09 — .pkgmeta has no ignore line for the root .superpowers/ tooling directory

- Files: .pkgmeta:5-16
- Finding: A root .superpowers/ directory exists. It is untracked and git-ignored through a nested .gitignore one level down, so the self-ignoring-cache exemption does not apply. The packaging rule requires agent-tooling directories to be listed in .pkgmeta's ignore list, and they are not. Nothing ships today.
- Fix: Add '  - .superpowers   # agent tooling: dev-only (packaging)' to .pkgmeta's ignore list.
- Verifier notes: Put the line right after `.gitattributes` in `.pkgmeta`, which matches the template's order. Do not also add a `.claude` line: there is no `.claude/` at the root, and listing an absent directory is a fault of its own under the same bullet. If the repo's line-endings policy (`* text=auto eol=crlf`) applies to `.pkgmeta`, keep it CRLF, or the eol test in `tests/run.lua` will fail. Afterwards run `KA0S_KIT_CLIENT=forever lua tests/run.lua` and the bounded luacheck.

### C10 — Opening the Professions window while disabled arms a zero-delay AceTimer

- Files: modules/RecipeTree.lua:597, modules/RecipeTree.lua:593-598
- Finding: RT.OnHostShown runs from the follower's OnShow, which stays scripted while the addon is stood down. It arms NS.addon:ScheduleTimer(...TreeReopen.Update..., 0) unconditionally. The line is now :597, not :596 as the review cites. hostShown and TR.Wanted refuse while stood down, but the timer is still armed, which slash-commands-§7 forbids.
- Fix: C-6: change it to 'if shown and not NS.IsStoodDown() then ScheduleTimer(...)', or use the module's running() helper. Test in test_disabled.lua: show the follower while disabled and assert zero armed timers (+1 case). Update the inventory and badge.
- Verifier notes: Use the module's own helper: `if shown and running() then NS.addon:ScheduleTimer(...) end`. The two TreeReopen.Update() calls before it (:594, :596) also run while disabled. The finding says TR.Wanted refuses then; confirm Update paints nothing while stood down, or put the whole body of OnHostShown's shown branch behind running(). The one exception is the hide path in hostShown(false), which must still run so closedVisit and closedAt reset. For the test, extend test_disabled step 11 after the stand-down: clear m.__timers (or note the count), run the fake ProfessionsFrame's (follower's) OnShow (hide it, then show it), and assert `#m.__timers() == 0` before m.__fireTimers(). The m.__fireTimers() call already in step 11 would otherwise empty the list and hide the bug. Add a `-- red under:` line naming the unguarded ScheduleTimer in RT.OnHostShown.

### C11 — When the data addon cannot identify the current character, its bags are counted again as alts

- Files: modules/Holdings.lua:60-66, modules/Holdings.lua:78-87
- Finding: In fromLootHistory, a failed HolderInfo gives info = {}, so isCurrent is false and the current holder's bags, bank and mail go to alts. In fromSyndicator, a failed GetCurrentCharacter gives me = nil, so every character counts as an alt. NS.Counts already counts the current bags, so they are counted twice. That inflates the hint, Fetch and shopping numbers and feeds C01's removal. Neither addon has been seen doing this.
- Fix: C-1c: skip a holder whose HolderInfo read fails rather than counting it as an alt. Return 0, 0 when Syndicator's current character is unknown. Test: 'holdings: an unreadable holder or an unknown current character counts nothing elsewhere' (+1 case). Land it with C01.
- Verifier notes: Loot History: treat a raised error AND a non-table HolderInfo result as an unreadable holder, and skip it ('continue') instead of falling back to {}. A nil return should be skipped too, not only a raise. Keep skipping isWarband holders. Syndicator: if `not okMe or type(me) ~= "string"`, return 0, 0 before the loop. Do not try to guess the current character from UnitName: that would mean a new API read and a realm-normalization trap. Test: one case covering both sources. (a) A Loot History fake whose HolderInfo raises (or returns nil) for the current holder: Elsewhere must not include that holder's bags, and a holder that reads cleanly still counts. (b) A Syndicator fake whose GetCurrentCharacter raises or returns nil: Elsewhere must return 0, 0. Call H's generation bump, or use a fresh item, between sub-cases so the per-generation cache does not hide the result. Update the header comment so it says the failure behavior. As the finding says, land it in the same change as C01 (C-1c), since both touch the same reads.

### C12 — Three hand-rolled color-escape builders, one of which neither rounds nor clamps

- Files: modules/RecipeList.lua:325-330, modules/TreeCard.lua:83-88, modules/TreeRows.lua:102, core/SkinSetup.lua
- Finding: tinted (RecipeList.lua:325) and tint (TreeCard.lua:83) are the same helper. TreeRows.lua:102 builds the escape inline with r*255 truncation and no clamp, so the chip's color can be one step off the tooltip's for the same token.
- Fix: C-8: add NS.SkinEscape(token, text), the TreeCard body (clamped and rounded), next to NS.SkinColor in core/SkinSetup.lua. Replace all three sites. The TOC is unchanged and the existing color assertions cover it. Do this before C05, since both touch RecipeList and TreeRows.
- Verifier notes: Add NS.SkinEscape in core/SkinSetup.lua with this signature: SkinEscape(token, text) -> string. When NS.SkinColor(token) is nil it returns tostring(text). Otherwise it clamps each channel to [0,1] and rounds with math.floor(x*255+0.5). Use it at RecipeList.lua:325 (tinted), TreeCard.lua:83 (tint) and TreeRows.lua:100-102 (the chip). Add a test, because none covers the chip's color today: in tests/test_tree_view.lua near line 322, assert that CountText(herb) contains the rounded hex for tc.elsewhere, i.e. "|cffa9c8e6" at the defaults (the truncated "|cffa9c7e6" is the regression). Alternatively, compute the hex with card_env's hexOf-style rounding. You could also add a unit test for NS.SkinEscape's clamp (a channel above 1 maps to ff) and for the nil-token passthrough. Keep TreeCard's comment about W.Escape not being public: move it onto the new helper. Order matters only for merges: do this before C05, as the finding says.

### C13 — A two-slot locale format key is formatted with empty strings to get a separator

- Files: modules/RecipeList.lua:355, locales/enUS.lua
- Finding: table.concat(parts, L['%s · %s']:format('', '')) .. L['%s · %s']:format('', '') uses a format key as a separator. A translator who reorders it would change the separator in a way nobody intended, and the code is hard to read.
- Fix: C-9: add a separator key to enUS, such as L[' · '], or L['%s · '] if test_locale rejects a leading space. Use it at :355. No count movement.
- Verifier notes: Both proposed fixes work. Keep L["%s · %s"] in enUS because about 15 other call sites still read it. Option A (the proposed fix): add a key to locales/enUS.lua, e.g. L[" · "] = true, and change :355 to `table.concat(parts, L[" · "]) .. L[" · "]`. test_locale's key-line pattern `^L%[(".-")%]%s*=` accepts a key with leading and trailing spaces, and the reverse check passes because the literal appears in RecipeList.lua. Adding it does change the enUS key count by +1, so "no count movement" is slightly wrong. I found no test or doc that pins an enUS key count, though. Option B (no new key, arguably cleaner): have elsewhereNote return only the tinted note and no trailing separator, then at the caller (RecipeList.lua:424, `ln.right = elsewhereNote(ln.item) .. ln.right`) write `local note = elsewhereNote(ln.item); if note ~= "" then ln.right = L["%s · %s"]:format(note, ln.right) end`. Between the parts, use the same fold the other modules use (`acc = acc and L["%s · %s"]:format(acc, p) or p`). This keeps the key's two-value meaning intact for translators. Whichever you pick, run KA0S_KIT_CLIENT=forever lua tests/run.lua (including test_locale) and the bounded luacheck afterwards. Also check that any test asserting the reagent line text with the elsewhere prefix still passes (grep the tests for "tc.elsewhere" or elsewhere).

### C14 — The 'Count the bank and alts' tooltip does not name the active source, as the spec says it should

- Files: settings/Pages.lua:37-40, docs/superpowers/specs/2026-12-06-bank-alt-counts-design.md:57-58, settings/RowMakers.lua
- Finding: The description is a static string (Pages.lua:38). The spec says the tooltip should name the source or recommend installing Loot History. A player with both data addons cannot tell which one is counting without /tc probe.
- Fix: C-10: if the row makers accept a function desc (check settings/RowMakers.lua), answer 'Counting through Ka0s Loot History.', 'Counting through Syndicator.', or the current recommendation when neither is present, each as a new enUS key. If they do not, record the drift in the spec rather than hand-rolling a tooltip (options-ui-§13).
- Verifier notes: Use the fallback branch.
- Change spec line 57-58 to say what ships. The tooltip names both data addons, recommends Loot History, and says the bags count alone without either. The active source is reported by `/tc probe`.
- Do not pass a function as `tooltip`. LibKa0s v1.127.0 (`OptionsWidgets.lua` `tooltipBody` / `O.AttachTooltip`) only reads strings, and a function would break the hover or the schema check.
- Do not compute the string at load from `Holdings:Source()`. Syndicator becomes ready late, so the text would be stale.
- Do not hook OnEnter yourself (options-ui-§13).
- If the owner wants the tooltip to name the active source in-panel, that needs a LibKa0s change (support for a function tooltip). That belongs upstream as a library request or an issue, not here.
- Optional: say in the docs/ARCHITECTURE.md slash-surface note that `/tc probe` names the source. Check first whether it already does.

### C15 — There is no offline perf scenario for the recipe-row paint and tooltip when Holdings is active

- Files: modules/RecipeList.lua:667, modules/Craftability.lua:235-236, tests/perf.lua, docs/performance.md
- Finding: With a data addon installed, every row init calls RL.Owned, which runs Craft:Owned with a fresh table.concat key and pcalls Holdings reads into the data addon. tests/perf.lua has no Holdings scenario, so this scroll cost has never been measured. Unverified.
- Fix: C-11: add a rowsHoldingsOff/On scenario to tests/perf.lua that repaints 200 rows with a Loot History fake answering. Cite it in docs/performance.md's scenario table without figures. Scenarios are not test cases, so the counts do not move.
- Verifier notes: 1. **Naming.** `both()` already runs every scenario twice, with the perf capture off and on. A name like `rowsHoldingsOff/On` would get mixed up with that capture-off/on pairing. Use two separate scenarios instead, for example `rows` (no data addon) and `rowsHoldings` (Loot History fake active). Each still runs once with the capture off and once on.
2. **Turning on the pips path.** Set `list.pips` to true, or `RL.Owned` is never reached.
3. **Building the Loot History fake.** Follow tests/test_holdings.lua:39: `m.LootHistory = { API = { v1 = api } }`. The api must answer Holdings reads for the reagent items. At least one reagent needs to sit in the bank or with alts, so that owned > bags. Without that, `RL.Owned` returns at line 341 and `Holdings.Where` never runs.
4. **Fixture ids.** Keep them in 990000..990999, as perf.lua's header requires.
5. **Measure the memo-hit case on purpose.** After the first paint, `Craft:Owned` hits its memo. A steady-state repaint then measures only the key concat, `Evaluate`, the `items` allocation and `Where`. To measure the miss path, add a variant that bumps `NS.Holdings:Generation()` (or the Counts generation) on every iteration.
6. **Docs.** Add the new scenario(s) to the table in docs/performance.md, around lines 68-78, with no figures.
7. **The gated smoke.** tests/test_perf.lua runs perf.lua with `--iters 1`, so the new scenarios must pass on a single iteration.
8. **Count claims.** No test-count claims change, because scenarios are not test cases.

### C16 — docs/scope.md still lists bank and alt counts as out of scope

- Files: docs/scope.md:46, docs/known-limitations.md:35-41
- Finding: Line 46, '- **Count the bank or alts.** Counts are the character's bags only (TradeCraft#1).', contradicts the shipped feature (2c7c3d5), the README and known-limitations.md.
- Fix: C-12: reword the line to what is still out of scope, for example that TradeCraft never reads another addon's SavedVariables and gets bank and alt counts only through Loot History's or Syndicator's public API. Or remove it.
- Verifier notes: There are two more stale spots in the same area. Fix them in the same change.
(1) The "Read other addons' data" bullet in docs/scope.md, about 5 lines below line 46, lists only Auctionator's public API as the outside data read. Add Ka0s Loot History's `LootHistory.API.v1` and Syndicator's `Syndicator.API`, both read through Compat and gated on the "Count the bank and alts" setting. Do this whether you reword line 46 or remove it.
(2) A suggested rewording of line 46, so the out-of-scope list keeps what is still excluded: "**Record the bank or alts itself.** Bank and alt counts come only from Ka0s Loot History or Syndicator's public API. TradeCraft captures nothing. The guild bank, the warband bank, equipped gear and auction listings never count, and the pip, ready-to-craft, mats bar and recipe card stay bags-only." This matches known-limitations.md:35-41.
(3) README.md:48 still says "The bank and other characters are not counted." That contradicts README:22 and :67. Change it to something like "Without Loot History or Syndicator, the bank and other characters are not counted."
known-limitations.md:24-25 ("an Always show item's count is the bags' alone, so a mat in the bank still reads 0") is about the mats bar, which stays bags-only by design. It is consistent, so leave it as is.

### C17 — TradeCraft is missing from the standard's roster (upstream, WowAddonStandards)

- Files: ../WowAddonStandards/standards/ADDONS.md, CLAUDE.md
- Finding: CLAUDE.md declares roster Clients Forever (clients-§9), but standards/ADDONS.md's In-scope table has no TradeCraft row. roster_clients.py says 'addon TradeCraft is not in the roster', so collection tooling cannot resolve the addon. Nothing changes in this repo.
- Fix: Add the TradeCraft row (Clients Forever, path ../../TradeCraft/) to WowAddonStandards standards/ADDONS.md and release the standard, then re-run the cross-addon pass. No TradeCraft file changes.
- Verifier notes: No upstream edit is needed. Run `git -C ../WowAddonStandards pull --ff-only` to bring the local clone to v2.126.0 (a390e6c), with the user's go-ahead, because it is a sibling repo and outside this run's branch. Then re-run roster_clients.py and the cross-addon audit pass. Check that the audit's other findings that cite the standard's version or section text were not also made against the stale v2.125.0 clone.

### C18 — The flyout's GLOBAL_MOUSE_DOWN is registered raw rather than through NS.SafeRegisterEvent

- Files: modules/MatsBarBar.lua:216, modules/MatsBarBar.lua:225
- Finding: fly:RegisterEvent(MOUSE_DOWN) is a raw registration. It is the dismissal event frame-layering-§4 mandates, held only while the flyout is open and released at :225. The audit left this unfiled on purpose, carried since v0.2.0's M7. A pcall wrapper would only add belt-and-braces safety.
- Fix: Optional: route it through NS.SafeRegisterEvent, or a pcall wrapper, keeping the open/close pairing. Leaving it as is also conforms.
- Verifier notes: If you apply it, change MatsBarBar.lua:216 to `NS.SafeRegisterEvent(fly, MOUSE_DOWN, nil, NS.rejectedEvents)` and keep the raw `fly:UnregisterEvent(MOUSE_DOWN)` at :225. Unregistering a name the frame never registered, or that was rejected, is harmless. Use NS.rejectedEvents (core/CoreSetup.lua:10) so a refusal shows up in /debug and Diagnostics like the feature events do. Calling Open again while the flyout is open re-registers, which is idempotent, so this is fine. If a headless test stubs fly:RegisterEvent and asserts on it, check that the stub still sees the call through the pcall path. Optional nit: leaving it as is is also acceptable. No ARCHITECTURE deviation row is needed either way.

