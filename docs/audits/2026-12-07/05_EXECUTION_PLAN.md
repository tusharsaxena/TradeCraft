# 05 — Execution plan: 2026-12-07 deviations

Ordered, checkable steps; each names its deviation ID. Gate after every step that changes code or
tests: `KA0S_KIT_CLIENT=forever lua tests/run.lua` (0 failed) and `luacheck .` (0/0), both through
`~/.claude/dev-copilot/bin/ka0s-bounded`. Figures here match `02_DEVIATIONS.md`: 7 roots (1 Medium,
6 Low), 8 with the one dependent.

## Sprint 1 — green the gate (TC-20)

- [ ] **TC-20.1** Link `superpowers/plans/2026-12-07-review-sweep.md` from `docs/ARCHITECTURE.md`'s Overview, beside the round 5 plan link.
- [ ] **TC-20.2** After the plan's last concurrent edit, repair its working copy through git's filter (`rm` + `git checkout --`) and confirm CR count = LF count.
- [ ] **TC-20.3** Gate: 755 cases, 0 failed. Commit.

## Sprint 2 — the stand-down (TC-16, TC-16a)

- [ ] **TC-16a.1** `tests/test_holdings.lua`: stand-down case (both mocks' callbacks gone, firing them arms nothing) and re-enable case; `-- red under:` comment. Confirm red.
- [ ] **TC-16a.2** `tests/test_disabled.lua`: install the Loot History and Syndicator mocks before the baseline; steps 1, 3 and 11 read their registries. Confirm red.
- [ ] **TC-16.1** `modules/Holdings.lua`: add `H:Unhook()` (`pcall`ed unregisters, `hooked = {}`), call it from Holdings' `NS.STAND_DOWN` step; add the `NS.IsStoodDown()` belt in `H:Changed()`. Check Loot History's API v1 unregister shape first.
- [ ] **TC-16.2** Gate green; update `docs/data-flow.md`'s stand-down list to name the two registries. Commit.

## Sprint 3 — docs and chrome (TC-17, TC-18, TC-19, TC-22)

- [ ] **TC-17.1** Write `docs/message-bus.md` from the hub's table; hub section becomes a pointer; flip the Conditional row to *Present* (11 messages, 2026-12-07).
- [ ] **TC-18.1** Replace the tracker strata prose at `docs/ARCHITECTURE.md:268-269` and `:294` with a pointer to `NS.Constants.LAYERS` and the register row.
- [ ] **TC-19.1** Owner choice recorded (default: gear). Default: drop `companion = true` (`modules/ShoppingWindow.lua:455`), extend the shopping window chrome test to expect `settings` before `close`, check the title clears three marks, update the header comment and the hub's surface classification. Alternative: a register row.
- [ ] **TC-22.1** Add `.superpowers` to `.pkgmeta`'s `ignore:` list with its comment.
- [ ] **S3 gate** green (the docs suite included). Commit.

## Sprint 4 — before the next tag (TC-21)

- [ ] **TC-21.1** Characterization test for `rowEnter`'s tooltip; extract `rowTipContext` and `reagentTipLines`; sighted CCN of every piece ≤ 15.
- [ ] **TC-21.2** Characterization test for `TR.CountText` (have/need, unknown need, root, chip with bank, alts and both); extract `elsewhereChip`; CCN ≤ 15.
- [ ] **TC-21.3** `bash tests/_kit/run-automated-tests.sh --suite complexity --no-bundle`: 0 warnings.
- [ ] **TC-21.4** At release time: the four-suite release record at the final HEAD (clean tree, `git.sha` = HEAD), then a disposition for each of the four band files in `RESULTS.md`.

## Done when

- The suite and lint are green at HEAD; the stray counter reads 0.
- A disabled TradeCraft with Loot History or Syndicator loaded holds no callback in either registry (asserted by the suite).
- The map's `message-bus.md` row reads *Present*; the hub no longer states the tracker's strata.
- The shopping window carries the gear, or a register row says why not.
- The release record at the next tag shows 0 functions above CCN 15 and every band file dispositioned.
