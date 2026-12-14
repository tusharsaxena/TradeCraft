# Test and sim mode re-look, 2026-12-14: coverage and the standards check

Rows are `01_INVENTORY.md` §1.1's focus rows, and columns are §1.2's sources. There is one client
column, Forever.

**Columns.** *Test mode* names the data set or the held state in `modules/TestMode.lua`. There is no
*Unlock* column: unlocking never previews. There is no *Sim* column: TradeCraft has no simulator.
*Suite* names a case, as `file:line`. *Smoke* names a row (`docs/smoke-tests.md`). *Class* is how
the row counts in the totals:

- **V**: visible (`T` or `P`);
- **K**: a headless case only, so the player cannot see it before meeting it live;
- **—**: not covered, or drawn wrongly;
- **n/a**: does not apply.

## Reagent badges (TC-5)

| # | Feature or state | Test mode | Suite | Smoke | Class |
|---|---|---|---|---|---|
| BD-1 | vendor badge, price in coins | `—`: no set reaches the badges (`ReagentBadges.lua` has no `IsTestMode` read) | `test_reagent_badges` (test-cases `:236`) | BADGES-7 | K |
| BD-2 | vendor badge, no price (`Vendor`) | `—` | `test_reagent_badges` | BADGES-1 | K |
| BD-3 | gathered badge with an auction value in coins | `—` | test-cases `:235` | BADGES-7 | K |
| BD-4 | gathered badge with no auction value, no placeholder | `—` | test-cases `:235` | BADGES-7 | K |
| BD-5 | crafted badge | `—` | `test_reagent_badges` | BADGES-1 | K |
| BD-6 | a three-coin price and a long sub label fit the 180 px slot | `—` | `—`: no case drives a three-coin width | BADGES-7 (blank) | — |

The badges hang on Blizzard's Professions window. A player sees them only with a profession and a
recipe selected, and today every state they draw comes from live ForeverDB and Auctionator data.
Without Auctionator scanned, BD-3 and BD-6 cannot be seen at all. **The Coverage count of
preview-mode, *Kept current at every release*, flags TC-5's states as uncovered:** the release
changed this display element, and the placeholder data does not draw it.

## Recipe list names (TC-39)

| # | Feature or state | Test mode | Suite | Smoke | Class |
|---|---|---|---|---|---|
| RN-1 | the name in its band's color at init, four bands | `n/a` (see the note) | `test_recipe_list:477` | ROWS-9 | K |
| RN-2 | a client recolor with no init is painted again by the poll | `n/a` | `test_recipe_list:505` | ROWS-19 (passed 2026-12-14) | K |
| RN-3 | the hovered row keeps the client's hover color through the recheck | `n/a` | `—`: `:489` covers the leave (TC-37), and no case covers the recheck skipping the hovered row | ROWS-19 | — |
| RN-4 | our color read back a channel step off still counts as ours | `n/a` | `test_recipe_list:525` | ROWS-19 | K |
| RN-5 | the stand-down gives back the client's color | `n/a` | `test_recipe_list:505` (tail) | ROWS-19 | K |

**Why test mode is `n/a` here.** The rows are the client's own list of the player's own recipes, and
their color is the recipe's real difficulty. The list is not a positionable display (preview-mode,
first paragraph), and a sample cannot add a row to Blizzard's list. A player meets every band on any
profession with recipes. RN-3 is the one gap, and a suite case closes it.

## Minimize (MIN-TC, TC-M6REV)

| # | Feature or state | Test mode | Suite | Smoke | Class |
|---|---|---|---|---|---|
| MN-1 | Shopping List: the mark folds to the title bar and back | `T:SHOP` (the sample window's mark works) | `test_minimize:145`, `:183` | SHOP-17 | V |
| MN-2 | Shopping List folded **in test mode**: the strip hides and the title carries the mode word | `—`: **wrong**. The strip hides (`TreeChrome.lua:509-511`) and the title stays `TradeCraft - Shopping List` with no mode word | `test_minimize:260` (asserts the strip hides, not a title marker) | `—` | — |
| MN-3 | Shopping List expanded again in test mode: the strip comes back | `T:SHOP` | `test_minimize:260` | `—` | V |
| MN-4 | Tracker: the mark folds to the title band, no band or row laid, a Track keeps it folded | `T:TRACKER` | `test_minimize:277`, `:310` | TRACK-10 | V |
| MN-5 | Tracker folded in test mode keeps its HUD strip on its top edge | `T:TRACKER` (`Tracker.lua:390` shows the strip folded or not) | `—` | `—` | V |
| MN-6 | floating Recipe tree: the mark folds it by its top edge | `T:TREE` only when the tree was open before test mode (see MN-7) | `test_minimize:352` | TREE-34 | V |
| MN-7 | floating Recipe tree, folded and already open, when test mode starts: the strip hides and the title carries the mode word | `—`: **wrong**. `RT.Show{quiet}` leaves `testShown` false for a window that was already shown (`RecipeTree.lua:451`), so the sample draws folded with no strip and a plain title | `—` | `—` | — |
| MN-8 | the Recipe tree test mode puts up lays out expanded, and its mark moves nothing | `T:TREE` | `test_minimize:405` | `—` | V |
| MN-9 | docked Recipe tree: no mark, laid out expanded | `T:TREE` (docked while the Professions window shows) | `test_minimize:332`, `:386` | TREE-34 | V |
| MN-10 | a window dropped while folded saves its top-left (TC-M6REV) | `T:SHOP` (a drag in test mode saves the point) | `test_minimize:438`, `:474` | SHOP-17 | V |
| MN-11 | test mode ends while folded: the plain title is back and the window stays folded | `—` (no marker to clear today; arrives with TS-1) | `—` | `—` | — |
| MN-12 | a fold in combat | `n/a` (test mode ends in combat) | `test_minimize:248` | SHOP-17 | K |
| MN-13 | the fold follows the profile | `n/a` (a profile switch, not a sample) | `test_minimize:206` | SHOP-17, TREE-34 | K |
| MN-14 | the debug console's fold (DIAG-5) | `n/a`: the library's window | the library's suite | DIAG-5 | n/a |

## Event-driven features with no scenario step

TradeCraft has no simulator (`docs/scope.md:45`), so these are all "or why not":

- **A badge repaint on `FDB_LOADED`, `AllocationsModified` or the end of a fight.** These stay
  K plus BADGES-2 and BADGES-4. A scenario would need a simulator, and adopting `LibKa0s-Sim-1.0` is
  outside a data re-look.
- **A badge repaint when test mode starts or ends.** This does not exist yet. TS-2 adds it, driven by
  `TEST_MODE_CHANGED`.
- **The name recheck.** The client drives it and no sample can drive it, so it stays K plus ROWS-19.
- **A Track or a bag change on a folded tracker.** This is live only: test mode's tracker refuses a
  Track (`Tracker.lua:443`). It stays K (`test_minimize:277`) plus TRACK-10.

## Totals

| | Rows | V | K only | — | n/a |
|---|---|---|---|---|---|
| Forever, now | 25 | 8 | 11 | 5 | 1 |
| Forever, with the approved fix list | 25 | 15 | 9 | 0 | 1 |

With the fixes, TS-2 moves BD-1, BD-3, BD-5 and BD-6 to V, and TS-1 moves MN-2, MN-7 and MN-11 to V.
TS-4 moves RN-3 to K. TS-3 adds a K to MN-5, which stays V. BD-2 and BD-4 stay K by choice: the
sample gives every reagent a price, and the no-price states are what a player sees live without
ForeverDB or Auctionator (03_FIX_LIST.md, the trade-offs).

## The standards check (v2.132.0)

Each rule is cited, never restated.

- **preview-mode, *Where the strip sits*: "A minimized window keeps a marker."** **Not compliant.**
  A folded Shopping List (MN-2), and a floating Recipe tree that was folded when test mode started
  (MN-7), hide the strip and put no mode word or badge in the title bar. The Shopping List is also a
  surface test mode puts on screen (preview-mode, the marker bullet, v2.129.0), so it owes the
  marker in every layout. This is **anti-pattern #97** (no mode word or badge collapsed). → TS-1, P1.
- **preview-mode, the same bullet, a HUD display:** the folded tracker keeps its `dock = "hud"`
  strip. **Compliant**, with no case behind it. → TS-3.
- **preview-mode, *One marker per mode on screen*:** the mode word TS-1 adds must show only while
  the strip is hidden. TS-1's case asserts both directions.
- **preview-mode, the marker bullet, "a panel inside another addon's frame chooses the marker's
  form":** this binds only once the badges draw sample prices (TS-2). TS-2 tags each badge inline,
  in its own text.
- **preview-mode, *Kept current at every release*, Coverage:** TC-5's states are not in the
  placeholder data (BD-1, BD-3 and BD-6). → TS-2. TC-39 does not apply (no display the preview
  draws). MIN-TC's states are covered, apart from the marker.
- **preview-mode, *Kept current*, Fidelity:** every data set still drives its render path. TC-5
  moved `NS.TreeCard.Coins` to `NS.Format.Coins`, and the card sample still renders through
  `Card.Coins`, now an alias. **Compliant.**
- **preview-mode, *Kept current*, Currency:** no new id. **Compliant.**
- **preview-mode, the invented-id bullet:** TS-2's sample is prices on the real slot's item, with no
  invented id. **Compliant by design.**
- **preview-mode, *same render path* (SHOULD):** TS-2 feeds the sample through `badgeText` and
  `paintSlot`. **Compliant by design.**
- **preview-mode, test-mode lifetime and the three surfaces:** unchanged since the 2026-12-09
  re-look. TS-11 (`b170fab`) and G-11 (`cf60e27`) cover *Reset all settings*. **Compliant.**
- **preview-mode, *The in-game simulator*:** does not apply, as there is no simulator.
- **preview-mode, *Sample characters*:** no sample person anywhere. **Compliant.**
- **standalone-windows, *The minimize mark*:** the Recipe tree shows the mark only while floating
  (ruling D2), and the tracker carries it (ruling D8). **Compliant.** The marker on a folded window
  is preview-mode's rule, above.
- **localization:** TS-1 and TS-2 each add a key through `locales/enUS.lua` (the `TEST` tag word).
  **Owed in Phase 2.**
- **savedvariables:** test mode stores nothing, and TS-2's prices are constants. **Compliant.** One
  side finding on the Shopping List's mark writing `shop.minimized` under test mode is in
  `03_FIX_LIST.md`.
- **testing-§12, §13:** each new case carries a `-- red under:` comment and is seen red before its
  fix. **Owed in Phase 2.**
- **documentation, automated-tests-§5:** this bundle is the evidence for the next release's
  *Refreshed* answer.
