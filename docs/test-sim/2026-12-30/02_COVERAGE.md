# Test and sim mode re-look, 2026-12-30: coverage and the standards check

Rows are `01_INVENTORY.md`'s. One client column (Forever), and no simulator, so the sources are test mode, the suites
and the smoke rows. Marks: `T` test mode, `K:<file>` a headless case only, `M:<ID>` a smoke row, `—` not covered, `n/a`
cannot apply.

## The matrix (before the fix)

| Row | Feature or state | Test mode | Suites | Smoke | Note |
|---|---|---|---|---|---|
| N1 | Header strip, both layouts | T | K:test_matsbar_header | M:BAR-48, TEST-11 | |
| N2 | The switch, either side lit | T (it follows `bar.account`) | K:test_matsbar_header | M:TEST-11, BAR-48 | It writes the player's own setting; TEST-11 says to put it back. |
| N3 | Narrow bar, icons alone | T (the sample bar growing down at a small icon size) | K | M:BAR-49 | |
| N4 | Show header off | T | K | M:BAR-50 | The test strip rides the bar's edge, not the header, so it stays. |
| N5 | Account disabled, no data addon | — | K | M:BAR-52 | On purpose: test mode shows the account mode to a player who has no data addon. Disabled is what they see with test mode off. |
| N6 | Empty bar held up for its switch | — | K | M:BAR-52 | The sample bar is never empty. |
| N7 | Upward flyout clears the header | T | K | M:BAR-53 | |
| N8 | Taught by, a trainer | T | K:test_test_mode, test_recipe_card_taught | M:TEST-11, CARD-23 | |
| N9 | Taught by, a pattern | — | K | M:CARD-24 | The same one row and tooltip as N8, other words. |
| N10 | None recorded, loading | — | K | M:CARD-26 | The same row, other words. |
| N11 | A learned recipe's card | — | K | M:CARD-25 | The sample card less its first section and two words. |
| N12 | **Used in agrees with the recipe's card** | **— (it contradicts it)** | — | — | Under Bronze Bar and Weak Flux the sample calls Bronze Tube `Known · you can make 0`; its own card says `Not learned` and names a trainer. A live pair always agrees, since both read `NS.Known`. **TS-1.** |
| N13 | Zone change re-ranks the teachers | — | K | M:CARD-23 | An event; no simulator. |
| N14 | Chance in the library's words | T (the sample rates go through `NS.ReagentCard.Rate`) | K:test_test_mode, test_reagent_badges | M | |
| N15 | Merged objects, a node's skill by id | — | K:test_classify, test_recipe_card | M | A data rule; the drawn row is N14's. |
| N16 | Tool window scale | n/a | K:test_fade | M | It sizes the library's windows, none of which draws a sample. |

## Totals (Forever)

| | Rows | Test mode | Suites and smoke only | Not covered | n/a |
|---|---|---|---|---|---|
| Before | 16 | 7 (N1 to N4, N7, N8, N14) | 7 (N5, N6, N9 to N11, N13, N15) | 1 (N12) | 1 (N16) |
| After TS-1 | 16 | 8 | 7 | 0 | 1 |

**Event-driven features with no step:** N5's relight, N11's learning and N13's zone change. No simulator ships, so none
can have one; each has a suite case and a signed-off smoke row.

## Coverage, currency and fidelity (preview-mode, *Kept current at every release*)

- **Coverage.** Both features added since 2.2.0 draw in test mode: they landed with their samples and with TEST-11.
- **Currency.** The new trainers, their zones and the skill 105 are the game's own (`01_INVENTORY.md`, 1.4).
- **Fidelity.** Every sample field is still read and no sample sets a removed option. One set disagrees with another:
  N12, TS-1. No invented id reaches the client.

## The standards check (v2.153.1)

| Rule | Status |
|---|---|
| preview-mode, *Preview / test mode* (session-only, combat, options-ui-§15, launcher-§2, skinning-§10) | Compliant, unchanged. |
| preview-mode, *A test mode MUST say so on the display*, *Where the strip sits* (anti-patterns #97, #118) | Compliant. The mats bar's strip docks to the bar's edge, so it does not ride the new header and stays with Show header off. |
| preview-mode, *A toast and a call-out carry the tag in their own text* | Compliant, unchanged. |
| preview-mode, *A display fades in and out* (anti-pattern #134) | Compliant for test mode's surfaces. The profession window chooser's missing fade is the audit's TC-30, already asked. |
| preview-mode, *MUST NOT hand an invented game-content id to the client* | Compliant: the trainers carry no id at all, so a click has nothing to act on. |
| preview-mode, *Sample characters* | n/a: no sample person. |
| preview-mode, *The in-game simulator* | n/a (MAY, none shipped). |
| preview-mode, *Kept current at every release* | TS-1. |
| slash-commands, localization, savedvariables | Compliant: `/tc test` takes no state word, TS-1 adds no label, test mode stores nothing. |
