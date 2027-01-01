# 01 — Current state: Ka0s TradeCraft at `fe345d0` (2026-12-31, standard v2.153.1)

- **Audited:** `fe345d0351e7e42e5ac4af1585fa7014775f382d` on `feat/2026-12-30-pre-release`, tree clean at the start.
- **Measured against:** the Ka0s WoW Addon Standard **v2.153.1 (2026-12-30)**.
- **Source of the standard:** a network fetch of `master` (`2a41941c8c3a2b9353ee26bb52b428234448a5c8`): the
  playbook, the index, the roster and all 33 section files. The sibling checkout was not read for rules.
- **Kind:** addon, measured against the addon rule set. Roster row `standards/ADDONS.md:39`, Clients **Forever**.
- **Previous audit:** `docs/audits/2026-12-30/` (same standard version, `bf0eca0`), TC-28 to TC-35. All eight are
  still open. The owner has said yes to each, and the work is due in the chain's fixes step.
- **How this run was done:** every check in 03 was run again. Code that changed since `bf0eca0` was read in full:
  the save box, the vendored LibKa0s v1.151.1, the Test mode samples and three comments. The disabled state was
  measured again from the source, not taken from the last bundle, and that found TC-40. Of the 33 section files,
  the ones behind the findings and the changed code were read; the rest were checked through the playbook's own
  commands and the last bundle's section walk, not read again line by line.

## Snapshot by section

| Area | State |
|---|---|
| layout, toc-file | One TOC, `## Interface: 16001` with the Forever load gate. `## IconTexture` names a 128 x 128, 32-bit, uncompressed TGA. No authored `.lua` is over 1,500 lines. Three are in the 1,000 to 1,500 band: `modules/RecipeList.lua` 1315, `tests/test_matsbar_look.lua` 1236, `core/Compat.lua` 1169 |
| library-stack | LibKa0s v1.151.1, whole ship folder, `LibKa0s.xml` then `LibKa0sForever.xml`. The tag is local to `../LibKa0s` and not pushed yet. 25 declared icons, all present. Test kit revision 84. Both diffs against the tag are clean (03) |
| Shared subsystems | Console, options, slash, perf, lifecycle, widgets and skin are LibKa0s modules reached through descriptors and stubs (`core/DebugLogSetup.lua`, `settings/OptionsSetup.lua`, `settings/Slash.lua`, `core/PerfSetup.lua`, `core/LifecycleSetup.lua`, `core/WidgetsSetup.lua`, `core/SkinSetup.lua`). None is hand-rolled, and none is missing |
| library-stack-§6 (other addons) | EllesmereUI's saved variables are read and written from `core/Compat.lua` (TC-28, TC-29) |
| Shared media (library-stack-§8) | `media/` holds the logo and the screenshots only, so there is no private copy of library art. Every control draws a catalog mark; a glyph appears only as the fallback for a missing icon |
| events, messages | 11 messages, all named in `core/Bus.lua`, none typed at a call site. `docs/message-bus.md` is present |
| slash-commands | The stand-down is one latch with two holds. The reserved verbs, `config`, the bare `/tc` and the schema CLI answer while disabled. Two paths escape the stand-down: the login write (TC-28) and the late window load (TC-40) |
| launcher | Enabled, Locked, Test mode, Show window, Mats bar, as in the roster. The key binding is in `Bindings.xml` and refuses while disabled |
| options-ui | Page rows come from the composers. The Window, Skin and Keybindings tabs are the library's. The new category name box is the library's save box |
| standalone-windows | Recipe tree, shopping list, tracker and mats bar fade through the shared seam. The profession chooser does not (TC-30). The mats bar's header places its tooltips by the body rule (TC-32) |
| skinning | Host paints read the skin. Item icons are cropped by the library |
| performance | 37 budget checks, 0 over. The mats bar's Character and Account switch has no check (TC-33) |
| line-endings, packaging, lint | Pin `* text=auto eol=crlf` with both carve-outs, 0 stragglers. `.pkgmeta` accounts for every dev-only entry. luacheck 0 / 0 in 147 files, no top-level `ignore` |
| documentation | Tier 1 and Tier 2 files are present and the map covers every live file. One store is not named (TC-31), three facts are out of date (TC-34) and two line citations are unpinned (TC-35) |
| automated-tests | Newest bundle `docs/automated-tests/20261226-113229/`, release 2.2.0, green, measured `2a2f238`. HEAD is 47 commits later |

## Ratified deviations read first

`docs/ARCHITECTURE.md` `## Documented deviations` has eight rows: the side button's art; the recipe row
tooltip's side; the tracker at HIGH; the docked tree's strata; the `__tip` writes; the Mats bar page's
border block; the skill bar's gloss; the options shell's English lines. None counts toward a tally. The `__tip`
row's trigger is every re-vendor: v1.151.1 still has no `SetTip` (03), so the row stands.

The issue store holds eight issues: #2 open and triaged (a Retail port), seven closed. The one
`state:will-not-do` (#4, a new name) is not a departure from the standard, so it owes no register row.
