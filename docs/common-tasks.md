# Common tasks — Ka0s TradeCraft

## Add a setting

- Add its default to `defaults/Profile.lua`.
- Add one row to the page file that owns it (`settings/General.lua` for General, `settings/Pages.lua`
  for the feature pages, through `NS.Settings.RowMakers`) with `path`, `page`, `group`, `type`,
  `label`, a tooltip, `default` (read from `NS.defaults`) and `onChange`. Its `group` is its tab
  (`L["General"]` for every feature page's first tab, options-ui-§13) and its `subgroup` the heading
  it sits under; keep a subgroup's rows together, or its heading draws twice. A row that does nothing
  unless another is on ends its tooltip *Needs <label>.*, with ` (<Page> > <Tab>)` when the parent is
  on another tab (options-ui-§21); a function tooltip keeps the base sentence an enUS key. A new row on
  a feature page joins that page's Defaults: name it in the page's Defaults tooltip (`settings/Pages.lua`).
- Give the label and tooltip `enUS` keys in `locales/enUS.lua`.
- Run the suite: `test_schema` checks the path resolves against the defaults and carries a group.

## Add a slash verb

- Append a `{name, L["desc"], function(rest) ... end}` triple to `NS.COMMANDS` in `settings/Slash.lua`.
- A feature verb is refused while disabled by the dispatcher; add nothing for that.
- Add its desc to `locales/enUS.lua`; `test_disabled` step 7 checks its refusal line.

## Add a bus message

- Add the constant to `NS.MSG` in `core/Bus.lua` with its sender and payload in a comment.
- Send with `NS.bus:SendMessage(NS.MSG.X, ...)`; subscribe on a target from `NS.NewBusTarget()`.
- Add its row to the table in [message-bus.md](message-bus.md) (the hub keeps only a summary) and to
  `test_bus`.

## Add a game event

- Append a `{ "EVENT_NAME", "OnMyHandler" }` row to `NS.FEATURE_EVENTS` at your module's file scope
  and define `function NS.addon:OnMyHandler(event, ...)`. The dispatcher (`core/TradeCraft.lua`)
  registers it on enable and every stand-up, shares an event two rows declare, and the stand-down
  takes it down. A teardown or rebuild step goes on `NS.STAND_DOWN` / `NS.STAND_UP`.

## Add a locale string

- Add `L["The English text"] = true` to `locales/enUS.lua` and use `L["The English text"]` at the call
  site. The key is the English string, in US spelling (localization-§5).

## Add a perf bucket

- Declare it in `core/PerfSetup.lua`'s `buckets`, bracket the code as `TW.Refresh` does (the key put
  back on exit and on an error) with a body built once at load, never a closure at the call
  ([performance.md](performance.md)), and extend `tests/test_perf.lua` so the bucket is shown to be
  reached. `bags` (modules/Counts.lua) and every later bucket, `shop` the last, were added this way.

## Move an item to another mat category

- The categories are generated, never hand-edited. Add an `items` ruling (one id) or a `names` rule
  (a pattern) with its `why` to `tools/seeds/matcats_rulings.json`, then
  `python3 tools/seeds/matcats.py apply --bundle docs/seed-research/<date>-forever-matcats` and
  `python3 tools/seeds/matcats.py check` ([validate-seeds.md](validate-seeds.md)).
- Re-pin `tests/test_matcats.lua` if it names the item; `python3 tools/seeds/test_matcats.py` is the gate.
- A new category is a bigger change: add its key to `C.CATEGORIES` in `core/Constants.lua` (the
  default `bar.order` in `defaults/Profile.lua` is built from it), its enUS label, and a `subclass`
  or `names` rule placing items in it; a stored order missing the key gets it appended at the end.

## Add a probe fact

- Append `{ label, "Dotted.Global.Path" }` to `NS.Probe.PATHS` (`modules/Probe.lua`); the report
  and the diagnostics' integrations section both read the list. The report goes to the debug
  console through `NS.DebugLog:Report` (debug-logging-§15), never to chat line by line; add a
  line to `NS.Probe.Lines`, not a `NS.Print` in `NS.Probe.Run`.
- A fact the code now assumes or guards against on WoW Forever is an unanswered probe: name it in
  its entry on `docs/forever-probes.md` (Run, Read, what the code assumes, its safe default, and an
  empty `Result:` the owner fills), or add an entry.

## Re-vendor LibKa0s

- `/dev-copilot:wow-revendor-libka0s`: copy `LibKa0s/` and `testkit/` whole from the tag, move the
  `Bundles` line in `CLAUDE.md` in the same commit, prune the icons with the tag's
  `tools/prune-icons.lua`, and write the `docs/revendor/<date>-v<tag>/` bundle. At the first tagged
  re-vendor, return `tests/test_vendor_sync.lua` to the kit's default pattern.
