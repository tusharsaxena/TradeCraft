# Review sweep — 2026-12-07

Branch: `review/2026-12-07-sweep` (pushed to origin at milestones; merge only on owner go-ahead).

Resume rule: find the first unchecked box below and continue from it. Every checked box has a commit.

## Status ledger

- [x] M0 — Branch + this plan
- [ ] M1 — Standards audit -> `docs/audits/2026-12-07/`
- [ ] M2 — WoW review -> `docs/reviews/2026-12-07/`
- [ ] M3 — Collated findings (`docs/reviews/2026-12-07/COLLATED.md`) + owner Q&A recorded
- [ ] M4 — Fixes implemented (one commit per fix group, gate green each time)
- [ ] M5 — Adversarial verification of fixes, docs synced
- [ ] M6 — Push, owner go-ahead, merge, cleanup (branch, stashes, worktrees)

## Green gate (every commit)

- `KA0S_KIT_CLIENT=forever lua tests/run.lua` -> 0 failed
- `~/.claude/dev-copilot/bin/ka0s-bounded luacheck .` -> 0/0

## Decisions log

(filled in during M3)
