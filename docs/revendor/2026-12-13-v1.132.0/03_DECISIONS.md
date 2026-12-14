# Decisions: LibKa0s v1.131.1 -> v1.132.0

No owner is present. The run's brief (Ka0sAddonsCommonTasks `docs/2026-12-13-ISSUE_BATCH/`, item RV-TC) decides on the
owner's behalf: adopt LibKa0s#138 where test or sim draws the player, fix this repo's open LibKa0s#135 rows, and decide
the rest. The run makes no GitHub writes, so a decline the command would file as an issue is recorded here instead and
listed in the run's report.

| # | Candidate | Decision | Source | Reason |
|---|---|---|---|---|
| B1 | Kit 75 real-name guard over test mode | **adopt** (RV-TC) | run brief, step 4 | nothing draws the player today; the guarded case keeps it so |
| B2 | OptionsTabs 19 `muted` | not offered | this bundle | no switched-off section that stays reachable in a tab strip here |
| B3 | WidgetsHeader 5 minimize mark and `W.Fold` | **not now** (recorded, no issue filed) | run brief | no window here has a minimized state; the standalone-windows rule and HUD rollout are upstream follow-ups the lead files at M4 |
| B4 | WidgetsFramePick 1 | not offered | this bundle | TradeCraft anchors to no other frame |
| C1 | LibKa0s-Sim-1.0 | settled decline | `modules/TestMode.lua` | no simulator; nothing changed the premise |

Class A items (Perf 19's client line, the Lock frame sentence, SkinEUI 5) are delivered, not offered. No candidate was
left unreached.

## LibKa0s#135 rows for this repo (the run brief, step 5)

Verified at the branch point (`15871c9`) before any change:

| Row | State at the branch point | Done here |
|---|---|---|
| S-2 | open: `settings/PageMatsBar.lua:172` and `:185` draw the backdrop and border swatches with no Use class color beside them; `defaults/Profile.lua:68-69` stores no companion | `bar.backdropColorClassColor` and `bar.borderColorClassColor` (default off, player-scoped) beside each swatch, resolved through `NS.FollowColor` (class, then the skin, then the swatch), the owner's ruling (no deviation) |
| G-31-follow-up | open: `settings/Pages.lua:36`, `:58`, `:126-138` name the only tab of Recipe list, Recipe tree and Shopping and tracker *General*, though none holds a switch, identity or acts; `settings/Pages.lua:12`, `docs/common-tasks.md:9` and `docs/settings-panel.md:20` cite options-ui-§13 for "every feature page's first tab is General", which it no longer says | the three tabs renamed for what they hold (*Recipe list*, *Recipe tree*, *Shopping and tracker*); the three citations corrected to the v2.129.0 rule |
| SD-1 | open: `Compat.OnSpellLoad` (`core/Compat.lua:862`), `NS.SkinPanelIgnored` (`core/SkinSetup.lua:173`), `TC.SetMarkEnabled` (`modules/TreeChrome.lua:179`) and `Chrome:SetActionsShown` (`modules/TreeChrome.lua:399`) have no caller | the four deleted with their doc mentions; `Compat.ItemUseText` kept |
