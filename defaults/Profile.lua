local _, NS = ...
-- defaults/Profile.lua — the AceDB defaults tree, the only place a default is written
-- (savedvariables-§2). Every schema row's `default` reads it.
--
-- The scaffold declares every row the plan's settings pages name (the plan's M8); the features they
-- switch arrive milestone by milestone. The pip colors are skin owner tokens (core/SkinSetup.lua),
-- not rows.

local BAR = NS.Constants.MATS_BAR

-- The mats bar's default category order: the fourteen keys of core/Constants.lua, as a fresh list.
local function categoryOrder()
    local out = {}
    for i, key in ipairs(NS.Constants.CATEGORIES) do out[i] = key end
    return out
end

-- The mats bar's account locations (core/Constants.lua C.LOCATIONS): every one ticked, and their
-- priority order, a fresh list in the default order.
local function locationsOn()
    local out = {}
    for _, key in ipairs(NS.Constants.LOCATIONS) do out[key] = true end
    return out
end

local function locationOrder()
    local out = {}
    for i, key in ipairs(NS.Constants.LOCATIONS) do out[i] = key end
    return out
end

NS.defaults = {
    profile = {
        enabled    = true,       -- the Enable Ka0s TradeCraft row (slash `enable` / `disable`)
        visibility = "always",   -- when the mats bar shows: always, inCombat, outOfCombat, never
        scale      = 1,          -- the mats bar's scale (0.5 .. 2)
        alpha      = 1,          -- the mats bar's opacity (0 .. 1)
        locked     = true,       -- the mats bar cannot be dragged while true
        -- The load-time indexing notice in chat (LN-AD-TradeCraft, core/AnnounceSetup.lua): on by default.
        announceLoad = true,
        -- The recipe list's mats pips and the Have mats filter (the plan's M3, modules/RecipeList.lua).
        -- The filter dims by default, and "hide" dims too for now: hiding rows is unverified on WoW
        -- Forever (the plan's conservative defaults). Its on/off is session state (NS.State).
        -- `elsewhere`: count the bank and alts through Loot History or Syndicator (TradeCraft #1, #3;
        -- modules/Holdings.lua), on by default; nothing without one of them.
        -- `profit`, `diffColors`: the profit at a row's right and the name's difficulty color, each with its
        -- own switch and both needing the pips (docs/settings/2026-12-30/, D-4). `badges`: the source badge
        -- on each reagent of the Professions window (D-5).
        list = { pips = true, profit = true, diffColors = true, filterMode = "dim", elsewhere = true, badges = true },
        -- Who styles the Professions window's recipe rows while EllesmereUI's profession restyle could
        -- run too (R9-TC4, modules/ProfessionChoice.lua): "ask" (the chooser opens the first time the
        -- window does), "tradecraft" (EllesmereUI's Profession Tabs option kept off) or "ellesmere"
        -- (it kept on; TradeCraft stops painting the rows). Per profile, written back at every login.
        profession = { owner = "ask" },
        -- The Recipe tree (the plan's M5): docked beside the Professions window, how deep sub-recipes
        -- expand, when ForeverDB_Full loads ("tree": on the tree's first open, out of combat; or
        -- "never"), the predicted yield, and Alt+click on an item link opening it (v0.1.0); whether the
        -- docked tree comes back with the Professions window (`open`, written by modules/RecipeTree.lua,
        -- no panel control) and the tree windows' lock (`locked`, v0.2.0's M2). Its floating drop point
        -- is drag-only state no control sets (`point`), with no default: it starts at the screen's center.
        -- `minimized` (MIN-TC): the floating window folded to its title bar by its minimize mark, a
        -- row drawn by no control (the mark writes it), like the lock, in the profile.
        -- `scale`: the window's own size, 0.5 to 2 (docs/settings/2026-12-30/, D-1).
        -- (v0.2.0's second window kept its own drop point here until round 3 R4 retired it: core/Database.lua's
        -- 2 -> 3 step drops it.)
        tree = { dock = true, depth = 4, fullDB = "tree", showPredicted = true, altClick = true,
                 open = true, locked = false, minimized = false, scale = 1 },
        -- The mats bar (the plan's M6; its Layout and Look tabs the window redo's R5). Layout: its
        -- switch, layout, which way the bar grows ("right", "left", "up", "down"; v0.2.0's
        -- bar.orientation, folded in by core/Database.lua's 1 -> 2 step), how many buttons before it
        -- wraps (0: never) and which way the wrap grows (across bar.grow), icon size, gap and padding,
        -- how the grid sorts a row ("count": most held first; "name"). The flyout: how it opens, which
        -- way its icons grow ("auto": away from the nearer screen edge), its column and its rows, its
        -- sort ("count", "name", "quality"), scale, gap from the bar and close delay (seconds). Look:
        -- the backdrop and the border, each on or off with a color ({ r, g, b, a }: Ka0s Default's
        -- bar.bg and bar.border) and its companion (`<color>FromSkin`, true: draw the skin's bar.bg or
        -- bar.border and not the swatch; skinning-§6), and the border's thickness (0: the skin's), the
        -- flyout's own backdrop and border (ML-03: `flyOwnLook`, off, so the flyout shares the bar's; the
        -- `bar.fly*` block mirrors the bar's rows and copies their defaults, so opting in changes nothing
        -- until a row moves), the
        -- alpha when not hovered (1: no fade), when the bar shows ("always", "nocombat", "hover") and
        -- its alpha in combat, the slot edge's color source ("skin": the Border block's color,
        -- "quality", "category"), the shared slot look (ML-02, O.BorderGroup over `bar.slot*`: style,
        -- thickness (0: the skin's 1 px), color, class color and the two follow-the-skin companions,
        -- on the skin by default, so the library's HUD edge alone draws; and O.ColorPair's background,
        -- `bar.slotBg`, on the skin's clear tc.matsSlotBg by default, so no background; its swatch is the
        -- bar backdrop's half black, never clear, so Use class color or unticking the skin shows a fill
        -- at once rather than an inert alpha 0), the icon zoom (percent off
        -- each side), the count and where it sits, the two counters' Font blocks (ML-01, O.FontGroup
        -- over `bar.count*` and `bar.total*`: face, size, color, class color, flags, shadow and the three
        -- follow-the-skin companions, all on the skin by default, so both numbers draw in hud.text) and
        -- their places (the count's corner plus an X and Y nudge; the total's "auto", the corner
        -- mirrored from the count, or a fixed point, plus its nudge), the category labels, their text
        -- ("name", "short"),
        -- place ("below", "above") and size, and the category accents. Scale and opacity are the
        -- Master controls' (`scale`, `alpha` above). Then the category order both layouts share (every
        -- key of C.CATEGORIES once, then any custom category's key) and the Items tab (the window redo's
        -- R6, modules/MatsBarItems.lua): what the bar shows (mode "held": every mat held less Never
        -- show; "always": only Always show), Always show (itemID = true: on the bar at 0, grayed), Never
        -- show (`hidden`, itemID = true; Alt+click adds), the category overrides (`catOf`, itemID =
        -- category key) and the player's own categories (`custom`, { { key = "c1", name } }). The
        -- account-wide mats (docs/superpowers/specs/2026-12-24-matsbar-account-design.md): `account`
        -- (count the bank, mail, auctions and alts too, when Loot History or Syndicator answers), which
        -- locations count (`where`, location key = true) and their priority (`whereOrder`, every key of
        -- C.LOCATIONS once). Its drop point is drag-only state no control sets
        -- (`point`), written by modules/MatsBar.lua alone, with no default: it starts at the
        -- screen's center.
        bar = {
            enabled = true, layout = "bar", grow = "right", wrapAfter = 0, wrapGrow = "down",
            iconSize = 46, spacing = 4, padding = BAR.PAD, gridSort = "count",
            flyout = "hover", flyGrow = "auto", flyColumnMax = BAR.FLY_COLUMN_MAX, flyCols = BAR.FLY_COLS,
            flySort = "count", flyScale = 1, flyGap = BAR.FLY_GAP, flyCloseDelay = BAR.FLY_GRACE,
            backdrop = true, backdropColor = { 0, 0, 0, 0.5 }, backdropColorClassColor = false, backdropColorFromSkin = true,
            border = true, borderColor = { 0, 0, 0, 1 }, borderColorClassColor = false, borderColorFromSkin = true,
            borderSize = 0,
            header = true,
            flyOwnLook = false,
            flyBackdrop = true, flyBackdropColor = { 0, 0, 0, 0.5 }, flyBackdropColorClassColor = false,
            flyBackdropColorFromSkin = true,
            flyBorder = true, flyBorderColor = { 0, 0, 0, 1 }, flyBorderColorClassColor = false,
            flyBorderColorFromSkin = true, flyBorderSize = 0,
            fadeAlpha = 1, show = "always", combatAlpha = 1,
            slotBorder = "skin", iconZoom = BAR.ZOOM, counts = true, countPoint = "BOTTOMRIGHT",
            slotBorderStyle = "Solid", slotBorderSize = 0, slotBorderColor = { 0, 0, 0, 1 },
            slotUseClassColorBorder = false, slotBorderStyleFromSkin = true, slotBorderColorFromSkin = true,
            slotBg = { 0, 0, 0, 0.5 }, slotBgClassColor = false, slotBgFromSkin = true,
            countX = 0, countY = 0, totalPoint = "stack", awayGray = false, totalX = 0, totalY = 0,
            countFont = BAR.FONT_PICK, countFontSize = BAR.COUNT_SIZE, countFontColor = { 1, 1, 1, 1 },
            countUseClassColorFont = false, countFontFlags = BAR.FLAGS_FROM_SKIN, countFontShadow = false,
            countFontFromSkin = true, countFontColorFromSkin = true, countFontShadowFromSkin = true,
            totalFont = BAR.FONT_PICK, totalFontSize = BAR.TOTAL_SIZE, totalFontColor = { 1, 1, 1, 1 },
            totalUseClassColorFont = false, totalFontFlags = BAR.FLAGS_FROM_SKIN, totalFontShadow = false,
            totalFontFromSkin = true, totalFontColorFromSkin = true, totalFontShadowFromSkin = true,
            labels = true, labelText = "name", labelPoint = "below", labelSize = BAR.LABEL_SIZE, accents = false,
            order = categoryOrder(), mode = "held", always = {}, hidden = {}, catOf = {}, custom = {},
            account = true, where = locationsOn(), whereOrder = locationOrder(),
        },
        -- The General > Window tab (FF-2, LibKa0s#98): windows and displays fade in on show and out on
        -- hide, the durations in seconds (0 = no fade). LibKa0s-Widgets-1.0's fader reads this table at
        -- every show and hide (W.RegisterFade, core/WidgetsSetup.lua); the library's own windows follow it.
        -- `toolScale` (LibKa0s#167) is the size of those library windows, read from the same table.
        general = { fade = true, fadeIn = 0.2, fadeOut = 0.2, toolScale = 1 },
        -- The item tooltip's block (the plan's M7), its two lines, each with its own switch
        -- (docs/settings/2026-12-30/, D-6), and the Shift detail of the first.
        tooltip = { enabled = true, source = true, usedIn = true, shiftDetail = true },
        -- The shopping list's auto-open at a vendor, and the tracker's done toast and its lock (the
        -- tracker header's lock mark, like the mats bar's `locked`) (the plan's M7).
        -- `minimized` on each (MIN-TC): the window folded to its title bar by its minimize mark, a row
        -- drawn by no control (the mark writes it), like the lock, in the profile. `scale` on each: the
        -- window's own size, 0.5 to 2 (docs/settings/2026-12-30/, D-1). `alpha`: the tracker's opacity, 0.1
        -- to 1; `hideInCombat`: down for the fight (D-2). `toastDuration`: how long the
        -- Ready to craft toast stays, in seconds; `toastPoint`: its place, in the toast library's shape and
        -- at its own default, written by a drag in test mode (D-3).
        shop = { autoOpen = true, minimized = false, scale = 1 },
        tracker = { toast = true, locked = false, minimized = false, scale = 1, alpha = 1, hideInCombat = false,
                    toastDuration = 8, toastPoint = { "TOP", "TOP", 0, -160 } },
        -- A source's waypoint (the plan's M8; R8-TC3 folded the old `arrow` switch into this pick, schema
        -- 5; LibKa0s#141 moved it onto the library's shared list, schema 7): "auto" (TomTom's arrow,
        -- TradeCraft's when TomTom is not loaded), "tomtom" (the same, the player's explicit pick),
        -- "arrow" (the LibKa0s arrow) or "chat" (no arrow; the one set line names the spot).
        waypoint = { provider = "auto" },
        skin = {
            source      = "ka0s",                     -- Ka0s skins, or EllesmereUI
            skin        = NS.DEFAULT_SKIN or "ka0s",  -- the library's per-client default: WoW Forever here
            ignorePanel = true,                       -- skinning-§3: the settings panel keeps the client look by default
            ignoreFonts = false,
            font        = "",                         -- a LibSharedMedia key; "" keeps the skin's
            texture     = "",                         -- a LibSharedMedia key; "" keeps the skin's
            outline     = "hud",
            pickerSeen  = false,                      -- the first-run skin picker was closed here
        },
    },
    -- 0, never the current version: AceDB strips a value equal to its default at logout and
    -- backfills it onto legacy accounts (savedvariables-§1). minimap is LibDBIcon's own table,
    -- shared with the Minimap button row (launcher-§3).
    global = { schemaVersion = 0, minimap = { hide = false } },
    -- Per character: the learned-recipe cache (modules/Known.lua), known[parentSkillLineID][spellID]
    -- = true, written only by a refresh of this character's own open profession; the shopping list
    -- (modules/Shopping.lua), { { itemID, n, for = { recipeID, ... } } }; the tracked recipes
    -- (modules/Tracker.lua), { { recipeID, qty, done } }. The tracker's drop point (`trackerPoint`)
    -- is drag-only state no control sets, written by modules/Tracker.lua alone, with no default.
    -- Whether the Recipe tree's right pane is folded away (round 3 R2, `treeFolded`, its fold mark;
    -- a schema row drawn by no control, written by modules/RecipeTree.lua through NS.SetByPath).
    char = { known = {}, shopping = {}, tracked = {}, treeFolded = false, trackerOpen = true,
             treeOpen = true }   -- the Recipe tree's remembered open or close (round 5d; modules/RecipeTree.lua),
}
