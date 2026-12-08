# 05 — Execution plan: Ka0s TradeCraft, 2026-12-08 audit

Ordered, checkable steps keyed to `02_DEVIATIONS.md`. Five roots (TC-23 Medium; TC-24, TC-25, TC-26,
TC-27 Low) and one dependent (TC-23a Low). Every step ends on a green gate:
`KA0S_KIT_CLIENT=forever ~/.claude/dev-copilot/bin/ka0s-bounded lua tests/run.lua` (0 failed) and
`~/.claude/dev-copilot/bin/ka0s-bounded luacheck .` (0/0).

## Sprint 1 — the stand-down (TC-23, TC-23a)

- [ ] **S1.1 (TC-23a, red first).** In `tests/test_disabled.lua` step 11, replace the form and ScrollBox
      mocks (`:402`, `:406`) with recording registries keyed by owner; assert both callbacks in the
      baseline, absent after `SetByPath("enabled", false)`, present after re-enable; add the
      `-- red under:` comment. Run: the new assertions fail on today's code (record the failure).
- [ ] **S1.2 (TC-23).** Add `Compat.OffAllocationsModified` and `Compat.RemoveRowInitializer` to
      `core/Compat.lua` (pcall-guarded, `false` when absent), after re-reading `ScrollUtil.lua` at the
      pinned `wow-ui-source` sha and citing it in the comment. Add both to `docs/compat-layer.md`.
- [ ] **S1.3 (TC-23).** `modules/ReagentBadges.lua`: `allocHooked` flag; register on stand-up and first
      attach while running; unregister in the stand-down step; rewrite the header paragraph (`:12-13`).
- [ ] **S1.4 (TC-23).** `modules/RecipeList.lua`: `rowInitHooked` flag; same pair; rewrite `:1005`.
- [ ] **S1.5.** Unit cases in `tests/test_reagent_badges.lua` and `tests/test_recipe_list.lua` for the
      stand-down/stand-up pair; S1.1 now green. Add `ScrollBoxListMixin.Event` to `/tc probe`'s list.
- [ ] **S1.6.** Update `docs/data-flow.md` (the stand-down list), `docs/taint.md` if it repeats "stay
      registered", regenerate `docs/test-cases.md` (`lua tests/run.lua --list > docs/test-cases.md`) and
      the README test badge in the same change (testing-§5).

## Sprint 2 — config (TC-25, TC-26)

- [ ] **S2.1 (TC-26).** Add the `CLAUDE.md` and `DEPENDENCIES.md` lines to `.pkgmeta`'s `ignore:` list
      (CRLF). Re-run AUDIT.md's packaging block: (a), (b), (c) print nothing.
- [ ] **S2.2 (TC-25).** Delete `.luacheckrc:7`; run `luacheck .`; add one per-file `212/self` (or
      `212/event`) stanza per file whose receiver is forced, with a reason comment; fix any private
      function whose `self` is incidental. Back to 0/0. Optional: a `tests/test_lintconfig.lua` case
      asserting no top-level `ignore`.

## Sprint 3 — docs and TOC (TC-24, TC-27)

- [ ] **S3.1 (TC-24).** Write `docs/forever-probes.md` from the fourteen own-section bullets of
      `docs/forever-quirks.md` (`:320-476`): verb, what to read, safe default, empty owner-only `Result:`.
      Shrink the own section to a pointer plus measured findings (none). Add the `### Conditional` row
      in `docs/ARCHITECTURE.md`. Do not fill any `Result:`.
- [ ] **S3.2 (TC-27).** Relabel `TradeCraft.toc:55`, `:57`, `:82-83` as LOAD-BEARING, naming what
      resolves (NS.Compat at file scope). Read every other `# Core` file for same-section file-scope
      reads and annotate any found. `test_toc_paths` green.

## Sprint 4 — record

- [ ] **S4.1.** At the next release only: `bash tests/_kit/run-automated-tests.sh --release X.Y.Z`
      (bounded) to refresh `RESULTS.md`; the record is 7 commits behind HEAD today, which is not a
      finding before a tag.
- [ ] **S4.2.** Re-audit with `/dev-copilot:wow-standards-audit`; expect TC-23 … TC-27 closed.

## Owner review, not a step

The adoption declines are collated in `02_DEVIATIONS.md` → *Adoption declines, collated for the owner's
review*. None needs work from this plan; each is a ratified register row or a library surface no rule
requires.
