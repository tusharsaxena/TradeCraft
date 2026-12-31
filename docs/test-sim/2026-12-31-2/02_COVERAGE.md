# Test and sim mode re-look, 2026-12-31 (second run): coverage and the standards check

Rows are `01_INVENTORY.md`'s. One client column (Forever), and no simulator, so the sources are test mode, the suites
and the smoke rows. Marks: `T` test mode, `K:<file>` a headless case only, `M:<ID>` a smoke row, `n/a` cannot apply.

## The matrix

| Row | Feature or state | Test mode | Suites | Smoke | Note |
|---|---|---|---|---|---|
| Q1 | The tooltip block after the split | T | K:test_tooltip, test_test_mode | M:TOOLTIP-8, TEST-8 | The same lines as before. |
| Q2 | Marks and badges after a first open while disabled | n/a | K:test_disabled | none | Test mode refuses while disabled. Once enabled the badges draw their samples as on any other open. |
| Q3 | Tracker hidden by a fight | n/a | K:test_tracker, test_debug_trace | M:TRACK-16, DIAG-12 | Test mode ends with the fight. |

## Totals (Forever)

3 rows: 1 drawn by test mode, 0 not covered, 2 n/a. The last bundle's 13 rows stand as it left them after its fix: 10
drawn by test mode or a preview, 2 by suites and smoke only (its P8 and P9, each with its reason), 1 n/a.

## Coverage, currency and fidelity (preview-mode, *Kept current at every release*)

- **Coverage.** Nothing that test mode can draw was added or changed.
- **Currency.** No sample id changed, and the interface number is the same.
- **Fidelity.** Every sample still reaches its renderer: the suite's test mode cases pass, among them the tooltip's through
  the split code. No sample sets a removed option; the save box that came off the settings pages had none.

## The standards check (v2.154.0)

| Rule | Status |
|---|---|
| preview-mode, every rule the last bundle graded | Compliant, unchanged: neither the section nor the code it grades moved. |
| preview-mode, *Sample characters* and *The in-game simulator* | n/a: no sample person, and no simulator (a MAY). |
| standalone-windows, the save box (new, anti-pattern #151) | No box to grade: none of the addon's own windows has a text box, and the one on a settings page is AceGUI's own, as options-ui-§36 asks. So test mode owes no box state either. |
