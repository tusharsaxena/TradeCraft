# Test and sim mode re-look, 2026-12-31: coverage and the standards check

Rows are `01_INVENTORY.md`'s. One client column (Forever), and no simulator, so the sources are test mode, the suites
and the smoke rows. Marks: `T` test mode, `P` a one-shot preview, `K:<file>` a headless case only, `M:<ID>` a smoke row,
`—` not covered, `n/a` cannot apply.

## The matrix (before the fix)

| Row | Feature or state | Test mode | Suites | Smoke | Note |
|---|---|---|---|---|---|
| P1 | **Price column at three coins** | **—** | K:test_shopping_window | M:SHOP-19 | The sample's one price is 6c. The width is an estimate, and SHOP-19 needs a list worth over 10 gold at a real vendor to read it. **TS-1.** |
| P2 | **A row not sold here** | **—** | K:test_shopping | M:SHOP-2 | Half of what the window shows at most vendors. **TS-1.** |
| P3 | Prices in coins | T | K:test_test_mode | M:SHOP-19 | |
| P4 | Window scales | T (all three windows are up) | K:test_window_scale | M:TREE-38, SHOP-20, TRACK-14 | |
| P5 | Tracker opacity | T | K:test_tracker | M:TRACK-15 | |
| P6 | Tracker hidden in combat | n/a | K:test_tracker | M:TRACK-16 | Test mode ends with the fight. |
| P7 | The toast's place | T (the preview is sticky and drags) | K:test_tracker_toast | M:TEST-13 | |
| P8 | The toast's duration | — | K:test_tracker_toast | M:TRACK-17 | On purpose: a preview that closed itself could not be placed. |
| P9 | Row parts off | — | K:test_recipe_list | M:ROWS-24 | The list is the game's own and has no sample; the switches act on it at once. |
| P10 | No source badges | T | K:test_reagent_badges | M:BADGES-11 | |
| P11 | Tooltip lines | T | K:test_tooltip | M:TOOLTIP-8 | |
| P12 | The chooser's fade | P | K:test_fade | M:FADE-11 | |
| P13 | Header tooltip above its icon | T | K:test_matsbar_header | M:BAR-55 | |

## Totals (Forever)

| | Rows | Test mode or preview | Suites and smoke only | n/a |
|---|---|---|---|---|
| Before | 13 | 8 (P3 to P5, P7, P10 to P13) | 4 (P1, P2, P8, P9) | 1 (P6) |
| After TS-1 | 13 | 10 | 2 | 1 |

**Event-driven features with no step:** P6. No simulator ships; it has a suite case and a smoke row.

## Coverage, currency and fidelity (preview-mode, *Kept current at every release*)

- **Coverage.** Every setting added since the last bundle that a sample can show, it shows. P1 and P2 were the gaps.
- **Currency.** `01_INVENTORY.md`, 1.4. No invented id reaches the client.
- **Fidelity.** Every sample field is still read, and no sample sets a removed option.

## The standards check (v2.153.1)

| Rule | Status |
|---|---|
| preview-mode, *Preview / test mode* (session-only, combat, options-ui-§15, launcher-§2, skinning-§10) | Compliant, unchanged. |
| preview-mode, *Placement outranks a visibility rule out of combat* | Compliant: the tracker's sample shows whatever Hide in combat says (`modules/Tracker.lua`, `wanted`). |
| preview-mode, *A test mode MUST say so on the display*, *Where the strip sits* (anti-patterns #97, #118) | Compliant. The strips are children of their windows, so they scale with them. |
| preview-mode, *A toast and a call-out carry the tag in their own text* | Compliant, unchanged. |
| preview-mode, *A display fades in and out* (anti-pattern #134) | Compliant; the chooser fades since TC-30, which closes the last bundles' side finding. |
| preview-mode, *MUST NOT hand an invented game-content id to the client* | Compliant, TS-1's rows included. |
| preview-mode, *Sample characters* | n/a: no sample person. |
| preview-mode, *The in-game simulator* | n/a (MAY, none shipped). |
| slash-commands, localization, savedvariables | Compliant: no new verb or label; the toast's place is a real setting a drag writes on purpose (D-3), not sample data. |
