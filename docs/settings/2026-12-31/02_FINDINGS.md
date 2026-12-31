# 02 Findings: Ka0s TradeCraft settings (2026-12-31)

The follow-up to `docs/settings/2026-12-30/`, over what changed since its inventory.

## Coverage now

The changed files draw nothing new that a player could want to set. The save box, the coin icons and the header's
tooltips follow the skin, and the chooser follows the fade settings.

- Missing (SC): none.
- Misplaced (SL): none.
- Badly worded (SR): none. `tests/test_settings_words.lua` holds the names, the default lines and the needs lines.

## Rulings of 2026-12-30

All 14 are built or recorded; the ledger is in `docs/settings/2026-12-30/04_PLAN.md`. The 18 rows of *Fixed by design* in
`docs/settings-panel.md` were checked against the code: each cited line is still the element it names, and no *Re-open when*
has happened.

## Side findings

- With *Show mats pips* off and the Have mats filter on, a recipe's name keeps the game's color when the filter does not
  dim it. This follows from D-4: the difficulty colors need the pips. No test
  or smoke row looks at that pair of settings.

## Upstream items

None.

## Carried forward

What the 2026-12-30 bundle carried from `docs/settings-rework/2026-12-09/` stands, and none of it is asked again.
