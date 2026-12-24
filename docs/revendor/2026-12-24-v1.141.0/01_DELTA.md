Delta: LibKa0s v1.140.1 -> v1.141.0

Item `PRR-LK` of the pre-release remediation run (branch `feat/2026-12-24-pre-release-remediation`), run
non-interactively under the owner's standing approval ("Auto accept all of your findings and suggested
remediations"): the command's own recommendations are taken, and declines are listed for the lead to file.

## Step 0 (this addon)

`2026-12-23-v1.140.1` states base v1.140.0; the provenance before `d26d37e` (its re-vendor) was v1.140.0: ok.

## 3a. Claimed version and base

```
grep -n '[Bb]undles' CLAUDE.md
51:Bundles [LibKa0s](https://github.com/tusharsaxena/LibKa0s) v1.140.1 (MIT).
git log -1 --format=%H -- libs/LibKa0s tests/_kit   -> d26d37e LN-RV2-TradeCraft: re-vendor LibKa0s v1.140.1
git show d26d37e:CLAUDE.md | grep -oE 'Bundles ...'   -> v1.140.1
```

Both agree. Base v1.140.1. `git -C ../LibKa0s ls-remote --tags origin v1.141.0` -> `10822a12` (pushed tag).

```
git -C ../LibKa0s log --oneline v1.140.1..v1.141.0
93ce128f LK-TOY-REC: v1.141.0's release record
e26471e9 LK-TOY-REL: v1.141.0
efb3c099 LK-TOY-1: ForeverDB.IsToy (ForeverDB 11), with the world-to-map peel (ForeverDBSpots 1, key 11.4.3.1)
git -C ../LibKa0s diff --stat v1.140.1 v1.141.0 -- LibKa0s testkit
 LibKa0s/ForeverDB.lua       | 313 +----
 LibKa0s/ForeverDBSpots.lua  | 324 +++++
 LibKa0s/LibKa0sForever.xml  |   1 +
```

## 3b/3c. Minors (per-file loop over the tag's LibKa0s.xml and LibKa0sForever.xml)

| File | old | new |
|---|---|---|
| ForeverDB.lua | `LibKa0s-ForeverDB-1.0` 10 | 11 |
| ForeverDBSpots.lua | (new) | `SPOTS_MINOR = 1` |

Every other file unchanged. The vendored minors agree with the v1.140.1 claim. No cross-major skew.

## 3d. Diffs (before the copy, `diff -rq --strip-trailing-cr`)

- `ForeverDB.lua` and `LibKa0sForever.xml` differ; `Only in <tag>: ForeverDBSpots.lua` (the release).
- `Only in <tag>/media/sounds: callout` and undeclared `media/icons` files: the declared prunes working.
- Kit: clean.

## 3e. Consumption

ForeverDB is looked up at `core/ForeverDBSetup.lua:17`; members read: `IsLoaded`, `Status`, `FullStatus`,
`Spots` (`core/WaypointSetup.lua:90`, `modules/Classify.lua:254`). `Spots` moved to `ForeverDBSpots.lua`
unchanged; the TOC already lists `LibKa0sForever.xml`, which now loads it, and the suites load the
library through `Loader.libKa0sFiles()` (`tests/run.lua:16`, `tests/loader.lua:18`), which reads that XML.

## 3f. Kit

`Kit.VERSION = 81` both sides (`testkit/framework.lua:20`). Both payloads still move together (pairing rule).

## 3g. Blockers

ForeverDB moved a minor and is consumed. `docs/api/ForeverDB/version-10.4.3-docs.md` (v1.141.0, the
`Moving to version 11.4.3.1` section) and CHANGELOG v1.141.0 *What a consumer owes*: "A host stub of the
ForeverDB table adds `IsToy` (answering `false`)."

TradeCraft's library-absent stand-in `core/ForeverDBSetup.lua` (NS.ForeverDB = FDB or {...}) is held to the
live surface by `tests/test_surface_parity.lua:79-80` (`T.assertSurfaceParity(..., "LibKa0s-ForeverDB-1.0")`),
so the copy alone would turn that suite red. **Blocker, fixed in the re-vendor commit**: the stub gains
`IsToy = function() return false end`. No `__Attach*` site in host code; no suite pins ForeverDB 10, the
key 10.4.3 or the MODULES set.

## 3h. Span

```
vendored (horizon 2026-12-04): v1.125.0 ... v1.140.1     unrecorded: v1.125.0
```

v1.125.0 is the scaffold's first adoption (`3095787`), the base of `2026-12-04-v1.127.0`, as
`2026-12-13-v1.131.1-v1.131.1/01_DELTA.md` already ruled: not a span tag. No span bundle written.

## 3i/3j. Icons

`LibKa0s icons:` line kept as is (23 names, `CLAUDE.md:52`, directly under the provenance line). No new
library-drawn name at this tag. `tests/test_recipe_tree.lua:600` opens only declared/used names: no blocker.

## 3k. Forever

`forever: yes` (`CLAUDE.md:53`); TradeCraft reads ForeverDB and Recipes (3e). The tag's list now adds
`ForeverDBSpots.lua`. Under `yes` nothing is pruned; `TradeCraft.toc:30-31` already carries
`libs\LibKa0s\LibKa0sForever.xml` directly after `LibKa0s.xml`: no TOC change.
