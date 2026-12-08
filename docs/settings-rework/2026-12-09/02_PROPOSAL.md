# Settings rework 2026-12-09: proposal

Phase 2a of `/dev-copilot:wow-settings-rework`. It was checked against standard v2.128.0 and LibKa0s
v1.129.0. The inventory and diagnosis are in `01_INVENTORY.md`. **Status: proposed and not yet approved.**
Phase 2b waits for the owner's approval.

The page list, every page title, every page key and every schema path stay as they are. The rework moves
`page`, `group`, `subgroup`, `solo` and declaration order, and rewrites words. Nothing migrates.

## 1. What is confusing now

| # | Row(s) | Tab now | What they change | The problem |
|---|---|---|---|---|
| D-1 | *Fade when not hovered*, the *Opacity* mirror | Mats bar > Look > Backdrop and border | the whole bar's alpha (`modules/MatsBar.lua:315-325`) | Filed under the backdrop's heading |
| D-2 | *Show the bar*, *In combat*, *Fade when not hovered*, *Opacity* | Mats bar > Look, two subsections | when and how strongly the bar is seen, with General's *General visibility* | One question split across two subsections and two pages |
| D-3 | *Show the mats bar* | Mats bar > Layout > Bar | every row of every tab on the page (`settings/PageMatsBar.lua:66-70`) | A page-wide switch on one tab; Look and Items go gray with no word of why |
| D-4 | the backdrop's *Use the skin's color* | Mats bar > Look | the backdrop color | Paired beside *Bar border*, so it reads as the border's |
| D-5 | *Category accents* | Mats bar > Look > Colors | the category names' color | A one-row subsection, apart from the name rows |
| D-6 | *Show the waypoint arrow* | Shopping and tracker > Waypoints | a source click in the Recipe tree (`modules/TreeCardList.lua:369`) | On the wrong page |
| D-7 | *Tracker*, *Waypoints* tabs | Shopping and tracker | the tracker; the arrow | One line each, under three tabs |
| D-8 | all seven Recipe tree rows | Recipe tree > Recipe tree | the window, its contents, a data load, an opener | Four subjects with no subsection heading (options-ui-§7 MUST) |
| D-9 | *Count the bank and alts* | Recipe list > Recipe list | the recipe list, the Recipe tree's Have column, the shopping list | Its tooltip names none of the surfaces it reaches |
| D-10 | every Defaults tooltip but General's | each feature page | — | They under-state what they reset; Mats bar's does not warn that it wipes the player's item lists, categories and order (options-ui-§13 MUST) |
| D-11 | eleven Mats bar slider labels | Layout, Look | — | No unit; two set an alpha without saying opacity (options-ui-§21 MUST) |
| D-12 | two chat lines naming the Items tab | — | — | Prose rather than `Mats bar > Items` (options-ui-§21 MUST) |

## 2. The proposed layout

**These stay as they are:** the landing page; General (Master controls | Skin | Keybindings), whose rows
and words are composed; Tooltips' one tab; Profiles. Page order stays General, Recipe list, Recipe tree,
Mats bar, Tooltips, Shopping and tracker, Profiles. Lines below are drawn left | right.

### Recipe list (key `list`): Recipe list

| Tab | Subsection | Lines | Change |
|---|---|---|---|
| Recipe list | none | [Show mats pips][Have mats filter] / [Count the bank and alts] | stays. *Count the bank and alts* gets a tooltip sentence naming the surfaces it reaches: the recipe list's pips, the Recipe tree's Have column and the shopping list (D-9) |

### Recipe tree (key `tree`): Recipe tree

| Tab | Subsection | Lines | Change |
|---|---|---|---|
| Recipe tree | **Window** | [Open the Recipe tree with the Professions window][Dock beside the Professions window] / [Lock the Recipe tree][Alt+click opens the Recipe tree] | new heading (D-8); `tree.open` moves up to lead |
| | **What it shows** | [Sub-recipe depth][Show predicted yield] | new heading (D-8) |
| | **Sources** | [Load ForeverDB_Full][Show the waypoint arrow] | new heading; **`waypoint.arrow` moves here** from Shopping and tracker (`page = "tree"`, D-6) |

The two `skipRender` char rows (`char.treeFolded`, `char.treeOpen`) are declared last on the page with
no `subgroup`, so neither draws a heading or splits a run (the renderer's rule, `01_INVENTORY.md` §3). No
subsection restates the tab's stem: *Window*, *What it shows* and *Sources* avoid "Recipe" and "tree".

### Mats bar (key `bar`): **General** | Layout | Look | Items | Order

| Tab | Subsection | Lines | Change |
|---|---|---|---|
| **General** (new, first) | none | [Show the mats bar] | **`bar.enabled` moves here** and leads the tab unheaded (options-ui-§7 master switch; options-ui-§14 `General` first tab for a page-wide control) (D-3) |
| | **Visibility** | [Show the bar][Combat opacity (%)] / [Faded opacity (%)] / [Opacity] | **`bar.show`, `bar.combatAlpha` and `bar.fadeAlpha` move here** from Look; the *Opacity* mirror's hook moves to `afterSubgroup[Visibility]` (D-1, D-2) |
| Layout | Bar | [Layout][Bar grows] / [Buttons before wrap (0 = never)][Wrap grows] / [Icon size (px)][Spacing (px)] / [Padding (px)][Sort the grid] / [Scale] | `bar.enabled` leaves; the wrap pair now shares a line; *Scale* mirror stays on `afterSubgroup[Bar]` |
| | Flyout | [Opens on][Icons grow] / [Column holds up to][Then rows of] / [Sort][Flyout scale (%)] / [Gap from the bar (px)][Close after leaving (seconds)] | stays; labels gain units (D-11) |
| Look | Backdrop and border | [Bar backdrop] / [Backdrop color][Use the skin's color] / [Bar border] / [Border color][Use the skin's color] / [Border thickness (px, 0 = the skin's)] | `bar.backdrop` and `bar.border` take `solo`, so each swatch sits beside its own companion (D-4); `bar.fadeAlpha` and the *Opacity* mirror leave (D-1) |
| | Slots | [Slot border][Icon zoom (%)] / [Show counts][Count position] / [Show category names][Label text] / [Label position][Label size] / [Category accents] | **`bar.accents` joins** after the name rows; the *Colors* subsection and *When to show* go (D-5) |
| Items | (host-drawn) | unchanged | stays |
| Order | (host-drawn) | unchanged | stays |

Five tabs, under the budget of eight. The Items and Order host tabs keep their keys, so they still take
their groups' places. The new *General* group is declared first in `rows()`, so it is the first tab.

**The dependent hint (D-3).** Every row dimmed by `offOr` (every Mats bar row but `bar.enabled`) gets one
sentence appended to its tooltip through a function tooltip: *Needs Show the mats bar (Mats bar > General).*
for rows on other tabs, *Needs Show the mats bar.* on the General tab (options-ui-§21, *Dependent rows*). The
Items tab's editors are host-drawn; their dimmed state gets the same sentence where `O.IdList` and the
name box take a tooltip.

### Tooltips (key `tooltip`): Item tooltip

Stays. *Hold Shift for detail* gets *Needs Add TradeCraft to item tooltips.* (options-ui-§21, *Dependent
rows*).

### Shopping and tracker (key `shop`): **General**

| Tab | Subsection | Lines | Change |
|---|---|---|---|
| **General** (was three tabs) | **Shopping list** | [Open at a vendor] | heading kept: it says what the row's label does not |
| | **Tracker** | [Say when a tracked craft is ready][Lock the tracker] | heading |

`waypoint.arrow` leaves for Recipe tree. `char.trackerOpen` moves into group *General*, declared last with
no subgroup. One tab with two headings replaces three thin tabs (D-7). The tab cannot be named for the page:
*Shopping list* and *Tracker* would then restate its stems (options-ui-§7). The tracker's and the shopping
window's settings marks still open this page (`modules/Tracker.lua:292`,
`modules/ShoppingWindow.lua:458`).

### Words

- **Defaults tooltips (D-10)**, each rewritten to list what it resets:
  - Recipe list: Show mats pips, Have mats filter and Count the bank and alts.
  - Recipe tree: every row on the page, *Show the waypoint arrow* now among them, and this character's
    fold of the details pane and whether the tree comes back with the Professions window.
  - Mats bar: every tab, **including your Always show and Never show lists, the mats moved to another
    category, your own categories and the category order**; the *Scale* and *Opacity* drawn here belong to
    the General page > Master controls and are not reset here (options-ui-§14, a row drawn on one page and
    owned by another).
  - Tooltips: both rows by name.
  - Shopping and tracker: Open at a vendor, Say when a tracked craft is ready, Lock the tracker, and
    whether the tracker shows for this character.
- **Labels (D-11):** *Icon size (px)*, *Spacing (px)*, *Padding (px)*, *Gap from the bar (px)*, *Border
  thickness (px, 0 = the skin's)*, *Buttons before wrap (0 = never)*, *Close after leaving (seconds)*, *Flyout
  scale (%)*, *Icon zoom (%)*, *Faded opacity (%)* (was *Fade when not hovered*; the family name of
  options-ui-§21, *Shared family names*), *Combat opacity (%)* (was *In combat*). Each tooltip loses the
  "in pixels" / "in seconds" it no longer needs.
- **Rows a Master row multiplies:** *Faded opacity* and *Combat opacity* end with *Multiplied by Master
  opacity on the General page > Master controls.*; *Flyout scale* with *Multiplied by Master scale on the
  General page > Master controls.* ("the General page", because the addon now also has General tabs).
- **Location strings (D-12):** `locales/enUS.lua:29` becomes *... Unhide it on Mats bar > Items.*;
  `:75` becomes *Always show is empty. Add mats on Mats bar > Items.* The *Show the bar* tooltip names
  *General visibility* on *the General page > Master controls* by its exact label and value (*Only in
  combat*) rather than "the Master controls' visibility ... its In combat".
- **Removed keys:** `Waypoints`, `Shopping list` (as a tab; kept as the heading), `When to show`,
  `Colors`, `In combat`, `Fade when not hovered` and the five old Defaults tooltips, unless another reader
  remains; `test_locale`'s orphan case catches a leftover.

## 3. Why it stays inside the standard

| Rule | How the proposal meets it |
|---|---|
| Landing page (options-ui-§5) | Not touched |
| General page, *Master controls* first, canonical set (options-ui-§15, anti-pattern #68) | Not touched; no row joins or leaves the composed set |
| Keybindings tab last, one intro line (options-ui-§20, anti-pattern #98) | Not touched |
| Profiles (options-ui-§3) | Not touched; still last, no Defaults |
| Tab strip (options-ui-§13, anti-pattern #69) | Every row keeps a `group`. Mats bar 5 tabs, the others 1, all ≤ 8. The two-line floor: Mats bar *General* is first (exempt) and holds four lines anyway; Shopping and tracker is a one-tab page; no thin tab is left. Defaults stay page-wide and each tooltip is rewritten with the row moves that change its set |
| First tab of a feature page named *General* (options-ui-§13, *Tab names under a rail*) | Mats bar's first tab holds the page's switch, so it is *General*. Pages with no switch keep their names (see the gap row below on this bullet's scope) |
| Page-wide controls on a `General` first tab (options-ui-§14) | *Show the mats bar* governs every tab, so it sits on the first tab, named *General*, and on no other tab |
| Subsection headings (options-ui-§7, anti-pattern #71) | Every multi-subject tab gets headings; the unheaded master switch leads Mats bar > General alone; the one-row *Colors* merges; the one-row *Shopping list* keeps its heading because it says what the row's label does not; no heading restates its tab's stem; all drawn through `subgroup` |
| Sub-page count (options-ui-§4) | Unchanged at 7 counting Profiles. Already past the SHOULD threshold of 5; the proposal adds no page, which is why D-10 is answered with words and an open decision rather than a new page |
| Labels (options-ui-§21) | Units, opacity words, location strings, dependent-row tails and the Master-multiplied tail, each in §21's form |
| Hidden sections (options-ui-§22) | Not changed by the moves; an existing stray is side finding S-1 |
| Class-color companion (options-ui-§17) | Not changed; see side finding S-2 |
| Reorder list (options-ui-§18, anti-pattern #75) | The Order tab is untouched; its controller is still parked before each clear |
| Skin tab (skinning-§3) | Not touched; still before Keybindings |
| Test mode switch (preview-mode) | Not touched; composed on Master controls |
| Default keys (launcher-§6) | Not touched |
| Defaults (savedvariables-§2) | No default changes; no path moves, so no migration (savedvariables-§1) |
| Case inventory and badge (testing-§5) | Phase 2b regenerates `docs/test-cases.md` and the README badge if case names or the count move |
| Doc homes (documentation-§3) | `docs/settings-panel.md`, `docs/module-map.md`, `docs/testing.md`, `docs/common-tasks.md`, `docs/smoke-tests.md`, README and ARCHITECTURE updated in 2b; the register is not touched |

No change in this proposal needs a deviation row.

## 4. Trade-offs

- **The Mats bar Defaults and the player's lists (D-10).** The page mixes cheap cosmetic rows with the
  player's own data (Always show, Never show, the category moves, My categories, the order), and its
  Defaults wipes both. Moving Items and Order to a page of their own would end that, at the cost of an
  eighth subcategory past options-ui-§4's threshold and a split of one surface across two pages. The
  library has no per-row veto for a page reset (`libs/LibKa0s/Options.lua:921-940`), and the standard is
  silent on whether a page's Defaults may skip player-curated rows: both are recorded as a gap for P4.
  **Choice:** the tooltip names the lists now (the MUST), and the structural fix waits for the gap's answer
  (open decision Q1).
- **A new *General* tab on Mats bar.** One more tab to scan, against a switch and a visibility block the
  player now finds first, and a Look tab that is only about the look. **Choice:** add it.
- **One tab for Shopping and tracker.** Loses the tab that named the tracker, gains a page that is one
  glance. **Choice:** one tab, two headings.
- **The waypoint arrow on Recipe tree.** The Recipe tree page's Defaults now resets the arrow, the Shopping
  and tracker page's no longer does. Both tooltips are rewritten in the same change.
- **Words owned by the library.** No composed row's words change (Master controls, Skin, Keybindings).
  *Scale* and *Opacity* on the Mats bar tabs are host mirrors that copy the composer's label and tooltip
  (`settings/PageMatsBar.lua:243`); they keep them.
- **Cross-addon consistency.** Ka0s Item Search also draws a waypoint-arrow row; TradeCraft's sits under
  *Sources* on its tree page, a host row, not a shared drop-in, so nothing upstream changes.
- **Test churn.** `tests/test_schema.lua:61-69` pins `waypoint.arrow` on `shop`; `tests/test_matsbar.lua:474`
  and `tests/test_matsbar_items.lua:474` pin the Mats bar's four tabs; `tests/test_matsbar.lua:483-500`
  renders Layout and Look by label and checks *Fade when not hovered*, *In combat* and the *Opacity* mirror
  on Look, and the dimming case reads `bar.enabled`. All move with the layout. No case exercised only the
  first tab by accident: the Layout and Look renders select their tab by name.
- **Smoke records.** BAR-18 (the page's tabs) and BAR-22 (*When to show*) are rewritten and owe a new
  sign-off; WAY-3's step path becomes *Recipe tree > Recipe tree > Sources > Show the waypoint arrow*; the
  SHOP-16 and TRACK rows that open the Shopping and tracker page land on its one tab. PANEL-1 is unchanged.

## 5. Side findings (reported, not changed)

| # | Finding | Evidence | Rule |
|---|---|---|---|
| S-1 | The *Layout* dropdown (bar or grid) **dims** the Flyout block, *Buttons before wrap* and *Wrap grows* under the grid, and leaves the grid-only *Sort the grid* live under the bar layout. A value a selector does not pick should hide its group | `settings/PageMatsBar.lua:103`, `:117`, `:124`, `:129` | options-ui-§22 (MUST): `shownWhen`, a key outside 2b's five fields |
| S-2 | The backdrop and border swatches have no *Use class color* companion; the register row for this block cites options-ui-§16 only | `settings/PageMatsBar.lua:159`, `:171`; `docs/ARCHITECTURE.md`, *Documented deviations*, the options-ui-§16 row | options-ui-§17 (MUST) |
| S-3 | `bar.show`'s values (*Always*, *Out of combat only*, *On hover*) do not match *General visibility*'s, and overlap it | `settings/PageMatsBar.lua:210-213` | options-ui-§21, *Shared family names* (SHOULD); aligning the values is a stored-value change (savedvariables) |
| S-4 | `list.filterMode` is read by nothing: both values dim, as documented | `modules/RecipeList.lua:66-68`, `docs/known-limitations.md:93` | none; a known limitation awaiting a probe |
| S-5 | `docs/settings-panel.md` and smoke BAR-18 say *Fade when not hovered* sits beside *Opacity*; the build pairs it beside *Border thickness* and draws *Opacity* on its own line | `docs/settings-panel.md` (Look), `docs/smoke-tests.md:368`; `settings/PageMatsBar.lua:175-180`, `:389` | doc drift; the proposal's Visibility block makes the docs' wording true |
| S-6 | With *Bar shows* on *Only my Always show list*, the *Never show* editor is still drawn and live, though nothing reads it | `settings/PageMatsBarItems.lua:75-80`, `:144-154` | options-ui-§22, by analogy (a host editor, not rows) |

## 6. Open decisions

Each has a recommendation; everything else above is decided.

- **Q1. The Mats bar Defaults and the player's lists.** (a) Name the lists in the tooltip now and adopt
  the P4 answer to the gap (a page-reset veto in LibKa0s v1.130.0 or a ruling in standard v2.129.0)
  when it lands. (b) Move Items and Order to an eighth page, *Mats bar items*. (c) Leave it at the tooltip.
  **Recommended: (a).**
- **Q2. The Mats bar *General* tab.** (a) Add it, holding *Show the mats bar* and the Visibility block. (b)
  Keep *Layout* first with *Show the mats bar* leading it unheaded, and move only *Fade* and *Opacity* into
  *When to show* on Look. **Recommended: (a)**; (b) leaves the page-wide switch on a first tab not named
  *General* (options-ui-§14).
- **Q3. Side finding S-1.** Fix it in Phase 2b as a separate commit (`shownWhen` on the bar-only and
  grid-only rows), or leave it for a later change. **Recommended: in 2b, separate commit**: it is a MUST
  and touches the same rows.
- **Q4. The Shopping and tracker tab's name.** (a) *General*, one tab. (b) Keep two tabs, *Shopping list*
  and *Tracker*, accepting a one-line *Tracker* tab under the two-line SHOULD. **Recommended: (a).**
