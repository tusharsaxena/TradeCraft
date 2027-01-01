# 01 — Current state: Ka0s TradeCraft at `bf0eca0` (2026-12-30, standard v2.153.1)

- **Audited:** `bf0eca050d8be2f72f3133fa71c193a55a1cb71a` on `master`, tree clean at the start.
- **Measured against:** the Ka0s WoW Addon Standard **v2.153.1 (2026-12-30)**.
- **Source of the standard:** the sibling checkout `../WowAddonStandards` at
  `2a41941c8c3a2b9353ee26bb52b428234448a5c8`. It was clean, and its HEAD equals
  `git ls-remote origin refs/heads/master`. No separate network copy was made, so there was none to compare.
- **Kind:** addon. Roster row `standards/ADDONS.md:39`, Clients **Forever**.
- **Previous audit:** `docs/audits/2026-12-08/` (standard v2.127.0, `8457237`), TC-23 to TC-27. All are closed
  (02, *Closed since the last audit*).

## Snapshot by section

| Area | State |
|---|---|
| layout, toc-file | One TOC, `## Interface: 16001` with the Forever load gate. No authored `.lua` is over 1,500 lines. Three are in the 1,000 to 1,500 band: `modules/RecipeList.lua` 1315, `tests/test_matsbar_look.lua` 1236, `core/Compat.lua` 1169 |
| library-stack | LibKa0s v1.150.0, whole ship folder, `LibKa0s.xml` then `LibKa0sForever.xml`. 25 declared icons, all present. Test kit revision 84. Both diffs against the tag are clean (03) |
| Shared subsystems | Console, options, slash, perf, lifecycle, widgets and skin are LibKa0s modules reached through descriptors and stubs (`core/DebugLogSetup.lua`, `settings/OptionsSetup.lua`, `settings/Slash.lua`, `core/PerfSetup.lua`, `core/LifecycleSetup.lua`, `core/WidgetsSetup.lua`, `core/SkinSetup.lua`). None is hand-rolled |
| library-stack-§6 (other addons) | EllesmereUI's saved variables are read and written from `core/Compat.lua` (TC-28, TC-29) |
| events, messages | 11 messages, all named in `core/Bus.lua`. `docs/message-bus.md` is present |
| slash-commands | 25 verbs. The conformance suite `tests/test_disabled.lua` covers the ten steps plus 7b and 11. One path outside it writes while disabled (TC-28) |
| launcher | Enabled, Locked, Test mode, Show window, Mats bar, as in the roster |
| standalone-windows | Recipe tree, shopping list, tracker and mats bar fade through `NS.FadeShow` and `NS.FadeHide`. The profession chooser does not (TC-30). The mats bar's new header places its tooltips by the body rule (TC-32) |
| skinning | Host paints read the skin through `NS.Skin` and `NS.SkinPaint`. Item icons are cropped by the library. No private copy of library art in `media/` |
| performance | 37 budget checks, 0 over. The mats bar's Character and Account switch has no check (TC-33) |
| line-endings, packaging, lint | Pin `* text=auto eol=crlf` with both carve-outs, 0 stragglers. `.pkgmeta` ignores the developer docs. luacheck 0 / 0 in 145 files |
| documentation | Tier 1 and Tier 2 files are present and the map covers every live file. One store is not named (TC-31), three facts are out of date (TC-34) and two line citations are unpinned (TC-35) |
| automated-tests | Newest bundle `docs/automated-tests/20261226-113229/`, release 2.2.0, green, measured `2a2f238`. HEAD is 34 commits later |

## Ratified deviations read first

`docs/ARCHITECTURE.md` `## Documented deviations` has eight rows: the side button's art; the recipe row
tooltip's side; the tracker at HIGH; the docked tree's strata; the `__tip` writes; the Mats bar page's
border block; the skill bar's gloss; the options shell's English lines. Each cites a real rule. The
`__tip` row's trigger is every re-vendor: v1.150.0 still has no `SetTip` (03), so the row stands. Its
text still says "re-checked 2026-12-16" at v1.135.0. None of the eight counts toward a tally.

The issue store holds eight issues: #2 open and triaged (a Retail port), seven closed. The one
`state:will-not-do` (#4, a new name) is not a departure from the standard, so it owes no register row.
