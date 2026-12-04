local addonName, NS = ...
-- settings/Pages.lua — the feature pages, in the plan's order (its M8), between General
-- (settings/General.lua, registered first) and Profiles (settings/Profiles.lua, last):
--
--   Recipe list            the mats pips and the Have mats filter (the plan's M3)
--   Mats tree              the docked panel and the standalone window (M5)
--   Mats bar               the HUD's switch, layout and look (M6)
--   Tooltips               the item tooltip's "used in" lines (M7)
--   Shopping and tracker   the shopping list and the tracker (M7)
--
-- Every row's path, type, default and words are declared here now, so the CLI, the reset and the
-- schema check see the whole surface from the first version; each feature reads its rows when its
-- milestone lands. Each page's Defaults button resets that page's rows; the global reset is
-- General's.

local H = NS.Helpers
local L = NS.L
local P = NS.defaults.profile
local M = NS.Settings.RowMakers

-- A mats bar change rebuilds the bar.
local function barChanged() NS.MatsBar.ApplySettings() end

-- A Mats tree change re-applies the docked panel and rebuilds both hosts' trees.
local function treeChanged()
    NS.TreePanel:ApplySettings()
    NS.TreeWindow.ApplySettings()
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
end

local function treeRows()
    local at = { page = "tree", group = L["Mats tree"], onChange = treeChanged }
    M.bool("tree.dock", P.tree.dock, L["Dock beside the Professions window"],
        L["Show the Mats tree as a panel on the Professions window's right edge, following the selected recipe."], at)
    M.slider("tree.depth", P.tree.depth, 1, 4, 1, L["Sub-recipe depth"],
        L["How many levels of sub-recipes the tree expands."], M.with(at, { validate = M.wholeIn(1, 4) }))
    M.pick("tree.fullDB", P.tree.fullDB,
        M.choices{ "tree", L["When the tree first opens"], "never", L["Never"] },
        L["Load ForeverDB_Full"],
        L["When the full ForeverDB loads for drop rates and spots: on the tree's first open, out of combat, or never. A tooltip never loads it."], at)
    M.bool("tree.showPredicted", P.tree.showPredicted, L["Show predicted yield"],
        L["Show how many each craft makes, from the recipe data."], at)
    M.bool("tree.altClick", P.tree.altClick, L["Alt+click opens the tree"],
        L["Alt+click an item link to open the Mats tree on that item."], at)
end

local function barRows()
    local on = { page = "bar", group = L["Mats bar"], onChange = barChanged }
    M.bool("bar.enabled", P.bar.enabled, L["Show the mats bar"],
        L["Show a bar of the trade goods in your bags, one icon per category."], on)
    local sub = M.with(on, { disabledIf = M.unless("bar.enabled", true) })
    M.pick("bar.layout", P.bar.layout, M.choices{ "bar", L["Bar"], "grid", L["Grid"] }, L["Layout"],
        L["A row of categories with a flyout each, or a grid of every item."], sub)
    M.pick("bar.orientation", P.bar.orientation,
        M.choices{ "horizontal", L["Horizontal"], "vertical", L["Vertical"] }, L["Orientation"],
        L["Which way the bar runs."], sub)
    M.pick("bar.flyout", P.bar.flyout, M.choices{ "hover", L["On hover"], "click", L["On click"] },
        L["Open a category"], L["Whether a category's items open when you point at it or when you click it."], sub)
    local look = M.with(sub, { group = L["Look"] })
    M.slider("bar.iconSize", P.bar.iconSize, 24, 64, 1, L["Icon size"], L["The size of each icon, in pixels."],
        M.with(look, { validate = M.wholeIn(24, 64) }))
    M.slider("bar.spacing", P.bar.spacing, 0, 16, 1, L["Spacing"], L["The gap between icons, in pixels."],
        M.with(look, { validate = M.wholeIn(0, 16) }))
    M.bool("bar.labels", P.bar.labels, L["Show category names"], L["Write each category's name under its icon."], look)
    M.bool("bar.counts", P.bar.counts, L["Show counts"], L["Write how many you hold on each icon."], look)
end

local function tooltipRows()
    local at = { page = "tooltip", group = L["Item tooltip"] }
    M.bool("tooltip.enabled", P.tooltip.enabled, L["Add TradeCraft to item tooltips"],
        L["Add the recipes an item is used in to its tooltip."], at)
    M.bool("tooltip.shiftDetail", P.tooltip.shiftDetail, L["Hold Shift for detail"],
        L["Hold Shift over an item to list every recipe it is used in."],
        M.with(at, { disabledIf = M.unless("tooltip.enabled", true) }))
end

local function shopRows()
    M.bool("shop.autoOpen", P.shop.autoOpen, L["Open at a vendor"],
        L["Open the shopping list when you talk to a vendor who sells something on it."],
        { page = "shop", group = L["Shopping list"] })
    M.bool("tracker.toast", P.tracker.toast, L["Say when a tracked craft is ready"],
        L["Show a message when your bags hold the mats for a tracked craft."],
        { page = "shop", group = L["Tracker"] })
end

NS.RegisterSchemaRows(M.Collect(function()
    listRows()
    treeRows()
    barRows()
    tooltipRows()
    shopRows()
end))

local PAGES = {
    { key = "list", title = L["Recipe list"],
      tip = L["Reset the Recipe list page's settings (the mats pips and the Have mats filter) to their defaults."] },
    { key = "tree", title = L["Mats tree"],
      tip = L["Reset the Mats tree page's settings to their defaults."] },
    { key = "bar", title = L["Mats bar"],
      tip = L["Reset the Mats bar page's settings (its layout and look) to their defaults."] },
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
            H.ClearScroll(c)
            H.RenderTabbedSchema(c, page.key)
        end)
        return Settings.RegisterCanvasLayoutSubcategory(parentCategory, ctx.panel, page.title)
    end
end

for _, page in ipairs(PAGES) do
    NS.RegisterOptionsPage(page.key, page.title, builder(page))
end
