local addonName, NS = ...
-- settings/Pages.lua — the feature pages, in the plan's order (its M8), between General
-- (settings/General.lua, registered first) and Profiles (settings/Profiles.lua, last):
--
--   Recipe list            the mats pips and the Have mats filter (the plan's M3)
--   Mats tree              the docked panel and the standalone window (M5)
--   Mats bar               the HUD's switch, layout, look, category order and hidden mats (M6)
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

-- ── the mats bar's category order and hidden mats (the plan's M6) ───────────────────────────

-- bar.order: every category key once (core/Constants.lua C.CATEGORIES), in any order.
local VALID_CATEGORY = {}
for _, key in ipairs(NS.Constants.CATEGORIES) do VALID_CATEGORY[key] = true end

local function isOrder(v)
    if type(v) ~= "table" or #v ~= #NS.Constants.CATEGORIES then return false end
    local seen = {}
    for _, key in ipairs(v) do
        if not VALID_CATEGORY[key] or seen[key] then return false end
        seen[key] = true
    end
    return true
end

-- bar.hidden: item id -> true.
local function isHidden(v)
    if type(v) ~= "table" then return false end
    for id, on in pairs(v) do
        if type(id) ~= "number" or on ~= true then return false end
    end
    return true
end

local LISTS = L["Order and hidden mats"]

-- Redraw the page once the click that changed a list has returned (AceGUI's widgets are released
-- by the redraw, so never from inside their own callback).
local function redrawSoon(ctx)
    NS.addon:ScheduleTimer(function() H.RefreshPanel(ctx, true) end, 0)
end

-- One line of the order list: the category's place and name, then Move up and Move down.
local function orderLine(ctx, scroll, i, key, n)
    local AceGUI = NS.AceGUI
    local row = AceGUI:Create("SimpleGroup")
    row:SetLayout("Flow")
    row:SetFullWidth(true)
    local label = AceGUI:Create("Label")
    label:SetText(L["%d. %s"]:format(i, L[key]))
    label:SetRelativeWidth(0.5)
    row:AddChild(label)
    for _, b in ipairs({ { L["Move up"], -1, i > 1 }, { L["Move down"], 1, i < n } }) do
        local button = AceGUI:Create("Button")
        button:SetText(b[1])
        button:SetRelativeWidth(0.24)
        button:SetDisabled(not b[3])
        button:SetCallback("OnClick", function()
            if NS.MatsBar.MoveCategory(key, b[2]) then redrawSoon(ctx) end
        end)
        row:AddChild(button)
    end
    scroll:AddChild(row)
end

-- The hidden mats, sorted by id, in O.IdList's entry shape.
local function hiddenEntries()
    local out = {}
    local hidden = NS.GetSetting("bar.hidden")
    for id in pairs(type(hidden) == "table" and hidden or {}) do out[#out + 1] = { id = id } end
    table.sort(out, function(a, b) return a.id < b.id end)
    return out
end

-- The ids the add box suggests: the mats in the bags now.
local function heldMats()
    local out = {}
    for id in pairs(NS.Compat.BagItems()) do
        if NS.Classify:MatCategory(id) then out[#out + 1] = id end
    end
    table.sort(out)
    return out
end

-- The tab: the category order (a simple up/down list; the vendored LibKa0s-Options-1.0 has no
-- reorderable settings row) and the Hidden mats list (O.IdList, Remove brings a mat back).
local function categoryTab(ctx)
    H.Section(ctx, L["Category order"])
    H.TextRow(ctx, L["Both layouts list the categories in this order. A category you hold nothing of is left out."])
    local scroll = H.EnsureScroll(ctx)
    if NS.AceGUI and scroll then
        local order = NS.MatsBar.Order()
        for i, key in ipairs(order) do orderLine(ctx, scroll, i, key, #order) end
    end
    H.IdList(ctx, {
        kind = "item", heading = L["Hidden mats"], label = L["Hide a mat"],
        tooltip = L["An item id, a link or the name of a mat in your bags."],
        emptyText = L["No mats are hidden. Alt+click a mat on the bar to hide it."],
        entries = hiddenEntries, candidates = heldMats,
        onAdd = function(id) NS.MatsBar.HideItem(id) end,
        onRemove = function(id) NS.MatsBar.UnhideItem(id) end,
    })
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
    M.pick("bar.gridSort", P.bar.gridSort, M.choices{ "count", L["Most held first"], "name", L["By name"] },
        L["Sort the grid"], L["How the grid orders the items in each category's row."], sub)
    local look = M.with(sub, { group = L["Look"] })
    M.slider("bar.iconSize", P.bar.iconSize, 24, 64, 1, L["Icon size"], L["The size of each icon, in pixels."],
        M.with(look, { validate = M.wholeIn(24, 64) }))
    M.slider("bar.spacing", P.bar.spacing, 0, 16, 1, L["Spacing"], L["The gap between icons, in pixels."],
        M.with(look, { validate = M.wholeIn(0, 16) }))
    M.bool("bar.labels", P.bar.labels, L["Show category names"], L["Write each category's name under its icon."], look)
    M.bool("bar.counts", P.bar.counts, L["Show counts"], L["Write how many you hold on each icon."], look)
    -- The category order and the hidden mats: tables written whole through the seam, drawn by the
    -- page's own tab (categoryTab below), never by the flow engine.
    local lists = M.with(on, { group = LISTS })
    M.map("bar.order", P.bar.order, isOrder, L["Category order"],
        L["The order both layouts list the categories in."], lists)
    M.map("bar.hidden", P.bar.hidden, isHidden, L["Hidden mats"],
        L["Mats the bar leaves out. Alt+click a mat on the bar to hide it."], lists)
end

local function tooltipRows()
    local at = { page = "tooltip", group = L["Item tooltip"] }
    M.bool("tooltip.enabled", P.tooltip.enabled, L["Add TradeCraft to item tooltips"],
        L["Add a TradeCraft block to item tooltips: the item's source, the recipes it is used in and how many you hold."], at)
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
        L["Keep the tracker where it is. Unlock it to drag it by its header."], tracker)
    M.bool("waypoint.arrow", P.waypoint.arrow, L["Show the waypoint arrow"],
        L["Point an arrow at a source's nearest spot when you click it in the Mats tree. Off, a chat line names the map and the spot instead."],
        { page = "shop", group = L["Waypoints"], onChange = function() NS.Waypoint:ApplySettings() end })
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
      tip = L["Reset the Mats bar page's settings (its layout, look, category order and hidden mats) to their defaults."],
      opts = { tabs = { { key = LISTS, render = categoryTab } } } },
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
            H.RenderTabbedSchema(c, page.key, nil, nil, page.opts)
        end)
        return Settings.RegisterCanvasLayoutSubcategory(parentCategory, ctx.panel, page.title)
    end
end

for _, page in ipairs(PAGES) do
    NS.RegisterOptionsPage(page.key, page.title, builder(page))
end
