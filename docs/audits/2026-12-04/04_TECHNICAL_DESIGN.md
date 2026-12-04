# 04 — Technical design: Ka0s TradeCraft remediation (2026-12-04)

Keyed to `02_DEVIATIONS.md`. None of these touches the data core or a Blizzard hook, and none needs a SavedVariables migration.

## TC-01: package ignore list
- **File:** `.pkgmeta`.
- **Change:** add `  - tools   # the seed generator and its test (layout-§1); dev-only` beside `docs` / `tests`.
- **Risk:** none at runtime. Verify by re-running AUDIT.md's packaging check (a)-(c): only the `.git` line should remain.

## TC-02: category order as a drag
- **Files:** `settings/Pages.lua` (the order tab builder), `modules/MatsBar.lua` (`MB.MoveCategory`), `docs/schema.md`, `docs/settings-panel.md`, `tests/test_matsbar.lua` (or the settings suite).
- **Shape:** replace `orderLine`'s up/down buttons with `LibKa0s-Widgets-1.0`'s `ReorderList` over `NS.MatsBar.Order()`. Rows are uniform: the category name, with its icon if wanted. There is no host fill, border or handle. On drop, write the whole order through `NS.SetByPath("bar.order", newOrder)` (the row's `isOrder` check already accepts any permutation), or keep `MoveCategory` with the drop's from/to. Cancel the reorder controller at the top of the tab's render, before the first widget (options-ui-§18's shipped-bug lesson). Without the library the list draws with no handle, which is the accepted degradation.
- **Tests first:** a characterization case that pins today's resulting order for a move, then a case that a simulated drag produces the same stored order. Delete the up/down case.
- **Risk:** low. AceGUI pooling: the controller must be released before `ClearScroll`.

## TC-03 / TC-03a: slot tooltips beside the bar
- **File:** `modules/MatsBar.lua` (`showTip`).
- **Shape:** call the library's body placement with the whole bar (`MB.Frame()`) as the group, so the tooltip opens beside the display, right when it fits and else left, top level with the slot, with the 2 px gap. This is `Tip.ShowLines(self, name, lines, "body", { group = frame, skin = NS.Skin })` or `PlaceBeside` per the vendored `Tooltip.lua` API. Flyout slots use the same group, the bar plus the open flyout if the library takes a list, else the bar.
- **Tests:** assert the kind passed (spy `Tip.ShowLines` or `PlaceBeside`).
- **Smoke (TC-03a):** add a BAR row to `docs/smoke-tests.md`: point at a slot and at a flyout mat, and the tooltip opens beside the bar, covering no slot.

## TC-04 / TC-04a: the 0.1.0 release record
- **Action, not code:** plan M9 Step 2. Run `/dev-copilot:wow-automated-tests` at a clean HEAD after the M9 fixes land, labeled as the 0.1.0 release run. Its `ANALYSIS.md` **must** include `## Preview and simulation data` with an answer (the test-mode samples were reviewed in M8; list `modules/TestMode.lua` and the sample paths in Tooltip, Tracker and MatsBar). Never edit `20261204-043257/`. If the owner wants the scaffold record not to read as a release, say so in the new ANALYSIS's *What moved*.
- **Ordering:** last, after every code and doc fix, so the record measures the release tree.

## TC-05: data-addon cost on the performance page
- **File:** `docs/performance.md`, a new `## Data addons` section.
- **Content:** ForeverDB's size on disk (measure the installed `Interface/AddOns/ForeverDB` and `ForeverDB_Full`, dated, or cite clients-§11's "about 12 MB" for the base addon), that both load on first use and never at login (with the routes already written at `:92-95`), that `tree.fullDB = never` keeps Full unloaded, and "memory added: unmeasured until an in-game capture (open-evolutions)".

## TC-06: the Mats tree window's lock mark
- **Decision for the owner.** The window is a player-opened browser with no lock state, and `locked` is the mats bar's. Two options:
  - (a) Add a lock: a session or stored `tree.locked` row, a `lock`/`unlock` catalog extra in `HeaderButtons`' `extras`, and the title-bar drag gated on it. That is new state, a schema row and tests.
  - (b) **Recommended:** a register row in `docs/ARCHITECTURE.md` → `## Documented deviations`: `| standalone-windows (Which marks a window owes) | The Mats tree window carries settings · close, no lock | A browser the player opens and closes; it has no locked state, and the roster's Locked entry is the mats bar's | <owner ruling date> | The window gains a pinned or locked mode |`.

## TC-07: footers on the library's Footer
- **Files:** `modules/TreeView.lua` (`buildFooter`, `paintFooter`), `modules/ShoppingWindow.lua` (`buildFooter`, `paintFooter`), and their tests.
- **Shape:** `W.Footer(frame, { owner = addonName, ... })`. The status line takes the roll-up or total text, and the action slot takes the buttons (−/qty/+, Track, + Shopping list; Buy, Later). The body's bottom anchor offset is `FOOTER.HEIGHT` plus the host gap. Drop `TREE.FOOT_H` and the host fill. The tree's two-line roll-up (craft now / after sub-crafts) may need the line to wrap. If `Footer` cannot carry six controls, keep the buttons as an action row above a library footer that holds the status line. The two-line roll-up and the dock width are the in-game risk, so add a smoke row.
- **Degraded:** the library-absent stub (`core/WidgetsSetup.lua`) gets a `Footer` member returning nil, and the host keeps a minimal text line.

## TC-08: glyph guard
- **File:** a new case in `tests/test_tooltip.lua` (or a small `tests/test_glyphs.lua` added to `tests/run.lua`).
- **Shape:** `T.scanGlyphSource` over `modules/*.lua` and `locales/enUS.lua`, or `T.assertDisplayGlyphs` over the strings built in the tooltip, footer, bar flyout and badge cases.

## TC-09: Skin tab wording
- **Files:** `README.md:36`, `docs/module-map.md:58`, `docs/settings-panel.md:30`, `docs/ARCHITECTURE.md:255`. Change "Appearance tab" to "Skin tab". In `settings-panel.md`, write **Skin** (tab; key `Appearance`).

## TC-10 / TC-11: DEPENDENCIES.md
- Replace the `:45-58` citation with "its import block (standard library only)". Align the Python floor: grep `tools/seeds/*.py` for 3.8-only APIs. If there are none, change the docstring to 3.7. Otherwise change `DEPENDENCIES.md` to 3.8.

## TC-12: verb count
- `docs/ARCHITECTURE.md:85`: "25 verbs", or drop the number and link the table. `:215`: "(25 as measured on <date>)".
