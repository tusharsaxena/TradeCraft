# Decisions: LibKa0s v1.130.1 -> v1.131.0

No owner was present. The run's brief (PF-RV-TC, 2026-12-10 perf findings remediation) pre-decides the adoption: take
what this run needs, the delta PF-LK-01/02/04, and adopt nothing else; every other candidate is recorded as declined.

| # | Candidate | Outcome | Source | Reason |
|---|---|---|---|---|
| 1 | PF-LK-01 `(no bucket fired)` report line | delivered (class A) | run brief | reaches the addon on the copy |
| 2 | PF-LK-02 TooltipBlock parent key | delivered (class A) | run brief | the default `false` matches the `tooltip` bucket's top-level declaration |
| 3 | PF-LK-04 skin picker close default | delivered (class A), pinned by a host test | run brief | get answers `DefaultSkin()`; close leaves WoW Forever worn |
| 4 | `perfParent` on the tooltip block | declined (never: not applicable) | run brief | the fill runs inside none of TradeCraft's buckets |
| 5 | unconsumed majors (Export, Feed, Callout, Charts, Verdict, Sim, IconBrowser, Item, Role) | declined (settled earlier) | `2026-12-09-v1.130.0/03_DECISIONS.md` | unchanged in range |

Declines: this run makes no GitHub writes, so no issue is filed. A would-be issue for row 4 is not owed: it is
structurally inapplicable, and row 5 is already settled. Unreached: none.
