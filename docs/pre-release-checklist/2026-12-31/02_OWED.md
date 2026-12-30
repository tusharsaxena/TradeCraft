# TradeCraft: owed before the release, 2026-12-31

## The owner, in game

Three smoke rows (B8), all new since 2.2.0 and blank. Run each or rule it, and write the result on its line.

- CARD-22, `docs/smoke-tests.md:898`: a gathering node's required skill, read from ForeverDB
- TEST-12, `docs/smoke-tests.md:1378`: the sample Bronze Tube reads Not learned everywhere
- FADE-10, `docs/smoke-tests.md:1729`: the windows Tool window scale names, each opened

One capture (B11): the item tooltip's fill runs changed code (`modules/Classify.lua`, `core/Format.lua`, `modules/RecipeCard.lua` and the
vendored source rules), and no capture is newer. Follow the steps of `/tc perf` while you point at mats in your bags, then record it with
`/dev-copilot:wow-perf-analysis`. You may waive it for this release instead, as you did for 2.2.0.

## The owner, a decision

Confirm version 2.3.0 (03_VERSION.md).

These 14 block the release by themselves, and the battery waits for them. For a debug row, a ruling that the flow stays out of the log, written
in docs/debug.md, closes it too. The unsafe one can only be fixed. You may also waive TC-28.

- `TC-28` (core/TradeCraft.lua:229): Should a disabled TradeCraft stop switching off EllesmereUI's Profession Tabs at login (05_EXECUTION_PLAN.md row 1, slash-commands-§7 MUST, High, with its missing test TC-28a)? Recommended: Yes: it changes another addon's saved settings after the player turned TradeCraft off.
- `DEBUG:unsafe:core/TradeCraft.lua:OnSharedFeatureEvent` (core/TradeCraft.lua:58): Stop eight debug sites building their text while logging is off? Recommended: Yes. The cost is tiny, but the rule allows none.
- `DEBUG:missing:modules/Known.lua:Refresh` (modules/Known.lua:58): Say why a profession's learned recipes were not recorded, and how many were? Recommended: Yes. Known recipes decide the blue marks and what the tree offers, so a wrong mark starts here.
- `DEBUG:missing:modules/RecipeList.lua:Repaint` (modules/RecipeList.lua:1209): Write one line for what the recipe list's marks show? Recommended: Yes. The marks are the addon's main feature, and "no numbers on my recipes" cannot be explained today.
- `DEBUG:missing:modules/ReagentBadges.lua:paint` (modules/ReagentBadges.lua:339): Write one line for the source tags on a recipe's reagents? Recommended: Yes. A missing tag is a likely report, and the item id is what is needed to look into it.
- `DEBUG:missing:modules/Classify.lua:RequestSources` (modules/Classify.lua:102): Say when ForeverDB is asked for, waits for combat to end, or is refused? Recommended: Yes. Sources, tags, vendors and prices all depend on this load, and held work has to show in the log.
- `DEBUG:missing:modules/RecipeTree.lua:hostShown` (modules/RecipeTree.lua:679): Say why the Recipe tree opened, or stayed closed, with the Professions window? Recommended: Yes. "The tree does not open" is one of the likeliest reports, and four different settings can cause it.
- `DEBUG:missing:modules/TreeView.lua:rebuild` (modules/TreeView.lua:646): Write one line for what the Recipe tree built? Recommended: Yes. The standard asks for one line per recompute of a view, and the tree is the addon's largest one.
- `DEBUG:missing:modules/Shopping.lua:Add` (modules/Shopping.lua:158): Say what adding a recipe to the shopping list did, and why when it added nothing? Recommended: Yes. Which mats count as sold by a vendor is the question behind most shopping list reports.
- `DEBUG:missing:modules/Shopping.lua:reconcile` (modules/Shopping.lua:89): Trace entries leaving the shopping list, by the bags or by the player? Recommended: Yes. "My shopping list lost an item" cannot be answered today.
- `DEBUG:missing:modules/Shopping.lua:autoOpen` (modules/Shopping.lua:290): Say why the shopping window did, or did not, open at a vendor? Recommended: Yes. The window not opening at a vendor is a likely report with four possible causes.
- `DEBUG:missing:modules/ShoppingWindow.lua:buy` (modules/ShoppingWindow.lua:393): Say what the Buy button bought, and why it bought less or nothing? Recommended: Yes. It is the one place the addon spends the player's gold.
- `DEBUG:missing:modules/Tracker.lua:Check` (modules/Tracker.lua:157): Trace recipes being tracked and untracked, and the "Ready to craft" message? Recommended: Yes. "I never got the message" has no answer in the log today.
- `DEBUG:missing:modules/MatsBar.lua:Refresh` (modules/MatsBar.lua:738): Say when and why the mats bar shows or hides, and what it found? Recommended: Yes. "My mats bar is gone" is one of the likeliest reports, and five settings can cause it.

These 43 change files, so the verdict stays blocked until each is answered; `leave` is an answer:

- `STD:comments:client-quirks §4` (core/Compat.lua:338, modules/ReagentBadges.lua:47, tests/test_reagent_badges.lua:578): May three code comments that cite "client-quirks §4" be corrected to the standard's citation form, "client-quirks-§4" (comment text only)? Recommended: Yes. The section exists (client-quirks has sections 1 to 6) and section 4 holds the forbidden-frame rule these comments mean; only the hyphen is missing (documentation-§6).
- `STD:docs/automated-tests/README.md:evaluated by bump-version` (docs/automated-tests/README.md:22): May the sentence that says bump-version evaluates the release gate be rewritten to name the commands that do it since standard v2.151.0? Recommended: Yes. automated-tests-§3 now says this for an addon; bump-version evaluates the gate itself only for a library.
- `TC-29` (core/Compat.lua:85): Should your 2026-12-16 ruling that TradeCraft may read and write EllesmereUI's settings get its row in the Documented deviations table (row 2, library-stack-§6 MUST, Low)? Recommended: Yes: add the row, no code changes.
- `TC-30` (modules/ProfessionChooser.lua:255): Should the TradeCraft or EllesmereUI chooser window fade in and out like the addon's other windows (row 3, standalone-windows Fading in and out, MUST, Low)? Recommended: Yes: a small change with a test.
- `TC-31` (docs/ARCHITECTURE.md:283): Should the docs hub also name docs/pre-release-checklist/ in its list of frozen folders (row 7, documentation-§3 MUST, Low)? Recommended: Yes.
- `TC-32` (modules/MatsBarHeader.lua:115): Should the tooltips of the mats bar header's Character and Account icons open centered above the icon (row 4, standalone-windows Tooltip placement, MUST, Low)? Recommended: Yes: one line, a test and a smoke row.
- `TC-33` (tests/perf_budgets.lua:454): Should the mats bar's Character and Account switch get its own frame-time check in the offline perf budgets (row 5, performance-§13 MUST, Low)? Recommended: Yes: and if it is over, fix the repaint rather than raise the budget.
- `TC-34` (DEPENDENCIES.md:17): Should three out-of-date facts in DEPENDENCIES.md and docs/performance.md be corrected (row 6, documentation-§7 MUST, Low)? Recommended: Yes.
- `TC-35` (docs/known-limitations.md:209): Should two code citations in docs/known-limitations.md name the function instead of a line number (row 8, documentation-§6 SHOULD, Low)? Recommended: Yes.
- `SETTINGS:gap:modules/TreeChrome.lua:window-scale` (modules/TreeChrome.lua:624): Should the Recipe tree, the shopping list and the tracker each get a scale setting? Recommended: Yes: window size is the most common thing a player wants to change.
- `SETTINGS:gap:modules/Tracker.lua:opacity-and-combat` (modules/Tracker.lua:441): Should the tracker get an opacity setting and a Hide in combat checkbox? Recommended: Yes: it is the one display besides the mats bar that sits over play, and the mats bar has both.
- `SETTINGS:gap:modules/TrackerToast.lua:duration-and-place` (modules/TrackerToast.lua:215): Should the Ready to craft message get a setting for how long it stays, and be movable? Recommended: Yes: a message that covers something cannot be moved today.
- `SETTINGS:gap:modules/RecipeList.lua:row-parts` (modules/RecipeList.lua:848): Should the profit and the name colors on recipe rows get their own checkboxes? Recommended: Yes: they are three separate marks on one row, and a player may want only one of them.
- `SETTINGS:gap:modules/ReagentBadges.lua:badges` (modules/ReagentBadges.lua:262): Should the source badges on the reagents (Vendor, Gathered, Crafted) get a checkbox? Recommended: Yes: they draw over the game's own window with no way to turn them off.
- `SETTINGS:gap:modules/Tooltip.lua:lines` (modules/Tooltip.lua:197): Should the Tooltips page let you pick which TradeCraft lines an item tooltip shows? Recommended: Yes: the standard names tooltip lines as something a player picks. It is a small change.
- `SETTINGS:gap:docs/settings-panel.md:fixed-by-design` (docs/settings-panel.md:280): Do you agree with the list of things that stay fixed on purpose, and should it be written into the settings doc? Recommended: Yes: internal limits, work timings and layout inside windows.
- `SETTINGS:move:bar/Look` (settings/PageMatsBar.lua:399): Should the long Look tab of the Mats bar page be split, with counts and names on a new tab? Recommended: Yes: nothing is lost, and each part is easier to find.
- `SETTINGS:words:all/page-names` (settings/Pages.lua:197): Should the page names in the sidebar be capitalized, and the tooltips of the pages' Defaults buttons follow one pattern? Recommended: Yes: the wording rule for all your addons, and the missing name is a real gap.
- `SETTINGS:words:all/defaults` (libs/LibKa0s/OptionsDefaultLine.lua:12): Should every setting's tooltip say its default value? Recommended: Yes: tooltip text only.
- `SETTINGS:words:general/Master controls` (settings/General.lua:23): Should the Reset all settings question warn that things you added are discarded too? Recommended: Yes: it is the fixed text for all your addons, and the reset does delete those lists.
- `SETTINGS:words:tree/Recipe tree` (settings/Pages.lua:93): Should two labels on the Recipe tree page be reworded? Recommended: Yes: labels only, nothing works differently.
- `SETTINGS:words:bar/Layout` (settings/PageMatsBar.lua:122): Should the Mats bar's Layout tab use the same words as your other addons? Recommended: Yes: players of several Ka0s addons then see one word for one thing.
- `SETTINGS:words:bar/Look` (settings/PageMatsBar.lua:244): Should the Mats bar's look settings be reworded, and say what each one needs? Recommended: Yes: a dimmed setting should say how to wake it.
- `SEED:forever-matcats:266138` (docs/seed-research/2026-12-30-forever-matcats/ANALYSIS.md:19): Which mats bar category should the new item Peculiar Fungus (266138) go in: Other, as now? Recommended: Leave it in Other. The game does not file it as an herb, and under Herb its source badge would say it is gathered with Herbalism, which nothing confirms. It resembles Ghost Mushroom (Herb), which the game does file as an herb.
- `SEED:forever-matcats:266139` (docs/seed-research/2026-12-30-forever-matcats/ANALYSIS.md:20): Which mats bar category should the new item Incendius' Fury (266139) go in: Elemental, or stay in Other? Recommended: Elemental. It is a scalding rune, closest to Fiery Core, Lava Core and Righteous Orb, which are Elemental although the game files them under Other.
- `SEED:forever-matcats:266140` (docs/seed-research/2026-12-30-forever-matcats/ANALYSIS.md:21): Which mats bar category should the new item Scholomance Ritual Candle (266140) go in: Other, as now? Recommended: Leave it in Other. The Enchant category holds only what the game files as enchanting materials, and no earlier ruling is close.
- `SEED:forever-matcats:266141` (docs/seed-research/2026-12-30-forever-matcats/ANALYSIS.md:22): Which mats bar category should the new item Radiant Power Crystal (266141) go in: Other, as now? Recommended: Leave it in Other. The crystals under Stone are ones mined from veins; nothing shows this one is, and under Stone its source badge would say it is mined.
- `SEED:forever-matcats:266142` (docs/seed-research/2026-12-30-forever-matcats/ANALYSIS.md:23): Which mats bar category should the new item Smoldering Hide of the Beast (266142) go in: Leather, or stay in Other? Recommended: Leather, beside Fel Hide and Pristine Hide. One catch: its source badge would then count it as gathered by Skinning, which is likely for a hide but not confirmed.
- `SEED:forever-matcats:266143` (docs/seed-research/2026-12-30-forever-matcats/ANALYSIS.md:24): Which mats bar category should the new item Hexxed Cloth (266143) go in: Cloth, or stay in Other? Recommended: Cloth, beside Mooncloth and Felcloth. Its own description compares it to mooncloth.
- `DEBUG:missing:modules/RecipeList.lua:startJob` (modules/RecipeList.lua:1061): Say when the Have mats filter is refused or gives up? Recommended: Yes.
- `DEBUG:missing:modules/Holdings.lua:Source` (modules/Holdings.lua:76): Say which addon counts the bank and alts, and when reading it fails? Recommended: Yes. Bank and alt counts were asked for by players, and a changed Loot History or Syndicator would fail silently.
- `DEBUG:missing:modules/ProfessionChoice.lua:MaybeAsk` (modules/ProfessionChoice.lua:127): Say when the TradeCraft or EllesmereUI question, or the skin picker, waits or is skipped? Recommended: Yes.
- `DEBUG:missing:modules/Tooltip.lua:Attach` (modules/Tooltip.lua:461): Keep three lines written at login so that they show once logging is turned on? Recommended: Yes. The change to another addon's option is worth seeing in a log.
- `DEBUG:missing:settings/Schema.lua:SchemaRuntime:bar.order` (settings/Schema.lua:187): Show the value in the log when a list or a color setting changes? Recommended: Yes. The library already takes a format function for this; TradeCraft passes none.
- `DEBUG:missing:core/WaypointSetup.lua:To` (core/WaypointSetup.lua:231): Log the refusals that only chat shows today? Recommended: Yes. A pasted log does not carry chat.
- `DEBUG:missing:diagnostics:lists` (modules/Diagnostics.lua:24): List the shopping entries, the tracked recipes and who draws the recipe rows in the diagnostics report? Recommended: Yes. Without the entries a report cannot show which item is wrong.
- `DEBUG:noise:modules/RecipeList.lua:finish` (modules/RecipeList.lua:1037): Write the Have mats count only when it changes? Recommended: Yes. It is the only repeating line the addon has.
- `DEBUG:noise:diagnostics:probe` (modules/Diagnostics.lua:139): Shorten the diagnostics report by listing only the game functions that are missing? Recommended: Yes. Only a missing one explains a bug, and half the report is spent on the rest.
- `DEBUG:missing:modules/Tooltip.lua:write` (modules/Tooltip.lua:349): Leave two side flows out of the log on purpose, and write that down? Recommended: Yes, leave them out. The report already gives the tooltip's hook and setting.
- `SIM:2026-12-14:TS-6` (docs/test-sim/2026-12-30/03_FIX_LIST.md:25): Should vendor prices in item tooltips, the Recipe tree and the shopping list use the game's coin icons, as the rest of TradeCraft does? Recommended: Yes, but it can wait: it only makes the look consistent, and the prices are right today.
- `DOCS:tests/run.lua:tc.barNeedleGlow` (tests/run.lua:96): May the comment in tests/run.lua that names the removed color token tc.barNeedleGlow be corrected (comment text only)? Recommended: Yes. The needle glow and its token were removed in round 4. The same words in the text value at line 102 are not a comment, so this leaves them as they are.
- `DEAD:core/Compat.lua:Compat.PlainBool` (core/Compat.lua:162): May the unused function Compat.PlainBool be removed? Recommended: Yes.
- `DEAD:settings/Schema.lua:NS.ResolvePath` (settings/Schema.lua:217): May the unused NS.ResolvePath be removed? Recommended: Yes.

Warnings to read:

- W1: 70 older smoke checks are not cleared; nine of them only need a `Result: retired` line (01_CHECKLIST.md).
- W2: one open enhancement, #2 (Retail port).
- W3: the screenshots are older than the mats bar header, Taught by and the settings added since.
- W5: six new trade goods have no ruled category; all six show under Other until you answer the SEED questions above.
- W6: seven Low audit rows, TC-28a to TC-34, asked above.
- W7: ten small debug rows, asked above.

## A command

- `/dev-copilot:wow-pre-release TradeCraft`, after the answers. It carries them out, then records the battery for 2.3.0 (B4, B15), and runs this check again. By hand the pieces are:
  - `/dev-copilot:wow-apply-fixes` for the TC rows you accept (B17, W6)
  - `/dev-copilot:wow-debug-coverage fix` for the DEBUG rows you accept (B18, W7)
  - `/dev-copilot:sync-docs` for the doc findings (B13), the comment at `core/ForeverDBSetup.lua:8` among them
  - `/dev-copilot:wow-settings` and `/dev-copilot:wow-validate-seeds` for the SETTINGS and SEED rows you accept (W5)
  - `/dev-copilot:wow-automated-tests release=2.3.0 commit` (B4, B15), last
- `/dev-copilot:wow-screenshot-showcase` (W3), if you want new screenshots.

## The bump

- B12: `/dev-copilot:bump-version 2.3.0`, once this check says ready.

## After the bump is merged and pushed

- B14: `/dev-copilot:wow-update-curseforge-project apply`, then this check again with `after-bump`.
