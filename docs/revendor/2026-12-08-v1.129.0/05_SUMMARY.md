# Summary: LibKa0s v1.127.0 -> v1.129.0

- **Moved:** from v1.127.0 (the base, read from the `CLAUDE.md` provenance line and confirmed against the payload)
  to the tag v1.129.0 (annotated tag object `a47890cf` on `1e8cca11`; master merge `d0e4d093`; pushed), across
  v1.128.0, which the addon never vendored on its own. 40 per-file minors moved and three files are new
  (`Export.lua`, `ExportWindow.lua`, `IconBrowserLease.lua`); the table is in `01_DELTA.md`. The kit moved from
  revision 70 to 72. No cross-major skew.
- **Copied:** both payloads, whole, from `git archive v1.129.0 LibKa0s testkit tools`. Before the prune the content
  diff and the byte diff were empty for both payloads. The tag's `tools/prune-icons.lua` then cut `media/icons/`
  back to the declaration (kept 23 files of 5,842: the 21 declared icons, the Open Iconic license and the credits)
  and removed the 362 sound files (no `LibKa0s sounds:` line).
- **Provenance:** `CLAUDE.md:49` now reads `Bundles [LibKa0s](https://github.com/tusharsaxena/LibKa0s) v1.129.0 (MIT).`
  The `LibKa0s icons:` line is kept (21 names, Open Iconic). No README credit changed. `DEPENDENCIES.md`,
  `docs/module-map.md` and `docs/testing.md` name v1.129.0; the library-stack-§7 `btn.__tip` deviation row was
  re-checked (still no public tip setter) and names v1.129.0.
- **Re-pins:** none owed (no suite pinned a moved minor, `MODULES` or `KIT_VERSION`; the library's file list is read
  from `LibKa0s.xml`). The surface-parity suite lists `SkinNoticeArm` as a member no page reaches; `PerfHeldLine`
  went into the Slash stub with the `isPerfHeld` adoption.
- **What reached the addon for free (class A):** the lint rename, TooltipBlock's single font read, the secret-size
  fallbacks in Toast, Core and the drag handle, Recipes' fresh empty answers, ForeverDB's library-side combat
  refusal, and kit revisions 71 and 72.
- **Blockers:** none (3g, 3j). **Span bundle:** none owed (3h: the listed `v1.125.0` is the scaffold's first
  adoption, the base of the v1.127.0 bundle). **Base correction:** none (Step 0 `ok`).
- **Adopted:**
  - `e240a27` TC-35: `NS.SkinEscape` answers `S.Escape` (LIB-TC-35), its own body kept as the stub.
  - `7dc5285` the Footer's `pixelStopAt` (LibKa0s#132): both windows are pixel stops; no deviation row existed to retire.
  - `6b17736` the function row tooltip (LibKa0s#133): Count the bank and alts names its source on hover.
  - `734fa31` `TextRow{gapBelow}` (LibKa0s#127) on the Order tab's note.
  - `376bebd` Slash `isPerfHeld` (LIB-ABT-6): every feature verb refuses during a capture (six ran before).
  - Kit `M.__hooks()` and `Kit.flushNotes` in the suites of the adoptions above.
- **Declined:** twelve, each a row in the sweep's `DECLINES.md` (via `plan-data/declines/TradeCraft.md`), no GitHub
  issue: `O.SkinNoticeArm` (no `NOTICE_RETRY`), dropping the `LoadSources` combat guard, `Core.PixelStop` on the
  HUDs, `place.width`, `Section{gapAbove}`, the IdList `emptyText` gap (library-owned), `CreateMediaPicker`, DebugLog
  `unchangedSuffix`, Export, Feed, Sim and IconBrowser.
- **Skipped or unreached:** nothing.
- **Smoke rows owed (Result blank):** TREE-20 (reworded), ROWS-16, BAR-28 and DIAG-3, with one pending sign-off row.
- **Gates:** every commit ran `ka0s-bounded luacheck .` at 0 warnings / 0 errors in 127 files and
  `ka0s-bounded lua tests/run.lua` (Forever, pinned) green: 781 passed / 1 skipped at the re-vendor, 792 passed,
  0 failed, 1 skipped (793 total) after the last adoption. `docs/test-cases.md` and the README badge (792/792) follow.
