# Testing — Ka0s TradeCraft

## The headless suite

```sh
KA0S_KIT_CLIENT=forever lua tests/run.lua        # serial
KA0S_KIT_CLIENT=forever lua tests/run.lua --list # the case inventory, written to docs/test-cases.md
```

**Forever profile only** (clients-§6, clients-§9): this is a `Forever` addon, so every run, the commit
gate included, is the Forever profile. `tests/client_pin.lua` pins it in-repo, so a bare
`lua tests/run.lua` runs as Forever too, and `KA0S_KIT_CLIENT=retail` raises rather than test a client
the addon does not ship on.

The harness is the vendored LibKa0s testkit in `tests/_kit/` (from LibKa0s v1.129.0; never
edited; a kit problem is fixed upstream and re-vendored). `tests/run.lua` loads
`libs/LibKa0s/LibKa0s.xml`'s files and the TOC's files into one shared mocked environment (over
`tests/wow_mock.lua`, a thin extender of the kit's base mock), runs `OnInitialize`, and declares every
suite: the addon's own under `tests/` and the kit's (`test_diagnostics_contract`, `test_eol`,
`test_prose`, `test_layout_cap`, `test_lizard_sighted`, `test_skin_values`, `test_skin_switch`,
`test_client_globals`, `test_toc_paths`) by directory.

**Two environments.** Most suites read the shared one (`T.NS`, `T.mocks`). A case that needs a clean
addon, such as a combat start or a test-mode edge, builds a fresh instance through `T.newAddon`,
`T.bootAddon` or `T.enableAddon` (`tests/loader.lua` over `tests/wow_mock.lua`), so no file-local
state leaks between cases.

| Suite | Covers |
|---|---|
| `test_loadorder` | the TOC's Forever-only shape, the load-bearing positions, no Retail branch, one version in the TOC, `NS.version`, the mock and the README's Version History |
| `test_schema`, `test_locale`, `test_database` | the schema and its single write seam, the Master controls block, the minimap row, the reset veto, the plan's page list row by row and in page order, each feature page's strip (General first, the one-tab pages' subsections drawn once each, the settings rework), every stored row's default against the defaults tree and every label and desc in enUS; enUS both ways; the display-glyph guard over every string the addon paints (localization-§7, the kit's `assertDisplayGlyphs`); the store and the migration runner |
| `test_bus`, `test_slash` | the message catalog; the dispatcher, the verbs, `/tc help` listing every verb the plan's M8 names, and the disabled gate |
| `test_tree_reopen` | the Recipe tree's side button (`modules/TreeReopen.lua`, a reopen tab until round 4) on `tests/tree_env.lua`'s fake Professions window: hidden while the tree shows in either placement; shown after the close mark, Escape and `/tc hide` with the host open, and with the floating tree closed; hidden with the host and back with it; a click opening the tree docked (or floating, as `tree.dock` asks) on the current recipe and writing `tree.open`; with no side-tab column, past the side tabs level with the docked title bar, `SIDE_DEFAULT` square, at the host's strata; in the column, its size and spacing under the last tab, the first gap that holds it, never over a tab (the window's or UIParent's), and back past the column with no room; the in-game tree icon (and its fallback) and the tooltip, `Close the Recipe Tree` while the tree shows and `Open the Recipe Tree` while it does not; a refused click left unchecked; the docked tree past the button from the host's first frame, and re-placed when the button moves; the hover wash and a skin switch repainting it; no field on ProfessionsFrame and no OnUpdate; hidden while stood down and back on stand-up; covered by test mode's sample window; nothing built with no Professions window |
| `test_tree_chrome` | the Ka0s window chrome on the Recipe tree (v0.2.0's M3, `modules/TreeChrome.lua` and `modules/TreeRows.lua`): the title `TradeCraft - Recipe Tree` in both placements; the marks shop · fold · dock · lock · settings · close with no swap mark (round 3 R2; shop toggling the shopping list, drawing its `cart` art; fold drawing `chevron-left` with its tooltip); the column header Reagent / Source / Have through `SortHeaderBar`, the Source and Have cells; the `ListRow` stripe, selection and hover; the header bands (root and crafted reagents with children) on `tc.headerBg` in the heading token, repainted by a skin switch; no sub-text in any row; every row's tooltip (in the skin owner's colors, re-shown on a repaint under the pointer, grouped with ProfessionsFrame docked); a row's name bounded before the cells; the library Footer (roll-up left, version right); the pixel watch never reaching ProfessionsFrame and stopping at our window, never post-hooking UIParent's SetScale (LibKa0s#132) (TC-07 retired); the action bar's stepper, Track and + Shopping list; the test strip pushing the header down |
| `test_tree_fold` | the Recipe tree's round 3 window (R2): the right pane's fill, divider and hairline in their tokens on the pane's left edge and through a skin switch; the fold mark (342 px, the right pane off, `char.treeFolded` in the char store, a selection that paints no card and keeps it folded, back to 820 with the card); Review Focus 2: a floating fold keeps the left edge and a docked one stays on the host, the fold survives a reload and a profile switch, copy and reset, and folded the title is left-anchored and bounded by the leftmost mark (a skin switch too; the fallback close button without the library's marks) with `+ List` on the shopping button; the R2 review: the page's Defaults unfolds the window with the setting, the panes laid out in the body's width (the folded pane 328 px with even margins), and the column header over the tree pane alone with the right pane's fill rising beside it |
| `test_recipe_tree`, `test_matsbar`, `test_matsbar_layout`, `test_matsbar_look` | the Recipe tree window (v0.2.0's M2, on `tests/tree_env.lua`'s fake Professions window and frame fidelity): one frame, a child of UIParent, 820 px wide with a 330 px tree pane in both placements (round 3 R2), docked past the side tabs at the host's strata or floating HIGH; nothing written to ProfessionsFrame; Placement from the follower's visibility; the `Recipe tree ›` button (`TREE_TOGGLE`) and the remembered `tree.open` (a skipRender row); Review Focus 1 (docked hides with the host and returns only when left open, floating stays); Escape in both orders; drag to float, the dock mark, docking with the host closed, the binding opening it floating; the lock mark; `RECIPE_SELECTED` in both callback shapes, following and pinning; the re-anchor on every host show; the stand-down; `Compat.FrameStrata`; the M2 review's edges (the dock mark's glyph fallback should an icon go pending, and the icon-declaration scan, its tooltip on the host's edges, clamping per placement, `SetUserPlaced(false)`, an ancestor's hide, a profile's `tree.open` false, an unreadable `GetTime`, a refused item open); and the v0.1.0 openers, refusal, item opener, drop point and layers; the mats bar (the plan's M6, three suites on `tests/matsbar_env.lua`'s fake bag: the bar, its model, clicks, tooltip and page; its layouts; its look): its switch, visibility, scale, opacity, lock, reset and layout write; the held-only model from the bag scan, the category order (and its drag list on the page), the top item, the hidden mats, the rescan on `BAGS_CHANGED`; both layouts and a layout switch that makes no new frame (Pool); the flyout's shape (no header or hint; a column of six, rows of four), its corner and direction in all four ways, hover or click, and in combat a hover on another category; the slot's look (the overlay over the edge), the backdrop's edge from the skin's bar border, the slot tooltip as the game's item tooltip (the extras after a client refresh, wrapping, one request for an uncached item); the three clicks (used-in tree, chat link, hide), in combat too; an uncached item's placeholder and its one repaint; test mode's sample; the stand-down; the Mats bar page's order list and Never show list; the window redo's R5: the page's tabs (five since the settings rework: General first, the switch unheaded, then Visibility; the dependent-row and Master tails on every dimmed row; the Defaults tooltip leading with the player's lists), every new row with its default and the Scale and Opacity mirrors, each layout's own rows hidden under the other (options-ui-§22) with the Scale mirror drawn once after the last row shown, grow and wrap, the flyout's direction, shape, sort, scale, gap and close delay, the backdrop and border rows through a skin switch and a reset, the quality and category slot edges, zoom, count and label rows, and show, fade and combat alpha (the orientation migration is `test_database`'s) |
| `test_probe` | `/tc probe`: every fact the plan names (and the hooks M3 to M8 rest on), presence reads, events seen and counted once by the dispatcher whichever module handles them, the report in the console with one chat pointer (chat with no pointer on a library-absent load) |
| `test_diagnostics` | this addon's report sections, in order (identity, settings, state, data, caches, integrations, coexisting, skin, rejected), none raising, the stood-down state line, ForeverDB never loaded and the recipe index never built by the report, and no shopping entry reconciled away, no Holdings source hooked and no timer armed by it |
| `test_test_mode` | test mode on and off, refused in combat, ended by combat and by *Reset all settings*, nothing stored; the mockup's samples on the bar, the tree, the tracker (with its strip) and the tooltip block; a folded tree's sample shown whole, its fold mark moving no state; the test-sim re-look's cases (`docs/test-sim/2026-12-09/`): each reagent row's own sample lists, every sample Used in recipe checked against the vendored `RecipesForever.lua`, the zones by uiMapID, the bar sample in `bar.order`, Herb's flyout overflowing with a grayed mat, a four-digit count, the *Ready to craft* toast's preview, the gathered and crafted tooltip samples |
| `test_launcher`, `test_keybinds`, `test_skinsetup` | the launcher's menu order and handlers (the Mats bar extra row included); the Show window binding; the skin seam |
| `test_perf` | the declared buckets (`tooltip` and `tracker` reached in their own suites), `tree`, `bar` and `shop` reached by real brackets, a bracket putting back its parent and naming it (or top level) as the observed parent, `tests/perf.lua` running the plan's scenarios and its zero-overhead pin once |
| `test_counts`, `test_known` | the bag count (bags only, secret → 0), its per-generation cache, the 0.2 s debounce (a storm, in combat too, is one bump) and its `bags` bracket, the stand-down; the learned-recipe cache keyed by parent line, linked and guild views skipped, the events and their probe counts |
| `test_recipe_facts`, `test_craftability` | the live schematic's Basic slots over the library, the secret and empty fallbacks, the cache; full / partial / sub / none, "+N" through known sub-recipes only, a shared reagent not double-counted, `madeMin`, a cycle and a self-referencing recipe terminating, the depth cap 4, the 99-craft cap, the memo |
| `test_recipe_list`, `test_recipe_list_tip` | the recipe-list pips and the Have mats filter on a fake Professions window (`tests/recipelist_env.lua`): attaching through `EventUtil` and the ScrollBox's init callback, the pip per state (`0/N` with none held, round 5b) and its anchor left of the label, the name in its difficulty color with the client's color given back; the row's tooltip (`test_recipe_list_tip`) on every row and over the prefix, its mini skill bar and its left side (round 5b), its one width, a forbidden GameTooltip skipped; headers and linked views untouched, no field written to a Blizzard frame, the repaint on `BAGS_CHANGED` and on a profile switch, the dim (and hide mode dimming too), the chip and its tooltip, the 2 ms time-sliced full pass that restarts instead of stacking, the `rows` and `filter` brackets, the latch while stood down |
| `test_reagent_badges` | the reagent source badges on a fake SchematicForm: attaching through `EventUtil`, the `Init` post-hook and the `AllocationsModified` callback (both call shapes, a burst coalesced to one repaint, the painted recipe only re-anchoring), hook bodies that never raise, a forbidden form or slot skipped, the recolor on a skin switch and the repaint on `FDB_LOADED`, the badge per kind and its token, its anchor inside the slot, Basic slots only, the pcall-guarded pool walk, the buttons under Auctionator's frame when it shows and their `TREE_TOGGLE` / `SHOP_ADD`, the first-use ForeverDB load deferred out of combat and never from a hover, the detail line (the nearest vendor on the player's map, a rare drop as `<0.1%`), each `mock_foreverdb` preset falling back, no field written to a Blizzard frame, the latch, the `badges` bracket, the probe's slot fields |
| `test_tree_model`, `test_tree_view` | the Recipe tree's model (scaling by qty, a crafted node by madeMin batches, an unlearned maker still expanded, the cycle guard, the depth cap, the uncached-item placeholder and its one rebuild on `ITEM_DATA_LOAD_RESULT`, the roll-up's gather and buy (an unlearned maker a leaf), an item's used-in root) and its view in the Recipe tree window on `tests/tree_env.lua`'s fake Professions window (held nodes folded, toggle and select as sibling buttons, sources grouped best first, an item root's action bar in crafts of its maker, a recipe root's craft counts leading its sources, each `mock_foreverdb` preset, no Full load in combat and once a session, the Alt+click post-hook never on Shift, `ShowItem` in used-in mode) |
| `test_waypoint` | the waypoint seam: the nearest spot on the player's continent, another continent's spot flagged far, object spots, a container with none, never loading ForeverDB, the arrow's target and clear, one chat line with no spot, the stand-down suspending and the stand-up resuming, the stub without the library, a map on another instance probed once, the `waypoint.arrow` row off (one chat line, no arrow), test mode's sample under its host strip (a real target waiting under it, its Clear ending test mode) |
| `test_tooltip` | the item tooltip's block on a fake TooltipDataProcessor: one registration, never a ForeverDB load, a forbidden tooltip and a secret id skipped, the two-line block (the badge with its best spot, then "Used in N of your recipes"; no brand, Hold Shift, names or held line), combat's cheap lines, the recipe table's Crafted before ForeverDB loads, "Used in" with no names, Shift's every source, no block on a non-mat, the switch and the stand-down, the `OnTooltipSetItem` fallback, each `mock_foreverdb` preset, the memo (six refills, one build, one vendor ranking; a zone change rebuilds, a bag change does not), no first recipe-index build in combat, the library-absent fallback skipping comparison tooltips, no block on our own surfaces (ShowItem's fill, a client refresh, the fallback hook too) with the need and one hint line after the item, the `tooltip` bracket |
| `test_shopping`, `test_shopping_window` | the shopping list and its window on a fake merchant (`tests/shopping_env.lua`; the window's title band, column header, rows, tooltips, height, placement, row controls and the Footer's pixel stop at the window (LibKa0s#132) are `test_shopping_window`'s, while its stand-down, Footer total, `HIGH` strata and colon `Show` stay in `test_shopping`): vendor leaves only, adds merging, `SHOP_ADD`, no load in combat, remove and clear, the match capped at stock, `BuyMerchantItem` never without the click, min(n, stock, maxStack), the slot read again, combat refused, an add refused in combat landing once it ends (and dropped by the stand-down), unticked rows skipped, "not sold here", the total and the button's count, auto-open, `/tc shop`, `MERCHANT_CLOSED`, the stand-down, an uncached item's repaint, each `mock_foreverdb` preset, an unlearned sub-recipe not expanded, test mode's sample window (`test_shopping_window`: its strip, Buy, Later and the row controls inert, the player's list untouched), one held stack counted once across adds, a refused buy leaving the row listed and Buy settling, the money cap, whole bundles, `MERCHANT_UPDATE`'s late auto-open once a visit, the combat and no-ForeverDB lines, the colon `Show` and sold rows first, a failed item load |
| `test_tracker` | the tracker: add, remove, list and `TRACK_CHANGED`, `TRACK_ADD`, the leaves' progress and kinds, the one toast and its re-arm, a sub-recipe's craftability, the toast setting, header and bar lines, the Ka0s HUD look (the title band and its marks, a band per recipe folding on its own, the trough, fill and centered count in the done color when complete, a skin switch, combat), lock and drag through the `tracker.locked` row, the stand-down, an uncached item's repaint, a failed item load, the `tracker` bracket |
| `test_classify`, `test_matcats` | the primary badge's precedence, the source list, nothing loading ForeverDB but `LoadSources`, each `mock_foreverdb` preset falling back to the item class; the generated category seed |
| `test_lintconfig` | `.luacheckrc` loaded as Lua: no top-level `ignore`, no warning class switched off, every `ignore` in a `files[...]` stanza naming one `.lua` file (lint, v2.127.0), and the check falsified on a planted config |
| `test_docs` | the doc set in step with the code (the window redo's R7): the module map against the TOC's load order, the smoke page's index ranges and its pending sign-off against its checks (the window redo round's row owes every check R1 to R6 changed), the hub's links to every design and plan, the README's word on the shopping list's ways in and on Always show, Never show and Move to category, and the 2026-12-07 review's doc fixes: `message-bus.md` holding a row per catalog message (the hub a summary and one link), no stale tracker strata claim in the hub, `.pkgmeta` ignoring each root agent-tooling directory present and the root `CLAUDE.md` and `DEPENDENCIES.md`, and bank and alt counts in scope |

The data core suites build their own instance through `tests/datacore_env.lua` (a bag the case
fills, the kit's invented recipe table, a known-recipe helper). The seed generator has its own gate:
`python3 tools/seeds/test_matcats.py` ([validate-seeds.md](validate-seeds.md)).

Three suites are named by the rules that mandate them: `test_surface_parity` (testing-§8, every
degradation stub against a real library-absent load from `tests/degraded_env.lua`),
`test_vendor_sync` (testing-§11, delegating to the kit with its default provenance
pattern) and `test_disabled` (slash-commands-§7's ten steps over a baseline holding the bank and alt counts' data-addon callbacks, and an eleventh on a fake Professions window: every
surface M3 to M8 added, the recipe list, badges, the Recipe tree (docked), bar, tooltip block,
shopping window, tracker and waypoint arrow, stood down with none of their entry points firing, and
the row initializer and `AllocationsModified` callback unregistered by owner and registered again on
the stand-up). The counts live in
[test-cases.md](test-cases.md) alone.

Several kit suites read `git ls-files`, so a new file must be staged before it is checked.

## Lint

```sh
~/.claude/dev-copilot/bin/ka0s-bounded luacheck .   # 0 warnings / 0 errors
```

`tests/` is linted; only `libs/`, `tests/_kit/` and the frozen stores are excluded (`.luacheckrc`).
The kit bounds the suite on load; `luacheck` loads no kit, so it runs through the bounded runner
(testing-§15).

## The green commit gate

All of these, green, before every commit (testing-§4):

```sh
KA0S_KIT_CLIENT=forever lua tests/run.lua          # 0 failed
~/.claude/dev-copilot/bin/ka0s-bounded luacheck .  # 0 warnings / 0 errors
python3 tools/seeds/test_matcats.py                # the category seed's gate (offline)
```

| Suite | What it is | Checkpoint |
|---|---|---|
| lint | `luacheck .` | gates every commit and the tag |
| tests | the headless suite, Forever profile | gates every commit and the tag |
| perf | the offline scenarios (`tests/perf.lua`: see [performance.md](performance.md), each with the capture off and on, the zero-overhead pin, and a settings read) | recorded on every run, never fails one and never gates a commit; the tag needs it passing |
| complexity | `lizard` over the kit's sighted shadow | recorded on every run, never fails one and never gates a commit; the tag needs it passing with zero functions above CCN 15 |

The full four-suite record is `tests/_kit/run-automated-tests.sh --release X.Y.Z` at release
([automated-tests/README.md](automated-tests/README.md)).

## Also

- [test-cases.md](test-cases.md) — the generated inventory, the authoritative pass count behind the
  README's tests badge. Regenerate it, and the badge, whenever the suite changes.
- [smoke-tests.md](smoke-tests.md) — the in-game checks, run on WoW Forever.
