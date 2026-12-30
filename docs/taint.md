# Taint notes — Ka0s TradeCraft

What TradeCraft touches on Blizzard's side, and why none of it can taint a protected path. This
page holds the hub's Taint Notes section, spilled here once it passed 60 lines (documentation-§3);
[ARCHITECTURE.md](ARCHITECTURE.md) keeps a pointer.

- Every frame is a plain insecure frame; the binding button is a plain `Button`, not a secure
  template, so no protected call is reachable from it.
- Nothing writes a field onto a Blizzard frame. The recipe-list pips (the plan's M3) keep each row's
  decoration in a weak-keyed side table, parent only our own frames to the row, dim with our own
  texture rather than the row's alpha, and hang on through `ScrollUtil.AddInitializedFrameCallback`
  (keyed to `NS.RecipeList` as its owner: the stand-down unregisters it, `Compat.RemoveRowInitializer`,
  slash-commands-§7, and the stand-up registers it again; a registry that refuses keeps it, and it
  returns at once while stood down) and a `HookScript("OnShow")` on the list, which has no undo and
  stays, gated. The recipe row's tooltip hooks nothing on the row (2026-12-13 TC-35, which retired
  round 4's per-row `HookScript` on OnEnter and OnLeave and TC-34's re-hook cap), and no frame of
  ours takes the mouse over any part of it (2026-12-13 TC-37: TC-35's `cover`, a mouse-motion frame
  over the row with its clicks off and the motion passed on, held the mouse focus on WoW Forever and
  the row's clicks were lost). The hover is found by a throttled poll: one OnUpdate on `watcher`, our
  mouse-less frame on the list, every `C.RECIPE_LIST.HOVER_POLL` (0.05 s) while the list shows and
  the addon stands up, reading `row:IsMouseOver()` on the decorated rows and `GetMouseFoci()` for
  the one under the pointer (`Compat.MouseFocusWithin`: the focus must be the row or its child, so a
  menu or window over the row keeps the pointer and its tooltip; reads, nothing written).
  The row's scripts, clicks and highlight are the client's alone, and the poll only calls
  LibKa0s-Tooltip-1.0 (it is stopped while stood down and while the list is hidden). Round 5b: the one call
  on the client's row is its Label's text color (the recipe's difficulty color), a color call as a
  skin primitive makes (skinning-§7): the client's own color is read first and kept in the side
  table, never on the row, and given back with no band, with the row bare and on the stand-down.
  Round 5d adds one more of the same kind: the alpha of the row's `Count` (the client's `[N]` after
  the name), 0 while our pip shows, the client's alpha kept in the side table and given back with
  pips off, the row bare and on the stand-down; its text is never touched. 2026-12-13 TC-38 adds
  the last of the kind: the mouse flag of the row's `SkillUps` button (the client's skill-up mark,
  the X/Y prefix at the row's left), off while the row is decorated (`SetMouseMotionEnabled(false)`
  and `SetMouseClickEnabled(false)`, else `EnableMouse(false)`), so the pointer falls through to the
  row: the client's "chance of gaining skill" tooltip never opens there, the poll shows ours, and a
  click on the prefix selects the recipe. It is applied again on each row init, and the client's own
  state (read first, kept in the side table, never on the row) is given back with the row bare and
  on the stand-down. Why it does not taint: the mark is an insecure, unprotected client frame, a
  mouse flag is frame state the client's Lua never reads back as a value, and no script is set or
  hooked and no field is written, so nothing of ours runs in the client's execution path; the
  setters work in combat on an unprotected frame. The poll's take-back of GameTooltip from the mark
  stays as a safety net. No frame of ours covers the prefix. The tooltip's mini skill bar is a frame of ours parented to GameTooltip (creating
  a child writes no field on it), hidden on the row's leave and by one `HookScript("OnHide")`
  post-hook on GameTooltip, made once. The Recipe tree
  (v0.2.0's M2) is one window of ours, always parented to UIParent; docked, it is only anchored to
  ProfessionsFrame's right edge (past other addons' side tabs, read on every host show through
  pcall-guarded geometry reads). A 1x1 follower frame of ours, parented to ProfessionsFrame, drives
  the docked window through its own OnShow / OnHide; nothing is hooked on ProfessionsFrame and
  nothing is written to it. The side button (`NS.TreeReopen`), shown on that edge with the window, is a
  CheckButton of ours made from the client's side-tab template and parented to ProfessionsFrame
  (round 5), as the follower is and as ForeverCore's tabs are: creating a child writes no field on the
  window. It follows the same follower and the window's own OnShow / OnHide, with no hook and no
  OnUpdate. To
  find its slot it only reads other addons' side tabs (`Compat.EdgeColumn`: shown, non-forbidden
  frames, every geometry read pcall- and secret-guarded); it never writes to or hooks them.
  The window's library Footer runs LibKa0s-Core's pixel watch, and each window of ours is that
  watch's stop (`NS.MakeFooter`'s `pixelStopAt = parent`, LibKa0s-Core `PixelStop`, CorePixel 3,
  [LibKa0s#132](https://github.com/tusharsaxena/LibKa0s/issues/132), shipped in v1.129.0): the walk
  post-hooks `SetScale` on our window alone and ends there, inclusive, whoever starts it (the Footer,
  a skin edge under the window). The window is UIParent's in both placements (v0.2.0's M3), so the
  walk never reached ProfessionsFrame before the stop either; now it does not reach UIParent's
  `SetScale` (pinned by `tree chrome: the Footer's pixel watch never reaches ProfessionsFrame (TC-07
  retired)`, `tree chrome: the Footer's pixel watch stops at our window (LibKa0s#132)` and `shopping
  window: the Footer's pixel watch stops at our window`). The one Blizzard touch left is UIParent's
  `OnSizeChanged`, which the library `HookScript`s once for every Ka0s window (it writes no key), so
  a UI scale change still re-lays the hairline. The selection comes from an EventRegistry callback owned by
  `NS.RecipeTree`, unregistered on stand-down. The item link's Alt+click (M5) is a `hooksecurefunc`
  post-hook on the global `HandleModifiedItemClick` (never a replacement), made once; its body runs
  under pcall, returns at once while stood down, and opens the window only for Alt alone, so a
  Shift-click's chat insert is never touched. The reagent badges (M4) post-hook the
  SchematicForm's `Init` with `hooksecurefunc` and register for its `AllocationsModified` callback
  under `NS.ReagentBadges` as owner (the form's own CallbackRegistry, Auctionator's path), keep each
  slot's badge in a weak-keyed side table, parent it to the slot, and walk the slot pool through a
  pcall-guarded `EnumerateActive` (every field read off the form or a slot is pcall-guarded too,
  and a forbidden form or slot is skipped); their two buttons are our own, parented to the form.
  Both hook bodies run under pcall, so an error reaches the debug console, never Blizzard's `Init`
  path. The callback sits in the form's CallbackRegistry, so its isolation rests on that registry:
  Retail's `TriggerEvent` runs callbacks through `secureexecuterange`; WoW Forever's is confirmed by
  `/tc probe`'s `secureexecuterange` fact and smoke row BADGES-4 (craft after changing an
  allocation, no taint). The lead ratified the route at the start of M5 (the plan's M4 decisions).
- Never `C_TradeSkillUI.CraftRecipe`, never `CraftingPage:Init`, never `ShowUIPanel` on a Blizzard
  panel.
- Numeric API reads go through `NS.Compat` with `IsSecret`. The item tooltip's hook (the plan's M7)
  is LibKa0s-TooltipBlock-1.0's TooltipDataProcessor post call (or a GameTooltip
  `OnTooltipSetItem` HookScript): it skips a forbidden or comparison tooltip and a secret item id,
  only appends lines (never SetOwner, never Show), runs under the block's guard, and never loads
  ForeverDB.
- The item tooltip our own surfaces show (a mats-bar slot, a reagent or mat row; v0.2.0's M7, owner
  ruling 8) owns GameTooltip for our own element only (LibKa0s-Tooltip-1.0 `Own`), fills it through
  `SetItemByID` and `AddLine` under pcall, skips a forbidden tooltip and hides it only while our
  element still owns it (`HideFor`). TradeCraft writes no field onto GameTooltip (what a surface adds
  is kept in a weak-keyed table keyed by our own element; the post call reads GameTooltip's owner,
  pcall- and secret-guarded, against that table to leave our own tooltips without the block, and
  only while one of our tooltips is up); LibKa0s-Tooltip-1.0's placer keeps its
  own private `__ka0sTip` record on the tooltip it places (library-owned, read by its `Replace`), as
  v0.1.0's `ShowLines` path already did. That covers every `PlaceOr` / `PlaceBeside` call (the item
  tooltip of the mats-bar slots and the tree rows) and `ShowLines` (`libs/LibKa0s/Tooltip.lua`,
  Tooltip API version 2). The write is the vendored library's, not TradeCraft's: the library
  publishes no placer that keeps the record in a side table, and TradeCraft never edits `libs/`.
  The field is a plain table the client never reads. This is the plan's own Global Constraint (no
  field on a Blizzard frame), not a rule of the standard, so it is a note here rather than a
  register row (decided 2026-12-04 at the v0.2.0 M7 review; moved out of the register by the
  v0.2.0 audit, TC-13). Re-check at every re-vendor of LibKa0s: a placer that keeps its record in a
  weak-keyed table retires this note (to be raised with LibKa0s by the owner). GameTooltip is not
  protected, so it opens in combat; the block keeps its own combat rule. The mats bar's flyout opens on a hover out
  of combat only, and its slots, like the bar's, are plain buttons. So are the two sides of the bar
  header's switch (`modules/MatsBarHeader.lua`): they write one of our settings and lay our own frames
  again, so the switch works in combat.
- `BuyMerchantItem` (the shopping window, M7) runs only inside its Buy button's OnClick, never in
  combat, once per ticked row of a snapshot (never more calls than ticked rows), each after the
  merchant slot is read again, for min(n, stock, the most one purchase takes). Nothing else buys.
- `/tc probe` reads presence by type and calls nothing it reports on; its recipe rows read the
  selected recipe's `GetRecipeInfo` fields and skill through `NS.Compat`.
- The recipe card (v0.2.0's M5) only reads: `GetRecipeInfo`'s fields, the profession's `skillLevel`,
  `C_Item.GetItemSpell` / `C_Spell.GetSpellDescription`, `C_Item.GetItemInfo`'s sell price and
  Auctionator's `GetAuctionPriceByItemID`, each through `NS.Compat`, secret-guarded and (the API and
  spell reads) under pcall; its skill bar and lines are our own frames. Nothing is stored.
- "Show in Professions" (the tree row menu, v0.2.0's M4) calls `C_TradeSkillUI.OpenRecipe` alone,
  through `NS.Compat.OpenRecipe` under pcall: a documented C call whose answer Blizzard's own event
  handler acts on, so nothing of ours touches the Professions window. It is offered only for a
  learned recipe, with the API present, out of combat and with no linked or guild profession open,
  refused in combat and while stood down, and `C.NAV.SHOW_IN_PROFESSIONS` turns it off if smoke row
  NAV-6 sees taint. The row menu itself is LibKa0s-Widgets' shared `ContextMenu` (our own frames),
  closed through its `CloseMenu` when the window that opened it hides or the addon stands down. The
  mats bar's slot click opens the Recipe tree's mat view (round 3 R4): plain frames, so it works in
  combat with nothing protected.
