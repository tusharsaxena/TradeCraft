# TradeCraft: release checklist, 2027-01-01

- Moment: check
- Standard: v2.154.0
- HEAD: 481e89b on feat/2026-12-30-pre-release
- Last release: 2.2.0-release (2026-12-26), 115 commits since (106 without merges)
- Verdict: blocked by B4 (the commit gate was not run at this HEAD). B11 is waived by the owner. No question is open
- Proposed version: 2.3.0 (minor); the owner confirms it
- Next: run the commit gate at HEAD, then this check again. Nothing is left for the owner to do in game
- Blockers: 12 passed, 1 blocking but waived (B11), 2 owed, 2 n/a, 1 not evaluated (B4). Warnings raised: 4.

This is the fourth check of the day and replaces the third. Since then the owner passed the 26 open smoke rows (481e89b) and waived the
in-game capture (4e338f2). This run was told to run no suite, so it did not run the commit gate. Only files under docs/ changed since the gate
last passed, at 30c7ac4, but the test suite reads docs/smoke-tests.md, which is one of them, so that pass is not carried over.
