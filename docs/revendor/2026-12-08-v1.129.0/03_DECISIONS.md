# Decisions

No owner interview this run. The 2026-12-08 collection sweep pre-decides the mandated adoptions
(Ka0sAddonsCommonTasks `docs/2026-12-08-COLLECTION_SWEEP/01_SPEC.md` §6) and leaves the rest to the run lead's
standing rule: adopt a clear win (retires host code or a recorded gap, no behavior regression, testable headlessly)
with a characterization test first and a green gate, one commit each. By the owner's ruling a decline is **not** a
GitHub issue: each is a row in the sweep's `DECLINES.md` (collated from `plan-data/declines/TradeCraft.md`). No issue
was filed.

| # | Candidate | Decision | Source | Commit or reason |
|---|---|---|---|---|
| 1 | `Skin.Escape` | adopt | mandated (TC-35 / LIB-TC-35) | `e240a27` |
| 2 | Footer `pixelStopAt` | adopt | mandated (ISS-LK132) | `7dc5285`; no deviation row to retire (gone since v0.2.0's M3) |
| 3 | Function row tooltip | adopt | mandated (ISS-LK133) | `6b17736`; the design's pure `H:Current()` already exists as `H:CurrentSource()` |
| 4 | `TextRow{gapBelow}` | adopt | mandated (ISS-LK127) | `734fa31` |
| 5 | `O.SkinNoticeArm` | decline (inapplicable) | mandated where `NOTICE_RETRY` exists | none exists; DECLINES row |
| 6 | Slash `isPerfHeld` | adopt | lead | `376bebd`; a live defect (six verbs ran under the perf hold) |
| 7 | Drop the `LoadSources` combat guard | decline | lead | the host guard is broader and drives the `Compat` seam; DECLINES row |
| 8 | `Core.PixelStop` on the HUDs | decline | lead | UIParent HUDs, nothing foreign to stop at; DECLINES row |
| 9 | `place.width` | decline | lead | plain geometry; DECLINES row |
| 10 | `Section{gapAbove}` | decline | lead | no copied gap; DECLINES row |
| 11 | `CreateMediaPicker` | decline | lead | no host picker; DECLINES row |
| 12 | DebugLog `unchangedSuffix` | decline | lead | no host counter; DECLINES row |
| 13 | Kit `__hooks`, `flushNotes` | adopt (test-side) | lead | used in `7dc5285` (the shopping window's hook count) and `734fa31` |
| 14 | Export | decline | lead | no export surface; DECLINES row |
| 15 | Feed | decline | lead | not consumed; DECLINES row |
| 16 | Sim | decline | lead | not consumed; DECLINES row |
| 17 | IconBrowser | decline | lead | not consumed; DECLINES row |

## Upstream note (not a candidate)

The #127 flush-note check (`Kit.flushNotes`) also reports the Mats bar page's Items tab: the three `O.IdList`
`emptyText` lines sit flush on the list's add row. Those lines are drawn inside the library maker, so the host has no
`gapBelow` to give; the suite allows them by name and the case is recorded as a DECLINES row naming the library as
the place to fix it.
