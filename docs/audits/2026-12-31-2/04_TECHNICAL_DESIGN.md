# 04 — Technical design

Keyed to 02. Nothing here has been built. TC-40 keeps the design of `docs/audits/2026-12-31/`, which the owner has
accepted; it is repeated here so this folder can be used alone.

## TC-40, TC-40a — No callback registered while disabled when the window loads late

- **Before.** `RL:Hook` treats a registered row callback as proof that the list was found, and `RB:Hook` registers
  `AllocationsModified` as soon as it finds the form. Both run from the wait on Blizzard_Professions, which cannot be
  canceled, so they run on a disabled addon too.
- **After.** Both still find their frames, build their hidden parts and place the hooks that have no undo. The two
  registrations happen only while `running()`; otherwise `rowInitHooked` and `allocHooked` stay false. The stand-up steps
  already register each one when its flag is false, so enabling needs no new code.
- **The trap.** `RL:Hook` answers false when the row callback cannot be registered, and that leaves the attach open for a
  retry. Keep that answer for a missing list or a client without the API. A registration put off by the stand-down is a
  successful attach, or the list's `OnShow` would be hooked twice.
- **Tests, red first.** One case in `tests/test_disabled.lua` whose fake `ContinueOnAddOnLoaded` keeps the callback: log
  in enabled, disable, run the kept callbacks, and assert no row callback, no `AllocationsModified`, no timer, no frame
  shown and nothing printed. Then enable and assert one of each. Carry the `-- red under:` comment.
- **Risk.** Low. An enabled addon attaches as it does today.

## TC-41, TC-41a — No debug timer while disabled

- **Before.** `noteRowsSoon` arms the timer whenever logging is on. `onListShow`, a hook with no undo, calls it in either
  state.
- **After.** `if NS.State.debug and running() then …` in `noteRowsSoon`, so both callers are covered.
- **Unchanged.** The trace while TradeCraft is enabled. `noteRows` keeps its own check, for a disable inside the
  0.25 seconds.
- **Tests, red first.** In the same new case: turn logging on while disabled, fire the list's `OnShow`, and assert that
  no timer is armed. Turn logging off again at the end. Carry the `-- red under:` comment.
- **Risk.** None beyond the debug trace.
