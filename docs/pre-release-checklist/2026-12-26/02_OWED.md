# TradeCraft: owed before the release, 2026-12-26

## The owner, a decision

- Version 2.2.0 (minor), see 03_VERSION.md (owner go-ahead for the check's proposals, 2026-12-26).
- W1: 70 older smoke checks not cleared; list in 01_CHECKLIST.md.
- W2: 2 open enhancements (#7, #2), both severity:low.
- W3: screenshots (2026-12-13) older than the mats bar look and toast changes; fix `/dev-copilot:wow-screenshot-showcase`.
- B11 waived for this release (owner, 2026-12-26): the item tooltip fill and the stepped recipe-index warm (modules/Tooltip.lua) still have no in-game capture since 2.1.0; take one with `/dev-copilot:wow-perf-analysis` when convenient.

## The bump

- B4 (battery, Step 2), B12 (Step 4), B15 (Step 1b): `/dev-copilot:bump-version 2.2.0`.

## After the bump is merged and pushed

- B14: `/dev-copilot:wow-update-curseforge-project apply` once the bump commit is on master and pushed (releasing-§4 step 6), then re-run `/dev-copilot:wow-pre-release-check commit`.
