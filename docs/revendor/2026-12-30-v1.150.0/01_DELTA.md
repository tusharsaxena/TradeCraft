Delta: LibKa0s v1.149.0 -> v1.150.0

Task RV-01 of `docs/superpowers/plans/2026-12-30-matsbar-header-trainers.md`. The tag is local to `../LibKa0s` (at
`a3048753`) until that run merges.

## Base

`CLAUDE.md`'s provenance line named v1.149.0 at the last commit that touched either payload (`b8f60ba`, which added two
declared icons). No tag lies in between, so no span bundle is owed. The newest bundle before this one states its base right.

## Payload before the copy

`diff -rq --strip-trailing-cr` of the v1.149.0 tag against `libs/LibKa0s/` and `tests/_kit/`: only the undeclared icons
and sounds are missing here. Nothing had forked. After the copy, and before the prune, both diffs against the v1.150.0 tag were
empty.

## Per-file minors

Every file not listed is at the same minor in both.

| File | Old | New |
|---|---|---|
| `ForeverDBCreatures.lua` | 5 | 6 |

## Test kit

Revision 83 to 84: `degradation.lua` holds a ForeverDB stand-in's `RecipeTaught` to nil.

## Contract changes under the majors this addon looks up

None. ForeverDB goes from `12.5.3.1.1.2` to `12.6.3.1.1.2`, which adds a member and moves no existing one.

## Blockers

None. `core/ForeverDBSetup.lua`'s stand-in owes the new member (`tests/test_surface_parity.lua`), added in this commit.

## Declarations

- **Icons:** kept. `people` and `person` were declared by MH-01; the prune found every declared name.
- **Forever:** `yes.` kept; `TradeCraft.toc` names `LibKa0sForever.xml` right after `LibKa0s.xml`.

## Suites that pin what moves

None by number.
