# Decisions

Decided by Ka0sAddonsCommonTasks `docs/2026-12-29-ISSUE_BATCH_2/` (`03_SPEC.md` section 4), so nothing was asked again and
no decline is filed.

| Candidate | Decision |
|---|---|
| Scale tooltip | Adopted now |
| `GatherNode(name, id)` | Adopted now, at both call sites: the badge (`nodeOf`) and the card's Gathered line (`detail`). A merged row asks with its own id, the first of its `ids`. A skill nobody knows is left out |
| `debugEnabled` | Not used here: no verdict host |
| Charts `valueW` | Not used here: no chart |

## The windows Tool window scale names

The library windows that take the scale are the ones that call `W.ApplyToolScale`. Which of them this addon opens:

| Key | Here | Evidence |
|---|---|---|
| `debugConsole` | yes | `core/DebugLogSetup.lua:115` builds it, `settings/Slash.lua:62` toggles it (`/tc debug`) |
| `copy` | yes | The console's own Copy button (`libs/LibKa0s/DebugLog.lua`, `EnsureCopyWindow`) |
| `performance` | yes | `core/PerfSetup.lua:50` builds it, `settings/Slash.lua:18` opens it (`/tc perf`) |
| `skinPicker` | yes | `core/SkinSetup.lua:299` (`/tc skin`), and the first run (`:291`) |
| `icon` | no | No `LibKa0s-IconBrowser-1.0` in `core`, `modules` or `settings` |
| `export` | no | No `LibKa0s-Export-1.0` in `core`, `modules` or `settings` |
| `simulator` | no | No `LibKa0s-Sim-1.0` in `core`, `modules` or `settings` |

`masterScale = true`: Master controls compose a row labelled "Master scale", read from the running schema.

The tooltip's words are passed through `strings` as this addon's locale keys, because `tests/test_schema.lua` holds every
shown string to one. Words for windows it does not open are not passed.
