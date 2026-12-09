# Decisions: LibKa0s v1.129.0 -> v1.130.0

No owner was present. The run lead's rulings for this run stand in for the interview: adopt every candidate that
Ka0sAddonsCommonTasks `docs/2026-12-09-ADDON_POLISH/GAPS.md` names for TradeCraft in a consumer list, plus any other
whose value clearly beats its cost, and decline the rest with a reason here. This run makes no GitHub writes: a
decline that would be filed as an issue is recorded here, and goes to the polish run's side-findings file
(`plan-data/side-findings/TradeCraft.md`) only if it is worth tracking. None of the declines below is: each is "not
applicable" and settles itself.

Ordered as Step 6 orders them: live defect first, then recorded gaps, then new capability, ties broken by the
smallest blast radius.

| # | Candidate | Outcome | Source | Reason |
|---|---|---|---|---|
| 1 | Mats bar Defaults confirms first, through `O.RefuseInCombat` | **adopt** | GAPS G-26 consumer list (TradeCraft); LG-07 | A live defect: one click on the Mats bar page's Defaults discards the player's curated lists, and options-ui-§13 (v2.129.0) now makes the confirmation a MUST. Closes side finding G-1. |
| 2 | Drop the Test mode row's `row.default = false` patch | **adopt** | GAPS G-11 consumer list (TradeCraft) | The library now declares the default; the host patch is dead weight. The behavior pin stays. |
| 3 | Delete the `docs/test-sim/` prose waiver; Documentation map in documentation-§3's order | **adopt** | GAPS G-23 consumer list (TradeCraft) | The kit skips the store itself; the waiver suppresses nothing (the run's disclosure says so). |
| 4 | WaypointArrow `sampleStrip` replaces the host strip | **adopt** | GAPS G-20 consumer list (TradeCraft) | The library owns the strip's lifecycle (HideSample, Suspend, take-down); about 15 host lines and a hand-written hide in the stand-down go. |
| 5 | Stop hand-threading `secret` / `isSecret`; call `T.installSecretValue` | **adopt** | GAPS G-22 consumer list ("Optional cleanup ... TradeCraft") | Test-side, no behavior change, removes the threading kit 73 makes redundant. |
| 6 | `needs` on composed groups (OptionsCompose 22) | never | lead ruling | Not applicable: TradeCraft composes none of the five groups. |
| 7 | `O.PageHeader{ layout }` (OptionsHeader 2) | never | lead ruling | Not applicable: no page band. |
| 8 | `O.Section(ctx, label, { parent })` (OptionsWidgets 48) | never | lead ruling | Not applicable: no hand-built heading inside a bespoke editor's container. |
| 9 | LibKa0s-Callout-1.0 (Callout 8) | never (settled) | earlier bundles | Not consumed; TradeCraft says no sample word. The premise did not move. |
| 10 | LibKa0s-Sim-1.0 (Sim 8) | never (settled) | earlier bundles | Not consumed; TradeCraft ships no simulator. The premise did not move. |

Unreached: none. Every candidate was decided.
