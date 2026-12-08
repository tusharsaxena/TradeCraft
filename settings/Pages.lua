local addonName, NS = ...
-- settings/Pages.lua — the feature pages, in the plan's order (its M8), between General
-- (settings/General.lua, registered first) and Profiles (settings/Profiles.lua, last):
--
--   Recipe list            the mats pips and the Have mats filter (the plan's M3)
--   Recipe tree            the one window, docked or floating (M5; v0.2.0's M2)
--   Mats bar               the HUD's Layout, Look, Items and Order tabs (M6; settings/PageMatsBar.lua)
--   Tooltips               the item tooltip's "used in" lines (M7)
--   Shopping and tracker   the shopping list, the tracker (M7) and the waypoint arrow (M8)
--
-- Every row's path, type, default and words are declared here now, so the CLI, the reset and the
-- schema check see the whole surface from the first version; each feature reads its rows when its
-- milestone lands. Each page's Defaults button resets that page's rows; the global reset is
-- General's.

local H = NS.Helpers
local L = NS.L
local P = NS.defaults.profile
local M = NS.Settings.RowMakers

-- A Recipe tree change re-places the window and rebuilds its tree.
local function treeChanged()
    NS.RecipeTree.ApplySettings()
end

-- A recipe-list change repaints the rows on screen.
local function listChanged() NS.RecipeList:Repaint() end

local function listRows()
    local at = { page = "list", group = L["Recipe list"], onChange = listChanged }
    M.bool("list.pips", P.list.pips, L["Show mats pips"],
        L["Mark each recipe in the Professions window's list with how many you can craft from the mats in your bags."], at)
    M.pick("list.filterMode", P.list.filterMode, M.choices{ "dim", L["Dim"], "hide", L["Hide"] },
        L["Have mats filter"],
        L["What the Have mats filter does to recipes you hold no mats for: dim them, or hide them. Hide dims too until hiding rows is confirmed safe on WoW Forever."], at)
    -- The bank and alt counts (TradeCraft #1, #3; modules/Holdings.lua): grayed with no data addon.
    -- Its tooltip names the source counting now, read on every hover (LibKa0s#133, Options' function
    -- tooltips) through H:CurrentSource, the pure read: a hover hooks nothing and arms no bump.
    local baseTip = L["Count what your bank and your other characters hold, through Ka0s Loot History (recommended) or Syndicator. Without either, TradeCraft counts your bags alone."]
    local sourceTip = { loothistory = L["Counting through Ka0s Loot History."],
                        syndicator  = L["Counting through Syndicator."] }
    local function elsewhereTip()
        local now = sourceTip[NS.Holdings:CurrentSource() or ""]
        return now and L["%s %s"]:format(baseTip, now) or baseTip
    end
    M.bool("list.elsewhere", P.list.elsewhere, L["Count the bank and alts"], elsewhereTip,
        M.with(at, { disabledIf = function() return NS.Holdings:Source() == nil end,
                     onChange = function() NS.Holdings:Changed(); listChanged() end }))
end

local function treeRows()
    local at = { page = "tree", group = L["Recipe tree"], onChange = treeChanged }
    M.bool("tree.dock", P.tree.dock, L["Dock beside the Professions window"],
        L["Show the Recipe tree on the Professions window's right edge while it is open. The dock mark and dragging the title bar also set this."], at)
    M.bool("tree.locked", P.tree.locked, L["Lock the Recipe tree"],
        L["Keep the Recipe tree from moving: its title bar does not drag, so a docked tree does not tear off to float. The lock mark on its title bar also sets this."], at)
    -- Whether the tree opens with the Professions window (round 5: a drawn preference; a close hides
    -- the tree for that visit only and writes nothing, modules/RecipeTree.lua).
    M.bool("tree.open", P.tree.open, L["Open the Recipe tree with the Professions window"],
        L["Dock the Recipe tree beside the Professions window every time it opens. Closing the tree hides it until the Professions window opens again."], at)
    -- Whether the right pane is folded away (round 3 R2): the fold mark writes it (modules/RecipeTree.lua,
    -- its one writer) into this character's store, so no profile switch, copy or reset reaches it.
    -- Any write (the mark, this page's Defaults, the CLI) re-places the window: its onChange.
    M.bool("char.treeFolded", NS.defaults.char.treeFolded, L["Fold the Recipe tree's details pane"],
        L["Whether the Recipe tree shows its tree alone, with the details pane folded away. The fold mark on its title bar sets it, for this character."],
        { page = "tree", group = L["Recipe tree"], skipRender = true,
          onChange = function() NS.RecipeTree.ApplyFold() end })
    M.slider("tree.depth", P.tree.depth, 1, 4, 1, L["Sub-recipe depth"],
        L["How many levels of sub-recipes the Recipe tree expands."], M.with(at, { validate = M.wholeIn(1, 4) }))
    M.pick("tree.fullDB", P.tree.fullDB,
        M.choices{ "tree", L["When the Recipe tree first opens"], "never", L["Never"] },
        L["Load ForeverDB_Full"],
        L["When the full ForeverDB loads for drop rates and spots: on the Recipe tree's first open, out of combat, or never. A tooltip never loads it."], at)
    M.bool("tree.showPredicted", P.tree.showPredicted, L["Show predicted yield"],
        L["Show how many each craft makes, from the recipe data."], at)
    M.bool("tree.altClick", P.tree.altClick, L["Alt+click opens the Recipe tree"],
        L["Alt+click an item link to open the Recipe tree on that item."], at)
end

-- The Mats bar page's rows and its two host tabs are settings/PageMatsBar.lua's (the window
-- redo's R5: Layout, Look, Items and Order).
local BAR_PAGE = NS.Settings.MatsBarPage

local function tooltipRows()
    local at = { page = "tooltip", group = L["Item tooltip"] }
    M.bool("tooltip.enabled", P.tooltip.enabled, L["Add TradeCraft to item tooltips"],
        L["Add a short TradeCraft block to item tooltips outside TradeCraft: where the item comes from, and how many of your recipes use it."], at)
    M.bool("tooltip.shiftDetail", P.tooltip.shiftDetail, L["Hold Shift for detail"],
        L["Hold Shift over an item to list every source: vendors first, then drops, nodes and containers."],
        M.with(at, { disabledIf = M.unless("tooltip.enabled", true) }))
end

-- A tracker change repaints the list (its lock mark).
local function trackerChanged() NS.Tracker.Refresh() end

local function shopRows()
    M.bool("shop.autoOpen", P.shop.autoOpen, L["Open at a vendor"],
        L["Open the shopping list when you talk to a vendor who sells something on it."],
        { page = "shop", group = L["Shopping list"] })
    local tracker = { page = "shop", group = L["Tracker"], onChange = trackerChanged }
    M.bool("tracker.toast", P.tracker.toast, L["Say when a tracked craft is ready"],
        L["Show a message when your bags hold the mats for a tracked craft."], tracker)
    M.bool("tracker.locked", P.tracker.locked, L["Lock the tracker"],
        L["Keep the tracker where it is. Unlock it to drag it by its title bar."], tracker)
    -- Whether the tracker is open (round 5): its close mark, the Recipe tree's tracker mark, `/tc
    -- track` and a new Track write it (modules/Tracker.lua, its one writer) into this character's
    -- store, so a reload keeps a closed tracker closed and no profile switch reaches it. A preference
    -- with a row (architecture-§5), drawn by no control.
    M.bool("char.trackerOpen", NS.defaults.char.trackerOpen, L["Show the tracker"],
        L["Whether the tracker shows while something is tracked. Its close mark, the tracker mark on the Recipe tree and /tc track set it, for this character."],
        { page = "shop", group = L["Tracker"], skipRender = true, onChange = trackerChanged })
    -- The Recipe tree's remembered open or close (round 5d, the owner: "if i closed it; next time i
    -- reopen the professions tab it should stay closed"): a close the player makes writes false, a
    -- show the player asks for writes true (modules/RecipeTree.lua, its one writer), per character.
    M.bool("char.treeOpen", NS.defaults.char.treeOpen, L["Show the Recipe tree"],
        L["Whether the Recipe tree comes back with the Professions window. Closing it sets this off, opening it sets it on, for this character."],
        { page = "tree", group = L["Recipe tree"], skipRender = true })
    M.bool("waypoint.arrow", P.waypoint.arrow, L["Show the waypoint arrow"],
        L["Point an arrow at a source's nearest spot when you click it in the Recipe tree. Off, a chat line names the map and the spot instead."],
        { page = "shop", group = L["Waypoints"], onChange = function() NS.Waypoint:ApplySettings() end })
end

NS.RegisterSchemaRows(M.Collect(function()
    listRows()
    treeRows()
    BAR_PAGE.Rows()
    tooltipRows()
    shopRows()
end))

local PAGES = {
    { key = "list", title = L["Recipe list"],
      tip = L["Reset the Recipe list page's settings (the mats pips and the Have mats filter) to their defaults."] },
    { key = "tree", title = L["Recipe tree"],
      tip = L["Reset the Recipe tree page's settings to their defaults."] },
    { key = "bar", title = L["Mats bar"],
      tip = L["Reset the Mats bar page's settings (its layout, look, hidden mats and category order) to their defaults."],
      opts = BAR_PAGE.opts, park = BAR_PAGE.Park },
    { key = "tooltip", title = L["Tooltips"],
      tip = L["Reset the Tooltips page's settings to their defaults."] },
    { key = "shop", title = L["Shopping and tracker"],
      tip = L["Reset the Shopping and tracker page's settings to their defaults."] },
}

-- ── the builder ─────────────────────────────────────────────────────────────────────────────

local function builder(page)
    return function(parentCategory)
        local ctx = H.CreatePanel(addonName .. page.key .. "Panel", page.title, {
            pageKey = page.key, defaultsButton = true, defaultsTooltip = page.tip,
        })
        ctx.panel.defaultsOnClick = function() H.RestoreDefaults(page.key, ctx) end
        H.SetRenderer(ctx, function(c)
            if page.park then page.park(c) end   -- the category order's controller, canceled before anything clears
            H.ClearScroll(c)
            H.RenderTabbedSchema(c, page.key, nil, nil, page.opts)
        end)
        return Settings.RegisterCanvasLayoutSubcategory(parentCategory, ctx.panel, page.title)
    end
end

for _, page in ipairs(PAGES) do
    NS.RegisterOptionsPage(page.key, page.title, builder(page))
end
