local addonName, NS = ...
-- core/Constants.lua — the brand, the logo paths, the monospace face, the one layers table and the
-- two surfaces' metrics.
NS.Constants = NS.Constants or {}
local C = NS.Constants

-- The brand in plain text (launcher-§1): the LDB label, the disabled line's subject, the Options
-- parent title, the key binding's section and the diagnostics markers. Never the TOC ## Title,
-- never the folder name.
C.BRAND = "Ka0s TradeCraft"
-- The short brand (owner ruling 1 and 6 in the v0.2.0 plan): in-game HUD text, never settings. The
-- item-tooltip block's first line and test mode's sample of it carry it now; the window titles and
-- the mats bar's strip join in M2, M3 and M7 ("TradeCraft - <Window Name>").
C.BRAND_SHORT = "TradeCraft"

-- A real client font as the last rung, never nil (debug-logging-§2).
C.FALLBACK_FONT = "Fonts\\FRIZQT__.TTF"
C.FONT_MONO_NAME = "JetBrains Mono"
C.FONT_MONO = NS.MediaFont and NS.MediaFont(C.FONT_MONO_NAME) or C.FALLBACK_FONT

-- The landing page's logo (300x300) and the icon-sized one (128x128, uncompressed 32-bit) that is
-- also the TOC's ## IconTexture, the minimap button and the broker icon (layout-§4, launcher-§4).
C.LOGO_PATH = ("Interface\\AddOns\\%s\\media\\logos\\%s.logo.tga"):format(addonName, addonName:lower())
C.LOGO_ICON_PATH = ("Interface\\AddOns\\%s\\media\\logos\\%s.logo.128.tga")
    :format(addonName, addonName:lower())

-- The minimap button's visibility as the CLI path reads it (launcher-§3). The stored key stays
-- LibDBIcon's own `global.minimap.hide`; the row's get/set invert onto it.
C.MINIMAP_PATH = "global.minimap.shown"

-- The layers table (frame-layering-§5). Every SetFrameStrata / SetFrameLevel in this addon reads it.
-- This addon's stack, bottom to top (frame-layering-§1 tiers):
--   T1 HUD     the mats bar (modules/MatsBar.lua), MEDIUM; its drag strip and test strip at + HANDLE;
--              a slot's own edge (modules/MatsBarSlot.lua, the look design's slot border) at its
--              slot's level + SLOT_EDGE, over the library's icon edge holder at + 1, and its count and
--              label overlay at + SLOT_TEXT, over that edge, so a thick or styled edge never cuts the
--              counters' outline
--   T1 HUD     the tracker (modules/Tracker.lua), HIGH (STRATA.TRACKER, round 5b: over the Recipe
--              tree; an accepted deviation), toplevel, raised again whenever the tree's window shows
--   T3 popup   the mats bar's flyout (modules/MatsBarBar.lua), HIGH, one strata above the bar it
--              opens from, set once at build; a child of the bar at its level + OVERLAY
--   T4 window  the Recipe tree (modules/RecipeTree.lua), a child of UIParent: floating, HIGH (opened
--              on demand: the owner's ruling, 2026-12-04); docked beside ProfessionsFrame, the
--              host's own strata (Compat.FrameStrata, MEDIUM when unreadable: v0.2.0 plan D10);
--              toplevel, clamped; its title-bar marks at + CHROME and its test strip at + OVERLAY;
--   T4 window  the shopping window (modules/ShoppingWindow.lua), HIGH (the same ruling), toplevel,
--              clamped, beside MerchantFrame; its settings and close marks at + CHROME
--   (One window kind, so the single WINDOW key holds HIGH: frame-layering-§1, T4's two keys.)
--   follower   the Recipe tree's 1x1 follower (modules/RecipeTree.lua), parented to ProfessionsFrame
--              so its OnShow / OnHide track the host; it draws nothing
--   T6 dialog  the profession window chooser (modules/ProfessionChooser.lua, R9-TC4), DIALOG, toplevel,
--              clamped: a question the player answers, over the Professions window and the tree
-- Library- and Blizzard-owned tiers this addon relies on (frame-layering-§6): the debug console
-- and perf panel DIALOG, toplevel; the copy window FULLSCREEN; the skin picker and menus
-- FULLSCREEN_DIALOG; the Settings panel HIGH; GameTooltip TOOLTIP; the tracker's toast HIGH (T5,
-- LibKa0s-Toast-1.0) and the waypoint arrow MEDIUM (LibKa0s-WaypointArrow-1.0).
C.LAYERS = {
    -- TRACKER (round 5b, the owner): the tracker HUD at HIGH, over the Recipe tree; an accepted
    -- deviation from frame-layering-§1's T1 (docs/ARCHITECTURE.md, Documented deviations).
    STRATA = { HUD = "MEDIUM", HUD_POPUP = "HIGH", WINDOW = "HIGH", TRACKER = "HIGH", DIALOG = "DIALOG" },
    LEVEL  = { CONTENT = 2, SLOT_EDGE = 2, SLOT_TEXT = 3, OVERLAY = 4, CHROME = 10, HANDLE = 50 },
}

-- The Mats bar page's category order (settings/PageMatsBar.lua), a LibKa0s-Widgets-1.0 ReorderPool: a row's
-- box height, the stride from one row's top to the next (the drop arithmetic's step), the gap between
-- the handle's gutter and the label, and that gutter's width when the library is absent.
C.ORDER_LIST = { ROW_H = 24, STRIDE = 28, LABEL_GAP = 8, HANDLE_W = 30 }

-- The Recipe tree (modules/RecipeTree.lua), one window in two placements: its global name (the
-- UISpecialFrames entry), its ONE width in both placements (820 since round 3 R2, so the reagent
-- card's Used in columns fit) and its tree pane's width (the card pane takes the rest, 490 with its
-- margins; the window redo's decision 1), its height while floating (docked, it takes the host's),
-- its gap past ProfessionsFrame's right edge (and past any side tab another addon hangs there), and
-- its width with the right pane folded away (round 3 R2: the tree pane and its two margins). The
-- title bar's height is the skin's title.height, read by S.TitleBar's `place`
-- (modules/TreeChrome.lua). The side button (modules/TreeReopen.lua, round 4), shown in the column of
-- side tabs on the same edge while the tree is closed: SIDE_DEFAULT square with no column to join,
-- else the column's size kept within SIDE_MIN..SIDE_MAX (a frame larger than SIDE_MAX either way is no
-- side tab), its spacing the column's kept within SIDE_GAP_MIN..SIDE_GAP_MAX (SIDE_GAP with one tab),
-- and one recheck of the slot SIDE_RECHECK s after a show. Round 5: made from the client's
-- SIDE_TEMPLATE (the profession tabs' own), SIDE_ICON filling it (SIDE_ICON_SIZE square where the
-- template cannot fill its interior), the owner's pick of 25 drawn in that frame.
C.RECIPE_TREE = { NAME = "TradeCraftRecipeTree", W = 820, TREE_W = 330, FLOAT_H = 480, GAP = 2,
    SIDE_DEFAULT = 36, SIDE_MIN = 24, SIDE_MAX = 64, SIDE_GAP = 8, SIDE_GAP_MIN = 2, SIDE_GAP_MAX = 24,
    SIDE_RECHECK = 0.2, SIDE_TEMPLATE = "LargeSideTabButtonTemplate", SIDE_ICON_SIZE = 32,
    SIDE_ICON = "Interface\\Icons\\Ability_Repair" }

-- A row's moves (modules/TreeNav.lua): the kill switch for the row menu's Show in Professions
-- (C_TradeSkillUI.OpenRecipe; set false if smoke row NAV-6 sees taint, v0.2.0 plan D9).
C.NAV = { SHOW_IN_PROFESSIONS = true }

-- Catalog art names the code asks for whose files are not yet under libs/LibKa0s/media/icons/. While a
-- name is here its mark draws its glyph, since LibKa0s-Media resolves a name with no file to a blank
-- texture. The v0.2.0 plan's D6 restored external-link, transfer and chevron-left (byte for byte from
-- the vendored tag, declared on CLAUDE.md's `LibKa0s icons:` line), and the window redo restored `cart`
-- (the Recipe tree's shopping list mark) the same way, on the owner's ruling. Nothing waits now.
-- tests/test_recipe_tree.lua's icon case holds the table and the line together.
C.ICONS_PENDING = {}

-- The Recipe tree's view (modules/TreeView.lua), in both hosts: a node row's height and its indent per
-- level, the toggle and icon squares, the rows the list keeps at least (a host whose height reads
-- 0 still lays this many), the source pane's line height, the action bar's buttons, the quantity's
-- range (View:SetQty), and the margin and gap inside the view; and the chrome's (modules/TreeChrome.lua): the Source
-- and Have columns' widths, the action bar's and the column header band's heights; the selected row's
-- accent edge at its left (modules/TreeRows.lua, round 4; the window redo's go column and its ↗ mark
-- went with round 4 too); and the least width
-- a detail line keeps for its name, so a long right-hand value and note are cut before the name is
-- (modules/TreeView.lua). Round 3 R2: the `Add to shopping list` button's width while the right pane is
-- folded away (it reads `Add to list`). Round 9 (R9-TC2) renamed the buttons and sized them at
-- 6 px a character of the longest face plus 16 px (`Add to tracker ×99`, `Add to shopping list`,
-- `Add to list`), the small button font's widest run, so no face is cut. Round 4: the right pane's hairline (the window border's width
-- and color) between the panes, SPLIT_GAP px clear each side; R2's 2 px black divider is gone.
-- The profession window chooser (modules/ProfessionChooser.lua, R9-TC4): its name, width, padding, the
-- gap between its two cards, a card's width and height, the intro's and footer line's heights, a
-- preview row's height, where a TradeCraft sample row's name starts (room for a two-digit pip left of
-- it, as the pip sits over the client's SkillUps column), and EllesmereUI's row as its DecorateRow lays it out
-- (EUI_BlizzardSkin_ProfessionTabs.lua:564-584): the 14 px icon 2 px right of SkillUps, the name
-- 4 px on, the 34 px chance at RIGHT -4 and the 6 px dot 4 px left of it; the buttons' size.
C.CHOOSER = {
    NAME = "TradeCraftProfessionChooser", W = 640, PAD = 14, GAP = 12, CARD_W = 300, CARD_H = 318,
    INTRO_H = 44, FOOT_H = 16, ROW_H = 20, LABEL_X = 30, EUI_ICON_X = 19, EUI_ICON = 14, EUI_NAME_GAP = 4,
    EUI_PCT_W = 34, EUI_PCT_PAD = 4, EUI_DOT = 6, EUI_DOT_GAP = 4, BTN_W = 150, BTN_H = 22, CARD_PAD = 10,
}

C.TREE = {
    ROW_H = 20, INDENT = 14, TOGGLE = 14, ICON = 16, ROWS_MIN = 14,
    LINE_H = 16, LINES_MIN = 18, BTN_H = 20, TRACK_W = 124, SHOP_W = 136,
    QTY_MAX = 99, PAD = 6, GAP = 4, SPLIT_GAP = 8,
    -- COL_HAVE_WIDE: the Have column with room for the bank/alts chip (TradeCraft #1, #3).
    COL_SOURCE = 72, COL_HAVE = 56, COL_HAVE_WIDE = 88, ACTION_H = 26, HEADER_H = 20, SEL_EDGE = 3, NAME_MIN_W = 120,
    SHOP_W_FOLDED = 82, HAIRLINE_W = 1, CTL = 14, CTL_ART = 9, CTL_GAP = 2,
}
-- The Recipe tree folded (round 3 R2): its tree pane and C.TREE.PAD each side, 342 px. The body is
-- 1 px in from each side (the chrome's BodyWidth), so the folded pane draws 328 px with PAD each side.
C.RECIPE_TREE.FOLD_W = C.RECIPE_TREE.TREE_W + 2 * C.TREE.PAD

-- The recipe card (modules/TreeCard.lua and modules/TreeCardBar.lua, the window redo's R2): the gap
-- above each section's head, the skill bar's height, the height of the bar's line (the bar, then its
-- threshold row and its "You: N" row under it), how far the gray tail runs
-- past gray (a share of the scale's start..gray, at least one point), the half width the "You: N"
-- label is kept inside the bar by, the least gap between two
-- threshold numbers under the bar (closer, the later one hides), and the width a number is taken to
-- have a character before the client has measured it. Round 3 R1 (ItemTree's bar and the icon
-- header): the bar is 16 px inside a 2 px frame (OUTER: its dark border, then its outer edge); its
-- needle is NEEDLE_W wide and NEEDLE_H tall (it stands out of the bar by half the difference above and
-- below), outlined 1 px, under one caret TRI_W wide and TRI_H tall on the bar's outer edge (round 4's
-- slimmer pin: round 3's second triangle and glow are gone); the card's fixed header is HEAD_H high with an ICON px
-- icon, its name ICON_GAP px right of the icon, the name and its sub-lines centered on the icon by
-- their heights (HEAD_TITLE_H and HEAD_SUB_H while the client has not measured them, HEAD_SUB_GAP
-- between two lines); the bar's "You: N" row sits YOU_ROW px under its threshold row. Round 4 (the card's
-- sections as the card list's): a section's head band is BAND_H high, a section's striped row ROW_H,
-- and every line keeps PAD px clear at both ends (the bar too).
C.CARD = { SECTION_GAP = 8, BAR_H = 16, BAR_LINE_H = 50, TAIL = 0.1, YOU_HALF = 24,
           TICK_GAP = 4, CHAR_W = 6, OUTER = 2, NEEDLE_W = 2, NEEDLE_H = 18, TRI_W = 11, TRI_H = 7,
           HEAD_H = 52, ICON = 44, ICON_GAP = 10, HEAD_TITLE_H = 16, HEAD_SUB_H = 12, HEAD_SUB_GAP = 2,
           YOU_ROW = 12, BAND_H = 22, ROW_H = 20, PAD = 6 }

-- Who teaches a recipe (modules/RecipeTaught.lua, TradeCraft#8): how many of a pattern's drops are ranked
-- by distance, the likeliest first (a world drop has hundreds), and how many names the tooltip lists.
C.TAUGHT = { RANK_MAX = 40, TIP_ROWS = 8 }

-- The reagent card's list (modules/TreeCardList.lua, round 3 R3): its rows' height, the tab strip's
-- height and each tab's width, the column header's height, the Sources columns (Zone, Chance) and the
-- Used in columns (Uses, Status, Can), the footer's height, the rows the list keeps at least (a pane
-- whose height reads 0 still lays this many), a source row's indent under its band, the Used in
-- row's icon and the list's inner margin. They replaced v0.2.0's used-in window's columns (round 3 R4).
-- Chance is 88 wide (R3 review): a vendor's price in coin icons ("1 g 25 s 30 c") takes about 80 px,
-- and the 24 px come out of Zone, so the fixed columns are as wide as before. Status keeps
-- STATUS_INSET px clear at its left (the mockup's padding).
C.CARD_LIST = { ROW_H = 24, TAB_H = 22, TAB_W = 96, HEAD_H = 20, ZONE_W = 100, CHANCE_W = 88, USES = 44,
                STATUS = 80, STATUS_INSET = 10, CAN = 44, FOOT_H = 18, ROWS_MIN = 6, INDENT = 16, ICON = 16, PAD = 6,
                -- round 5d: the always-shown scroll bar right of the rows, its thumb at least THUMB_MIN px
                SCROLL_W = 6, SCROLL_GAP = 4, THUMB_MIN = 16 }

-- The client's recipe-info fields that carry a recipe's skill thresholds, by band: { orange = "<field>",
-- yellow = ..., green = ..., gray = ... } (core/Compat.lua RecipeSkillThresholds). EMPTY until `/tc probe`
-- (its "Recipe info fields" row, smoke CARD-1) names them on WoW Forever; until then the thresholds come
-- from LibKa0s-Recipes-1.0 (v0.2.0 plan, owner ruling 2). All four must be named and read as plain numbers.
C.SKILL_THRESHOLD_FIELDS = {}

-- Prices (modules/Prices.lua): the caller id Auctionator's public API is asked under, and the share
-- of a sale the auction house keeps (the recipe card's auction line nets it out, modules/RecipeCard.lua).
C.PRICES = { AUCTION_CALLER = "TradeCraft", AUCTION_CUT = 0.05 }

-- The bank and alt counts' icons (TradeCraft #1, #3; modules/Holdings.lua, NS.Holdings.Mark): the
-- bank is Ka0s Loot History's own default bank icon (its C.TIP_ICONS bank entry), the alts a game
-- icon of the same style; both ICON px square inline, cropped by the library (NS.IconText, 0.08).
C.HOLDINGS = { BANK_ICON = "Interface\\Icons\\INV_Box_02", ALT_ICON = "Interface\\Icons\\INV_Misc_GroupNeedMore",
               ICON = 12 }

-- The account's locations (docs/superpowers/specs/2026-12-24-matsbar-account-design.md), in their
-- default priority order: this character's four, then the alts' four. They are the keys of
-- NS.Holdings:AccountItems' rows and of the mats bar's bar.where / bar.whereOrder settings, so one
-- list keeps the read, the defaults and the Locations list in step.
C.LOCATIONS = { "bags", "bank", "mail", "auctions", "altBags", "altBank", "altMail", "altAuctions" }

-- The mats bar (modules/MatsBar.lua): its global name, its inner padding on each side, its least
-- width (an unlocked, empty bar keeps its drag strip placeable), and its layouts' metrics
-- (modules/MatsBarBar.lua, modules/MatsBarGrid.lua): the room a category label takes beyond its font
-- size, the slot's count and label sizes in the HUD face (modules/MatsBarSlot.lua, scaled by the
-- skin's HUD size), the flyout (headerless and hintless since v0.2.0's M7): the most mats it shows as
-- one column, its columns past that (rows of four), its padding and its gap to the button it opens
-- from, the hover grace before a flyout closes (seconds), the grid's label column, and the default
-- icon zoom (percent off each side, the library's ICON_CROP of 0.08; a lower stored value draws
-- floored at it, NS.IconFloor). PAD, LABEL_SIZE, FLY_COLUMN_MAX,
-- FLY_COLS, FLY_GAP, FLY_GRACE and ZOOM are the defaults of the Mats bar page's rows (the window
-- redo's R5: bar.padding, bar.labelSize, bar.flyColumnMax, bar.flyCols, bar.flyGap,
-- bar.flyCloseDelay, bar.iconZoom), read by defaults/Profile.lua. The items (the window redo's R6,
-- modules/MatsBarItems.lua): the most categories of the player's own the bar takes, the longest name
-- one may have, and the empty whitelist's hint line (its height and its side inset). The account mode
-- (MA-04, the account-wide design's Slot): the account total's default size, the vertex shade that
-- dims a mat held only elsewhere (desaturation means none held anywhere, so it cannot say
-- "elsewhere"), and the token of the gray its bags count of 0 takes. The counters' Font blocks (ML-01,
-- docs/superpowers/specs/2026-12-24-matsbar-look-design.md): the face a picked font starts on (Ka0s
-- Default's, O.FontGroup's own SKIN_PICK, written out because defaults load before the library is
-- read), the Skin major's FROM_SKIN that Font flags defaults to, and the most either counter's X or Y
-- nudge moves it, in pixels. The total's gold token (tc.matsTotal) is retired: both numbers draw in
-- the count's color. The slot background (ML-05): how far a fill insets the icon, in physical pixels
-- past any edge of ours, so the fill shows as a frame around an opaque icon.
C.MATS_BAR = {
    NAME = "TradeCraftMatsBar", PAD = 4, MIN_WIDTH = 160, LABEL_PAD = 2, COUNT_SIZE = 12, LABEL_SIZE = 10,
    FLY_COLUMN_MAX = 6, FLY_COLS = 4, FLY_PAD = 4, FLY_GAP = 4, FLY_GRACE = 0.3,
    GRID_LABEL_W = 72, ZOOM = 8,
    CUSTOM_MAX = 12, NAME_MAX = 24, HINT_H = 20, HINT_INSET = 8,
    HEADER_H = 24,   -- the header strip over both layouts (modules/MatsBarHeader.lua, MH-01)
    TOTAL_SIZE = 10, AWAY_SHADE = 0.6, AWAY_TEXT = "tc.matsAway",
    FONT_PICK = "Ka0s Prototype", FLAGS_FROM_SKIN = "@skin", NUDGE = 20, BG_INSET = 2,
}

-- The shopping window (modules/ShoppingWindow.lua, on NS.TreeChrome since v0.2.0's M6; its title bar
-- takes the skin's title.height through the chrome): its global name, its width, a row's height, the
-- checkbox's square, the column widths (the check column, Need (3 digits) and Price (wide enough for
-- 12g 34s 56c in coin icons, about 84 px); Item takes the rest), the most "For <recipe>" lines a row's tooltip lists before
-- "+N more", the action bar's two buttons' widths and height, the gap beside MerchantFrame, the most
-- rows it lists, and how long Buy stays off after a click when no bag change or list change lands
-- first (a refused purchase), in seconds.
C.SHOP_WINDOW = {
    NAME = "TradeCraftShoppingWindow", WIDTH = 300, ROW_H = 34, CHECK = 18,
    COL_CHECK = 20, COL_NEED = 36, COL_PRICE = 92, TIP_FOR_MAX = 8,
    LATER_W = 70, BUY_W = 110, BTN_H = 22, GAP = 4, ROWS_MAX = 12, BUY_SETTLE = 1.5,
}

-- The tracker (modules/Tracker.lua; the window redo's R4 sizes, from the mockup): its global name, its
-- width, a recipe band's height, a mat row's height, its bar's height, the side margin, the name's
-- inset from the row's top, the bar's from its bottom, the band's chevron, the gap between a band's
-- parts, and its toast's name. Its title bar takes the skin's title.height (NS.TreeChrome.BuildHud).
C.TRACKER = {
    NAME = "TradeCraftTracker", WIDTH = 310, BAND_H = 26, LEAF_H = 36, BAR_H = 14, INSET = 8, LABEL_TOP = 4,
    BAR_BOTTOM = 5, CHEVRON = 14, BAND_PAD = 6, GAP = 6,
    TOAST = "TradeCraftTrackerToast",
    -- the Ready to craft card (modules/TrackerToast.lua, owner feedback 2026-12-18): its width, height
    -- and the made item's icon
    TOAST_W = 360, TOAST_H = 72, TOAST_ICON = 40,
}

-- The recipe list's decorations (modules/RecipeList.lua): the pip's height, its text's side padding
-- and its gap to the row's label (the pip sits LEFT of the label, clear of the right edge another
-- addon may draw on; under EllesmereUI's profession restyle it moves right, EUI_PIP_RIGHT below); the Have mats chip's size, its rise above the Filter dropdown's top (the
-- dropdown sits 9 px under the list's top, so 13 leaves the chip 4 px clear of the list) and its gap
-- above the list when there is no dropdown; the delay before the filter's full pass starts (past the
-- data core's 0.2 s debounces), how often the pass waits that long again for a list that is not ready
-- yet, and the pass's budget per frame. Round 5b: the row tooltip's mini skill bar, the recipe card's
-- bar at TIP_BAR_SCALE in the room TIP_BAR_LINES blank lines reserve, TIP_BAR_PAD in from the edges.
C.RECIPE_LIST = {
    PIP_H = 14, PIP_PAD = 3, PIP_GAP = 3, PIP_MIN_W = 18,
    PIP_FONT_SIZE = 9,   -- round 5d: every pip in one size, the `×N` look (tune here if it reads off)
    CHIP_W = 84, CHIP_H = 20, CHIP_GAP = 4, CHIP_RISE = 13,
    PASS_DELAY = 0.25, READY_TRIES = 8, SLICE_MS = 2,
    -- Round 5c: four lines, so the bar has a gap above and below it (TIP_BAR_GAP above when the line
    -- tops cannot be read).
    TIP_BAR_LINES = 4, TIP_BAR_SCALE = 0.75, TIP_BAR_PAD = 10, TIP_BAR_GAP = 6,
    -- Round 5b: the row tooltip's one width, the TIP_SAMPLE title's (a reasonably long recipe name)
    -- measured in the tooltip's title font plus TIP_INSET a side, at least TIP_MIN_W; TIP_GAP between
    -- a line's left and right; the row's profit PROFIT_PAD in from its right edge.
    TIP_SAMPLE = "Undermine Clam Chowder (0/3)", TIP_MIN_W = 220, TIP_INSET = 10, TIP_GAP = 12,
    PROFIT_PAD = 6, HINT_GAP = 4,   -- HINT_GAP: one space between the recipe's name and the owned-crafts hint (#1, #3)
    -- R9-TC3 (the owner's ruling B, step aside): under EllesmereUI's profession restyle the pip's right
    -- edge stands EUI_PIP_RIGHT px in from the row's right, 1 px left of the 50 px EllesmereUI keeps
    -- for its difficulty dot and chance column (EUI_BlizzardSkin_ProfessionTabs.lua:528 RIGHT_W; the
    -- chance 34 px at RIGHT -4, the 6 px dot 4 px left of it). EllesmereUI fits the name to end at
    -- least 69 px from the right (FitRowLabel :555-561: the label starts at 37 px, SkillUps at -9
    -- and 26 wide, its icon 2 px on and 14 wide, the name 4 px on; 106 px plus the hidden `[N]`
    -- count's width taken from the room), so a pip of PIP_MIN_W (18) fits the 19 px between.
    EUI_PIP_RIGHT = 51,
    -- TC-37: the row tooltip's hover poll, in seconds between ticks (20 a second while the list shows).
    HOVER_POLL = 0.05,
    -- 2026-12-14 TC-39: the poll reads each shown row's name color every NAME_RECHECK seconds and paints
    -- it again where the client changed it; COLOR_EPS is how far apart two channels may read and still
    -- be one color (GetTextColor at 8 bits a channel is 1/255 apart).
    NAME_RECHECK = 0.25, COLOR_EPS = 0.01,
}

-- The reagent source badges (modules/ReagentBadges.lua): the badge's height and its drop below the
-- slot's Name (the Name is 36 px high and centered in the 50 px slot, so -6 puts the badge across
-- the slot's bottom 1..13 px: inside the slot, overlapping the bottom 6 px of Name's box, which a
-- three-line name can reach; smoke row BADGES-1); the fallback offsets from the
-- slot's bottom-left when it has no Name (the Name sits 46 px in); the two buttons' size (SHOP_W fits
-- `Add to shopping list` by C.TREE's rule, R9-TC2), their gap below the block they hang under (the
-- Reagents block or Auctionator's frame) and between them.
C.BADGES = {
    H = 12, PAD = 2, DROP = -6, X = 46, Y = 1,
    TREE_W = 92, SHOP_W = 136, BTN_H = 20, BTN_GAP = 6, BTN_SPACING = 6,
}

-- The category order (the design spec's §6.2, the plan's Global Constraints): the mats bar's
-- default order and the key set every later classification answers from.
C.CATEGORIES = {
    "Herb", "Ore", "Bar", "Stone", "Cloth", "Leather", "Meat", "Fish", "Egg", "Spice",
    "Elemental", "Enchant", "Parts", "Other",
}

-- Each category's accent (the window redo's R5: the mats bar's category accents and its slot border
-- by category), an owner token of core/SkinSetup.lua per family of categories.
C.CATEGORY_ACCENT = {
    Herb = "tc.catHerb",
    Ore = "tc.catMetal", Bar = "tc.catMetal", Stone = "tc.catMetal",
    Cloth = "tc.catHide", Leather = "tc.catHide",
    Meat = "tc.catFood", Fish = "tc.catFood", Egg = "tc.catFood", Spice = "tc.catFood",
    Elemental = "tc.catMagic", Enchant = "tc.catMagic",
    Parts = "tc.catOther", Other = "tc.catOther",
}
