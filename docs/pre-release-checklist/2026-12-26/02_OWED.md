# TradeCraft: owed before the release, 2026-12-26

No blocker is owed. What is left is the owner's.

## The owner, a decision

- Push this record commit to origin/master (releasing-§4 step 7), then tag `2.2.0-release` on master's head (step 8); both only on the owner's ask.
- W1: 70 older smoke checks not cleared; list in 01_CHECKLIST.md.
- W2: 2 open enhancements (#7, #2), both severity:low.
- W3: screenshots (2026-12-13) older than the mats bar look and toast changes; fix `/dev-copilot:wow-screenshot-showcase`.
- B11 waived for this release (owner, 2026-12-26): the item tooltip fill and the stepped recipe-index warm (modules/Tooltip.lua) still have no in-game capture since 2.1.0; take one with `/dev-copilot:wow-perf-analysis` when convenient.
