local addonName, NS = ...
-- settings/PageMatsBar.lua — the Mats bar page's rows and its two host tabs (the window redo's R5,
-- spec 8), out of settings/Pages.lua, which builds the page. Four tabs, one per schema group:
--
--   Layout   the bar (its switch, layout, which way it grows and wraps, icon size, spacing, padding,
--            the grid's sort and the Master controls' Scale) and the flyout (how it opens, which way
--            its icons grow, its column and rows, sort, scale, gap and close delay)
--   Look     backdrop and border (each on or off, a color with its Use the skin's color companion,
--            the thickness, the fade and the Master controls' Opacity), the slots (edge, zoom, count,
--            labels), when to show the bar (always, out of combat only, on hover; the combat alpha)
--            and the accents
--
-- The border block is written here, not composed by O.BorderGroup (options-ui-§16, anti-pattern #73):
-- a documented deviation (docs/ARCHITECTURE.md), because the bar draws no border-style picker and no
-- class color, and the composer's swatch tooltip names a class-color companion the bar has not got.
-- Each color follows the skin through its `<color>FromSkin` bool (skinning-§6), as the composer's
-- would; every row but Show the mats bar is dimmed while the bar is off (offOr).
--   Items    the Never show list (bar.hidden), drawn by its own tab
--   Order    the category order (bar.order), a drag list drawn by its own tab
--
-- Scale and opacity keep their Master controls paths (`scale`, `alpha`, General's page): a mirror
-- row with no path, read and written through the same seam, draws each on its tab (an afterSubgroup
-- hook), so one setting has one path and two controls.
--
-- LOAD-BEARING: after settings/General.lua (the Master controls' rows the mirrors copy) and before
-- settings/Pages.lua, which collects these rows and builds the page from NS.Settings.MatsBarPage.

local H = NS.Helpers
local L = NS.L
local P = NS.defaults.profile
local M = NS.Settings.RowMakers

local LAYOUT, LOOK, ITEMS, ORDER_TAB = L["Layout"], L["Look"], L["Items"], L["Order"]
local BAR_SUB, FLYOUT_SUB = L["Bar"], L["Flyout"]
local BORDER_SUB, SLOTS_SUB, SHOW_SUB, COLORS_SUB = L["Backdrop and border"], L["Slots"], L["When to show"], L["Colors"]

-- A mats bar change rebuilds the bar.
local function barChanged() NS.MatsBar.ApplySettings() end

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

-- ── the rows ────────────────────────────────────────────────────────────────────────────────

-- Dimmed while the bar is off, or while `also()` answers true (the row has nothing to do then). Every
-- row but Show the mats bar takes the bar-off half, so a row's own condition never replaces it.
local function offOr(also)
    return function()
        return NS.GetSetting("bar.enabled") ~= true or (also ~= nil and also() == true)
    end
end

local function isGrid() return NS.GetSetting("bar.layout") == "grid" end
local function settingIs(path, value) return function() return NS.GetSetting(path) == value end end
local function settingNot(path, value) return function() return NS.GetSetting(path) ~= value end end
local function either(a, b) return function() return a() or b() end end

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
    local wrap = M.with(sub, { disabledIf = offOr(isGrid) })
    M.bool("bar.enabled", P.bar.enabled, L["Show the mats bar"],
        L["Show a bar of the trade goods in your bags, one icon per category."], M.with(on, { subgroup = BAR_SUB }))
    M.pick("bar.layout", P.bar.layout, M.choices{ "bar", L["Bar"], "grid", L["Grid"] }, L["Layout"],
        L["A row of categories with a flyout each, or a grid of every item."], sub)
    M.pick("bar.grow", P.bar.grow, DIRECTIONS, L["Bar grows"],
        L["Which way the bar adds buttons from its first category. The grid takes only whether this runs across or down: Up or Down lays its rows as columns."],
        M.with(sub, { onChange = growChanged }))
    M.slider("bar.wrapAfter", P.bar.wrapAfter, 0, 24, 1, L["Buttons before wrap"],
        L["How many buttons stand in a line before the bar starts another. 0 never wraps. The grid never wraps."],
        M.with(wrap, { validate = M.wholeIn(0, 24) }))
    M.pick("bar.wrapGrow", P.bar.wrapGrow, DIRECTIONS, L["Wrap grows"],
        L["Which way each new line of buttons goes, across the way the bar grows."],
        M.with(sub, { values = wrapChoices, validate = oneOfDirections,
            disabledIf = offOr(either(isGrid, settingIs("bar.wrapAfter", 0))) }))
    M.slider("bar.iconSize", P.bar.iconSize, 24, 64, 1, L["Icon size"], L["The size of each icon, in pixels."],
        M.with(sub, { validate = M.wholeIn(24, 64) }))
    M.slider("bar.spacing", P.bar.spacing, 0, 16, 1, L["Spacing"], L["The gap between icons, in pixels."],
        M.with(sub, { validate = M.wholeIn(0, 16) }))
    M.slider("bar.padding", P.bar.padding, 0, 16, 1, L["Padding"],
        L["The space between the bar's edge and its icons, in pixels."], M.with(sub, { validate = M.wholeIn(0, 16) }))
    M.pick("bar.gridSort", P.bar.gridSort, M.choices{ "count", L["Most held first"], "name", L["By name"] },
        L["Sort the grid"], L["How the grid orders the items in each category's row."], sub)
end

local function flyoutRows(on)
    local fly = M.with(on, { subgroup = FLYOUT_SUB, disabledIf = offOr(isGrid) })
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
    M.slider("bar.flyScale", P.bar.flyScale, 0.5, 2, 0.05, L["Flyout scale"],
        L["The flyout's size against the bar's."], M.with(fly, { isPercent = true }))
    M.slider("bar.flyGap", P.bar.flyGap, 0, 16, 1, L["Gap from the bar"],
        L["The space between a category's button and its flyout, in pixels."], M.with(fly, { validate = M.wholeIn(0, 16) }))
    M.slider("bar.flyCloseDelay", P.bar.flyCloseDelay, 0, 2, 0.1, L["Close after leaving"],
        L["How long a flyout opened on hover stays up after the pointer leaves it, in seconds."], fly)
end

-- Bar border under a skin whose real border style wins (thickness 0: the skin's border): the toggle
-- reads ticked and is dimmed meanwhile, as the library's composed Show border is (compose minor 18).
local function skinStyleWins() return NS.MatsBarSlot.SkinBorderWins() end

local function borderRows(on)
    local edge = M.with(on, { subgroup = BORDER_SUB })
    M.bool("bar.backdrop", P.bar.backdrop, L["Bar backdrop"], L["Fill the bar and its flyouts behind the icons."], edge)
    M.color("bar.backdropColor", P.bar.backdropColor, L["Backdrop color"],
        L["The backdrop's color, drawn while Use the skin's color beside it is off."],
        M.with(edge, { disabledIf = offOr(settingNot("bar.backdrop", true)) }))
    M.bool("bar.backdropColorFromSkin", P.bar.backdropColorFromSkin, L["Use the skin's color"],
        L["Draw the backdrop in the skin's color. The Backdrop color swatch is not read while this is on."],
        M.with(edge, { disabledIf = offOr(settingNot("bar.backdrop", true)) }))
    M.bool("bar.border", P.bar.border, L["Bar border"],
        L["Draw an edge around the bar and its flyouts. A skin with a border style of its own draws it while Border thickness is 0."],
        M.with(edge, { disabledIf = offOr(skinStyleWins), skinValue = function() return skinStyleWins() or nil end }))
    local bordered = M.with(edge, { disabledIf = offOr(function()
        return NS.GetSetting("bar.border") ~= true and not skinStyleWins()
    end) })
    M.color("bar.borderColor", P.bar.borderColor, L["Border color"],
        L["The border's color, drawn while Use the skin's color beside it is off."], bordered)
    M.bool("bar.borderColorFromSkin", P.bar.borderColorFromSkin, L["Use the skin's color"],
        L["Draw the border in the skin's color. The Border color swatch is not read while this is on."], bordered)
    M.slider("bar.borderSize", P.bar.borderSize, 0, 8, 1, L["Border thickness"],
        L["The border's width in pixels. 0 keeps the skin's own border."],
        M.with(bordered, { validate = M.wholeIn(0, 8) }))
    M.slider("bar.fadeAlpha", P.bar.fadeAlpha, 0, 1, 0.05, L["Fade when not hovered"],
        L["How opaque the bar is while you are not pointing at it or its open flyout. 100% does not fade."],
        M.with(edge, { isPercent = true }))
end

local function slotRows(on)
    local slot = M.with(on, { subgroup = SLOTS_SUB })
    M.pick("bar.slotBorder", P.bar.slotBorder,
        M.choices{ "skin", L["The skin's edge"], "quality", L["Item quality"], "category", L["Category"] },
        L["Slot border"], L["The color of each icon's edge: the skin's HUD edge, the item's quality, or its category's accent."], slot)
    M.slider("bar.iconZoom", P.bar.iconZoom, 0, 25, 1, L["Icon zoom"],
        L["How much of each icon's art is cut off each side, in percent, so its own dark rim does not read as a second edge."],
        M.with(slot, { validate = M.wholeIn(0, 25) }))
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
end

local function showRows(on)
    local show = M.with(on, { subgroup = SHOW_SUB })
    M.pick("bar.show", P.bar.show,
        M.choices{ "always", L["Always"], "nocombat", L["Out of combat only"], "hover", L["On hover"] },
        L["Show the bar"],
        L["When the bar is seen: always, only out of combat, or only while you point at it. The Master controls' visibility applies as well, so Out of combat only with its In combat never shows the bar."], show)
    M.slider("bar.combatAlpha", P.bar.combatAlpha, 0, 1, 0.05, L["In combat"],
        L["How opaque the bar is in combat. 100% does not change it."], M.with(show, { isPercent = true }))
    M.bool("bar.accents", P.bar.accents, L["Category accents"],
        L["Write each category's name in its category's color."], M.with(on, { subgroup = COLORS_SUB }))
end

local function rows()
    local on = { page = "bar", onChange = barChanged }
    barLayoutRows(M.with(on, { group = LAYOUT }))
    flyoutRows(M.with(on, { group = LAYOUT }))
    local look = M.with(on, { group = LOOK, disabledIf = offOr() })
    borderRows(look)
    slotRows(look)
    showRows(look)
    -- The hidden mats and the category order: tables written whole through the seam, drawn by the
    -- page's own tabs (itemsTab, orderTab below), never by the flow engine.
    M.map("bar.hidden", P.bar.hidden, isHidden, L["Never show"],
        L["Mats the bar leaves out. Alt+click a mat on the bar to add it."], M.with(on, { group = ITEMS }))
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
-- LibKa0s-Widgets-1.0's ReorderList owns the handle, the row box, the drag, the insertion line and
-- the index arithmetic; this page owns each row's label. THE HOST IS BUILT ONCE (a raw frame with
-- one row per category) and re-parented onto a fresh AceGUI placeholder on each render; the
-- placeholder's own OnRelease parks it again (options-ui-§19). The controller lives for one render
-- and is canceled at the top of the next, before the page clears (options-ui-§18's shipped-bug
-- lesson), since its handles and boxes sit on the host's rows. Without the library the rows draw
-- with no handle and no box: the accepted degradation.

local ORDER = NS.Constants.ORDER_LIST

local function orderWidgets()
    local W = NS.Widgets
    return type(W.ReorderList) == "function" and W or nil
end

local function gutter()
    local W = orderWidgets()
    return (W and W.ROW_BOX and W.ROW_BOX.HANDLE_W) or ORDER.HANDLE_W
end

local function buildOrderHost(ctx)
    local host = CreateFrame("Frame", nil, ctx.panel)
    host:Hide()
    local t = { host = host, rows = {} }
    for i = 1, #NS.Constants.CATEGORIES do
        local row = CreateFrame("Frame", nil, host)
        row:SetHeight(ORDER.ROW_H)
        row:SetPoint("TOPLEFT", host, "TOPLEFT", 0, -(i - 1) * ORDER.STRIDE)
        row:SetPoint("TOPRIGHT", host, "TOPRIGHT", 0, -(i - 1) * ORDER.STRIDE)
        row.label = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        row.label:SetPoint("LEFT", row, "LEFT", gutter() + ORDER.LABEL_GAP, 0)
        row.label:SetJustifyH("LEFT")
        NS.Skin.Text(row.label, "body")
        t.rows[i] = row
    end
    return t
end

-- Each row names its category and its place, in bar.order.
local function paintOrder(t)
    for i, key in ipairs(NS.MatsBar.Order()) do
        local row = t.rows[i]
        if row then
            row.key = key
            row.label:SetText(L["%d. %s"]:format(i, L[key]))
        end
    end
end

-- One controller for this render over the rows; a drop writes the whole order and repaints them.
local function attachOrder(t)
    local W = orderWidgets()
    if not W then return nil end
    local list = W.ReorderList({
        stride = ORDER.STRIDE, owner = addonName,
        handleIcon = NS.Icon("move"),
        handleTooltip = L["Drag to reorder"],
        onMove = function(from, to)
            if NS.MatsBar.MoveCategoryTo(from, to) then paintOrder(t) end
        end,
    })
    for _, row in ipairs(t.rows) do
        list:AddRow(row, { ghostText = L[row.key or "Other"], height = ORDER.ROW_H })
    end
    list:Finish(t.host)
    return list
end

--- Stop this render's drag, give the controller's handles and boxes back, and park the host off
--- its placeholder. The page's renderer runs it before it clears; the placeholder's OnRelease
--- runs it too.
local function parkOrder(ctx)
    if ctx.tcOrderList then
        ctx.tcOrderList:Cancel()
        ctx.tcOrderList = nil
    end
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
    holder:SetHeight(ORDER.STRIDE * #NS.Constants.CATEGORIES + 4)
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
    paintOrder(t)
    ctx.tcOrderList = attachOrder(t)
end

-- The Order tab: the category order (the drag list above).
local function orderTab(ctx)
    H.Section(ctx, L["Category order"])
    H.TextRow(ctx, L["Both layouts list the categories in this order. Drag a category by its handle to move it. A category you hold nothing of is left out."])
    local scroll = H.EnsureScroll(ctx)
    if NS.AceGUI and scroll then orderList(ctx, scroll) end
end

-- ── the Items tab: Never show (bar.hidden) ──────────────────────────────────────────────────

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

-- The Items tab: the Never show list (O.IdList; Remove brings a mat back).
local function itemsTab(ctx)
    H.IdList(ctx, {
        kind = "item", heading = L["Never show"], label = L["Hide a mat"],
        tooltip = L["An item id, a link or the name of a mat in your bags."],
        emptyText = L["No mats are hidden. Alt+click a mat on the bar to hide it."],
        entries = hiddenEntries, candidates = heldMats,
        onAdd = function(id) NS.MatsBar.HideItem(id) end,
        onRemove = function(id) NS.MatsBar.UnhideItem(id) end,
    })
end

NS.Settings.MatsBarPage = {
    Rows = rows,
    Park = parkOrder,
    opts = {
        tabs = { { key = ITEMS, render = itemsTab }, { key = ORDER_TAB, render = orderTab } },
        afterSubgroup = { [BAR_SUB] = mirror("scale", LAYOUT, BAR_SUB), [BORDER_SUB] = mirror("alpha", LOOK, BORDER_SUB) },
    },
}
