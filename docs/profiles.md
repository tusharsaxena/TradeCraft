# Profiles — Ka0s TradeCraft

AceDB-3.0 profiles are user-visible: the Profiles page (`settings/Profiles.lua`) draws AceDBOptions.

- Every setting except the Minimap button and the per-character rows below lives in the profile;
  the Minimap button is per installation (`global.minimap`, launcher-§3), so a profile switch never moves or hides it.
- A switch, copy or reset first drops text typed into a settings box and not saved (`O.DropSaveDrafts`,
  options-ui-§36), so it never shows under another profile, then re-runs the migrations, moves the `disabled` hold to the new `enabled`,
  applies the profile's skin, re-applies the mats bar's scale, opacity, lock and position, the
  Recipe tree's placement (`tree.dock`, its floating `tree.point`, its lock `tree.locked` and whether
  it opens with the Professions window, `tree.open`), repaints the recipe list's pips,
  re-applies the waypoint provider row (an arrow up is cleared where the new profile shows waypoints with TomTom or Chat only),
  repaints the tracker (its lock mark reads the new profile's `tracker.locked`), writes the new profile's
  `profession.owner` back to EllesmereUI's Profession Tabs option with a reload offered where it changed (R9-TC4; not
  while the new profile is disabled, when enabling it writes the choice; an
  open chooser closes unanswered and an unanswered profile is asked at the window's next open),
  refreshes open panels and shows the first-run skin picker if that profile has not closed it yet.
- The per-character lists (`char.known`, `char.shopping`, `char.tracked`, `char.trackerPoint`,
  `char.shopPoint`) and rows (`char.treeFolded`, `char.treeOpen`, `char.trackerOpen`) are not in
  the profile, so a switch, copy or reset leaves them ([schema.md](schema.md)).
- The General page's Reset all settings is a profile reset (options-ui-§12): it empties the active
  profile and leaves the others alone.
