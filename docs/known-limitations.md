# Known limitations — Ka0s TradeCraft

What TradeCraft does not do yet, or does only on an assumption the client has not confirmed. This
page holds the hub's Known Limitations section, spilled here once it passed 60 lines
(documentation-§3); [ARCHITECTURE.md](ARCHITECTURE.md) keeps a pointer.

- The mats bar scans bags 0..4, and the reagent bag only where the client defines one (unconfirmed
  on WoW Forever, [forever-quirks.md](forever-quirks.md)); the bank is not scanned. A locked bar with
  nothing to show hides, except under Bar shows Only my Always show list with that list empty, where
  it shows a hint line instead, and while its header's switch is on Character and Account can be
  picked, where the header stays up alone so the switch can go back. Under Flyout growth direction Auto the flyout opens up or down by the screen half
  its button sits in (sideways on a bar growing up or down), not by measured room; a fixed direction
  is set on the Layout tab. Maximum items in one column (6) and Items per row after that (4) set its shape, the biggest
  stack next to the button. It is clamped to the screen (a long category near a screen edge is
  pushed back on screen rather than reopened the other way).
- The mats bar's header (TradeCraft#7) sits on top whichever way the bar grows, and a flyout has none.
  A bar too narrow for the title and the switch's two icons shows the icons alone, and is never narrower than them,
  so a one-icon bar can be wider than its icon. With an older Syndicator that cannot list the account
  the Account side is disabled, and its tooltip still names the two addons. A flyout opening up from the
  bar's top row stands over the header, so it sits a header's height further from its button, and closes
  no sooner than 0.3 s after the pointer leaves; one opening up from a lower row, or pushed back on
  screen at the top edge, can still cover the switch.
- The mats bar's grid never wraps (Buttons before wrap and Wrap growth direction are hidden under it) and does
  not mirror: Growth direction Left lays it as Right, and Up as Down; it takes only whether the bar runs
  across or down (the window redo's R5).
- The mats bar's item quality (Slot border color Item quality, the flyout's By quality sort) reads
  `C_Item.GetItemQualityByID`, else `C_Item.GetItemInfo`'s third answer, and its color
  `C_Item.GetItemQualityColor`, else `ITEM_QUALITY_COLORS`; none is verified on WoW Forever
  ([forever-quirks.md](forever-quirks.md), `/tc probe`). With neither quality read, a quality edge
  never shows and the quality sort falls back to most held.
- The mats bar's shared slot border (Look > Slots) draws over the library's 1 px HUD edge, never
  instead of it: Border style None still leaves that 1 px edge (the look design,
  ML-02). The bar's and the flyout's own border blocks offer no border style picker; at thickness 0
  they follow the skin's bar border (a register row in [ARCHITECTURE.md](ARCHITECTURE.md)).
- The mats bar's own categories (the window redo's R6) take the Other family's accent and keep their
  full name under Label text Short name; at most 12, each up to 24 letters. An Always show item's
  count is the bags' alone, so a mat in the bank still reads 0, grayed.
- The Mats Bar page's When the bar shows (`bar.show`, Mats Bar > General > Visibility) and General
  visibility on the General page > Master controls both apply: a bar set to out of combat only or on
  hover still follows the Master row, and Out of combat only under a Master Only in combat never shows
  the bar. Folding one into the other is a schema reshape that
  waits on the owner's ruling (the window redo's R5).
- The Recipe tree's root band selects on a plain click (the recipe card comes back) and folds only
  on its chevron; a crafted reagent's band folds on a plain click. That narrows the design's "a click
  anywhere on the band folds" for the root alone, pending the owner's ruling (the window redo's R1).
- The tracker is 310 px wide, not the mockup's 270, its title fitted left of the lock, minimize,
  settings and close marks; the settings mark stays pending the owner's ruling (the window redo's R4).
- The bank and alts count only with Ka0s Loot History (recommended) or Syndicator installed; without
  either, counts are the bags alone. TradeCraft captures nothing itself (issues #1, #3). Loot History
  names a character without its realm on WoW Forever, so every character it knows counts; Syndicator
  is asked for the connected realms only. Equipped gear, auction listings, a guild bank and the
  warband bank never count for the recipe list. The pip, the tracker's ready-to-craft and the recipe card
  stay bags-only ("craft now"). The mats bar's account mode (Count the whole account, 2026-12-24)
  counts this character's and the alts' mail and auctions too, but only as of each character's last
  mailbox or auction house visit (the data addon's capture rule), so an expired or sold auction or
  mail taken on another device shows until that character visits again; with Syndicator it needs a
  build offering `GetAllCharacters` and `GetByCharacterFullName`, else the bar is bags-only. The guild
  bank, the warband bank and equipped gear never count there either. The Recipe tree's wider Have column (the chip's room) is chosen when a
  view is built: after turning Count the bank and alts on or off, or installing a data addon, it
  takes effect on the next `/reload`. The alts icon (`INV_Misc_GroupNeedMore`) is unconfirmed on the
  WoW Forever client (smoke ROWS-12). On the shopping list the bank and alts only hide an entry:
  one they cover stays stored, out of sight, until the bags cover it, and shows again when the
  setting goes off or that stock is used (only Remove, Clear, the window's − down to what the bags hold, or the bags
  take it off). Right after
  a bank withdraw, the data addon's old bank count can hide a row for a moment (smoke SHOP-15).
- A profession the character drops stays in the learned-recipe cache, so its recipes still count as
  known sub-recipes until the saved data is cleared. Pruning it waits on reading which lines
  `GetProfessions` lists on WoW Forever (a `/tc probe` fact; [forever-quirks.md](forever-quirks.md)).
- The trade-skill reads (`C_TradeSkillUI`'s parent line, learned list, schematic and linked/guild
  flags) are Retail's shapes, assumed on WoW Forever until `/tc probe` reads them
  ([forever-quirks.md](forever-quirks.md)).
- The kit's AceDB fake has no `char` table, so the data core suites seed `NS.db.char` themselves
  (`tests/datacore_env.lua`); the real AceDB provides it.
- The docked Recipe tree moves past other addons' side tabs only when they are children of
  ProfessionsFrame starting at its right edge, read when the Professions window shows (and once more
  on the next frame); a tab parented elsewhere, or one that appears while the window is already
  shown, is not seen until the next show (smoke row TREE-6). The v0.1.0 collapse tab is gone: the
  `Recipe tree ›` button opens and closes the tree.
- Docked, the Recipe tree is 820 px wide (round 3 R2; 720 since the window redo's decision 1) and not clamped to the screen,
  so it never covers the Professions window. On a narrow screen or at a large UI scale its card pane
  runs past the right edge (at the default scale on a 16:9 screen, about 1365 units across, a
  Professions window ending near 1040 leaves room for less than half of it); floating, it clamps. A
  fallback (float, or dock on the host's left, when the host's right edge plus 820 passes the screen)
  waits on the owner's ruling after the in-game check (smoke rows TREE-14, TREE-23, TREE-27). The fold mark
  (342 px folded) is the player's own way to keep it on a narrow screen.
- The Recipe tree's fold mark draws the declared `chevron-left` (open) and `chevron-right` (folded):
  the mockup's split-pane icon is not in the LibKa0s icon catalog, so the chevrons stand in, pending
  the owner's ruling (round 3 R2). With the pane folded the `Add to shopping list` button reads `Add to list`.
- `transfer` stays declared on CLAUDE.md's icons line and shipped under `libs/` after the Recipe
  tree's swap mark went (round 3 R2) and the used-in window with its own swap mark retired (R4):
  nothing draws it now, but pruning `media/icons` is a `libs/` edit, left to the next re-vendor.
  Dropping it from the declaration then is pending the owner.
- The Recipe tree has no back and forward marks. Spec decision 7 keeps TreeNav's history "where it
  still has a meaning (stepping between items shown), removed otherwise"; round 3 R4 read that as
  removed, since no back or forward mark exists to step with, and retired v0.2.0's history with the
  used-in window. Where it would matter is the mats bar: a slot click replaces what the Recipe tree
  shows, and only a recipe picked in the Professions list (or `Recipe tree ›`) takes it back. If the
  owner wants a step back, a one-step "previous root" kept in the Recipe tree and cleared on a recipe
  pick covers it without the full history. Pending the owner.
- Escape with both windows open relies on the same-frame rule (`GetTime()`): whichever of
  ProfessionsFrame and the tree hides first, the tree stays remembered open. Blizzard's
  `CloseWindows` order is unverified on WoW Forever (smoke row TREE-21).
- The design's "≈" on a rate read from the base ForeverDB is drawn as "~" (U+2248 fails the kit's
  glyph guard, which a skin face cannot draw), and it marks every rate while ForeverDB_Full is not
  loaded: ForeverDB carries no per-row "predicted" flag to tell an Era-sourced rate apart.
- A source line's waypoint needs ForeverDB loaded (its
  spots) and points at the nearest spot on the player's continent; a container has no spot, and a
  source only on another continent gets the first spot with no distance.
- The pip colors are skin owner tokens, not rows.
- The Have mats filter dims the recipes you hold no mats for; it does not hide them, even with
  `list.filterMode = "hide"`, until a safe path into the recipe list's data provider is measured on
  WoW Forever ([forever-quirks.md](forever-quirks.md)). Its on/off is for the session.
- The recipe-list pip and the Have mats chip are anchored by the Retail layout, checked against
  wow-ui-source@7e99107 ([forever-quirks.md](forever-quirks.md)): the pip left of the row's label,
  the chip above the Filter dropdown. On Retail's layout the space left of the label is the row's
  skill-up difficulty icon (`SkillUps`), so the pip may cover it; the plan anchors the pip there to
  keep the right edge free for SkillUpForever, and the owner rules on moving it once smoke row
  ROWS-1 records what WoW Forever draws there. Their fit, beside SkillUpForever, is smoke rows
  ROWS-1 and ROWS-4.
- **EllesmereUI's profession restyle** also draws on the recipe rows (round 9): EllesmereUIBlizzardSkin's
  `Frames/EUI_BlizzardSkin_ProfessionTabs.lua` `DecorateRow` (:564-620) adds a 14 px recipe icon
  right of the row's `SkillUps` mark, moves the name onto it, colors it by item quality and draws a
  difficulty dot and a 34 px chance column in the 50 px it keeps at the row's right. The two cannot
  both style a row, so the player picks one per profile (R9-TC4, `profession.owner`): a chooser opens
  the first time the Professions window does while EllesmereUI could restyle it (not at login, never
  in combat), and the Recipe List page's **Profession window** row changes it later.
  **TradeCraft** turns EllesmereUI's **Profession Tabs** option off (`EllesmereUIDB.professionTabs`,
  account-wide: its recipe icons, skill-up chance, SKILL UP panel, profession tabs and its Most
  profitable and Unlearned lists go with it) and needs a reload, since EllesmereUI reads it when it
  loads. **EllesmereUI** leaves that option on and TradeCraft paints no row (no count box, profit,
  name color or owned hint); the row tooltip (with profit), the Have mats chip and dim, the row menu
  entries, the reagent badges and buttons, the Recipe tree, the shopping list and the tracker stay.
  The option is account-wide and the choice per profile, so each login and profile change writes
  the profile's choice back and offers a reload when it changed it; while TradeCraft is disabled it
  writes nothing, and enabling it applies the choice. Until that reload, and while a
  profile has not answered, TradeCraft steps aside as R9-TC3 did: no profit on the row and the pip at
  the row's right, 51 px in (a pip wider than 18 px can reach the end of a name EllesmereUI cut to
  its room). Closing the chooser with × asks again at the next session's first open. TradeCraft never
  writes EllesmereUI's Professions card (`reskinProfessions`); at Blizz Default nothing is asked. The
  chooser's EllesmereUI preview is TradeCraft's imitation of `DecorateRow`, not EllesmereUI's frames.
  The docked Recipe tree beside EllesmereUI's side lists is unverified. Smoke rows ROWS-22..23 and
  CHOOSE-1..8. SkillUpForever's own placement is unchanged (ROWS-4).
- The **SKILL UP** panel under the recipe in the details pane (the chance of a skill point with the
  orange / yellow / green / gray breakpoints) is EllesmereUI's, not TradeCraft's; TradeCraft's skill
  bar is on the Recipe tree's card and in the recipe row's tooltip.
- The reagent badges and their buttons are placed by Retail's layout (wow-ui-source@7e99107): each
  badge across its slot's bottom 1..13 px, overlapping the bottom 6 px of the reagent name's box (a
  three-line name can touch it), the buttons under Auctionator's frame
  when it shows, else under the optional reagents or the Reagents block. Their fit on WoW Forever,
  beside Auctionator and ItemTree, is smoke rows BADGES-1 and BADGES-3.
- The base ForeverDB addon (some 17.5 MB) loads through LibKa0s-ForeverDB-1.0's scheduler, idle a
  few seconds after the loading screen, or on the next safe frame after the first recipe selected
  before that; in combat it waits for the fight to end. A badge's best source is its tooltip, not
  a line of text, because the slot has no room for one.
- The Have mats filter's work runs only while the recipe list is shown: a bag change with the window
  closed repaints nothing and starts no pass; reopening it repaints and passes again.
- The logo is a placeholder derived from Ka0s Search Master's shield (then Ka0s Item Search), pending the owner's art.
- The `LibKa0s icons:` line in `CLAUDE.md` keeps `volume-high` although TradeCraft has no sound row:
  it is one of the kit's library-drawn marks (`VendorSync.LIBRARY_MARKS`, the skinned sound picker's
  play button in `OptionsMedia.lua`) every host with a settings list declares, and the vendor gate
  goes red without it. Do not prune it at a re-vendor.
- The recipe card's skill thresholds come from LibKa0s-Recipes-1.0 (`min`, `yellow`, `gray`; green
  their midpoint) until `/tc probe` names WoW Forever's recipe-info fields for them and
  `C.SKILL_THRESHOLD_FIELDS` is filled (smoke row CARD-1); the bar and the chance hide only for a
  recipe neither knows. The player's skill is read for the recipe's own profession: without
  `C_TradeSkillUI.GetProfessionInfoByRecipeID` (unverified on WoW Forever) a recipe of a profession
  that is not open shows no bar or chance. The bar's four bands
  (the window redo's R2) are plain textures, not LibKa0s's W.Bar (its segments shade one hue).
- LibKa0s-Recipes-1.0's `min` is the recipe's MinSkillLineRank, not the rank its orange band starts
  at: it is 1 for 2,475 of the 2,491 recipes with thresholds. So for nearly every recipe the bar's
  orange band is an estimate, drawn as wide as yellow..gray and open-ended (its first number reads
  `<N`), and the card prints no "Skill range starts at" line; the chance is unaffected (it reads
  yellow and gray only). Two thresholds close together (or equal: 3 recipes have yellow = orange)
  hide the later number rather than draw it over its neighbor; the gray number and the first stay.
- A gathered reagent's line names its node's required skill only where ForeverDB has it for the object, or
  LibKa0s-Recipes-1.0's hand-curated GatherNodes lists the node's name (LibKa0s#176; fishing has none); any
  other node says its kind and no skill. Its zone is that of the nearest spot on the
  player's continent, none when every spot is on another one. The zone is read once per gathering
  row and kept until the player changes zone (ZONE_CHANGED_NEW_AREA), so walking across one zone
  toward another source does not move it.
- Who teaches a recipe (TradeCraft#8) comes from ForeverDB's trainers and from LibKa0s-Recipes-1.0's and
  ForeverDB's teaching items. Before ForeverDB is readable the row names the pattern, or "A trainer",
  with a note, and nothing here loads it. ForeverDB (2026.12.29.365) records trainers for 434 of its 2255
  recipes, and 64 have neither a trainer nor an item; the card then reads "none recorded", or has no section
  when neither source has a row for the recipe. Trainers and vendors of the other faction are left out, so a
  pattern only they sell reads "none recorded" too. Quests that reward a pattern are named only when nothing
  you can use sells or drops it, with no waypoint. No training price is shown. Of a pattern's sources past its
  vendors only the 40 likeliest are ranked by distance (`C.TAUGHT.RANK_MAX`). The order is kept until the
  player changes zone, so walking across one zone does not move it.
- "Not learned" rests on the learned-recipe cache, filled when a profession is opened. A recipe of a
  profession not opened yet on this character since TradeCraft was installed reads as not learned, and
  shows Taught by, until it is.
- Auction prices need Auctionator (optional, read through `Auctionator.API.v1` only, nothing stored);
  without it, or with no scan of the item, the card says "No auction data". A reagent with no vendor
  or auction price marks the total partial and withholds the profit.
- The recipe list's profit (on the row and in its tooltip) is memoized per recipe
  (`NS.RecipeCard.Profit`). An Auctionator scan taken while the Professions window stays on one
  profession is not seen there until the memo drops: a zone change, a profession opened or switched
  (`TRADE_SKILL_DATA_SOURCE_CHANGED`), ForeverDB loading or widening, a recipe-facts change, or a
  stand-down. The Recipe tree's card reads its prices fresh on every paint.
- The card's lines never wrap (one line of text per pane line); a long line (a cost row with a long item name, a profit line) is cut at the pane's width.
- The auction line nets out the auction house's 5% cut (`C.PRICES.AUCTION_CUT`) but not the deposit.
- In a linked or guild view the card shows no skill, bar or chance: whether
  `GetProfessionInfoByRecipeID` follows the viewed player there is unverified, so neither skill read
  is trusted.
- Round 3 roughly doubled the API calls of a Recipe tree repaint in the offline perf scenarios
  (`tests/perf.lua`: `treeRefreshOff` 62 to 118 per iteration, `treeBuild4Off` 78 to 120; record
  `docs/automated-tests/20261205-144629/`). A counting pass traced most of it to work redone on every
  `RecipeTree.Refresh` though nothing changed: about 98 `GetLocale` calls (62 before the round) from
  `LibKa0s-Skin-1.0`'s font resolution (`faceRefused`) for every font set on a repaint, and
  about 20 `CreateColor` calls (none before) from `NS.Compat.SetGradient` re-applying the skill bar's
  gloss (`graded` in `modules/TreeCardBar.lua`). The caching has not landed (checked 2026-12-13): the bar
  still repaints its gloss for every new card model, and the font resolution still reads `GetLocale`
  for every font it sets. The last record, `docs/automated-tests/20261226-113229/`, has
  `treeRefreshOff` at 108 and `treeBuild4Off` at 90 calls per iteration. The fix is still open: paint
  the bar's gloss and the icon header and card list fonts when built and on a skin switch (the
  `NS.SkinPaint` path), or cache the resolved font per skin and size, then profile `treeRefresh` and
  `treeBuild4` again.
- A mining vein ForeverDB does not file as a node, and outside LibKa0s-Recipes-1.0's node list, is recognized by its name (Vein, Deposit,
  Obsidian Chunk; `Recipes.GatherKind`, LibKa0s#144), so another object with such a name would read as
  one, and its row shows no required skill.
- Part of the client is unchecked: 203 of the 268 smoke checks have passed in game (owner, WoW
  Forever, 2026-12-07 to 2026-12-30, counted 2026-12-30) and the other 65 are pending
  ([smoke-tests.md](smoke-tests.md)).
