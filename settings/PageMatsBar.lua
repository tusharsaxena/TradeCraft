local addonName, NS = ...
-- settings/PageMatsBar.lua — the Mats bar page's rows and its two host tabs (the window redo's R5,
-- spec 8; laid out again by the settings rework, docs/settings-rework/2026-12-09/), out of
-- settings/Pages.lua, which builds the page. Five tabs, one per schema group:
--
--   General  Show the mats bar (the page's switch, unheaded, options-ui-§7 and §14), then Visibility:
--            when the bar shows (always, out of combat only, on hover), its combat and faded opacity,
--            and the Master controls' Opacity
--   Layout   the bar (layout, which way it grows and wraps, icon size, spacing, padding, the grid's
--            sort and the Master controls' Scale) and the flyout (how it opens, which way its icons
--            grow, its column and rows, sort, scale, gap and close delay); the wrap rows and the
--            flyout are hidden under the grid, the grid's sort under the bar (options-ui-§22)
--   Look     backdrop and border (each on or off, a color with its Use the skin's color companion,
--            the thickness) and the slots (edge, zoom, count, labels, the category accents)
--
-- The border block is written here, not composed by O.BorderGroup (options-ui-§16, anti-pattern #73):
-- a documented deviation (docs/ARCHITECTURE.md), because the bar draws no border-style picker and no
-- class color, and the composer's swatch tooltip names a class-color companion the bar has not got.
-- Each color follows the skin through its `<color>FromSkin` bool (skinning-§6), as the composer's
-- would; every row but Show the mats bar is dimmed while the bar is off (offOr), and its tooltip
-- says so (options-ui-§21, Dependent rows: needsBar below).
--   Items    Locations (the account-wide count and its drag list), Bar shows, Always show, Never
--            show, the category overrides and the player's own categories (the window redo's R6):
--            settings/PageMatsBarItems.lua's rows and tab
--   Order    the category order (bar.order, the player's own categories among the built-in ones), a
--            drag list drawn by its own tab
--
-- Scale and opacity keep their Master controls paths (`scale`, `alpha`, General's page): a mirror
-- row with no path, read and written through the same seam, draws each on its tab (an afterSubgroup
-- hook), so one setting has one path and two controls.
--
-- LOAD-BEARING: after settings/General.lua (the Master controls' rows the mirrors copy) and
-- settings/PageMatsBarItems.lua (NS.Settings.MatsBarItems, read at FILE SCOPE), and before
-- settings/Pages.lua, which collects these rows and builds the page from NS.Settings.MatsBarPage.

local H = NS.Helpers
local L = NS.L
local P = NS.defaults.profile
local M = NS.Settings.RowMakers
local Items = NS.Settings.MatsBarItems

local GENERAL, LAYOUT, LOOK, ITEMS, ORDER_TAB = L["General"], L["Layout"], L["Look"], L["Items"], L["Order"]
local VISIBILITY_SUB, BAR_SUB, FLYOUT_SUB = L["Visibility"], L["Bar"], L["Flyout"]
local BORDER_SUB, SLOTS_SUB = L["Backdrop and border"], L["Slots"]

-- A mats bar change rebuilds the bar.
local function barChanged() NS.MatsBar.ApplySettings() end

-- bar.order: every built-in category key once (core/Constants.lua C.CATEGORIES), and any custom
-- category's key ("c1", ...) at most once, in any order. A custom key whose category is gone is
-- stored harmlessly: NS.MatsBar.Order reads past it.
local VALID_CATEGORY = {}
for _, key in ipairs(NS.Constants.CATEGORIES) do VALID_CATEGORY[key] = true end

local function isOrder(v)
    if type(v) ~= "table" then return false end
    local seen, builtIn = {}, 0
    for _, key in ipairs(v) do
        local custom = type(key) == "string" and key:match("^c%d+$") ~= nil
        if seen[key] or not (VALID_CATEGORY[key] or custom) then return false end
        seen[key] = true
        if not custom then builtIn = builtIn + 1 end
    end
    return builtIn == #NS.Constants.CATEGORIES
end

-- ── the rows ────────────────────────────────────────────────────────────────────────────────

-- Dimmed while the bar is off, or while `also()` answers true (the row has nothing to do then). Every
-- row but Show the mats bar takes the bar-off half, so a row's own condition never replaces it.
local function offOr(also)
    return function()
        return NS.GetSetting("bar.enabled") ~= true or (also ~= nil and also() == true)
    end
end

local function settingIs(path, value) return function() return NS.GetSetting(path) == value end end
local function settingNot(path, value) return function() return NS.GetSetting(path) ~= value end end

-- The rows one layout uses and the other does not: hidden, not dimmed, under the layout that leaves
-- them unread (options-ui-§22: the bar's wrap and flyout under the grid, the grid's sort under the bar).
-- The library drops a row whose `shownWhen` fails from the render and redraws the page once when
-- bar.layout changes; the row stays in the schema, so the CLI, the resets and Defaults still reach it.
local BAR_ONLY = { path = "bar.layout", equals = "bar" }
local GRID_ONLY = { path = "bar.layout", equals = "grid" }

local DIRECTIONS = M.choices{ "right", L["Right"], "left", L["Left"], "up", L["Up"], "down", L["Down"] }
local ACROSS_ROW = M.choices{ "down", L["Down"], "up", L["Up"] }
local ACROSS_COLUMN = M.choices{ "right", L["Right"], "left", L["Left"] }

-- bar.wrapGrow's list: across bar.grow. Any of the four is stored (the CLI may set it before grow);
-- one along the bar reads as the first across it (NS.MatsBar.Look).
local function wrapChoices()
    local grow = NS.GetSetting("bar.grow")
    return (grow == "up" or grow == "down") and ACROSS_COLUMN or ACROSS_ROW
end

local function oneOfDirections(v)
    for _, e in ipairs(DIRECTIONS) do if e.value == v then return true end end
    return false
end

-- bar.grow changed: a stored wrap that no longer runs across it is written as the one the bar reads
-- (NS.MatsBar.Look's), so the Wrap grows dropdown always shows one of its values.
local function growChanged()
    local want = NS.MatsBar.Look().wrapGrow
    if NS.GetSetting("bar.wrapGrow") ~= want then NS.SetByPath("bar.wrapGrow", want) end
    barChanged()
end

local function barLayoutRows(on)
    local sub = M.with(on, { subgroup = BAR_SUB, disabledIf = offOr() })
    local wrap = M.with(sub, { shownWhen = BAR_ONLY })
    M.pick("bar.layout", P.bar.layout, M.choices{ "bar", L["Bar"], "grid", L["Grid"] }, L["Layout"],
        L["A row of categories with a flyout each, or a grid of every item."], sub)
    M.pick("bar.grow", P.bar.grow, DIRECTIONS, L["Bar grows"],
        L["Which way the bar adds buttons from its first category. The grid takes only whether this runs across or down: Up or Down lays its rows as columns."],
        M.with(sub, { onChange = growChanged }))
    M.slider("bar.wrapAfter", P.bar.wrapAfter, 0, 24, 1, L["Buttons before wrap (0 = never)"],
        L["How many buttons stand in a line before the bar starts another. 0 never wraps. The grid never wraps."],
        M.with(wrap, { validate = M.wholeIn(0, 24) }))
    M.pick("bar.wrapGrow", P.bar.wrapGrow, DIRECTIONS, L["Wrap grows"],
        L["Which way each new line of buttons goes, across the way the bar grows."],
        M.with(sub, { values = wrapChoices, validate = oneOfDirections,
            shownWhen = BAR_ONLY, disabledIf = offOr(settingIs("bar.wrapAfter", 0)) }))
    M.slider("bar.iconSize", P.bar.iconSize, 24, 64, 1, L["Icon size (px)"], L["The size of each icon."],
        M.with(sub, { validate = M.wholeIn(24, 64) }))
    M.slider("bar.spacing", P.bar.spacing, 0, 16, 1, L["Spacing (px)"], L["The gap between icons."],
        M.with(sub, { validate = M.wholeIn(0, 16) }))
    M.slider("bar.padding", P.bar.padding, 0, 16, 1, L["Padding (px)"],
        L["The space between the bar's edge and its icons."], M.with(sub, { validate = M.wholeIn(0, 16) }))
    M.pick("bar.gridSort", P.bar.gridSort, M.choices{ "count", L["Most held first"], "name", L["By name"] },
        L["Sort the grid"], L["How the grid orders the items in each category's row."],
        M.with(sub, { shownWhen = GRID_ONLY }))
end

local function flyoutRows(on)
    local fly = M.with(on, { subgroup = FLYOUT_SUB, disabledIf = offOr(), shownWhen = BAR_ONLY })
    M.pick("bar.flyout", P.bar.flyout, M.choices{ "hover", L["On hover"], "click", L["On click"] },
        L["Opens on"], L["Whether a category's items open when you point at it or when you click it."], fly)
    M.pick("bar.flyGrow", P.bar.flyGrow,
        M.choices{ "auto", L["Away from the screen edge"], "up", L["Up"], "down", L["Down"], "left", L["Left"],
            "right", L["Right"] },
        L["Icons grow"], L["Which way a category's items open from its button: away from the nearer screen edge, or always one way."], fly)
    M.slider("bar.flyColumnMax", P.bar.flyColumnMax, 1, 12, 1, L["Column holds up to"],
        L["How many items open as one column. More than that open in rows."], M.with(fly, { validate = M.wholeIn(1, 12) }))
    M.slider("bar.flyCols", P.bar.flyCols, 1, 12, 1, L["Then rows of"],
        L["How many items stand in each row once a category holds more than one column does."],
        M.with(fly, { validate = M.wholeIn(1, 12) }))
    M.pick("bar.flySort", P.bar.flySort,
        M.choices{ "count", L["Biggest stack first"], "name", L["By name"], "quality", L["By quality"] },
        L["Sort"], L["How a category's items are ordered, the first nearest its button."], fly)
    M.slider("bar.flyScale", P.bar.flyScale, 0.5, 2, 0.05, L["Flyout scale (%)"],
        L["The flyout's size against the bar's."], M.with(fly, { isPercent = true, masterTail = "scale" }))
    M.slider("bar.flyGap", P.bar.flyGap, 0, 16, 1, L["Gap from the bar (px)"],
        L["The space between a category's button and its flyout."], M.with(fly, { validate = M.wholeIn(0, 16) }))
    M.slider("bar.flyCloseDelay", P.bar.flyCloseDelay, 0, 2, 0.1, L["Close after leaving (seconds)"],
        L["How long a flyout opened on hover stays up after the pointer leaves it."], fly)
end

-- Bar border under a skin whose real border style wins (thickness 0: the skin's border): the toggle
-- reads ticked and is dimmed meanwhile, as the library's composed Show border is (compose minor 18).
local function skinStyleWins() return NS.MatsBarSlot.SkinBorderWins() end

local function borderRows(on)
    -- Each toggle is solo and each swatch opens its own line (startsLine), so a swatch sits beside its
    -- Use class color (options-ui-§17: immediately to its right; LibKa0s#135 S-2), and Use the skin's
    -- color (D-4 of the settings rework) flows to the next line. The bar is no unit's, so the class is
    -- the player's (classColorSource = "player"). Neither swatch is dimmed by its companions: under
    -- Use class color its opacity is still read (anti-pattern #74).
    local edge = M.with(on, { subgroup = BORDER_SUB })
    local filled = M.with(edge, { disabledIf = offOr(settingNot("bar.backdrop", true)) })
    M.bool("bar.backdrop", P.bar.backdrop, L["Bar backdrop"], L["Fill the bar and its flyouts behind the icons."],
        M.with(edge, { solo = true }))
    M.color("bar.backdropColor", P.bar.backdropColor, L["Backdrop color"],
        L["The backdrop's color, drawn while Use class color and Use the skin's color are off. Not read while Use class color is on, except for its opacity, which always applies."],
        M.with(filled, { startsLine = true, classColorSource = "player" }))
    M.bool("bar.backdropColorClassColor", P.bar.backdropColorClassColor, L["Use class color"],
        L["Draw the backdrop in your class's color, ahead of the skin's. The Backdrop color swatch's opacity still applies."],
        M.with(filled, { classColorSource = "player" }))
    M.bool("bar.backdropColorFromSkin", P.bar.backdropColorFromSkin, L["Use the skin's color"],
        L["Draw the backdrop in the skin's color. The Backdrop color swatch is not read while this is on, and Use class color comes first."],
        filled)
    M.bool("bar.border", P.bar.border, L["Bar border"],
        L["Draw an edge around the bar and its flyouts. A skin with a border style of its own draws it while Border thickness is 0."],
        M.with(edge, { solo = true, disabledIf = offOr(skinStyleWins),
            skinValue = function() return skinStyleWins() or nil end }))
    local bordered = M.with(edge, { disabledIf = offOr(function()
        return NS.GetSetting("bar.border") ~= true and not skinStyleWins()
    end) })
    M.color("bar.borderColor", P.bar.borderColor, L["Border color"],
        L["The border's color, drawn while Use class color and Use the skin's color are off. Not read while Use class color is on, except for its opacity, which always applies."],
        M.with(bordered, { startsLine = true, classColorSource = "player" }))
    M.bool("bar.borderColorClassColor", P.bar.borderColorClassColor, L["Use class color"],
        L["Draw the border in your class's color, ahead of the skin's. The Border color swatch's opacity still applies."],
        M.with(bordered, { classColorSource = "player" }))
    M.bool("bar.borderColorFromSkin", P.bar.borderColorFromSkin, L["Use the skin's color"],
        L["Draw the border in the skin's color. The Border color swatch is not read while this is on, and Use class color comes first."],
        bordered)
    M.slider("bar.borderSize", P.bar.borderSize, 0, 8, 1, L["Border thickness (px, 0 = the skin's)"],
        L["The border's width. 0 keeps the skin's own border."],
        M.with(bordered, { validate = M.wholeIn(0, 8) }))
end

local function slotRows(on)
    local slot = M.with(on, { subgroup = SLOTS_SUB })
    M.pick("bar.slotBorder", P.bar.slotBorder,
        M.choices{ "skin", L["The skin's edge"], "quality", L["Item quality"], "category", L["Category"] },
        L["Slot border"], L["The color of each icon's edge: the skin's HUD edge, the item's quality, or its category's accent."], slot)
    M.slider("bar.iconZoom", P.bar.iconZoom, 8, 25, 1, L["Icon zoom (%)"],
        L["How much of each icon's art is cut off each side, so its own dark rim does not read as a second edge. 8% is the least."],
        M.with(slot, { validate = M.wholeIn(8, 25) }))
    M.bool("bar.counts", P.bar.counts, L["Show counts"], L["Write how many you hold on each icon."], slot)
    M.pick("bar.countPoint", P.bar.countPoint,
        M.choices{ "BOTTOMRIGHT", L["Bottom right"], "BOTTOMLEFT", L["Bottom left"], "TOPRIGHT", L["Top right"],
            "TOPLEFT", L["Top left"], "CENTER", L["Center"] },
        L["Count position"], L["Which corner of the icon the count sits in."],
        M.with(slot, { disabledIf = offOr(settingNot("bar.counts", true)) }))
    M.bool("bar.labels", P.bar.labels, L["Show category names"], L["Write each category's name by its icon."], slot)
    local label = M.with(slot, { disabledIf = offOr(settingNot("bar.labels", true)) })
    M.pick("bar.labelText", P.bar.labelText, M.choices{ "name", L["Category name"], "short", L["Short name"] },
        L["Label text"], L["The category's name in full, or a shorter form of the longer names."], label)
    M.pick("bar.labelPoint", P.bar.labelPoint, M.choices{ "below", L["Below the slot"], "above", L["Above the slot"] },
        L["Label position"], L["Whether a category's name sits under its icon or over it."], label)
    M.slider("bar.labelSize", P.bar.labelSize, 6, 16, 1, L["Label size"],
        L["The size of the category names, before the skin's HUD text size scales it."],
        M.with(label, { validate = M.wholeIn(6, 16) }))
    M.bool("bar.accents", P.bar.accents, L["Category accents"],
        L["Write each category's name in its category's color."], slot)
end

-- The General tab: the page's switch, unheaded, then when and how strongly the bar is seen.
local function generalRows(on)
    M.bool("bar.enabled", P.bar.enabled, L["Show the mats bar"],
        L["Show a bar of the trade goods in your bags, one icon per category."], on)
    local vis = M.with(on, { subgroup = VISIBILITY_SUB, disabledIf = offOr() })
    M.pick("bar.show", P.bar.show,
        M.choices{ "always", L["Always"], "nocombat", L["Out of combat only"], "hover", L["On hover"] },
        L["When the bar shows"],
        L["When the bar is seen: always, only out of combat, or only while you point at it. General visibility on the General page > Master controls applies as well, so Out of combat only with its Only in combat never shows the bar."], vis)
    M.slider("bar.combatAlpha", P.bar.combatAlpha, 0, 1, 0.05, L["Combat opacity (%)"],
        L["How opaque the bar is in combat. 100% does not change it."],
        M.with(vis, { isPercent = true, masterTail = "alpha" }))
    M.slider("bar.fadeAlpha", P.bar.fadeAlpha, 0, 1, 0.05, L["Faded opacity (%)"],
        L["How opaque the bar is while you are not pointing at it or its open flyout. 100% does not fade."],
        M.with(vis, { isPercent = true, masterTail = "alpha" }))
end

-- The tails a row's tooltip ends with (options-ui-§21): the switch it needs, named with its location
-- off the General tab (Dependent rows), then the Master row that multiplies it, last (Rows a Master
-- row multiplies). A function tooltip (LibKa0s#133), so the base sentence stays an enUS key.
local NEEDS_HERE = L["Needs Show the mats bar."]
local NEEDS_ELSEWHERE = L["Needs Show the mats bar (Mats bar > General)."]
local MULTIPLIED = { scale = L["Multiplied by Master scale on the General page > Master controls."],
                     alpha = L["Multiplied by Master opacity on the General page > Master controls."] }

local function needsBar(row)
    local base, tail = row.tooltip, row.group == GENERAL and NEEDS_HERE or NEEDS_ELSEWHERE
    local multiplied = MULTIPLIED[row.masterTail]
    row.masterTail = nil
    row.tooltip = function(...)
        local text = type(base) == "function" and base(...) or base
        text = L["%s %s"]:format(text, tail)
        return multiplied and L["%s %s"]:format(text, multiplied) or text
    end
end

local function rows()
    local on = { page = "bar", onChange = barChanged }
    local declared = M.Collect(function()
        generalRows(M.with(on, { group = GENERAL }))
        barLayoutRows(M.with(on, { group = LAYOUT }))
        flyoutRows(M.with(on, { group = LAYOUT }))
        local look = M.with(on, { group = LOOK, disabledIf = offOr() })
        borderRows(look)
        slotRows(look)
        -- The Items tab's rows (settings/PageMatsBarItems.lua) and the category order: tables written
        -- whole through the seam, drawn by the page's own tabs, never by the flow engine.
        Items.Rows(M.with(on, { group = ITEMS, disabledIf = offOr() }))
    end)
    for _, row in ipairs(declared) do
        if row.path ~= "bar.enabled" and row.type ~= "map" then needsBar(row) end
        M.add(row)
    end
    M.map("bar.order", P.bar.order, isOrder, L["Category order"],
        L["The order both layouts list the categories in."], M.with(on, { group = ORDER_TAB }))
end

-- ── the Master controls' Scale and Opacity, mirrored ────────────────────────────────────────

-- A row with no path over the Master controls' `path`, in `subgroup`: the flow engine reads it with
-- get and writes it with set, both through the seam (Options W15).
local function mirror(path, group, subgroup)
    return function(ctx)
        local src = NS.FindSchemaRow(path)
        if not src then return end
        local row = { type = "number", label = src.label, tooltip = src.tooltip or src.desc,
            min = src.min, max = src.max, step = src.step, isPercent = src.isPercent,
            group = group, subgroup = subgroup,
            get = function() return NS.GetSetting(path) end,
            set = function(v) return NS.SetByPath(path, v) end }
        H.RenderGrid(ctx, { row })
    end
end

-- ── the category order: a drag list (options-ui-§18) ────────────────────────────────────────
--
-- LibKa0s-Widgets-1.0's ReorderPool (LibKa0s#161, WidgetsReorderPool 1) owns the rows, their handles,
-- the row boxes, the drag, the insertion line and the index arithmetic; this page dresses each row
-- once (its label, `create`) and names its category on every repaint (`bind`). THE HOST AND THE LIST
-- ARE BUILT ONCE (a raw frame holding the pool, which grows when the player adds a category of their
-- own and hides a row past the order's length) and the host is re-parented onto a fresh AceGUI
-- placeholder on each render; the placeholder's own OnRelease parks it again (options-ui-§19). A
-- render only Refreshes the list: no row is made, and the pool's rows are its own, so no controller
-- has to be canceled before the page clears (ReorderList's Cancel dance is gone); hiding the host
-- ends a drag in flight. Without the pool (a library-absent load, or one older than v1.138.0) the rows
-- draw with no handle and no box: the accepted degradation.

local ORDER = NS.Constants.ORDER_LIST

local function orderWidgets()
    local W = NS.Widgets
    return type(W.ReorderPool) == "function" and W or nil
end

local function gutter()
    local W = orderWidgets()
    return (W and W.ROW_BOX and W.ROW_BOX.HANDLE_W) or ORDER.HANDLE_W
end

local drawn = {}   -- the Order tab's row labels as last painted (the suites' read)

local function makeLabel(row)
    row.label = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    row.label:SetPoint("LEFT", row, "LEFT", gutter() + ORDER.LABEL_GAP, 0)
    row.label:SetJustifyH("LEFT")
    NS.Skin.Text(row.label, "body")
end

-- Name row `i` for the bar's order (a custom category by its own name), as "<i>. <name>"; answers the
-- category's key, nil past the order's end.
local function nameRow(row, i, order)
    local key = order[i]
    row.key = key
    if key then
        drawn[i] = L["%d. %s"]:format(i, NS.MatsBarItems.Label(key))
        row.label:SetText(drawn[i])
    end
    return key
end

-- The pooled list: one row per category in the bar's order; a drop writes the whole order through
-- the seam and rebinds the rows.
local function buildPool(W, t)
    local rl
    rl = W.ReorderPool(t.host, {
        stride = ORDER.STRIDE, rowHeight = ORDER.ROW_H, owner = addonName,
        handleIcon = NS.Icon("move"),
        handleTooltip = L["Drag to reorder"],
        count = function() return #NS.MatsBar.Order() end,
        create = function(row) makeLabel(row) end,
        bind = function(row, i)
            local key = nameRow(row, i, t.order or NS.MatsBar.Order())
            return key and { ghostText = NS.MatsBarItems.Label(key) } or nil
        end,
        onMove = function(from, to)
            if NS.MatsBar.MoveCategoryTo(from, to) then t.paint() end
        end,
    })
    return rl
end

-- Without the pool: plain rows on the host, made once each, no handle and no box.
local function plainRows(t, order)
    for i = #t.rows + 1, #order do
        local row = CreateFrame("Frame", nil, t.host)
        row:SetHeight(ORDER.ROW_H)
        row:SetPoint("TOPLEFT", t.host, "TOPLEFT", 0, -(i - 1) * ORDER.STRIDE)
        row:SetPoint("TOPRIGHT", t.host, "TOPRIGHT", 0, -(i - 1) * ORDER.STRIDE)
        makeLabel(row)
        t.rows[i] = row
    end
    for i, row in ipairs(t.rows) do row:SetShown(nameRow(row, i, order) ~= nil) end
end

local function buildOrderHost(ctx)
    local host = CreateFrame("Frame", nil, ctx.panel)
    host:Hide()
    local t = { host = host, rows = {} }
    -- Each row names its category in the bar's order; answers how many rows show.
    function t.paint()
        local order = NS.MatsBar.Order()
        drawn, t.order = {}, order
        if t.list then t.list:Refresh() else plainRows(t, order) end
        t.order = nil
        return #order
    end
    local W = orderWidgets()
    if W then t.list = buildPool(W, t) end
    return t
end

--- Park the host off its placeholder (hiding it ends a drag in flight; the list and its rows are
--- kept for the next render). The page's renderer runs it before it clears; the placeholder's
--- OnRelease runs it too.
local function parkOrder(ctx)
    local t = ctx.tcOrder
    if not t then return end
    t.host:Hide()
    t.host:SetParent(ctx.panel)
    t.host:ClearAllPoints()
end

-- The drag list on a placeholder the height of its rows.
local function orderList(ctx, scroll)
    local holder = NS.AceGUI:Create("SimpleGroup")
    holder:SetLayout(nil)
    holder:SetFullWidth(true)
    scroll:AddChild(holder)
    local t = ctx.tcOrder or buildOrderHost(ctx)
    ctx.tcOrder = t
    NS.SkinOnRelease(holder, function(w)
        if t.host:GetParent() == w.frame then parkOrder(ctx) end
    end)
    t.host:SetParent(holder.frame)
    t.host:ClearAllPoints()
    t.host:SetAllPoints(holder.frame)
    t.host:Show()
    local n = t.paint()
    holder:SetHeight((t.list and t.list:Height() or ORDER.STRIDE * n) + 4)
end

-- The Order tab: the category order (the drag list above).
local function orderTab(ctx)
    H.Section(ctx, L["Category order"])
    -- gapBelow (LibKa0s#127, OptionsWidgets 47): the row gap between the note and the drag list.
    H.TextRow(ctx, L["Both layouts list the categories in this order. Drag a category by its handle to move it. A category you hold nothing of is left out."],
        { gapBelow = true })
    local scroll = H.EnsureScroll(ctx)
    if NS.AceGUI and scroll then orderList(ctx, scroll) end
end

-- The page's Park (settings/Pages.lua, before the renderer clears): both drag lists' hosts, the
-- Order tab's and the Items tab's Locations list (settings/LocationList.lua).
local function park(ctx)
    parkOrder(ctx)
    NS.Settings.LocationList.Park(ctx)
end

NS.Settings.MatsBarPage = {
    Rows = rows,
    Park = park,
    -- The Order tab's row labels as last painted, in order (the suites' read).
    OrderRows = function() return drawn end,
    opts = {
        tabs = { { key = ITEMS, render = Items.Render }, { key = ORDER_TAB, render = orderTab } },
        afterSubgroup = { [VISIBILITY_SUB] = mirror("alpha", GENERAL, VISIBILITY_SUB),
                          [BAR_SUB] = mirror("scale", LAYOUT, BAR_SUB) },
    },
}
