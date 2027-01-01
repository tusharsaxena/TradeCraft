# TradeCraft: version, 2027-01-02

- Base: 2.2.0
- Released as: **2.3.0** (minor), in 85421fba. The owner confirmed it on 2027-01-02.
- Set by:
  - b8f60ba MH-01: Give the mats bar a header with a Character | Account switch (#7)
  - 79c7044 RV-TC: re-vendor LibKa0s v1.148.0 and add Tool window scale
  - 786bd8c SETTINGS:gap:modules/TrackerToast.lua:duration-and-place: Let the toast be set
  - 2629173 TB-02: Say who teaches an unlearned recipe on the recipe card (#8)
  - 44f0800 SETTINGS:gap:modules/TreeChrome.lua:window-scale: Give three windows a scale
  - d542b6c SETTINGS:gap:modules/Tracker.lua:opacity-and-combat: Tracker opacity and combat
  - 47823a2 SETTINGS:gap:modules/RecipeList.lua:row-parts: Split the recipe row's marks
  - 4458bfc SETTINGS:gap:modules/ReagentBadges.lua:badges: Let the source badges be hidden
  - d5013aa SETTINGS:gap:modules/Tooltip.lua:lines: Pick the item tooltip's lines

The whole proposal is in the ready record: `git show 85421fba^:docs/pre-release-checklist/2027-01-02/03_VERSION.md`.

## Release notes, as they stand in the README

- Added a header to the mats bar with two icons that switch its counts between this character's bags and your whole account, in combat too; untick Show header on the Mats Bar page's Look tab to remove it
- The card of a recipe you haven't learned now opens with Taught by: the nearest trainer your faction can use, or the pattern that teaches it and where to get that. Click it for a waypoint
- Added a scale for the Recipe tree, the shopping list, the tracker and the tool windows (skin picker, debug, copy, performance); the tracker also has an opacity and Hide in combat
- Added switches for the source badges, the profit and name colors on recipe rows, and each of the two item tooltip lines; you can also set how long the Ready to craft toast stays, and drag it to a new place in test mode
- Fixed a disabled TradeCraft still changing EllesmereUI's Profession Tabs option at login
