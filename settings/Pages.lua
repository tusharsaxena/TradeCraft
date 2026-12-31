local addonName, NS = ...
-- settings/Pages.lua — the feature pages, in the plan's order (its M8), between General
-- (settings/General.lua, registered first) and Profiles (settings/Profiles.lua, last):
--
--   Recipe List            the mats pips, the Have mats filter and the bank and alt counts (the plan's M3)
--   Recipe Tree            the one window, docked or floating (M5; v0.2.0's M2): Window, What it shows
--                          and Sources, the waypoint provider among them (M8; R8-TC3)
--   Mats Bar               the HUD's General, Layout, Look, Items and Order tabs (M6; settings/PageMatsBar.lua)
--   Tooltips               the item tooltip's "used in" lines (M7)
--   Shopping and Tracker   the shopping list and the tracker (M7), under two headings
--
-- A feature page's first tab is General where it holds the page's switch, identity or acts (Mats bar,
-- Tooltips), and is otherwise named for what it does hold (Recipe list, Recipe tree, Shopping and
-- tracker): options-ui-§13 as of the standard's v2.129.0 (G-31; LibKa0s#135's G-31-follow-up, which
-- undid the settings rework's amendment 1, docs/settings-rework/2026-12-09/). A one-tab page draws
-- that one tab.
--
-- Every row's path, type, default and words are declared here now, so the CLI, the reset and the
-- schema check see the whole surface from the first version; each feature reads its rows when its
-- milestone lands. Each page's Defaults button resets that page's rows; the global reset is
-- General's.

local H = NS.Helpers
local L = NS.L
local P = NS.defaults.profile
local M = NS.Settings.RowMakers

local PROVIDER_TIP = L["Who shows a source's nearest spot when you click it in the Recipe tree. Automatic and TomTom: TomTom's arrow when TomTom is loaded, otherwise TradeCraft's arrow. TradeCraft's arrow: TradeCraft's own, else TomTom's. Chat only: no arrow. Every waypoint set says so in one chat line."]

-- The `waypoint.provider` row: the library's ProviderRow (LibKa0s#141) when WaypointArrow carries it,
-- else the same four choices in our words (a library-absent load, where only Chat only can draw).
local function providerRow(base)
    local WA = LibStub and LibStub("LibKa0s-WaypointArrow-1.0", true)
    local row = WA and type(WA.ProviderRow) == "function" and WA.ProviderRow({
        path = "waypoint.provider", default = P.waypoint.provider, arrowLabel = L["TradeCraft's arrow"] })
    if not row then
        return M.pick("waypoint.provider", P.waypoint.provider,
            M.choices{ "auto", L["Automatic"], "tomtom", L["TomTom"], "arrow", L["TradeCraft's arrow"],
                "chat", L["Chat only"] },
            L["Show waypoints with"], PROVIDER_TIP, base)
    end
    return M.pick(row.path, row.default, row.values, row.label, PROVIDER_TIP, base)
end

-- A Recipe tree change re-places the window and rebuilds its tree.
local function treeChanged()
    NS.RecipeTree.ApplySettings()
end

-- A recipe-list change repaints the rows on screen.
local function listChanged() NS.RecipeList:Repaint() end

local GENERAL = L["General"]
-- The one tab of each page that has no switch, identity or acts, named for what it holds.
local LIST_TAB, TREE_TAB, SHOP_TAB = L["Recipe list"], L["Recipe tree"], L["Shopping and tracker"]

-- A window's own scale (docs/settings/2026-12-30/, D-1): 50% to 200% of the size it was built at.
local function scaleRow(path, default, label, tip, at)
    M.slider(path, default, 0.5, 2, 0.05, label, tip, M.told(at, tip))
end

local function listRows()
    local at = { page = "list", group = LIST_TAB, subgroup = L["Recipe rows"], onChange = listChanged }
    M.bool("list.pips", P.list.pips, L["Show mats pips"],
        L["Mark each recipe in the Professions window's list with how many you can craft from the mats in your bags. Off also hides the profit per craft, the name colors and how many of the made item you own."], at)
    local needsPips = M.with(at, { disabledIf = M.unless("list.pips", true) })
    local function part(path, default, label, words)
        M.bool(path, default, label, words, M.told(needsPips, words, L["Needs Show mats pips."]))
    end
    part("list.profit", P.list.profit, L["Show profit per craft"],
        L["Show the profit per craft at the right of each recipe."])
    part("list.diffColors", P.list.diffColors, L["Color names by difficulty"],
        L["Color each recipe's name by how likely it is to raise your skill."])
    M.pick("list.filterMode", P.list.filterMode, M.choices{ "dim", L["Dim"], "hide", L["Hide"] },
        L["Have mats filter"],
        L["What the Have mats filter does to recipes you hold no mats for: dim them, or hide them. Hide dims too until hiding rows is confirmed safe on WoW Forever."], at)
    -- The bank and alt counts (TradeCraft #1, #3; modules/Holdings.lua): grayed with no data addon.
    -- Its tooltip names the source counting now, read on every hover (LibKa0s#133, Options' function
    -- tooltips) through H:CurrentSource, the pure read: a hover hooks nothing and arms no bump.
    local baseTip = L["Count what your bank and your other characters hold, through Ka0s Loot History (recommended) or Syndicator. Without either, TradeCraft counts your bags alone. The counts reach the recipe list's pips, the Recipe tree's Have column and the shopping list."]
    local sourceTip = { loothistory = L["Counting through Ka0s Loot History."],
                        syndicator  = L["Counting through Syndicator."] }
    local function elsewhereTip()
        local now = sourceTip[NS.Holdings:CurrentSource() or ""]
        return now and L["%s %s"]:format(baseTip, now) or baseTip
    end
    M.bool("list.elsewhere", P.list.elsewhere, L["Count the bank and alts"], elsewhereTip,
        M.with(at, { defaultAfter = baseTip, disabledIf = function() return NS.Holdings:Source() == nil end,
                     onChange = function() NS.Holdings:Changed(); listChanged() end }))
    -- Who styles the recipe rows beside EllesmereUI's restyle (R9-TC4, modules/ProfessionChoice.lua):
    -- live only while EllesmereUI could restyle the window; a change writes its Profession Tabs
    -- option and offers a reload where it changed.
    M.pick("profession.owner", P.profession.owner,
        M.choices{ "ask", L["Ask when the window opens"], "tradecraft", L["TradeCraft"], "ellesmere", L["EllesmereUI"] },
        L["Profession window"],
        L["Who styles the Professions window's recipe rows while EllesmereUI's profession restyle is installed. TradeCraft: its craftable count, name color and profit; EllesmereUI's Profession Tabs option goes off (account-wide, after a reload). EllesmereUI: its recipe icons, difficulty dot and skill-up chance; TradeCraft paints no rows but keeps its row tooltip, badges, tree, shopping list and tracker."],
        M.with(at, { disabledIf = function() return not NS.Compat.EllesmereProfessionsAvailable() end,
                     onChange = function(v) NS.ProfessionChoice.Apply(v) end }))
    local badges = L["Show where each reagent comes from on its slot in the Professions window."]
    M.bool("list.badges", P.list.badges, L["Show source badges"], badges,
        M.told({ page = "list", group = LIST_TAB, subgroup = L["Reagents"],
                 onChange = function() NS.ReagentBadges.ApplySettings() end }, badges))
end

local function treeRows()
    local at = { page = "tree", group = TREE_TAB, onChange = treeChanged }
    local window = M.with(at, { subgroup = L["Window"] })
    -- Whether the tree opens with the Professions window (round 5: a drawn preference; a close hides
    -- the tree for that visit only and writes nothing, modules/RecipeTree.lua).
    M.bool("tree.open", P.tree.open, L["Open with the Professions window"],
        L["Dock the Recipe tree beside the Professions window every time it opens. Closing the tree hides it until the Professions window opens again."], window)
    M.bool("tree.dock", P.tree.dock, L["Dock beside the Professions window"],
        L["Show the Recipe tree on the Professions window's right edge while it is open. The dock mark and dragging the title bar also set this."], window)
    M.bool("tree.locked", P.tree.locked, L["Lock the Recipe tree"],
        L["Stop the Recipe tree being dragged, so a docked tree does not tear off to float. The lock mark on its title bar also sets this."], window)
    M.bool("tree.altClick", P.tree.altClick, L["Alt+click opens the Recipe tree"],
        L["Alt+click an item link to open the Recipe tree on that item."], window)
    scaleRow("tree.scale", P.tree.scale, L["Recipe tree scale"], L["Scales the Recipe tree window."], window)
    local shows = M.with(at, { subgroup = L["What it shows"] })
    M.slider("tree.depth", P.tree.depth, 1, 4, 1, L["Sub-recipe depth"],
        L["How many levels of sub-recipes the Recipe tree expands."], M.with(shows, { validate = M.wholeIn(1, 4) }))
    M.bool("tree.showPredicted", P.tree.showPredicted, L["Show predicted yield"],
        L["Show how many each craft makes, from the recipe data."], shows)
    local sources = M.with(at, { subgroup = L["Sources"] })
    M.pick("tree.fullDB", P.tree.fullDB,
        M.choices{ "tree", L["When the Recipe tree first opens"], "never", L["Never"] },
        L["Load the full ForeverDB"],
        L["When ForeverDB_Full, the drop rates and spots, loads: on the Recipe tree's first open, out of combat, or never. A tooltip never loads it."], sources)
    -- What a source click in the tree does (modules/TreeCardList.lua, core/WaypointSetup.lua): TomTom's
    -- waypoint, our arrow, or a chat line (R8-TC3: this pick replaced the arrow switch, schema 5). On
    -- this page since the settings rework (it was Shopping and tracker > Waypoints). Since LibKa0s#141
    -- (R14) the row is the library's shared one (WaypointArrow's ProviderRow: Automatic, TomTom, our
    -- arrow, Chat only, default Automatic), in this schema's row shape with our own tooltip.
    providerRow(M.with(sources, { onChange = function() NS.Waypoint:ApplySettings() end }))
    -- The two per-character rows below are drawn by no control: declared last with no subgroup, so
    -- neither draws a heading nor splits a subsection's run (LibKa0s OptionsFlow's startSubgroup).
    -- Whether the right pane is folded away (round 3 R2): the fold mark writes it (modules/RecipeTree.lua,
    -- its one writer) into this character's store, so no profile switch, copy or reset reaches it.
    -- Any write (the mark, this page's Defaults, the CLI) re-places the window: its onChange.
    M.bool("char.treeFolded", NS.defaults.char.treeFolded, L["Fold the Recipe tree's details pane"],
        L["Whether the Recipe tree shows its tree alone, with the details pane folded away. The fold mark on its title bar sets it, for this character."],
        { page = "tree", group = TREE_TAB, skipRender = true,
          onChange = function() NS.RecipeTree.ApplyFold() end })
    -- The Recipe tree's remembered open or close (round 5d, the owner: "if i closed it; next time i
    -- reopen the professions tab it should stay closed"): a close the player makes writes false, a
    -- show the player asks for writes true (modules/RecipeTree.lua, its one writer), per character.
    M.bool("char.treeOpen", NS.defaults.char.treeOpen, L["Show the Recipe tree"],
        L["Whether the Recipe tree comes back with the Professions window. Closing it sets this off, opening it sets it on, for this character."],
        { page = "tree", group = TREE_TAB, skipRender = true })
    -- MIN-TC: the floating window folded to its title bar. The minimize mark writes it (shown only while
    -- the tree floats), in the profile like the lock; any write re-places the window.
    M.bool("tree.minimized", P.tree.minimized, L["Minimize the Recipe tree"],
        L["Whether the floating Recipe tree is folded to its title bar. The minimize mark on its title bar sets it."],
        { page = "tree", group = TREE_TAB, skipRender = true,
          onChange = function() NS.RecipeTree.ApplyMinimize() end })
end

-- The Mats Bar page's rows and its two host tabs are settings/PageMatsBar.lua's (the window
-- redo's R5; General, Layout, Look, Items and Order since the settings rework).
local BAR_PAGE = NS.Settings.MatsBarPage

local function tooltipRows()
    local at = { page = "tooltip", group = GENERAL }
    M.bool("tooltip.enabled", P.tooltip.enabled, L["Add TradeCraft to item tooltips"],
        L["Add a short TradeCraft block to item tooltips outside TradeCraft: where the item comes from, and how many of your recipes use it."], at)
    -- The dependent tails (options-ui-§21) name this same tab's rows, so no location.
    local needsBlock = L["Needs Add TradeCraft to item tooltips."]
    local blockOff = M.unless("tooltip.enabled", true)
    local line = M.with(at, { disabledIf = blockOff })
    local source = L["Show the item's source in its tooltip."]
    M.bool("tooltip.source", P.tooltip.source, L["Show where it comes from"], source, M.told(line, source, needsBlock))
    local usedIn = L["Show how many of your recipes use the item in its tooltip."]
    M.bool("tooltip.usedIn", P.tooltip.usedIn, L["Show recipes that use it"], usedIn, M.told(line, usedIn, needsBlock))
    local shift = L["Hold Shift over an item to list every source: vendors first, then drops, nodes and containers."]
    local sourceOff = M.unless("tooltip.source", true)
    M.bool("tooltip.shiftDetail", P.tooltip.shiftDetail, L["Hold Shift for detail"], shift,
        M.with(M.told(at, shift, needsBlock, L["Needs Show where it comes from."]),
            { disabledIf = function() return blockOff() or sourceOff() end }))
end

-- The toast's place in the toast library's shape: { point, relativePoint, x, y }, a client's anchor names.
local ANCHORS = { TOPLEFT = true, TOP = true, TOPRIGHT = true, LEFT = true, CENTER = true, RIGHT = true,
    BOTTOMLEFT = true, BOTTOM = true, BOTTOMRIGHT = true }
local isOffset = NS.Settings.Checks.inRange(-100000, 100000)

local function isToastPoint(v)
    return type(v) == "table" and ANCHORS[v[1]] == true and ANCHORS[v[2]] == true
        and isOffset(v[3]) and isOffset(v[4])
end

-- A tracker change repaints the list (its lock mark).
local function trackerChanged() NS.Tracker.Refresh() end

local function shopRows()
    local shopping = { page = "shop", group = SHOP_TAB, subgroup = L["Shopping list"] }
    M.bool("shop.autoOpen", P.shop.autoOpen, L["Open at a vendor"],
        L["Open the shopping list when you talk to a vendor who sells something on it."],
        shopping)
    scaleRow("shop.scale", P.shop.scale, L["Shopping list scale"], L["Scales the shopping list window."],
        M.with(shopping, { onChange = function() NS.ShoppingWindow.ApplyScale() end }))
    local tracker = { page = "shop", group = SHOP_TAB, subgroup = L["Tracker"], onChange = trackerChanged }
    M.bool("tracker.toast", P.tracker.toast, L["Say when a tracked craft is ready"],
        L["Show a message when your bags hold the mats for a tracked craft."], tracker)
    local stays = L["How long the Ready to craft toast stays on screen."]
    M.slider("tracker.toastDuration", P.tracker.toastDuration, 2, 30, 1, L["Toast duration (seconds)"], stays,
        M.with(M.told(tracker, stays, L["Needs Say when a tracked craft is ready."]),
            { validate = M.wholeIn(2, 30), disabledIf = M.unless("tracker.toast", true) }))
    M.bool("tracker.locked", P.tracker.locked, L["Lock the tracker"],
        L["Stop the tracker being dragged by its title bar."], tracker)
    local inCombat = L["Hide the tracker in combat."]
    M.bool("tracker.hideInCombat", P.tracker.hideInCombat, L["Hide in combat"], inCombat, M.told(tracker, inCombat))
    scaleRow("tracker.scale", P.tracker.scale, L["Tracker scale"], L["Scales the tracker."], tracker)
    -- 10% at the least: the list cannot be lost while its marks still work.
    local opacity = L["Opacity of the tracker."]
    M.slider("tracker.alpha", P.tracker.alpha, 0.1, 1, 0.05, L["Tracker opacity"], opacity,
        M.with(M.told(tracker, opacity), { isPercent = true }))
    -- Whether the tracker is open (round 5): its close mark, the Recipe tree's tracker mark, `/tc
    -- track` and a new Track write it (modules/Tracker.lua, its one writer) into this character's
    -- store, so a reload keeps a closed tracker closed and no profile switch reaches it. A preference
    -- with a row (architecture-§5), drawn by no control: declared last with no subgroup.
    M.bool("char.trackerOpen", NS.defaults.char.trackerOpen, L["Show the tracker"],
        L["Whether the tracker shows while something is tracked. Its close mark, the tracker mark on the Recipe tree and /tc track set it, for this character."],
        { page = "shop", group = SHOP_TAB, skipRender = true, onChange = trackerChanged })
    -- MIN-TC: each window folded to its title bar. The minimize mark writes it, in the profile like
    -- the tracker's lock; any write lays the window out again. Drawn by no control.
    M.bool("shop.minimized", P.shop.minimized, L["Minimize the shopping list"],
        L["Whether the shopping list is folded to its title bar. The minimize mark on its title bar sets it."],
        { page = "shop", group = SHOP_TAB, skipRender = true,
          onChange = function() NS.ShoppingWindow.ApplyFold() end })
    M.map("tracker.toastPoint", P.tracker.toastPoint, isToastPoint, L["Toast place"],
        L["Where the Ready to craft toast shows. Drag it in test mode to set it."],
        { page = "shop", group = SHOP_TAB, onChange = function() NS.TrackerToast.Refresh() end })
    M.bool("tracker.minimized", P.tracker.minimized, L["Minimize the tracker"],
        L["Whether the tracker is folded to its title band. The minimize mark on its title band sets it."],
        { page = "shop", group = SHOP_TAB, skipRender = true, onChange = trackerChanged })
end

NS.RegisterSchemaRows(M.Collect(function()
    listRows()
    treeRows()
    BAR_PAGE.Rows()
    tooltipRows()
    shopRows()
end))

local PAGES = {
    { key = "list", title = L["Recipe List"],
      tip = L["Restore every Recipe List setting on this profile to its default: Show mats pips, Show profit per craft, Color names by difficulty, Have mats filter, Count the bank and alts, Profession window and Show source badges."] },
    { key = "tree", title = L["Recipe Tree"],
      tip = L["Restore every Recipe Tree setting on this profile to its default: Recipe tree scale, Show waypoints with and whether the floating tree is minimized among them. Also resets, for this character, the fold of the details pane and whether the tree comes back with the Professions window."] },
    -- The lists lead (amendment 4 of the settings rework's approval): a page reset has no per-row
    -- veto (LibKa0s Options' RestoreDefaults), so this Defaults wipes the player's own lists too and confirms first
    -- (`confirm`, options-ui-§13).
    { key = "bar", title = L["Mats Bar"],
      tip = L["Restore every Mats Bar setting on this profile to its default: your Always show and Never show lists, the mats moved to another category, My categories, the category order and every tab of this page. The Scale and Opacity drawn here belong to the General page and stay."],
      opts = BAR_PAGE.opts, park = BAR_PAGE.Park, confirm = "TRADECRAFT_RESET_MATSBAR_PAGE" },
    { key = "tooltip", title = L["Tooltips"],
      tip = L["Restore every Tooltips setting on this profile to its default: Add TradeCraft to item tooltips, Show where it comes from, Show recipes that use it and Hold Shift for detail."] },
    { key = "shop", title = L["Shopping and Tracker"],
      tip = L["Restore every Shopping and Tracker setting on this profile to its default: Open at a vendor, Say when a tracked craft is ready, Toast duration and the toast's place, Lock the tracker, Hide in combat, Tracker opacity, the scale of each window and whether each is minimized. Also resets whether the tracker shows for this character."] },
}

-- The Mats Bar page's Defaults reaches the player's own lists, so it confirms first (options-ui-§13,
-- v2.129.0): the house pair of options-ui-§12, the page and the lists named in the tooltip's words.
-- The library refuses the click in combat; the press and the accept refuse again through
-- O.RefuseInCombat, because a popup can stay open into a pull (options-ui-§2). `data` is the page's ctx.
StaticPopupDialogs.TRADECRAFT_RESET_MATSBAR_PAGE = {
    text         = L["Reset the Mats Bar page to its defaults? Your Always show and Never show lists, the mats moved to another category, My categories and the category order are discarded with every other Mats Bar setting."],
    button1      = YES,
    button2      = NO,
    timeout      = 0,
    whileDead    = true,
    hideOnEscape = true,
    OnAccept     = function(_, ctx)
        if H.RefuseInCombat("defaults", L["Mats Bar"]) then return end
        H.RestoreDefaults("bar", ctx)
    end,
}

-- ── the builder ─────────────────────────────────────────────────────────────────────────────

local function builder(page)
    return function(parentCategory)
        local ctx = H.CreatePanel(addonName .. page.key .. "Panel", page.title, {
            pageKey = page.key, defaultsButton = true, defaultsTooltip = page.tip,
        })
        ctx.panel.defaultsOnClick = function()
            if not page.confirm then return H.RestoreDefaults(page.key, ctx) end
            if H.RefuseInCombat("defaults", page.title) then return end
            StaticPopup_Show(page.confirm, nil, nil, ctx)
        end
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
