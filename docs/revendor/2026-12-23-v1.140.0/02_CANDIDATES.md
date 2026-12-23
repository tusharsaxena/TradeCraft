# Candidates: LibKa0s v1.139.1 -> v1.140.0

**Class A (delivered on the copy):** the seams in ForeverDBLoad 3, ForeverDBCreatures 4 and Recipes 4.
They print nothing until a host registers, so the copy changes nothing on screen.

**Class B:** `Stepper.Announce` (`docs/api/Stepper/version-2-docs.md`, *The load-time announcer* and
*Adopting it*): register TradeCraft as a host with the shared jobs `foreverdb` and `recipes`, behind a
new profile setting. Decided by the run's brief (Ka0sAddonsCommonTasks `docs/2026-12-23-LOAD_NOTICES/`,
item LN-AD-TradeCraft), not by interview. The descriptor's `announce`/`host` fields: TradeCraft's one
load-time build is the recipe warm, which the Recipes seam announces; deferred: none needed.

**Class C:** none. The release adds no module.
