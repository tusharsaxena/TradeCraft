# TradeCraft: version, 2027-01-02

Carried from the record of 2027-01-01: nothing but documents changed since.

Base 2.2.0 (tag 2.2.0-release, 2026-12-26). Proposed: **2.3.0, minor**. The owner confirms it.

## Commits that set the level

- b8f60ba, minor: the mats bar header with its Character and Account switch
- 79c7044, minor: Tool window scale
- 786bd8c, minor: how long the Ready to craft toast stays, and where

## Levels changed after reading the diffs

- Raised from patch to minor: 2629173 (Taught by), 44f0800 (three window scales), d542b6c (tracker opacity and Hide in combat), 47823a2 (recipe row switches), 4458bfc (Show source badges), d5013aa (tooltip line switches)
- Lowered: 31ef8e2 changes the README only; bb64fda added a save box that 5d526f2 took out again, so it adds nothing in this release

Not major: the settings schema is 7 at the tag and at HEAD, `proposal.flags` is empty (no default key removed), and no slash command was removed
or renamed. facts.json lists every commit with the level its words gave it.

## Release notes

The words are the version step's; the owner has not edited them. They are unchanged since the first check of the day, and so is their de-AI pass,
because only comments changed in the addon since. They go in the README's Highlights cell as written:

- Added a header to the mats bar with two icons that switch its counts between this character's bags and your whole account, in combat too; untick Show header on the Mats Bar page's Look tab to remove it<br>- The card of a recipe you haven't learned now opens with Taught by: the nearest trainer your faction can use, or the pattern that teaches it and where to get that. Click it for a waypoint<br>- Added a scale for the Recipe tree, the shopping list, the tracker and the tool windows (skin picker, debug, copy, performance); the tracker also has an opacity and Hide in combat<br>- Added switches for the source badges, the profit and name colors on recipe rows, and each of the two item tooltip lines; you can also set how long the Ready to craft toast stays, and drag it to a new place in test mode<br>- Fixed a disabled TradeCraft still changing EllesmereUI's Profession Tabs option at login

No perf sentence: the perf suite ran, so all four suites cover this release.
