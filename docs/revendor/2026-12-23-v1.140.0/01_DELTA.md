Delta: LibKa0s v1.139.1 -> v1.140.0

Item LN-RV-TradeCraft of Ka0sAddonsCommonTasks `docs/2026-12-23-LOAD_NOTICES/`: the re-vendor that carries
LN-LK-01 (the load-time announcer, the owner's request of 2026-12-23) into this addon. A non-interactive
run: no interview, no issue filed. The adoption the run's brief names (the Announce host and its
setting) is the separate commit `LN-AD-TradeCraft`.

## Step 0: the newest bundle's base

`docs/revendor/2026-12-22-v1.139.1/01_DELTA.md` line 1 states `v1.139.0 -> v1.139.1`; the provenance
line at the parent of the v1.139.1 re-vendor (`4985cd0`) named v1.139.0. Result: `ok`. No base correction.

## 3a. Claimed version, and the base

    grep -n '[Bb]undles' CLAUDE.md
    -> 51:Bundles [LibKa0s](https://github.com/tusharsaxena/LibKa0s) v1.139.1 (MIT).

The last payload commit is `4985cd0` (FU-RV2-TradeCraft: re-vendor LibKa0s v1.139.1), and its CLAUDE.md
names v1.139.1. Before the copy `diff -rq --strip-trailing-cr` of both payloads against
`git archive v1.139.1 LibKa0s testkit` showed only the `Only in <extract>` lines the declarations prune.
Base: **v1.139.1**.

    git -C ../LibKa0s log --oneline v1.139.1..v1.140.0
    -> 2aebed8f LN-LK-REC: v1.140.0's release record (...)
       afe69995 LN-LK-REL: v1.140.0
       2025ef26 LN-LK-01: the load-time announcer (Stepper 2, ForeverDBLoad 3, ForeverDBCreatures 4, Recipes 4)
       72fe34e7 Merge branch 'feat/2026-12-22-ir-followups': ...
    diff -rq <v1.139.1 extract> <v1.140.0 extract>   # LibKa0s and testkit
    -> LibKa0s/ForeverDBCreatures.lua, ForeverDBLoad.lua, Recipes.lua, Stepper.lua differ (nothing else;
       testkit identical)

The tag is local only (`git -C ../LibKa0s ls-remote --tags origin v1.140.0` prints nothing; commit
`2aebed8f`).

## 3b. Actual version

The vendored minors before the copy were v1.139.1's (Stepper 1, ForeverDBCreatures 3, ForeverDBLoad 2,
Recipes 3). Line and bytes agreed.

## 3c. Per-file minor delta

| File | old | new |
|---|---|---|
| `Stepper.lua` | `MINOR = 1` | `MINOR = 2` |
| `ForeverDBCreatures.lua` | `CREATURES_MINOR = 3` | `CREATURES_MINOR = 4` |
| `ForeverDBLoad.lua` | `LOAD_MINOR = 2` | `LOAD_MINOR = 3` |
| `Recipes.lua` | `MINOR = 3` | `MINOR = 4` |

Every other file in `LibKa0s.xml` and `LibKa0sForever.xml` is byte-identical. No cross-major skew.

## 3d. Diffs

After the copy, before the prune, `diff -rq --strip-trailing-cr` of both payloads against the extract:
empty. The prune (`lua <extract>/tools/prune-icons.lua .`) removed the 362 sound files the copy brought
back (no sounds line) and the undeclared icon files, kept the 23 declared icons and the Forever data
files (forever yes), as at v1.139.1; nothing tracked moved but the four files above.

## 3e. Consumption

TradeCraft looks up LibKa0s-Stepper-1.0 (`modules/Tooltip.lua:582`, the recipe warm through `WhenIdle`),
LibKa0s-ForeverDB-1.0 (`core/ForeverDBSetup.lua`) and LibKa0s-Recipes-1.0 (`core/RecipesSetup.lua`), so
every moved major is consumed.

## 3f. Kit revision

81 at both tags; the payloads move together.

## 3g. Contract delta

`docs/api/Stepper/version-2-docs.md` (*What changed at this version*), `docs/api/ForeverDB/version-10.4.3-docs.md`
and `docs/api/Recipes/version-4.2.1-docs.md`: additions only. With no Announce host registered every
seam call returns at once and every answer is unchanged ("No member is added to ForeverDB or Recipes,
and every answer is unchanged", CHANGELOG v1.140.0). TradeCraft hands the moved majors no member the
library calls back in a changed place. **Blockers: none.**

## 3h. Unrecorded tags

None: every tag the addon vendored has a bundle.

## 3i / 3j. Declarations and whole-folder tests

`LibKa0s icons:` (23 names) and `LibKa0s forever: yes.` kept. No suite pins Stepper 1, ForeverDBCreatures 3,
ForeverDBLoad 2, Recipes 3 or those majors' MODULES sets, and no host Stepper stub answers
`assertSurfaceParity` (`grep -rnE 'MINOR|MODULES|assertSurfaceParity' tests --include='*.lua'`, outside
`_kit`): nothing to re-pin.
