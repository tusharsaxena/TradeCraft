# Candidates: LibKa0s v1.141.0 -> v1.142.0

Sources: CHANGELOG `## v1.142.0`, `docs/api/Toast/version-6-docs.md` and
`docs/api/WaypointArrow/version-6.4.1-docs.md` at the tag. Callout and Feed are not consumed.

## Class A: delivered on the re-vendor

None that a player sees: every new setting defaults to today's draw.

## Class B: host change required (deferred)

1. **The waypoint arrow's opacity** (`alpha`, WaypointArrow 6; the Arrow opacity row, WaypointArrowSettings
   4; version-6.4.1-docs.md:25-27). Would add `waypoint.arrow.alpha`-style storage (default 1), the row
   on the Recipe tree page beside *Show waypoints with*, and a smoke row.
2. **The tracker toast's opacity** (`d.alpha` and `SetAlpha`, Toast 6; version-6-docs.md:27-35). Would add
   an opacity setting for the *Ready to craft* toast (default 1), a row on *Shopping and tracker*, and a
   smoke row.
3. **The toast's sound channel** (`d.channel`, Toast 6; version-6-docs.md:36-38). Moot today: the
   tracker's toast plays no sound (`modules/TrackerToast.lua:198`).

## Class C: whole-module adoption

None: no new major.
