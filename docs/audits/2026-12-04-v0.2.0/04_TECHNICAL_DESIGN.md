# 04 — Technical design: Ka0s TradeCraft v0.2.0 RC remediation (2026-12-04)

Keyed to `02_DEVIATIONS.md`. Nothing here touches the data core, a Blizzard hook, or SavedVariables. Three items are docs-only. TC-15 is a one-line code change. TC-04 is a record, not code. Keep CRLF on every edited file (`* text=auto eol=crlf`).

## TC-15: the slot overlay's level from the layers table

- **File:** `modules/MatsBarSlot.lua:237`, and possibly `core/Constants.lua:55`.
- **Change:** `overlay:SetFrameLevel((tonumber(b:GetFrameLevel()) or 0) + LAYERS.LEVEL.CONTENT)`. The file needs a `LAYERS` local (`NS.Constants.LAYERS`) if it does not have one. If the meaning is "one rung above the library edge holder at +1", add a named rung instead (for example `SLOT_TEXT = 2`) to `LEVEL` with a comment, keeping the frame-layering-§3 order CONTENT ≤ SLOT_TEXT < OVERLAY.
- **Test:** a static case (in `tests/test_matsbar.lua`, or a small layers suite) that greps the load list for `SetFrameLevel%(.-%+%s*%d` outside `core/Constants.lua` and expects none, with a falsification case on a planted line (testing-§12). An assertion that the overlay's level is the slot's level plus `LAYERS.LEVEL.CONTENT` pins the behavior.
- **Risk:** none. The value is unchanged (2).

## TC-14 / TC-14a: spill Taint Notes and Known Limitations

- **Files:** new `docs/taint.md` and `docs/known-limitations.md`, plus `docs/ARCHITECTURE.md`.
- **Shape:** move each section's bullets whole into its topic doc, under a short intro naming the hub. Under each hub heading, leave one sentence and the link (for example "The taint surface is in [taint.md](taint.md): …").
- **Map:** in `### Conditional`, `known-limitations.md` and `taint.md` become `Present`, with triggers "Known Limitations passed 60 lines (77 at v0.2.0)" and "Taint Notes passed 60 lines (71 at v0.2.0)".
- **Check:** re-run the map coverage diff (03), so each new file is registered once. `test_prose` / the kit doc gates stay green.

## TC-13: the GameTooltip placement row

- **Default (recommended):** delete the row at `docs/ARCHITECTURE.md:334`. Its reasoning already lives in the Taint Notes bullet (`:173-181`), which moves to `docs/taint.md` under TC-14. Keep the re-check note there: "every re-vendor of LibKa0s: a placer that keeps its record in a weak-keyed table retires this note". Also change "a register row below" at `:179` to name the note's new home.
- **Alternative (owner):** if the owner holds this to be a departure from a standard rule, put that exact `filename-§N` in the Rule cell. The audit found no rule the library's write departs from: events-frames-taint-§10 / #131 is about calling Blizzard handlers. Do not invent one.
- **Order:** do this together with TC-14, because the destination doc is created there.

## TC-04: the v0.2.0 release record at the final HEAD

- **Action:** after TC-13, TC-14 and TC-15 land, at a clean tree, produce a full four-suite release record (`/dev-copilot:wow-automated-tests`, or `/dev-copilot:bump-version`'s record step without re-bumping, since the version is already 0.2.0). Required manifest: `release` 0.2.0, `git.sha` = HEAD, `dirty` false, all four suites `pass`, complexity `warnings` 0, `blindFiles` 0, `crashedFiles` 0.
- **ANALYSIS.md:** carry `## Preview and simulation data` forward (answer, files, commits), and replace "not asked of the owner" with the owner's answer once given (preview-mode, *Kept current at every release*). In *What moved*, name the post-record commits (`0792145`, `500702d` and the remediation commits) so the earlier `20261204-203759` record reads as superseded, not wrong.
- **Never edit** `docs/automated-tests/20261204-203759/`. The new row in `RESULTS.md` is generated.
- **Run it with the sibling present** (`../LibKa0s` next to the checkout), so `test_vendor_sync` compares rather than skips. The record then reads 579 passed / 1 skipped, and its `tests` cell is honest about it (automated-tests-§4).
- **Then tag** `v0.2.0` on that HEAD.
