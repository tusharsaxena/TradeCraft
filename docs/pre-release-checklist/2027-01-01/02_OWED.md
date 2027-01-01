# TradeCraft: owed before the release, 2027-01-01

Nothing is owed in game: the 26 smoke rows are passed (B8) and the capture is waived (B11).

## The owner, a decision

Confirm version 2.3.0 and its release notes (03_VERSION.md).

Warnings to read (01_CHECKLIST.md): 72 older smoke checks (W1), one low enhancement, #2 (W2), screenshots older than the look (W3), two debug
rows that wait for LibKa0s (W7).

## A command

- The commit gate at HEAD (B4), as CLAUDE.md writes it, by running `/dev-copilot:wow-release-checklist` again with the gate allowed. This is
  the only thing that blocks. The battery itself still covers the tree and does not need another run.
- The screenshots (W3), if you want them fresh: `/dev-copilot:wow-screenshot-showcase`.

## The bump

B12: `/dev-copilot:bump-version 2.3.0`, once this check says ready.

## After the bump is merged and pushed

B14: `/dev-copilot:wow-update-curseforge-project apply`, then this check again with `after-bump`.
