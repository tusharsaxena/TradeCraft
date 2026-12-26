# Test and sim mode re-look, 2026-12-26: coverage and the standards check

Rows are `01_INVENTORY.md`'s focus rows. One client column (Forever). There is no simulator, so the sources are test
mode, the one-shot previews, the suites and the smoke rows. Marks: `T` test mode, `P` a one-shot preview, `K:<file>`
a headless case only, `M:<ID>` a smoke row, `—` not covered, `n/a` cannot apply.

## The matrix

| Row | Feature or state | Test mode | Preview | Suites | Smoke | Note |
|---|---|---|---|---|---|---|
| R1 | Account total stacked `/N` | T (Linen `1208` over `/1350`, five more totals) | — | K:test_test_mode | M:TEST-9 | |
| R2 | Away look, white `0` | T (Wild Steelbloom, Kingsblood in Herb's flyout) | — | K:test_test_mode | M:TEST-9 | |
| R2b | Away `0` gray under `bar.awayGray` | T (the same two mats, the setting on) | — | K:test_matsbar_look | M (MS rows) | |
| R3 | *Count the whole account* off | T (the bags-only sample) | — | K:test_test_mode | M:TEST-9 | |
| R4 | **Locations ticks** | **—** | — | K:test_matsbar (live model only) | **—** | `BarModel` never reads `MB.Locations()`: untick the bank or every alt location and the sample still totals Wild Steelbloom and Kingsblood and keeps them on the bar. **TS-1.** |
| R5 | **Locations order** | **—** | — | K:test_matsbar (live model only) | **—** | The two away mats carry constant ranks (2, 5); drag *Alts' bags* above *Bank* and the live bar would put Kingsblood first, the sample never does. **TS-1.** |
| R6 | Counter font and position | T | — | K:test_matsbar_look | M (ML rows) | Same slot path. |
| R7 | Total in the count's color | T | — | K | M:TEST-9 | |
| R8 | Slot border and background, the inset | T | — | K:test_matsbar_look | M (ML rows) | |
| R9 | Flyout backdrop and border | T (Herb's flyout, ten mats) | — | K | M (ML rows) | |
| R10 | Order tab pooled list | n/a | n/a | K | M | Settings panel only. |
| R11 | Card: eyebrow marker, icon, quality name ×N, hint | T (the preview card, `tracker.toast` on) | P | K:test_tracker_toast | M:TRACK-11 | |
| R12 | **Card detail line**: skill, difficulty word in band color, chance | **—** on a character without Engineering | — | K:test_tracker_toast (a fixture with a skill) | M:TRACK-11 (live only) | The preview passes no skill and the model reads `Compat.ProfessionSkill` live, so the band word and chance never draw in test mode unless the player happens to have Engineering. The test-mode header promises every surface "on a character with no profession". **TS-2.** |
| R13 | Card click; the preview's click does nothing | T | — | K:test_tracker_toast:139 | M:TRACK-12 | |
| R14 | Shift-click to AH / chat | T (sample rows carry real ids: Weak Flux 2880, Tin Ore 2771, Copper Ore 2770) | — | K | M (TA rows) | No invented id reaches `Compat.AuctionSearch` or `ItemLink`. |
| R15 | Item tooltip on library roles | T (Mild Spices, Copper Ore, Copper Bar samples carry roles) | — | K:test_tooltip, test_test_mode | M:TEST-8 | |
| R16 | *Show waypoints with*; sample only while the arrow resolves | T (Automatic without TomTom, TradeCraft's arrow) | — | K:test_waypoint | M:TEST-3 | Chat only and TomTom-with-TomTom draw no sample by design (2026-12-16 TS-4). |
| R17 | Recipe index in the idle slot | n/a | n/a | K | — | Nothing drawn. |
| R18 | ForeverDB scheduler, stand-down withdrawal | n/a | n/a | K | — | Nothing drawn; test mode reads no ForeverDB. |
| R19 | Load-time indexing chat line | n/a | n/a | K | M (LN rows) | A one-time load line, not a display. |
| R20 | Icon crop 0.08 | T | P (chooser) | K | M | |
| R21 | Tracker repaints in place | T | — | K | M | |
| R22 | `unlimitedVendor` | n/a | n/a | K:test_classify | M:BADGES-9 | Data rule; the badges' kind in test mode is the real slot's classification. |

## Totals (Forever)

23 rows: **15** drawn by test mode (R1, R2, R2b, R3, R6, R7, R8, R9, R11, R13, R14, R15, R16, R20, R21), **0** `K` only,
**3** not covered (R4, R5, R12), **5** `n/a` (R10, R17, R18, R19, R22).

**Event-driven features with no step:** no simulator, so none can have one. The card firing on `BAGS_CHANGED` and the
account totals moving on a holdings change are each a test-mode state (R11, R1) plus a live smoke row (TRACK-11,
TEST-9 and the MA rows); a scenario would mean adopting `LibKa0s-Sim-1.0`, outside a data re-look.

## Fidelity, currency and coverage (preview-mode, *Kept current at every release*)

- **Coverage.** MA-06 brought the account mode into the sample in the same run, and ML/MS's looks ride the same slot
  path. Two release features do not reach the sample: the Locations list (R4, R5) and the card's detail line (R12).
- **Currency.** Every id is Forever game content; MA-06's two ids are read by TEST-9 in game. `## Interface: 16001`
  unchanged.
- **Fidelity.** Every sample field is still read. No sample sets a removed option. No invented id reaches a client read
  or action (the card's preview reads recipe 3938 and its made item 4371, both real; the Shift-click reads real ids).

## The standards check (v2.142.0)

| Rule | Status |
|---|---|
| preview-mode, *Preview / test mode* (session-only, combat, the Master-controls row options-ui-§15, launcher-§2, the skin picker skinning-§10) | Compliant, unchanged. |
| preview-mode, *A test mode MUST say so on the display*, *Where the strip sits* (anti-patterns #97, #118) | Compliant: the mats bar, tracker, shopping window and Recipe tree carry their strips; the chooser its PREVIEW strip (2026-12-16 TS-1). |
| preview-mode, *A toast and a call-out carry the tag in their own text* | Compliant: the preview card's eyebrow leads with "Test mode: sample data" (`modules/TrackerToast.lua:83`), pinned by TRACK-11. |
| preview-mode, *A display fades in and out* (anti-pattern #134) | Compliant for test mode's surfaces (2026-12-16 TS-5). The chooser's bare `Show`/`Hide` (`modules/ProfessionChooser.lua:255`, `:267`) is still the 2026-12-16 side finding, not a test-mode surface. |
| preview-mode, *MUST NOT hand an invented game-content id to the client* | Compliant. |
| preview-mode, *Sample characters* | n/a: no sample person. |
| preview-mode, *The in-game simulator* | n/a (MAY, none shipped). |
| preview-mode, *Kept current at every release* | Coverage rows TS-1, TS-2. |
| slash-commands, localization, savedvariables | Compliant: `/tc test` takes no state word; TS-1 and TS-2 add no label; test mode writes nothing. |
