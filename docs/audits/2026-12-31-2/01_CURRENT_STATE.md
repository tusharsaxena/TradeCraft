# 01 — Current state: Ka0s TradeCraft at `b501808` (2026-12-31, second run, standard v2.153.1)

- **Audited:** `b501808e60bf17f23d0ea6e47e4d7b2ea975cf32` on `feat/2026-12-30-pre-release`, tree clean at the start.
- **Measured against:** the Ka0s WoW Addon Standard **v2.153.1 (2026-12-30)**.
- **Source of the standard:** a network fetch of `master` (`2a41941c8c3a2b9353ee26bb52b428234448a5c8`): the
  playbook, the index, the roster and all 33 section files. The playbook and
  the section files match the sibling checkout.
- **Kind:** addon, measured against the addon rule set. Roster row `standards/ADDONS.md:39`, Clients **Forever**.
- **Previous audit:** `docs/audits/2026-12-31/` (same standard version, `fe345d0`), which had nine roots open. Eight
  are fixed. TC-40 is ruled "yes" and still to be built.
- **How this run was done:** every check listed in 03 was run again. The change to `core/`, `modules/`, `settings/`,
  `tests/test_disabled.lua` and `tests/perf_budgets.lua` since `fe345d0` was read in full. The disabled state was
  measured again from the source and with a test case in a scratch copy, which found TC-41. The sections behind the
  findings were read; the rest of the 33 were covered by the checks in 03 and by code unchanged since the last
  audit, not read again line by line.

## What changed since the last audit

New settings (three window scales, tracker opacity and hiding in combat, toast time and place, separate recipe
row marks, source badges, tooltip lines), the debug trace, coins in every price, three rows in Test mode's
shopping list, new seed categories, the save box off the settings pages, and LibKa0s v1.152.0.

## Snapshot by section

| Area | State |
|---|---|
| layout, toc-file | One TOC, `## Interface: 16001` with the Forever load gate. No authored `.lua` over 1,500 lines. Four in the 1,000 to 1,500 band: `modules/RecipeList.lua` 1377, `tests/test_matsbar_look.lua` 1236, `core/Compat.lua` 1168, `tests/test_matsbar.lua` 1022 |
| library-stack | LibKa0s v1.152.0, whole ship folder. The tag is local to `../LibKa0s` and not pushed yet. 25 declared icons, `LibKa0s forever: yes`. Test kit revision 84. Both diffs against the tag are clean (03) |
| Shared subsystems | Console, options, slash, perf, lifecycle, widgets and skin are LibKa0s modules reached through descriptors and stubs (`core/DebugLogSetup.lua`, `settings/OptionsSetup.lua`, `settings/Slash.lua`, `core/PerfSetup.lua`, `core/LifecycleSetup.lua`, `core/WidgetsSetup.lua`, `core/SkinSetup.lua`). None is hand-rolled and none is missing |
| Shared media (library-stack-§8) | `media/` holds the logo and the project-page screenshots only: no private copy of library art. The mats bar header, the title bars and the menus draw catalog marks |
| events, messages | 11 messages, all named in `core/Bus.lua`, none typed at a call site |
| slash-commands | One latch with two holds. The reserved verbs, `config`, the bare `/tc` and the schema CLI answer while disabled (`tests/test_disabled.lua`, step 7). The login write to EllesmereUI is gone. Two paths still escape the stand-down: the late window load (TC-40) and a debug timer (TC-41) |
| options-ui | Text boxes on the settings pages are AceGUI's own, by the owner's ruling of 2026-12-31. `## Fixed by design` is present and filled |
| standalone-windows | Every window fades through the shared seam, the profession chooser included. The header's tooltips open centered above their icons |
| performance | 38 budget checks, 0 over, the Character and Account switch among them |
| line-endings, packaging, lint | 0 stragglers. `.pkgmeta` accounts for every dev-only entry git can see. luacheck 0 / 0 in 148 files |
| documentation | Tier 1 and Tier 2 files present; the map covers every live file and names every store. 371 lines in the hub |
| automated-tests | Newest bundle `docs/automated-tests/20261226-113229/`, release 2.2.0, measured `2a2f238`; HEAD is 83 commits later. Two functions are over CCN 15 today (03) |

## Ratified deviations read first

`docs/ARCHITECTURE.md` `## Documented deviations` has nine rows: the eight of the last audit and the new
library-stack-§6 row for EllesmereUI's settings (TC-29). None counts toward a tally.

The issue store holds eight issues: #2 open and triaged (a Retail port), seven closed. The one
`state:will-not-do` (#4, a new name) is not a departure from the standard, so it owes no register row.
