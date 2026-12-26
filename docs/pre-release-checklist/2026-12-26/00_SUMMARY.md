# TradeCraft: pre-release check, 2026-12-26

- Standard: v2.142.0 (fetched from the standard repo's master; sibling WowAddonStandards checkout clean, HEAD 10ff37b = origin/master)
- HEAD: 5c97a2e "REL: pre-release record after the bump and the CurseForge sync" on master, 0 ahead / 0 behind origin/master; the code is c4787cd "Release 2.2.0" (bump merged and pushed), and 5c97a2e carries only an earlier copy of this record
- Last release: 2.1.0-release (2026-12-17), 86 commits since (no merges)
- Run as releasing-§4 step 7, the re-run after the bump and the CurseForge sync, with `interface=120107` (owner-confirmed; not used here, Forever-only addon). This rewrites the earlier re-check's record (5c97a2e) for the current HEAD.

Verdict: ready

Proposed version: 2.2.0 (minor, set by 8f34217 "ML-01", 1fc63e2 "ML-02", f4bea0d "ML-03", 42cd28b "MA-02", 5200c8b "MS-01", 82b3a1c "LN-AD-TradeCraft", 1ab87f9 "TA-3", d5a33af "TA-1"); releasing-§3 proposes the same level. The owner ruled 2.2.0 for every addon (2026-12-26, "for all of the addons, make them a minor version increase - so they should all be on 2.2.0 now"), and c4787cd writes it

Next: releasing-§4 step 7, push this record commit on the owner's ask; then step 8, tag `2.2.0-release` on the owner's ask

Blockers: 14 passed / 0 blocking / 0 owed / 2 n/a (B7; B11 owner waived for this release) / 0 not evaluated. Warnings raised: 3 (W1, W2, W3).
