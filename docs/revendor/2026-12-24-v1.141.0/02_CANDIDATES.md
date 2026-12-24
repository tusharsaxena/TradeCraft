# Candidates: LibKa0s v1.140.1 -> v1.141.0

Sources: `git -C ../LibKa0s log --oneline v1.140.1..v1.141.0` (three commits), CHANGELOG `## v1.141.0`
block, and `docs/api/ForeverDB/version-11.4.3.1-docs.md` against `version-10.4.3-docs.md` (the only
major whose minor moved). The `IsToy` stub member is a blocker (01_DELTA 3g), not a candidate.

## Class A: delivered on the re-vendor

- **`WorldToMap` and `Spots` move to `ForeverDBSpots.lua` (minor 1), answers unchanged** (CHANGELOG
  v1.141.0, *ForeverDBSpots minor 1*; version-11.4.3.1-docs.md:20). TradeCraft's `Spots` reads
  (`core/WaypointSetup.lua:90`, `modules/Classify.lua:254`) keep working: the TOC loads
  `LibKa0sForever.xml` (`TradeCraft.toc:31`), which lists the new file, and the suites load through
  `Loader.libKa0sFiles()`. Nothing to do.

## Class B: host change required

1. **`ForeverDB.IsToy(itemID)`** (version-11.4.3.1-docs.md:257, :660; CHANGELOG v1.141.0). Whether
   ForeverDB files an item as a toy. Would touch the recipe tree / card if TradeCraft ever marked
   toy outputs. **Recommendation: decline (never).** TradeCraft augments the Professions window around
   reagents and recipe sources; no surface asks whether an item is a toy, and the client's own item
   data already names a crafted item. Additive, but no reader for it.

## Class C: whole-module adoption

None in range: no new major shipped (ForeverDBSpots attaches to the ForeverDB shell, already consumed).
