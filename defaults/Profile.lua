local _, NS = ...
-- defaults/Profile.lua — the AceDB defaults tree, the only place a default is written
-- (savedvariables-§2). Every schema row's `default` reads it.
--
-- The scaffold declares every row the plan's settings pages name (the plan's M8); the features they
-- switch arrive milestone by milestone. The pip colors are skin owner tokens (core/SkinSetup.lua),
-- not rows.

-- The mats bar's default category order: the fourteen keys of core/Constants.lua, as a fresh list.
local function categoryOrder()
    local out = {}
    for i, key in ipairs(NS.Constants.CATEGORIES) do out[i] = key end
    return out
end

NS.defaults = {
    profile = {
        enabled    = true,       -- the Enable Ka0s TradeCraft row (slash `enable` / `disable`)
        visibility = "always",   -- when the mats bar shows: always, inCombat, outOfCombat, never
        scale      = 1,          -- the mats bar's scale (0.5 .. 2)
        alpha      = 1,          -- the mats bar's opacity (0 .. 1)
        locked     = true,       -- the mats bar cannot be dragged while true
        -- The recipe list's mats pips and the Have mats filter (the plan's M3, modules/RecipeList.lua).
        -- The filter dims by default, and "hide" dims too for now: hiding rows is unverified on WoW
        -- Forever (the plan's conservative defaults). Its on/off is session state (NS.State).
        list = { pips = true, filterMode = "dim" },
        -- The Recipe tree (the plan's M5): docked beside the Professions window, how deep sub-recipes
        -- expand, when ForeverDB_Full loads ("tree": on the tree's first open, out of combat; or
        -- "never"), the predicted yield, and Alt+click on an item link opening it (v0.1.0); whether the
        -- docked tree comes back with the Professions window (`open`, written by modules/RecipeTree.lua,
        -- no panel control) and the tree windows' lock (`locked`, v0.2.0's M2). Its floating drop point
        -- is drag-only state no control sets (`point`), with no default: it starts at the screen's center;
        -- so is the Mats tree's (`matsPoint`, v0.2.0's M4, written by modules/MatsTree.lua's drag stop).
        tree = { dock = true, depth = 4, fullDB = "tree", showPredicted = true, altClick = true,
                 open = true, locked = false },
        -- The mats bar (the plan's M6): its switch, layout, direction, icon size and gap, the
        -- category labels and counts, how a category's flyout opens, how the grid sorts a row
        -- ("count": most held first; "name"), the category order both layouts share (every key of
        -- C.CATEGORIES once) and the hidden items (itemID = true; Alt+click adds, the Mats bar
        -- page's Hidden mats list removes). Its drop point is drag-only state no control sets
        -- (`point`), written by modules/MatsBar.lua alone, with no default: it starts at the
        -- screen's center.
        bar = {
            enabled = true, layout = "bar", orientation = "horizontal", iconSize = 46, spacing = 4,
            labels = true, counts = true, flyout = "hover", gridSort = "count",
            order = categoryOrder(), hidden = {},
        },
        -- The item tooltip's "used in" lines (the plan's M7) and their Shift detail.
        tooltip = { enabled = true, shiftDetail = true },
        -- The shopping list's auto-open at a vendor, and the tracker's done toast and its lock (the
        -- tracker header's lock mark, like the mats bar's `locked`) (the plan's M7).
        shop = { autoOpen = true },
        tracker = { toast = true, locked = false },
        -- A source's waypoint (the plan's M8): the LibKa0s arrow, or (off) one chat line naming the
        -- spot's map and its position in map percent.
        waypoint = { arrow = true },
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
    char = { known = {}, shopping = {}, tracked = {} },
}
