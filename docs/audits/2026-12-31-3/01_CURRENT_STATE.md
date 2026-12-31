# 01 — Current state: Ka0s TradeCraft at `5f82d59` (2026-12-31, third run, standard v2.153.1)

- **Audited:** `5f82d59a664032b09696793b75de223cdbee5f93` on `feat/2026-12-30-pre-release`, tree clean at the start.
- **Measured against:** the Ka0s WoW Addon Standard **v2.153.1 (2026-12-30)**, the version the last two audits used.
- **Source of the standard:** the sibling checkout at `2a41941c8c3a2b9353ee26bb52b428234448a5c8`. Its tree was clean and
  its HEAD equaled what `git ls-remote origin refs/heads/master` answered. No separate copy was fetched.
- **Kind:** addon, measured against the addon rule set. Roster row `standards/ADDONS.md:39`, Clients **Forever**.
- **Previous audit:** `docs/audits/2026-12-31-2/` at `b501808`, with two roots open: TC-40 and TC-41.
- **How this run was done:** `AUDIT.md` was read, but for a few lines of its settings, skin and release checks. The
  checks listed in 03 were run again. The whole Lua change since `b501808` was read (five modules, three suites). The
  disabled state was measured again from the source and with two test cases in a scratch copy. The sections behind the
  findings were read. The rest of the standard was covered by the checks in 03 and by code that has not changed since the
  last audit, not read again line by line: `core/`, `settings/`, `defaults/`, `locales/`, `libs/` and `tests/_kit/` have
  no change since then.

## What changed since the last audit

TC-40's fix, `memoLines` and `TT.Lines` split under the complexity limit, one debug line and one report line for a
tracker hidden by a fight, and the unreadable reagent list said once instead of at every repaint.

## Snapshot by section

| Area | State |
|---|---|
| layout, toc-file | One TOC, `## Interface: 16001` with the Forever load gate. No authored `.lua` over 1,500 lines. Four in the 1,000 to 1,500 band: `modules/RecipeList.lua` 1380, `tests/test_matsbar_look.lua` 1236, `core/Compat.lua` 1168, `tests/test_matsbar.lua` 1022 |
| library-stack | LibKa0s v1.152.0, whole ship folder, 25 declared icons, `LibKa0s forever: yes`. Test kit revision 84. Both diffs against the tag are clean (03) |
| Shared subsystems | Console, options, slash, perf, lifecycle, widgets and skin are LibKa0s modules reached through descriptors and stubs (`core/DebugLogSetup.lua`, `settings/OptionsSetup.lua`, `settings/Slash.lua`, `core/PerfSetup.lua`, `core/LifecycleSetup.lua`, `core/WidgetsSetup.lua`, `core/SkinSetup.lua`). None is hand-rolled and none is missing. The console's stub answers the two members the new code calls, `DebugOnce` and `DebugForget` |
| Shared media (library-stack-§8) | `media/` holds the logo and the project-page screenshots only: no private copy of library art. No control draws a word, a glyph or a client atlas where the catalog has a mark |
| events, messages | No `Ka0s_` message name typed at a call site |
| slash-commands | One latch with two holds. The reserved verbs, `config`, the bare `/tc` and the schema CLI answer while disabled (`tests/test_disabled.lua`, step 7). A Professions window that first loads after a disable now registers nothing. One path still escapes the stand-down: a debug timer (TC-41) |
| options-ui | `## Fixed by design` is present and filled. One of its line numbers no longer points at its element (TC-42) |
| performance | 38 budget checks, 0 over |
| line-endings, packaging, lint | 0 stragglers. `.pkgmeta` accounts for every dev-only entry git can see. luacheck 0 / 0 in 148 files |
| documentation | Tier 1 and Tier 2 files present; 371 lines in the hub. The Forever quirks block matches the standard |
| automated-tests | Newest bundle `docs/automated-tests/20261226-113229/`, release 2.2.0, measured `2a2f238`; HEAD is 88 commits later. No function is over CCN 15 today |

## Ratified deviations read first

`docs/ARCHITECTURE.md` `## Documented deviations` has the nine rows of the last audit. None counts toward a tally. The
three whose trigger is a LibKa0s re-vendor were read against v1.152.0: the header marks still offer no public tooltip
setter, `S.BarGloss` is still the skin's, and the combat notice is still one library-wide string. All three stand.

The issue store holds eight issues: #2 open and triaged (a Retail port), seven closed. The one `state:will-not-do` (#4,
a new name) is not a departure from the standard, so it owes no register row.
