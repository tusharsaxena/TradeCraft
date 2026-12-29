Delta: LibKa0s v1.148.0 -> v1.149.0

Item R2-TC of Ka0sAddonsCommonTasks `docs/2026-12-29-ISSUE_BATCH_2/`. The tag is local to `../LibKa0s` (at `0332dad9`)
until that run merges.

## Base

`CLAUDE.md`'s provenance line named v1.148.0, and so did it at the last commit that touched either payload (`79c7044`). No
tag lies in between, so no span bundle is owed.

## Payload before the copy

`diff -rq --strip-trailing-cr` of the v1.148.0 tag against `libs/LibKa0s/` and `tests/_kit/`: only the undeclared icons
and sounds are missing here. Nothing had forked. After the copy, and before the prune, both diffs against the v1.149.0 tag were
empty.

## Per-file minors

Every file not listed is at the same minor in both.

| File | Old | New |
|---|---|---|
| `Verdict.lua` | 5 | 6 |
| `VerdictFacts.lua` | 2 | 3 |
| `VerdictScore.lua` | 3 | 4 |
| `OptionsWindowTab.lua` | 1 | 2 |
| `Charts.lua` | 6 | 7 |
| `ChartsRender.lua` | 4 | 5 |
| `ForeverDBSources.lua` | 1 | 2 |
| `Recipes.lua` | 5 | 6 |
| `GatherNodes.lua` | 2 | 3 |

## Test kit

Revision 83 in both; `testkit/` did not change.

## Contract changes under the majors this addon looks up

| Major | Version | What moved under an existing surface | Here |
|---|---|---|---|
| ForeverDB | `12.5.3.1.1.2` | `MergeNamedObjects` pools the parts' samples: `seen` and `looted` summed, the chance weighted by the opens | A merged node or chest shows and sorts by all its opens, through `DescribeSources{ mergeObjects }` (`modules/Classify.lua`); no suite pinned the old figure |
| Options | `43.5.49.5.7.3.10.19.6.2.4.23.5.15.8.5.8.10.16.4.1.2.6.3.1.2` | `toolScale = true` names no window in the tooltip | The table form is passed in this commit, in place of the old `TOOL_SCALE_TIP` word |
| Recipes | `6.2.3` | Nothing without an object id | Both call sites pass it in this commit |

## Blockers

None.

## Declarations

- **Icons:** kept. The prune found every declared name.
- **Forever:** `yes.` kept; `TradeCraft.toc` names `LibKa0sForever.xml` right after `LibKa0s.xml`.

## Suites that pin what moves

None by number.
