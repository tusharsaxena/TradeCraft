# Candidates: LibKa0s v1.130.0 -> v1.130.1

Sources, per Step 5: `git -C ../LibKa0s log --oneline v1.130.0..v1.130.1` (three commits: `67f4cb8f`, `8fbfb952`,
`0fb3ee3e`), the `CHANGELOG.md` block *v1.130.1 — 2026-12-10*, and the API documents of every major whose minor moved.
No major moved a minor (`01_DELTA.md`, 3c), so the only document in range is
`docs/api/testkit/version-74-docs.md`, against `version-73-docs.md`.

## Class A: reached the addon on the re-vendor alone

- **Kit revision 74, the runner's perf-row predicate** (`version-74-docs.md:36-49`; `CHANGELOG.md`, v1.130.1,
  *The runner reads perf rows wider than five columns*). Delivered with the copy. For TradeCraft it changes nothing
  observable: its `tests/perf.lua` prints five-column rows, which "renders byte for byte as it did through revision 73"
  (`version-74-docs.md:48-49`); its last two runs already record 28 scenarios.

## Class B: host change required

None. The kit document states "no public member moves" (`version-74-docs.md:19-21`), and *What a consumer owes*
(lines 62-67) is the whole-folder copy plus a `KIT_VERSION` re-pin that TradeCraft does not carry.

## Class C: whole-module adoption

No major is new in this range. The unconsumed majors (Export, Feed, Callout, Charts, Verdict, Sim, IconBrowser, Item,
Role) are unchanged since v1.130.0, so their premises have not moved; the earlier bundles' settled declines stand
(`2026-12-09-v1.130.0/03_DECISIONS.md`, rows 9-10, for Callout and Sim). Not re-offered.

**Candidates: none.**
