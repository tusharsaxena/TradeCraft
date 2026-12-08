# 04 — Technical design: closing the 2026-12-08 deviations

Keyed to the IDs in `02_DEVIATIONS.md`. Five roots and one dependent; one is code (TC-23 with TC-23a),
four are config or docs. Nothing here changes a player-visible behavior while the addon is enabled.

## TC-23 / TC-23a — unregister the two Blizzard callbacks at stand-down

**Shape.** Treat both registrations exactly like `RecipeTree`'s `EventRegistry` callback, which is the
compliant in-repo pattern (`modules/RecipeTree.lua:748-757`: a `registered` flag, unregister in
`NS.STAND_DOWN`, register in `NS.STAND_UP`).

1. **`core/Compat.lua`** — two new shims beside the existing ones, each pcall-guarded and answering
   `false` when the API is absent (the compat family's rule):
   - `Compat.OffAllocationsModified(form, owner)` → `form:UnregisterCallback(ProfessionsRecipeSchematicFormMixin.Event.AllocationsModified, owner)`.
   - `Compat.RemoveRowInitializer(scrollBox, owner)` → `scrollBox:UnregisterCallback(ScrollBoxListMixin.Event.OnInitializedFrame, owner)`.
     `ScrollUtil.AddInitializedFrameCallback` wraps the callback in a closure but registers it under the
     owner the caller passes (the addon's own reading, `docs/forever-quirks.md:334-336`), so removing by
     owner removes it. Read `ScrollUtil.lua` at the pinned `wow-ui-source` sha again before writing the
     shim and cite it in the shim's comment (events-frames-taint-§9); add `ScrollBoxListMixin.Event` to
     `/tc probe`'s list so the Forever answer is recorded (it belongs on the TC-24 sheet).
   - Add both rows to `docs/compat-layer.md`; the shim count in the map's trigger cell moves by two.
2. **`modules/ReagentBadges.lua`** — split `RB:Hook()` into the one-way part (the `Init` post-hook,
   attached once, stays gated) and the reversible part (`AllocationsModified`), tracked by
   `allocHooked`. Stand-down: `if allocHooked then Compat.OffAllocationsModified(form, RB) end;
   allocHooked = false`. Stand-up (and `RB:Hook` on first attach while running): register when
   `form and not allocHooked`. Rewrite the header's "Both stay registered by choice" paragraph.
3. **`modules/RecipeList.lua`** — the same split for `onRowInit`: `rowInitHooked`, removed at stand-down,
   re-added at stand-up (with `iterateExisting = false`, as today; the stand-up's `RL:Repaint` already
   repaints visible rows). Rewrite the stand-down comment at `:1005`. The row `HookScript`s are one-way
   and stay gated.
4. **`tests/test_disabled.lua`** (TC-23a) — give the step-11 mocks a recording registry: the form's
   `RegisterCallback` / `UnregisterCallback` keyed by owner, and a ScrollBox with `RegisterCallback` /
   `UnregisterCallback` that `ScrollUtil.AddInitializedFrameCallback` writes to. Assert both are in the
   baseline, both are gone after `SetByPath("enabled", false)` (with a `-- red under: a ReagentBadges /
   RecipeList stand-down without the unregister` comment), and both are back after re-enable. Keep the
   existing gated-entry-point drive: it still proves the one-way hooks no-op.
   Add one unit case each to `tests/test_reagent_badges.lua` and `tests/test_recipe_list.lua` pinning
   the stand-down/stand-up pair.

**Risk.** Forever's form or ScrollBox may lack `UnregisterCallback` or the event constant; the shims
answer `false` and the module falls back to today's gate, logging one `[Badges]` / `[List]` debug line.
That fallback is the only place the gate survives, and it is reachable only on a client missing the
API. The re-registration on stand-up must not double-register (the flag guards it), and a profession
switch while stood down must not register (the `TRADE_SKILL_DATA_SOURCE_CHANGED` handler already
checks `running()`, `modules/ReagentBadges.lua:478-480`).

## TC-24 — `docs/forever-probes.md`

Create the sheet from the fourteen bullets in `docs/forever-quirks.md`'s own section (`:320-476`),
one entry per probe, in documentation-§3's shape:

```
### P-<n>. <what the code assumes>
- **Run:** `/tc probe` (row "<label>") or smoke row <ID>'s steps.
- **Read:** <the API path, field or behavior>.
- **Safe default until answered:** <what the code does today>.
- **Result:** (owner only — date, client build)
```

Then shrink the own section to the measured findings (none yet) plus one pointer to the sheet, keep the
"Taint rules the addon keeps regardless" paragraph, and add the map row in `### Conditional`. The
`known-limitations.md` and `module-map.md` mentions of `/tc probe` may point at the sheet. An agent never
fills a `Result:` line.

## TC-25 — the top-level lint `ignore`

Delete `.luacheckrc:7`. Re-run `luacheck .` and classify the 88 W212 hits by file (E5 lists them):

- **Forced receivers** (AceAddon/AceEvent handler methods called as `addon:Handler(event, …)`, Compat
  colon methods, the `function X:Method()` API surface other modules call with `:`): one per-file stanza
  each, `files["modules/Shopping.lua"] = { ignore = { "212/self" } }`, with a one-line comment saying
  which convention forces it.
- **Incidental `self`**: a method that never needs `self` and is only called with `:` by habit. Prefer
  leaving the call shape alone (changing `:` to `.` across call sites is churn) and use the stanza; fix
  only where the function is private.
- The two `event` hits: name the argument `_event` or use a per-file `212/event` stanza.

Optionally add `tests/test_lintconfig.lua` asserting `.luacheckrc` has no top-level `ignore` (open-
evolutions records a kit suite library-first; a host case is allowed meanwhile).

## TC-26 — `.pkgmeta`

Two lines in the `ignore:` list, CRLF like the rest of the file (the repo pins CRLF; write through git's
filter or an editor that keeps the file's endings):

```
  - CLAUDE.md        # contributor brief (documentation-§2): developer documentation, not for players
  - DEPENDENCIES.md  # toolchain contract (documentation-§7): developer documentation, not for players
```

If a packaging test enumerates the list (the review sweep moved one off the working tree, `1258202`),
extend it.

## TC-27 — TOC annotations

Three comment edits in `TradeCraft.toc`, no reordering:

- `:55` → `# LOAD-BEARING: NS.Compat, read at FILE SCOPE by core\CompatMerchant.lua and core\WaypointSetup.lua below; otherwise reached at call time.`
- `:57` → `# LOAD-BEARING: extends NS.Compat at FILE SCOPE (core\Compat.lua directly above; compat family).`
- `:82-83` → `# LOAD-BEARING: reads NS.Compat (Compat.MapWorldPos, Compat.PlayerWorldPos) at FILE SCOPE, after core\Compat.lua; NS.Waypoint is called at call time; appends a stand-down and a stand-up step.`

Then read each remaining `# Core` file once for other file-scope reads of same-section producers, and
annotate what that read turns up. `test_toc_paths` checks the paths named; keep every named path real.

## Ordering constraints

- TC-23 before TC-23a's assertions go red-then-green (write the test first, watch it fail on today's
  code, then fix: testing-§12's falsification).
- TC-25 touches many files' lint state but no code; do it in its own commit so a later diff stays readable.
- TC-24 and TC-27 are independent docs/config changes; TC-26 is one file.
- Re-run the gate (`KA0S_KIT_CLIENT=forever lua tests/run.lua`, `luacheck .`, both bounded) after each.
