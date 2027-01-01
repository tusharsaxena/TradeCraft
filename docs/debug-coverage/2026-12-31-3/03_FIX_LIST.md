# Ka0s TradeCraft: debug coverage, fix list, 2026-12-31 (third)

Nothing to fix. The rows of the three earlier bundles are built and none came back. The newest audit (`docs/audits/2026-12-31-4`)
named TC-41, a debug timer started while disabled; it was fixed in `a002052`.

## Small leftovers

No question was asked: nothing here blocks a release and a player would not notice.

- **An item id the game does not know**, typed on Mats Bar > Items (`settings/PageMatsBarItems.lua:190`, `:243`), is refused in chat
  and not in the log. The id is the player's own typing, and the chat line names it.

## For LibKa0s

Both were in the earlier bundles and are already asked in other addons' attempt files, so they are not asked again here.

- `DEBUG:unsafe:LibKa0s/DebugLogTiming.lua:OpenTimer`: a timed open builds its texts while logging is off
  (`libs/LibKa0s/DebugLogTiming.lua:97`, `:122`, `:145`, `:146`): 14 opens in the measured run, 14 texts at each line. Still so in v1.152.0.
- `DEBUG:noise:LibKa0s/OptionsWidgets.lua:throttledCommit`: a drag in a color picker writes many `[Set]` lines. Not measured again.

## Side findings

- **A bought row can still be skipped without a word in chat** when a ticked item left the vendor's list
  (`modules/ShoppingWindow.lua:379`). The log says it.
- **The reagent form's hook asks for an event named `false`** when the client drops the whole mixin (`core/Compat.lua:397`, and its
  twin at `:410`): the read answers `false`, and the check after it only knows `nil`. The call is guarded, so if the client refuses
  such an event the hook counts as refused, as it should. That part was not tested in game.
