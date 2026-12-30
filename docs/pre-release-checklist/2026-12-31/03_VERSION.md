# TradeCraft: version proposal, 2026-12-31

- Base: 2.2.0 (2.2.0-release, 2026-12-26)
- Proposed: **2.3.0 (minor)**. The owner confirms it; the attempt file holds no number or notes from them.
- Range: 29 commits since the tag, merges left out.

## What sets the level

- b8f60ba "MH-01": the mats bar header and its Show header setting.
- 79c7044 "RV-TC": the Tool window scale setting.
- 2629173 "TB-02": Taught by on the recipe card. **Raised from patch to minor**: it is something new a player can use, though its subject names no setting.

No breaking change. The settings schema is still 7, no default key was removed (`proposal.flags` is empty), and no slash verb changed.

## Every commit

| Commit | Subject | Level (helper) | Reason |
|---|---|---|---|
| 6cc1ebd | README: Say the shopping list opens at a vendor with its mats already ticked | patch | player files changed, nothing new named |
| 4d86a68 | Sync docs with the code: 12 docs corrected, 3 questions filed | none | touches only paths .pkgmeta ignores |
| b7f7dc4 | TS4-1 + TS4-2: Test mode calls Bronze Tube not learned in Used in too, as its card does | patch | player files changed, nothing new named |
| fd02e89 | Check the debug log's coverage: 23 questions for the owner | none | touches only paths .pkgmeta ignores |
| b5a1d81 | Seeds (forever-matcats): 1.60.1.71619 frozen, 6 questions for the owner | none | touches only paths .pkgmeta ignores |
| eb4278f | Review the settings panel: 14 questions for the owner | none | touches only paths .pkgmeta ignores |
| a4908ed | Audit TradeCraft against standard v2.153.1: 8 findings, one High (TC-28) | none | touches only paths .pkgmeta ignores |
| bf0eca0 | Standard v2.153.1: Forever quirks catalog restamped, two questions filed | none | touches only paths .pkgmeta ignores |
| e7e4c20 | Smoke: the owner passed the 3 checks of the header icons | none | touches only paths .pkgmeta ignores |
| 158ce47 | MH-02: The mats bar header's switch is two icons at the right, at every width (#7) | patch | player files changed, nothing new named |
| abdf3c3 | Smoke: the owner passed the 12 checks of the mats bar header and Taught by (#7, #8) | none | touches only paths .pkgmeta ignores |
| 3e53bf1 | REV-FIX: Split the Taught by row's place out of taughtLines (CCN 16 to 13) (#8) | patch | player files changed, nothing new named |
| bec2f23 | REV-FIX: Clear the header with upward flyouts and tidy a pattern's sources (#7, #8) | patch | player files changed, nothing new named |
| 7f61ccb | DOC-01: Document the mats bar header and Taught by, with their smoke rows (#7, #8) | patch | player files changed, nothing new named |
| 2629173 | TB-02: Say who teaches an unlearned recipe on the recipe card (#8) | patch | player files changed, nothing new named |
| b803bac | TB-01: Work out who teaches a recipe not learned yet (#8) | patch | player files changed, nothing new named |
| ad04386 | RV-01: Re-vendor LibKa0s v1.150.0 for RecipeTaught (#8) | patch | reads as a fix, re-vendor or wording change |
| b8f60ba | MH-01: Give the mats bar a header with a Character | Account switch (#7) | minor | adds default key(s) header |
| 93dafe4 | PLAN: mats bar header and Taught by, design and plan (#7, #8) | none | touches only paths .pkgmeta ignores |
| aa78b7a | R2-TC: re-vendor LibKa0s v1.149.0 and name this addon's own tool windows | patch | reads as a fix, re-vendor or wording change |
| 72a6e19 | Smoke: the owner passed the 6 checks of the 2026-12-28 issue batch | none | touches only paths .pkgmeta ignores |
| 9558494 | TC-144: read source rows, mining veins and chance text from LibKa0s | patch | player files changed, nothing new named |
| 79c7044 | RV-TC: re-vendor LibKa0s v1.148.0 and add Tool window scale | minor | reads as something new a player can use |
| cb4c299 | Link the README's License, Standard and Tests badges (LibKa0s#174) | patch | player files changed, nothing new named |
| 244b3d0 | Re-vendor LibKa0s v1.145.0: no change in game | patch | reads as a fix, re-vendor or wording change |
| 9a7fe24 | Re-vendor LibKa0s v1.144.0: WebP is binary, no change in game | none | touches only paths .pkgmeta ignores |
| d12ece9 | Showcase: publish to CurseForge | patch | player files changed, nothing new named |
| 780bd22 | Showcase: render the deck | none | touches only paths .pkgmeta ignores |
| 49f2070 | Re-vendor LibKa0s v1.143.0: no visible change | patch | reads as a fix, re-vendor or wording change |

## Release notes

Drafted by the version step of this run and checked there for AI phrasing. Accepted answers may call for a new draft.

- Added a header to the mats bar with two icons that switch its counts between this character's bags and your whole account, in combat too; Show header on the Mats bar page's Look tab removes it
- The card of a recipe you haven't learned now opens with Taught by: the nearest trainer your faction can use, or the pattern that teaches it and where to get that. Click it for a waypoint
- Nodes that share a name are now one row in a mat's sources, and its waypoint goes to the nearest of all their spawns
- Very rare drops show their real chance, such as 0.03%, instead of <0.1%
- Added Tool window scale under Settings → General → Window, which resizes the skin picker and the debug, copy and performance windows

As one cell:

```
- Added a header to the mats bar with two icons that switch its counts between this character's bags and your whole account, in combat too; Show header on the Mats bar page's Look tab removes it<br>- The card of a recipe you haven't learned now opens with Taught by: the nearest trainer your faction can use, or the pattern that teaches it and where to get that. Click it for a waypoint<br>- Nodes that share a name are now one row in a mat's sources, and its waypoint goes to the nearest of all their spawns<br>- Very rare drops show their real chance, such as 0.03%, instead of <0.1%<br>- Added Tool window scale under Settings → General → Window, which resizes the skin picker and the debug, copy and performance windows
```

No perf sentence for now: TradeCraft ships `tests/perf.lua`, and the trial run measured it.
