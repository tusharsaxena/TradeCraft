# 01 — Current state: Ka0s TradeCraft at `2b7e217` (2026-12-31, fourth run, standard v2.154.0)

- **Audited:** `2b7e2175aad848d009234b644b28df28cd7bff94` on `feat/2026-12-30-pre-release`, tree clean at the start.
- **Measured against:** the Ka0s WoW Addon Standard **v2.154.0 (2026-12-31)**. The last audit used v2.153.1.
- **Source of the standard:** the sibling checkout at `e0d5927ba4b214e60a2c6542a2f2ed0e1246ba60`. Its tree was clean and
  its HEAD equaled what `git ls-remote origin refs/heads/master` answered. No separate copy was fetched.
- **Kind:** addon, measured against the addon rule set. Roster row `standards/ADDONS.md:39`, Clients **Forever**.
- **Previous audit:** `docs/audits/2026-12-31-3/` at `5f82d59`, with two roots open: TC-41 and TC-42.
- **Why it ran again:** the standard moved to v2.154.0. No Lua, TOC, library or test file changed since the last audit;
  the 25 files that did are docs and records.
- **How this run was done:** everything that changed between the two standard versions was read, `AUDIT.md` included, and
  so was every live doc that changed here. The checks in 03 were run again. The disabled state was read again from the
  source, each registration, timer and hook, and measured in a scratch copy. `AUDIT.md`'s checks on docs, line endings,
  packaging, hooks, clients, shared media, diagnostics, debug lines, layering and skinning were read; its long list of
  settings-page checks was not, and rests on the earlier audits of the same code and on the settings review of today
  (`docs/settings/2026-12-31-3/`).

## What the new standard asks of TradeCraft

v2.154.0 adds one rule: text typed into a window of the addon's own is saved on Enter or Save, and its box shows whether
it is (standalone-windows; options-ui-§36; anti-pattern #151). It binds from LibKa0s v1.152.0, which is vendored here.

- **No window or HUD display of TradeCraft's has a text box**, so there is nothing to move to `W.SaveBox`.
- **One settings page has one:** New category name (`settings/PageMatsBarItems.lua:298`). It is AceGUI's own box, stores on
  Enter, builds no save box and stores nothing on leaving, which is what options-ui-§36 asks. The Add button beside it
  is the form's own act. The rule against a separate Add button is about save boxes, which are never on a settings page.

The Forever quirks block carries the new version's stamp and matches the standard line for line.

## Snapshot by section

| Area | State |
|---|---|
| layout, toc-file | One TOC, `## Interface: 16001` with the Forever load gate. No authored `.lua` over 1,500 lines. Four in the 1,000 to 1,500 band: `modules/RecipeList.lua` 1380, `tests/test_matsbar_look.lua` 1236, `core/Compat.lua` 1168, `tests/test_matsbar.lua` 1022 |
| library-stack | LibKa0s v1.152.0, whole ship folder, 25 declared icons all present, `LibKa0s forever: yes`. Test kit revision 84. Both diffs against the tag are clean (03) |
| Shared subsystems | Console, options, slash, perf, lifecycle, widgets and skin are LibKa0s modules reached through descriptors and stubs (`core/DebugLogSetup.lua`, `settings/OptionsSetup.lua`, `settings/Slash.lua`, `core/PerfSetup.lua`, `core/LifecycleSetup.lua`, `core/WidgetsSetup.lua`, `core/SkinSetup.lua`). None is hand-rolled and none is missing |
| Shared media (library-stack-§8) | `media/` holds the logo and the project-page screenshots only: no private copy of library art. Title-bar controls draw catalog marks; the letters beside them are the fallbacks for a missing library |
| slash-commands | One latch with two holds. The reserved verbs, `config`, the bare `/tc` and the schema CLI answer while disabled (`tests/test_disabled.lua`, step 7). One path still escapes the stand-down: a debug timer (TC-41) |
| options-ui | `## Fixed by design` is present and filled. One of its line numbers no longer points at its element (TC-42) |
| performance | 38 budget checks, 0 over |
| line-endings, packaging, lint | `.gitattributes` pins `* text=auto eol=crlf`; 0 stragglers. `.pkgmeta` accounts for every dev-only entry git can see. luacheck 0 / 0 in 148 files |
| documentation | Tier 1 and Tier 2 files present, each live doc in the map once; 371 lines in the hub |
| automated-tests | Newest bundle `docs/automated-tests/20261226-113229/`, release 2.2.0, measured `2a2f238`; HEAD is 96 commits later. No function is over CCN 15 today |

## Ratified deviations read first

`docs/ARCHITECTURE.md` `## Documented deviations` has nine rows. None counts toward a tally. The library has not changed
since the last audit read their triggers, and v2.154.0 changes no rule they cite. All nine stand.

The issue store holds eight issues: #2 open and triaged (a Retail port), seven closed. The one `state:will-not-do` (#4,
a new name) is not a departure from the standard, so it owes no register row.
