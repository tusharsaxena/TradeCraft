# Settings rework 2026-12-09: plan and ledger

Phase 2b of `/dev-copilot:wow-settings-rework`. It runs from `02_PROPOSAL.md` as `APPROVAL.md` approves it
(decision **approve-amended**), against standard v2.128.0 and the vendored LibKa0s v1.129.0. `01_INVENTORY.md`,
`02_PROPOSAL.md` and `APPROVAL.md` are frozen; only the ledger below moves.

**Branch.** None was created. The run lead's fence for the 2026-12-09 addon-polish run puts this work on
`feat/2026-12-09-addon-polish`, the branch already checked out, and forbids creating or switching branches. That
replaces the command's `feat/<date>-settings-rework`. Commit subjects start `SR: `.

## The approved layout

The layout is `02_PROPOSAL.md` §2 with `APPROVAL.md`'s five amendments folded in. No page, page title, page
key or schema path moves, so nothing migrates.

| Page (key) | Tabs | Subsections |
|---|---|---|
| General (`general`) | Master controls, Skin, Keybindings | not touched |
| Recipe list (`list`) | **General** (was *Recipe list*, amendment 1) | none |
| Recipe tree (`tree`) | **General** (was *Recipe tree*, amendment 1) | **Window** (Open with the Professions window, Dock, Lock, Alt+click), **What it shows** (Sub-recipe depth, Show predicted yield), **Sources** (Load ForeverDB_Full, **Show the waypoint arrow**, moved from Shopping and tracker) |
| Mats bar (`bar`) | **General** (new, first), Layout, Look, Items, Order | General: Show the mats bar, unheaded, then **Visibility** (When the bar shows, Combat opacity (%), Faded opacity (%), the Opacity mirror). Layout: Bar, Flyout. Look: Backdrop and border, Slots (Category accents joins it last) |
| Tooltips (`tooltip`) | **General** (was *Item tooltip*, amendment 1) | none |
| Shopping and tracker (`shop`) | **General** (was three tabs) | **Shopping list**, **Tracker** |
| Profiles (`profiles`) | not touched | |

Words: `02_PROPOSAL.md` §2 *Words*, with amendment 2 (*When the bar shows*, not *Show the bar*) and amendment 4
(the Mats bar Defaults tooltip opens on the lists it resets).

## The owner's answers (from `APPROVAL.md`)

- **Q1 (a).** The Mats bar Defaults tooltip names the lists now. TradeCraft adopts the upstream answer when it
  lands. The library and standard gap is row 1 of the polish run's `plan-data/gaps/TradeCraft.md`, and G-1 is in
  `plan-data/side-findings/TradeCraft.md`.
- **Q2 (a).** The Mats bar gets a *General* first tab holding its switch and the Visibility block.
- **Q3.** S-1 is fixed in 2b as its own commit, held to amendment 3.
- **Q4 (a).** Shopping and tracker has one *General* tab with two headings.
- **Amendments 1 to 5** are applied as written.

## Claude's calls

- **Dependent-row tails through a post-pass.** `settings/PageMatsBar.lua` collects the page's rows with a nested
  `M.Collect`, then gives every row but `bar.enabled` and the map rows a function tooltip (`needsBar`). It appends
  *Needs Show the mats bar.* on the General tab, or *Needs Show the mats bar (Mats bar > General).* elsewhere, and
  then the Master tail on the three rows a Master row multiplies. The Master tail comes last because options-ui-§21
  says such a tooltip *ends* with it. The tooltip is a function so that `test_schema` still finds the base
  sentence as an enUS key. A temporary `masterTail` field marks the three rows and is cleared in the pass.
- **The tail's punctuation.** It reads *Needs Show the mats bar (Mats bar > General).*, as `02_PROPOSAL.md` wrote it.
- **The Items tab's editors** (the three id lists, Move it to and the New category name box) carry the same
  tail at all times, not only while the bar is off. A dependent row says what it needs whether or not it is dimmed.
- **Amendment 5's room.** Each toggle is `solo` (as proposed for D-4), and each swatch is declared with
  `startsLine`, the library's guarantee that a swatch and its companion land as a pair (`OptionsFlow.lua`, the
  `startsLine` field note). A later *Use class color* declared right after the swatch takes the right-hand cell,
  *Use the skin's color* flows to the next line, and the solo toggle below it still opens its own line. No test pins
  *Use the skin's color* to the swatch's right-hand cell.
- **`char.treeOpen`** moves its declaration from `shopRows` into `treeRows`, beside `char.treeFolded`. Its page was
  already `tree`. Both are declared last with no subgroup.
- **Kept keys.** *Shopping list* stays as the heading and *Tracker* as the heading and the tracker's own title.
  *Recipe list* and *Recipe tree* stay as page titles. *Item tooltip*, *Waypoints*, *When to show*, *Colors*, *In
  combat*, *Fade when not hovered*, *Show the bar*, the eleven unitless labels, the five old Defaults tooltips and
  the replaced tooltips and location strings leave the locale.
- **Smoke records.** BAR-18 and BAR-22 are rewritten, and a new row in *Pending sign-off* says they owe a new
  sign-off. WAY-3's path, the unit labels in BAR-5 and BAR-19 to BAR-21, and BAR-23's hint text are updated in place.
  No `Result:` line is filled.

## Side findings left alone

| # | Disposition | Where |
|---|---|---|
| S-1 | Fixed in this phase, as its own commit (Q3, amendment 3) | ledger row 10 |
| S-2 | Kept: the fix adds schema paths. Room is left for it (amendment 5) | `plan-data/side-findings/TradeCraft.md` |
| S-3 | Kept: aligning the values needs a migration. The label collision is fixed by amendment 2 | `plan-data/side-findings/TradeCraft.md` |
| S-4 | Dropped: documented (`docs/known-limitations.md:93`), and the tooltip already says so | — |
| S-5 | Folded in: `docs/settings-panel.md` (Mats bar) and smoke BAR-18 are rewritten against the new layout | ledger rows 7 and 8 |
| S-6 | Kept: it needs an Items-tab re-render on `bar.mode` | `plan-data/side-findings/TradeCraft.md` |
| G-1 | Upstream: a page-reset veto in LibKa0s, or a ruling in the standard | `plan-data/gaps/TradeCraft.md` row 1, `plan-data/side-findings/TradeCraft.md` |

## Ledger

| # | Step | Status | Commit |
|---|---|---|---|
| 1 | Branch and plan: no branch (the run's fence), this file written | done | f00287e |
| 2 | Rows: Recipe list, Recipe tree, Tooltips and Shopping and tracker on group *General*; Recipe tree's three subsections and `waypoint.arrow` moved under *Sources*; Mats bar *General* tab with `bar.enabled` unheaded and *Visibility*; *Colors* merged into *Slots*; `solo` and `startsLine` in Backdrop and border | done | f00287e |
| 3 | Hooks: the Opacity mirror moved to `afterSubgroup[Visibility]` on General; `afterSubgroup[Bar]` (Scale) kept; one merged map | done | f00287e |
| 4 | Duplicates: none to remove (the Scale and Opacity mirrors are a recorded ruling, `01_INVENTORY.md` §2) | n/a | — |
| 5 | Words: unit labels, opacity names, *When the bar shows*, dependent and Master tails, D-9's surfaces sentence, the D-12 location strings, five Defaults tooltips (amendment 4 on Mats bar), orphaned keys removed | done | f00287e |
| 6 | Tests: the Mats bar tab and row cases rewritten (five tabs, the General order, the tails, the Defaults tooltip); a strip case for every feature page in `test_schema`; the page list, holdings tooltip, Items tab list and README FAQ needles updated; `docs/test-cases.md` and the badge regenerated | done | f00287e |
| 7 | Docs: `settings-panel.md`, `module-map.md`, `testing.md`, `common-tasks.md`, `schema.md`, `known-limitations.md`, `data-flow.md`, README and ARCHITECTURE; the settings files' header comments | done | f00287e |
| 8 | Smoke: BAR-18 and BAR-22 rewritten, WAY-3's path, the unit labels, BAR-23's hint and the *Pending sign-off* row | done | f00287e |
| 9 | Gate: `ka0s-bounded luacheck .` 0/0; `KA0S_KIT_CLIENT=forever ka0s-bounded lua tests/run.lua` 796 passed, 0 failed, 1 skipped; every changed file CRLF as `git check-attr eol` declares; no file past 1500 lines | done | f00287e |
| 10 | S-1: `shownWhen = { path = "bar.layout", equals = "bar" }` on the Flyout subsection, Buttons before wrap and Wrap grows, `equals = "grid"` on Sort the grid; the layout's own `disabledIf` dropped from those rows, Wrap grows keeping its dim at `bar.wrapAfter == 0` (amendment 3); a case rendering Layout under both layouts (the hidden rows absent, the Scale mirror once after the last row shown, checked red with the `shownWhen` removed); `settings-panel.md`, `known-limitations.md`, `testing.md`, smoke BAR-18, the inventory and the badge (797). Gate: luacheck 0/0; 797 passed, 0 failed, 1 skipped | done | 71c9574 |
| 11 | Side findings S-2, S-3, S-6 and G-1 filed in the polish run's plan-data | done | outside this repo |
| 12 | G-1 closed upstream (gap G-26): options-ui-§13 v2.129.0 makes a page Defaults that reaches player-curated data confirm first; the Mats bar Defaults parks `TRADECRAFT_RESET_MATSBAR_PAGE`, naming the lists, and refuses the press and the accept in combat through `O.RefuseInCombat` (LibKa0s v1.130.0); smoke BAR-29 owes its in-game read | done | b2a49fd |
| 13 | Gap G-31 (options-ui-§13/§14 scope, v2.129.0): no code change, as its consumer note says. Mats bar's *General* tab holds the switch and §14's new paragraph (a page that edits no instance has no band; its switch leads its first tab, *General*) matches it. Flagged, not changed: §13 now names a first tab holding no switch, identity or acts for what it holds, and amendment 1 named Recipe list's, Recipe tree's and Shopping and tracker's only tab *General*; undoing an approved amendment is the owner's call, filed as `G-31-follow-up` in `plan-data/side-findings/TradeCraft.md` | flagged | outside this repo |
