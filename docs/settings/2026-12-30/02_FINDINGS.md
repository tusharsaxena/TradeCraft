# 02 Findings: Ka0s TradeCraft settings (2026-12-30)

Evidence is `file:line` at `a4908ed`. `SC` is coverage, `SL` layout, `SR` words. The decision for each is in `03_PROPOSAL.md`.

## Coverage now

The mats bar is covered in depth, and every color, font, border and background goes through a skin token. The other surfaces have on and off switches but few for size, opacity or what they show. No `## Fixed by design` section exists in `docs/settings-panel.md` yet, so what stays fixed is not written down.

## Missing (SC)

| ID | What has no control | Evidence | Decision |
|---|---|---|---|
| SC-1 | The scale of the Recipe tree, the shopping window and the tracker. Master scale reaches only the mats bar | `modules/TreeChrome.lua:624` | D-1 |
| SC-2 | The tracker's opacity, and whether it stays up in combat. It is a display that sits over play | `modules/Tracker.lua:441` | D-2 |
| SC-3 | How long the Ready to craft toast stays, and where it appears. The toast is made with no duration, no drag and no saved place, so it always shows for 8 seconds at the library's default spot | `modules/TrackerToast.lua:215` | D-3 |
| SC-4 | The profit on a recipe row and the difficulty color of its name. The only way to lose either is to turn the counts off too | `modules/RecipeList.lua:848` | D-4 |
| SC-5 | The source badges on the reagents | `modules/ReagentBadges.lua:262` | D-5 |
| SC-6 | Which of its two lines the item tooltip block shows | `modules/Tooltip.lua:197` | D-6 |
| SC-7 | The list of what stays fixed on purpose (options-ui-§27) | `docs/settings-panel.md:280` | D-7 |

No player has asked for any of these: the one open GitHub issue is the Retail port (#2), and the comments journal has no file for TradeCraft.

## Misplaced (SL)

| ID | Finding | Evidence | Decision |
|---|---|---|---|
| SL-1 | Mats bar > Look has two sections over the 12-row ceiling: Slots with 17 rows and Bags count with 13 (options-ui-§34) | `settings/PageMatsBar.lua:399` | D-8 |
| SL-2 | Six of the Slots rows are not about slots: Show counts leads the two number sections, and five rows are about category names (options-ui-§31) | `settings/PageMatsBar.lua:409` | D-8 |
| SL-3 | Under the grid layout the Flyout sections vanish from two tabs, and Look gives no line saying which choice hid its own (options-ui-§22, SHOULD) | `settings/PageMatsBar.lua:90` | D-8 |

## Badly worded (SR)

| ID | Finding | Evidence | Decision |
|---|---|---|---|
| SR-1 | The sidebar names Recipe list, Recipe tree, Mats bar and Shopping and tracker are not in Title Case (options-ui-§21), and the page Defaults tooltips do not follow the glossary pattern. The Recipe list one leaves out Profession window, which it also resets (options-ui-§13) | `settings/Pages.lua:197` | D-9 |
| SR-2 | 75 drawn rows do not say their default, while the library's rows beside them do (options-ui-§32) | `libs/LibKa0s/OptionsDefaultLine.lua:12` | D-10 |
| SR-3 | The popup of Reset all settings leaves out "or added", so it does not warn that lists the player made go too (options-ui-§12, MUST) | `settings/General.lua:23` | D-11 |
| SR-4 | One label is over 40 characters (48) and one names an addon folder, ForeverDB_Full | `settings/Pages.lua:93` | D-12 |
| SR-5 | Mats bar > Layout uses words the glossary rules out (Bar grows, Wrap grows, Icons grow, Gap, Close after leaving, Column holds up to, and a bare Sort), and Close after leaving stays live while Opens on is On click, where it does nothing | `settings/PageMatsBar.lua:163` | D-13 |
| SR-6 | Mats bar > Look has one label over 40 characters (43), four switches without Show, no Needs line for a row that waits on a switch other than the bar's own, and Category accents stays live while Show category names is off | `settings/PageMatsBar.lua:420` | D-14 |

## Upstream items

None. Toast already takes a duration, a drag test and a saved place, and the Options module takes a default stamp on a host row.

## Side findings

- `modules/TrackerToast.lua:19` says a left drag places the test mode toast, but the toast is made without the drag test (`modules/TrackerToast.lua:215`), so it cannot be dragged. D-3 makes the comment true. If D-3 is refused, the comment is wrong and should go.
- `docs/settings-panel.md:47` speaks of Scale rows of the tree and the other windows. Only the mats bar has one. D-1 makes it true.

## Taste notes

Not questions, and nothing is planned for them.

- *Pips* is the addon's own word for the counts. The tooltip explains it.
- *Profession window* as a label says which window, not that the row picks who styles it. The tooltip does.
- Mats bar > Order has one list and no heading, which reads fine.

## For another part

- The fade of the profession chooser is audit row TC-30, the docs hub list is TC-31 and the header icon tooltips are TC-32 (`docs/audits/2026-12-30/02_DEVIATIONS.md`). They are asked there and not here.

## Carried forward

Ruled in `docs/settings-rework/2026-12-09/` and not asked again:

- When the bar shows keeps its label and its values, which overlap General visibility. Aligning them needs a migration (S-3).
- The Never show editor stays live under Only my Always show list (S-6).
- The Have mats filter's Hide dims until hiding is proved safe on WoW Forever (S-4).
- Shopping and tracker stays one tab with two headings, so its one-row section stands.
- The Mats bar page asks before its Defaults runs.
- The hand-written backdrop and border block is a documented deviation (options-ui-§16).
