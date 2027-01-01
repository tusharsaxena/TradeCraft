# 04 — Technical design

Keyed to 02. Nothing here has been built. TC-28 to TC-35 keep the design of `docs/audits/2026-12-30/`, which the owner
has accepted; it is repeated here so this folder can be used alone.

## TC-28, TC-28a — No write to EllesmereUI while disabled

- **Before.** `OnEnable` calls `PC.Login()` in either state. It reads EllesmereUI's session state, then calls
  `PC.Apply()`, which writes the option and shows the reload popup.
- **After.** `PC.Login()` always calls `Compat.CaptureEllesmere()` and calls `PC.Apply()` only while `running()`.
  `PC.ProfileChanged()` makes the same check. Enabling TradeCraft applies the profile's choice, from the place that takes
  the disabled hold off. Do not put it in `NS.STAND_UP`: that list also runs when a performance capture ends, and
  at login it runs before the session state is read.
- **Watch the profile switch.** `reloadProfile` moves the disabled hold before it calls `PC.ProfileChanged`. A switch to
  a profile where TradeCraft is enabled must write once, not twice.
- **Unchanged.** A pick in the chooser or on the settings page still writes, because the player made it.
- **Tests, red first.** In `tests/test_disabled.lua` (TC-28a): with `profession.owner = "tradecraft"`, the
  addon disabled and Profession Tabs on, a login leaves `EllesmereUIDB.professionTabs` nil and shows no
  popup; enabling then writes false and shows one popup. Carry the `-- red under:` comment.
- **Risk.** Low. An enabled login behaves as it does today.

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
- **Unchanged.** `RT.BuildFollower` registers nothing, and its handlers check the stand-down.
- **Tests, red first.** One case in `tests/test_disabled.lua` (TC-40a) whose fake `ContinueOnAddOnLoaded` keeps the
  callback: log in enabled, disable, run the kept callbacks, and assert no row callback, no `AllocationsModified`, no
  timer, no frame shown and nothing printed. Then enable and assert one of each. Carry the `-- red under:` comment.
- **Risk.** Low. An enabled addon attaches as it does today.

## TC-29 — The register row

- **Before.** The ruling is in `docs/known-limitations.md` and `docs/compat-layer.md` only.
- **After.** One row in `## Documented deviations`. Rule: library-stack-§6. What differs: `core/Compat.lua`
  reads `EllesmereUIDB.reskinProfessions` and `professionTabs`, and writes `professionTabs` from the
  profile's choice. Why: EllesmereUI publishes no query or setter, and both addons draw on the same rows.
  Decided: the owner, 2026-12-16 (R9-TC4). Re-check trigger: EllesmereUI publishes an API for the option.

## TC-30 — The chooser fades

- **Before.** `frame:Show()` in `PCW.Show`, `frame:Hide()` in `pick`, the close mark and `PCW.Hide`, and
  `frame:IsShown()` in `PCW.Hide` and `PCW.IsShown`.
- **After.** `NS.FadeShow`, `NS.FadeHide` and `NS.FadeShown`.
- **The trap.** `onHide` reads `answered` and `quiet`, and a faded hide runs `OnHide` later. The silent hide
  must use `NS.HideNow`, so `quiet` still holds when `OnHide` runs.
- **Tests.** Cases in `tests/test_fade.lua` under the live fade mode: a pick fades out and does not count as
  dismissed, and a silent hide lands at once.

## TC-31 — The store list

Add `docs/pre-release-checklist/` to the canonical sentence and to the "exist today" sentence under
*Documentation map*.

## TC-32 — The header's tooltips

- **Before.** `Tip.ShowLines(b, b.word, …, "body", { skin, group })`.
- **After.** `Tip.ShowLines(b, b.word, …, "chrome", { skin })`, centered above the icon.
- **Tests.** A placement case on the kit's fake screen, and a smoke row with a blank Result.

## TC-33 — A budget check for the switch

One `B:transition` over the 200-item grid with a Loot History fake that holds alts, calling
`NS.MatsBarHeader.Pick` for each side in turn, with its ceilings from the usual fifteen runs. If it is over
16 ms, fix the rebuild. Do not widen the time budget.

## TC-34 — Three stale facts

`DEPENDENCIES.md`: say the tag is the one on the root `CLAUDE.md` provenance line, with no number.
`docs/performance.md`: the check count after TC-33. The last sentence: link the 2026-12-10 capture's row in
`docs/perf-analysis/README.md`.

## TC-35 — Two citations

Name `LibKa0s-Skin-1.0`'s font resolution and `TreeCardBar.lua`'s gradient painter, with no line numbers.
