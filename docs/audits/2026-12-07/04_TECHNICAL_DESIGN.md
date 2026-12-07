# 04 — Technical design: closing the 2026-12-07 deviations

Keyed to `02_DEVIATIONS.md`. One Medium, six Lows and one dependent; no High. None of it needs a
re-vendor or a schema version bump.

## TC-16 / TC-16a — stand Holdings down for real

**Shape.** Holdings owns two third-party subscriptions that live outside AceEvent and the bus, so the
generic stand-down cannot reach them; Holdings has to undo what `H:Hook` did.

- Add `H:Unhook()` beside `H:Hook()` in `modules/Holdings.lua`:
  - Loot History: `pcall(lh.UnregisterCallback, H, "HoldingsChanged")`, guarded by
    `type(lh.UnregisterCallback) == "function"`. Read Loot History's public API v1 for the exact form
    before writing it (it registered with `lh.RegisterCallback(H, event, fn)`, owner first, so the
    unregister is expected to be `lh.UnregisterCallback(H, event)`).
  - Syndicator: `pcall(reg.UnregisterCallback, reg, "BagCacheUpdate", H)` and the same for
    `"MailCacheUpdate"` (CallbackRegistry form: event, owner).
  - Then `hooked = {}`, so the next stand-up registers again, including a source that loaded meanwhile.
- Holdings' `NS.STAND_DOWN` step becomes `function() pending = nil; H:Unhook() end`.
- Belt: `H:Changed()` returns early when `NS.IsStoodDown()` answers true, so a registry that ignores the
  unregister still arms nothing. The belt is not the fix: an early return on its own is the draw gate #85
  names.
- **Tests first (testing-§13, testing-§12).**
  - `tests/test_holdings.lua`: a stand-down case that asserts both mocks' `cbs` tables are empty after
    `enabled = false` through the seam, and that firing the mocks' stored callbacks arms no timer
    (`-- red under: Holdings' STAND_DOWN step without H:Unhook()`). A re-enable case asserts the
    callbacks are back.
  - `tests/test_disabled.lua`: install the Loot History and Syndicator mocks before the baseline so step 1's
    `R_on` includes their callbacks, and step 3 / step 11 read them out of the mocks' registries. That is
    what turns the suite from blind to this class into a gate for it (TC-16a).
- **Risk.** Low. The unregister calls are `pcall`ed and the hook flags reset, so a mis-shaped API costs one
  stale subscription, which the belt then silences.

## TC-17 — spill the message bus

- New `docs/message-bus.md`: the hub's `## Message Bus` table (11 rows), the strict-catalog note, the
  `NS.Bus` alias note and the subscriber notes. Keep the payload column.
- Hub `## Message Bus` becomes a two-line pointer (as Taint Notes and Known Limitations already are).
- Conditional row: `` | `message-bus.md` | Present | More than ten messages (11 as measured on 2026-12-07) | ``.
- `tests/test_docs.lua` probably asserts the map; check that it accepts the new row, and add a case
  pinning that the catalog's count and the row agree if the suite does not already.

## TC-18 — one pointer, not a copy

- In `docs/ARCHITECTURE.md`, *Surface classification*: replace "HUD strata, no Escape close, not toplevel"
  with "no Escape close, its strata and toplevel per the register row and `NS.Constants.LAYERS`".
- *Window strata*: drop the tier sentence ("The HUD pair (mats bar, tracker) stays `MEDIUM` …") and end the
  paragraph with one line pointing at `core/Constants.lua`'s `LAYERS` header comment, which already states
  every tier including the tracker's.
- No code change.

## TC-19 — give the shopping window its gear (or a row)

**Default design (no owner input needed):** drop `companion = true` at `modules/ShoppingWindow.lua:455`, so
`NS.TreeChrome.Build` draws `settings` · `close`. The gear opens the addon's settings through the
launcher-registered opener (owner = folder name, which `TreeChrome` already passes). Pin it in the
shopping window's chrome test (the `order` table reads `settings`, `close`). Update the hub's *Surface
classification* bullet ("a companion docked to MerchantFrame") and the ShoppingWindow header comment
(`:8-9`).

**Alternative (owner's call):** keep it gear-less and add a `## Documented deviations` row
(`standalone-windows`, *Settings is on every window but a companion*), naming the window, the reason, the
date and a trigger. The fix the audit recommends is the first; it is one line of code and matches the
tracker and the Recipe tree.

**Risk.** The title bar gains one mark; the centered title must still clear it (the tracker's 310 px width
note shows the same constraint). Check the shopping window's width against three marks.

## TC-20 — green the gate

- Add the review-sweep plan to the hub's Overview beside the earlier plans (`docs/ARCHITECTURE.md:13-42`).
- Repair the plan's working copy through git's filter once the concurrent edit lands: `rm <path> && git
  checkout -- <path>`, then confirm `tr -dc '\r' < <path> | wc -c` equals the `\n` count. Writers that bypass
  git's filters (tool writes across the WSL mount) are what produced it; the commit gate's EOL case catches
  it, so the fix is to run the gate before committing.
- Run `KA0S_KIT_CLIENT=forever lua tests/run.lua` (0 failed) and `luacheck .` before the next commit.

## TC-21 — bring the complexity record back under 15 before the next tag

- `rowEnter` (`modules/RecipeList.lua:409-451`, CCN 24): characterization test first (the tooltip's title,
  lines, profit lines, owned line and width for one decorated row), then extract
  `rowTipContext(row)` (the three guards and the `d`/`tip`/`e` reads, returning nil to bail) and
  `reagentTipLines(recipeID, inner, body)` (the reagent loop). Both at module level; no per-call table
  beyond the `lines` array already built (anti-patterns #43, #52).
- `TR.CountText` (`modules/TreeRows.lua:91-104`, CCN 21): extract `elsewhereChip(bank, alts)` (the mark,
  the color and the format). The `or 0` defaults stay; hoisting `have`/`need` into locals removes six of
  the eight short-circuits.
- Then produce the release record (`/dev-copilot:wow-automated-tests`), which regenerates `RESULTS.md`'s
  watch list, and write a disposition for each of the four band files (`core/Compat.lua` 1002,
  `modules/RecipeList.lua` 1010, `tests/test_shopping.lua` 1079, `tests/test_recipe_list.lua` 1116): split
  triggers like `test_matsbar.lua`'s earlier "split before 1300".

## TC-22 — one ignore line

`.pkgmeta`, under `ignore:`: `  - .superpowers   # agent tooling (packaging): dev-only, never shipped`.

## Ordering constraints

- TC-20 first: nothing else can be committed under the green gate while HEAD is red.
- TC-16 before TC-16a's suite change lands green (the new `test_disabled` assertions are red until the
  unhook exists; write them first, watch them fail, then fix).
- TC-17, TC-18 and TC-19's doc edits all touch `docs/ARCHITECTURE.md`; do them in one commit or in sequence
  to avoid conflicts.
- TC-21 last, immediately before a release; its record must measure the tree being tagged.
