# Candidates: LibKa0s v1.138.0 -> v1.139.0

Sources: `git -C ../LibKa0s log --oneline v1.138.0..v1.139.0` and the CHANGELOG v1.139.0 block. This run's spec
(Ka0sAddonsCommonTasks `docs/2026-12-22-IR_FOLLOWUPS/03_SPEC.md` section 2) names no TradeCraft item, so every class-B
candidate is deferred.

| Class | Item | Evidence | Decision |
|---|---|---|---|
| A | FU-LK-TIPFONT: a tooltip's role fonts survive another addon's `OnShow` re-font (TooltipBlock 5, TooltipBlockRoles 2); TradeCraft's tooltip block keeps its sizes under EllesmereUI's tooltip skin | CHANGELOG v1.139.0 *A tooltip's role fonts survive another addon's show* | delivered |
| A | FU-LK-VB: VirtualBand never redraws inside its own pass (WidgetsVirtualBand 2) | CHANGELOG v1.139.0 *The band is never redrawn inside its own pass* | delivered (TradeCraft draws no band) |
| A | FU-LK-REV fixes under ReorderPool 2 (a `Release` after a stepped build) | CHANGELOG v1.139.0 *Review fixes* | delivered (the Order tab passes no step options) |
| B | FU-LK-POOL: ReorderPool kinds, heights, headings, host widgets, stepped first build; `W.RowBox` | CHANGELOG v1.139.0 *The pooled reorder list takes kinds…* | deferred, out of scope |
| B | FU-LK-KEEP: `O.KeepOwn` / `O.KeepDefer` for kept tab bodies | CHANGELOG v1.139.0 *A kept tab body carries the host's own objects* | deferred, out of scope (stub parity done in the re-vendor commit) |
| B | FU-LK-163: export window chat, host rows, memory (ExportWindow 4, ExportChat 1) | CHANGELOG v1.139.0 *The export window prints to chat* | deferred, out of scope |
