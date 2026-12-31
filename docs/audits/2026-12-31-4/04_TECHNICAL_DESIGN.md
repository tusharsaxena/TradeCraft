# 04 — Technical design

Keyed to 02. The design is the last audit's; neither fix is made in the repo.

## TC-41, TC-41a — No debug timer while disabled

- **Before.** `noteRowsSoon` arms the timer whenever logging is on. `onListShow`, a hook with no undo, calls it in either
  state.
- **After.** `if NS.State.debug and running() then …` in `noteRowsSoon`, so both callers are covered. Tried in a scratch
  copy: the count goes from 1 to 0 and no other result of the suite changes (03).
- **Unchanged.** The trace while TradeCraft is enabled. `noteRows` keeps its own check, for a disable inside the
  0.25 seconds.
- **Tests, red first.** In step 13 of `tests/test_disabled.lua`, after the late window load: turn logging on, fire the
  list's `OnShow`, and assert that no timer is armed. Turn logging off again at the end. Carry the `-- red under:` comment.
- **Risk.** None beyond the debug trace.

## TC-42 — Name the code, not the line, in *Fixed by design*

- **Before.** The table's *Where* column holds 17 line numbers. Any edit above one of them makes it wrong, and one is.
- **After.** Each of those rows names the file and the function or constant that decides the value, for example
  `modules/ReagentBadges.lua`, `buildButtons`, and `core/Constants.lua`, `C.PRICES.AUCTION_CUT`. options-ui-§27 allows
  naming the module in that column, and documentation-§6 asks for a name rather than a line.
- **Unchanged.** The rows, their values, reasons and rulings. No code changes.
- **Check.** Each name is found in its file by `grep`, and `grep -cE '\.lua:[0-9]+' docs/settings-panel.md` prints 0.
- **Risk.** None.
