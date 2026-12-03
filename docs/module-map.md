# Module map — Ka0s TradeCraft

Every non-vendored file the TOC loads, in load order, with its one responsibility. The TOC's `#`
section headers fix the folder order `libs → locales → core → defaults → modules → settings`
(layout-§1); inside `core/` the order is what each file resolves at load, and each load-bearing
position says so beside its TOC line (toc-file-§5).

| File | Responsibility | Load-order note |
|---|---|---|
| `locales/enUS.lua` | `NS.L` with its key-is-the-string fallback | creates `NS.L`, read at load by Namespace and every settings file |
| `core/Namespace.lua` | folder name, version fallback, `[TC]` chat tag, `NS.SLASH`, library-missing sentence | first core file: every file reads it |
| `core/MediaSetup.lua` | `NS.Icon`, `NS.MediaFont`, `RegisterLSM` (LibKa0s-Media-1.0) | before Constants, which resolves `FONT_MONO` from it |
| `core/Constants.lua` | brand, logo paths, monospace face, minimap path, `LAYERS`, the window's and the bar's metrics, the category order | read at load by the setup files below |
| `core/State.lua` | session-only state: the debug flag, test mode | conventional |
| `core/EnvSetup.lua` | `NS.Meta`, `NS.Version` (LibKa0s-Env-1.0) | conventional |
| `core/CoreSetup.lua` | `NS.Print`, the SafeRegister family, the skin chrome, the `MakeCloseButton` wrapper (LibKa0s-Core-1.0) | before everything that prints |
| `core/SkinSetup.lua` | the skin owner and its pip tokens, `NS.Skin`, the stored choice, the picker, the `skin` verb (LibKa0s-Skin-1.0) | registers at load; `NS.DEFAULT_SKIN` read by defaults |
| `core/Compat.lua` | `NS.Compat`: the secret guard, combat lockdown, an item's icon, the probe's path reads | read inside functions |
| `core/Bus.lua` | `NS.MSG` (and its alias `NS.Bus`), the bus record and targets (LibKa0s-Bus-1.0) | before any subscriber |
| `core/WidgetsSetup.lua` | `NS.Widgets` (LibKa0s-Widgets-1.0): TestStrip, HeaderButtons, DragHandle | conventional (read at call time) |
| `core/LifecycleSetup.lua` | the stand-down latch, `NS.StoodDownRefusal` (LibKa0s-Lifecycle-1.0) | before PerfSetup, which hands it to Perf |
| `core/PerfSetup.lua` | `NS.Perf` with the `tree` and `bar` buckets, `NS.PerfParent` (LibKa0s-Perf-1.0) | before any file taking `NS.Perf` as an upvalue |
| `core/DebugLogSetup.lua` | `NS.DebugLog`, `NS.Debug` and its gates (LibKa0s-DebugLog-1.0) | after Constants, State and CoreSetup |
| `core/TradeCraft.lua` | AceAddon registration, the event dispatcher (`NS.FEATURE_EVENTS`), `NS.STAND_DOWN` / `NS.STAND_UP`, `OnInitialize` / `OnEnable`, test mode | after CoreSetup: reclaims `NS.Print` from AceConsole; before every file that appends a row |
| `core/Database.lua` | AceDB store and the migration runner | conventional |
| `core/LauncherSetup.lua` | the launcher object with its Mats bar row (LibKa0s-Launcher-1.0), registered OnEnable | conventional |
| `core/ForeverDBSetup.lua` | `NS.ForeverDB` (LibKa0s-ForeverDB-1.0, or its all-absent stand-in) | read inside functions; nothing here loads ForeverDB |
| `defaults/Profile.lua` | `NS.defaults`, the only place a default is written | read by the schema rows at load |
| `modules/TestMode.lua` | test mode's sample mats and sample recipe | conventional |
| `modules/TreeWindow.lua` | `NS.TreeWindow`, the standalone Mats tree window; the Show window binding's button | publishes `NS.BINDINGS` for the General page |
| `modules/MatsBar.lua` | `NS.MatsBar`, the mats bar HUD and the `bar` verb's act | appends event rows and a handler on `NS.addon` at load |
| `modules/Probe.lua` | `NS.Probe`, `/tc probe`'s report | conventional |
| `modules/Diagnostics.lua` | the diagnostics report's sections | read at run time |
| `settings/Schema.lua` | the schema and the single write seam (LibKa0s-Schema-1.0) | before Slash, OptionsSetup and the pages |
| `settings/Slash.lua` | `NS.COMMANDS` and the dispatcher (LibKa0s-Slash-1.0) | before the landing spec reads it |
| `settings/OptionsSetup.lua` | the panel descriptor, `NS.Helpers` (LibKa0s-Options-1.0) | before every page file |
| `settings/RowMakers.lua` | `NS.Settings`: the row makers and checks | before every page file |
| `settings/General.lua` | landing spec, Master controls, the Appearance and Keybindings tabs | first page registered |
| `settings/Pages.lua` | the five feature pages and their rows | after General, before Profiles |
| `settings/Profiles.lua` | the AceDBOptions Profiles page | last page registered |

`Bindings.xml` sits at the root beside the TOC and is never a TOC line (launcher-§6).
`libs/LibKa0s/` and `tests/_kit/` are vendored from LibKa0s v1.125.0 + 46b24638 (pre-release) and
never edited.
