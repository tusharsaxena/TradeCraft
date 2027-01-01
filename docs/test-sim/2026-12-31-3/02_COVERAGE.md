# Test and sim mode re-look, 2026-12-31 (third run): coverage and the standards check

## The matrix

No row to add: `01_INVENTORY.md` lists no changed feature or state. The rows of the earlier bundles stand as the last
one left them, with nothing marked not covered.

The refused hooks (DC-1) are the one new state a player could meet: recipe rows laid out later stay plain. That is a
client that lacks a function, not a state test mode can put on screen. `tests/test_debug_trace.lua` drives it.

## Totals (Forever)

0 changed rows, 0 not covered.

## Coverage, currency and fidelity (preview-mode, *Kept current at every release*)

- **Coverage.** Nothing that test mode can draw was added or changed.
- **Currency.** No sample id changed, and the interface number is the same.
- **Fidelity.** Every sample still reaches its renderer: the suite's test mode cases pass, and no setting was removed.

## The standards check (v2.154.0)

Every rule the last bundle graded is compliant, unchanged: neither the standard nor the code it grades moved.
