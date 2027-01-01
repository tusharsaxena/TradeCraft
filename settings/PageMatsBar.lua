local addonName, NS = ...
-- settings/PageMatsBar.lua — the Mats Bar page's rows and its two host tabs (the window redo's R5,
-- spec 8; laid out again by the settings rework, docs/settings-rework/2026-12-09/, and the settings
-- review of 2026-12-30, docs/settings/2026-12-30/), out of settings/Pages.lua, which builds the page.
-- Six tabs, one per schema group:
--
--   General  Show the mats bar (the page's switch, unheaded, options-ui-§7 and §14), then Visibility:
--            when the bar shows (always, out of combat only, on hover), its combat and faded opacity,
--            and the Master controls' Opacity
--   Layout   the bar (layout, which way it grows and wraps, icon size, spacing, padding, the grid's
--            sort and the Master controls' Scale) and the flyout (how it opens, which way its icons
--            grow, its column and rows, sort, scale, gap and close delay); the wrap rows and the
--            flyout are hidden under the grid, the grid's sort under the bar (options-ui-§22)
--   Look     backdrop and border (each on or off, a color with its Use the skin's color companion,
--            the thickness) and Show header (TradeCraft#7), the flyout's own backdrop and border
--            (ML-03: a switch, then the same block over bar.fly*; a note in its place under the
--            grid), the slots (the edge's color source, the shared slot look: a composed Border block
--            and background pair (ML-02), zoom)
--   Counts and names   Show counts and the gray 0, unheaded, the Bags count and the Account total,
--            each a composed Font block and its place (ML-01), then the category names: their switch,
--            text, place, size and accents
--
-- The border block (the bar's and the flyout's own, one writer) is written here, not composed by
-- O.BorderGroup (options-ui-§16, anti-pattern #73):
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
local COUNTS = L["Counts and names"]
local VISIBILITY_SUB, BAR_SUB, FLYOUT_SUB = L["Visibility"], L["Bar"], L["Flyout"]
local BORDER_SUB, SLOTS_SUB = L["Backdrop and border"], L["Slots"]
local FLY_LOOK_SUB = FLYOUT_SUB   -- the Look tab's Flyout (ML-03): the same word, its own tab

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
-- (NS.MatsBar.Look's), so the Wrap growth direction dropdown always shows one of its values.
local function growChanged()
    local want = NS.MatsBar.Look().wrapGrow
    if NS.GetSetting("bar.wrapGrow") ~= want then NS.SetByPath("bar.wrapGrow", want) end
    barChanged()
end

local function barLayoutRows(on)
    local sub = M.with(on, { subgroup = BAR_SUB, disabledIf = offOr() })
    local wrap = M.with(sub, { shownWhen = BAR_ONLY })
    M.pick("bar.layout", P.bar.layout, M.choices{ "bar", L["Bar"], "grid", L["Grid"] }, L["Bar layout"],
        L["A row of categories with a flyout each, or a grid of every item."], sub)
    M.pick("bar.grow", P.bar.grow, DIRECTIONS, L["Growth direction"],
        L["Which way new buttons are added from the first category. The grid takes only whether this runs across or down: Up or Down lays its rows as columns."],
        M.with(sub, { onChange = growChanged }))
    M.slider("bar.wrapAfter", P.bar.wrapAfter, 0, 24, 1, L["Buttons before wrap (0 = never)"],
        L["How many buttons stand in a line before the bar starts another. 0 never wraps. The grid never wraps."],
        M.with(wrap, { validate = M.wholeIn(0, 24) }))
    M.pick("bar.wrapGrow", P.bar.wrapGrow, DIRECTIONS, L["Wrap growth direction"],
        L["Which way new lines of buttons are added, across the way the bar grows."],
        M.with(sub, { values = wrapChoices, validate = oneOfDirections,
            shownWhen = BAR_ONLY, disabledIf = offOr(settingIs("bar.wrapAfter", 0)),
            defaultText = L["Down"],   -- its list turns with the bar, so the default is said, not looked up
            tails = { L["Needs Buttons before wrap (0 = never) above 0."] } }))
    M.slider("bar.iconSize", P.bar.iconSize, 24, 64, 1, L["Icon size (px)"], L["Width and height of each icon, in pixels."],
        M.with(sub, { validate = M.wholeIn(24, 64) }))
    M.slider("bar.spacing", P.bar.spacing, 0, 16, 1, L["Spacing (px)"], L["Gap between icons, in pixels."],
        M.with(sub, { validate = M.wholeIn(0, 16) }))
    M.slider("bar.padding", P.bar.padding, 0, 16, 1, L["Padding (px)"],
        L["Space between the bar's edge and its icons, in pixels."], M.with(sub, { validate = M.wholeIn(0, 16) }))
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
        L["Flyout growth direction"], L["Which way new items are added from a category's button: away from the nearer screen edge, or always one way."], fly)
    M.slider("bar.flyColumnMax", P.bar.flyColumnMax, 1, 12, 1, L["Maximum items in one column"],
        L["The most items the flyout shows as one column. More than that open in rows."], M.with(fly, { validate = M.wholeIn(1, 12) }))
    M.slider("bar.flyCols", P.bar.flyCols, 1, 12, 1, L["Items per row after that"],
        L["How many items stand in each row once a category holds more than one column does."],
        M.with(fly, { validate = M.wholeIn(1, 12) }))
    M.pick("bar.flySort", P.bar.flySort,
        M.choices{ "count", L["Biggest stack first"], "name", L["By name"], "quality", L["By quality"] },
        L["Sort the flyout"], L["How a category's items are ordered, the first nearest its button."], fly)
    M.slider("bar.flyScale", P.bar.flyScale, 0.5, 2, 0.05, L["Flyout scale (%)"],
        L["Scales the flyout."], M.with(fly, { isPercent = true, masterTail = "scale" }))
    M.slider("bar.flyGap", P.bar.flyGap, 0, 16, 1, L["Flyout spacing (px)"],
        L["Gap between a category's button and its flyout, in pixels."], M.with(fly, { validate = M.wholeIn(0, 16) }))
    M.slider("bar.flyCloseDelay", P.bar.flyCloseDelay, 0, 2, 0.1, L["Close delay (seconds)"],
        L["How long to wait before a flyout opened on hover closes, after the pointer leaves it."],
        M.with(fly, { disabledIf = offOr(settingNot("bar.flyout", "hover")),
            tails = { L["Needs Opens on set to On hover."] } }))
end

-- Show bar border under a skin whose real border style wins (thickness 0: the skin's border): the toggle
-- reads ticked and is dimmed meanwhile, as the library's composed Show border is (compose minor 18).
-- `fly` reads the flyout's own thickness (ML-03), not the bar's.
local function skinStyleWins(fly) return NS.MatsBarSlot.SkinBorderWins(fly) end

-- The hand-written backdrop and border block (the documented options-ui-§16 deviation), written once
-- for the bar and once for the flyout's own look (ML-03), so the two can never drift apart. `paths`
-- names the fill's and the edge's toggles: the color rows are `<toggle>Color` with its ClassColor and
-- FromSkin companions and the thickness `<edge>Size`, the shape NS.MatsBarSlot paints, each default the
-- tree's. `words` carries the two toggles' labels and tooltips, the rest of the wording being shared.
-- `also` dims the whole block besides the bar-off half (the flyout's: while its own look is off).
--
-- Each toggle is solo and each swatch opens its own line (startsLine), so a swatch sits beside its Use
-- class color (options-ui-§17: immediately to its right; LibKa0s#135 S-2), and Use the skin's color
-- (D-4 of the settings rework) flows to the next line. The bar is no unit's, so the class is the
-- player's (classColorSource = "player"). Neither swatch is dimmed by its companions: under Use class
-- color its opacity is still read (anti-pattern #74).
--
-- `words.fillNeeds` and `words.edgeNeeds` are the tails of the rows under each toggle, `words.needs` the
-- flyout's own switch before them (options-ui-§21). A swatch starts on the skin's color and says so.
local function backdropBlock(edge, paths, words, also)
    local fly = also ~= nil
    local function needs(tail)
        local out = {}
        if words.needs then out[1] = words.needs end
        out[#out + 1] = tail
        return out
    end
    local function skinColor() return "color" end
    local function dimWith(extra)
        return offOr(function() return (also ~= nil and also() == true) or (extra ~= nil and extra() == true) end)
    end
    local function default(path) return P.bar[path:sub(5)] end
    local fill, line = paths.fill, paths.edge
    local own = M.with(edge, { disabledIf = dimWith(), tails = needs() })
    local filled = M.with(edge, { disabledIf = dimWith(settingNot(fill, true)), tails = needs(words.fillNeeds) })
    M.bool(fill, default(fill), words.fill, words.fillTip, M.with(own, { solo = true }))
    M.color(fill .. "Color", default(fill .. "Color"), L["Backdrop color"],
        L["The backdrop's color, drawn while Use class color and Use the skin's color are off. Not read while Use class color is on, except for its opacity, which always applies."],
        M.with(filled, { startsLine = true, classColorSource = "player", defaultSkin = skinColor }))
    M.bool(fill .. "ColorClassColor", default(fill .. "ColorClassColor"), L["Use class color"],
        L["Draw the backdrop in your class's color, ahead of the skin's. The Backdrop color swatch's opacity still applies."],
        M.with(filled, { classColorSource = "player" }))
    M.bool(fill .. "ColorFromSkin", default(fill .. "ColorFromSkin"), L["Use the skin's color"],
        L["Draw the backdrop in the skin's color. The Backdrop color swatch is not read while this is on, and Use class color comes first."],
        filled)
    local function wins() return skinStyleWins(fly) end
    M.bool(line, default(line), words.edge, words.edgeTip,
        M.with(edge, { solo = true, tails = needs(), disabledIf = dimWith(wins), skinValue = function() return wins() or nil end }))
    local bordered = M.with(edge, { disabledIf = dimWith(function()
        return NS.GetSetting(line) ~= true and not wins()
    end), tails = needs(words.edgeNeeds) })
    M.color(line .. "Color", default(line .. "Color"), L["Border color"],
        L["The border's color, drawn while Use class color and Use the skin's color are off. Not read while Use class color is on, except for its opacity, which always applies."],
        M.with(bordered, { startsLine = true, classColorSource = "player", defaultSkin = skinColor }))
    M.bool(line .. "ColorClassColor", default(line .. "ColorClassColor"), L["Use class color"],
        L["Draw the border in your class's color, ahead of the skin's. The Border color swatch's opacity still applies."],
        M.with(bordered, { classColorSource = "player" }))
    M.bool(line .. "ColorFromSkin", default(line .. "ColorFromSkin"), L["Use the skin's color"],
        L["Draw the border in the skin's color. The Border color swatch is not read while this is on, and Use class color comes first."],
        bordered)
    M.slider(line .. "Size", default(line .. "Size"), 0, 8, 1, L["Border thickness (px, 0 = the skin's)"],
        L["Border edge width, in pixels. 0 keeps the skin's own border."],
        M.with(bordered, { validate = M.wholeIn(0, 8) }))
end

local function borderRows(on)
    backdropBlock(M.with(on, { subgroup = BORDER_SUB }), { fill = "bar.backdrop", edge = "bar.border" }, {
        fill = L["Show bar backdrop"], fillTip = L["Fill the bar and its flyouts behind the icons."],
        edge = L["Show bar border"],
        edgeTip = L["Draw an edge around the bar and its flyouts. A skin with a border style of its own draws it while Border thickness is 0."],
        fillNeeds = L["Needs Show bar backdrop."], edgeNeeds = L["Needs Show bar border."],
    })
    -- the bar's header (TradeCraft#7): one row, so it closes the bar's own subsection (options-ui-§7)
    M.bool("bar.header", P.bar.header, L["Show header"],
        L["Put a title strip on top of the bar, with a switch between this character's bags and the whole account."],
        M.with(on, { subgroup = BORDER_SUB, disabledIf = offOr(), solo = true }))
end

-- The flyout's own look (ML-03, docs/superpowers/specs/2026-12-24-matsbar-look-design.md): a switch,
-- then the bar's block over bar.fly*, dimmed while the switch is off, when the flyout shares the
-- bar's backdrop and border as it always has. Its defaults copy the bar's, so opting in changes nothing
-- until a row moves. Under Look > Flyout, hidden under the grid as the Layout tab's Flyout is
-- (options-ui-§22); that one keeps how the flyout opens and grows.
local function notOwnLook() return NS.GetSetting("bar.flyOwnLook") ~= true end

local function flyLookRows(on)
    local sub = M.with(on, { subgroup = FLY_LOOK_SUB, shownWhen = BAR_ONLY })   -- the grid has no flyout
    M.bool("bar.flyOwnLook", P.bar.flyOwnLook, L["Use its own backdrop and border"],
        L["Draw the flyout with the backdrop and border below. While this is off the flyout shares the bar's."],
        M.with(sub, { solo = true }))
    backdropBlock(sub, { fill = "bar.flyBackdrop", edge = "bar.flyBorder" }, {
        fill = L["Show flyout backdrop"], fillTip = L["Fill the flyout behind its icons."],
        edge = L["Show flyout border"],
        edgeTip = L["Draw an edge around the flyout. A skin with a border style of its own draws it while Border thickness is 0."],
        needs = L["Needs Use its own backdrop and border."],
        fillNeeds = L["Needs Show flyout backdrop."], edgeNeeds = L["Needs Show flyout border."],
    }, notOwnLook)
    -- The grid hides the whole section, by a choice made on another tab: one line in its place says so
    -- (options-ui-§22). Text, not a setting: no path, no value, nothing to reset.
    M.add({ type = "note", page = on.page, group = on.group, subgroup = FLY_LOOK_SUB, shownWhen = GRID_ONLY,
        text = L["The flyout settings are hidden while Bar layout is Grid (Mats Bar > Layout)."] })
end

-- ── the counters (ML-01, docs/superpowers/specs/2026-12-24-matsbar-look-design.md) ─────────────
--
-- Each number on a slot, the bags count and the account total, takes the canonical Font block
-- (O.FontGroup through NS.Helpers, options-ui-§16: face, size, color with Use class color beside it,
-- flags, shadow, then the three follow-the-skin companions) over its own prefix, bar.count* and
-- bar.total*, so `keys` capitalizes each leaf (bar.countFontSize, not bar.countfontSize) and the
-- companions land at <key>FromSkin. Then its place: the count's corner (bar.countPoint, unchanged)
-- or the total's point ("auto" mirrors the count's corner, as before ML-01), and an X and Y nudge on
-- top of the 2 px inset. Composed rows carry no check, so each gets the one its type asks for, and
-- the page's own fields (page, onChange, the bar-off dimming) on top of what the composer emitted.
-- A composed row's own dimming (the picker under Use the skin's font, Font shadow under Use the
-- skin's shadow) is kept and joined to ours, never replaced. The labels and tooltips are this addon's
-- enUS keys (`labels`, `tooltips`): the composer's words are English, and the schema test holds every
-- drawn row to a locale key. With no library the composer is the hollow stub and only the place rows
-- draw; the defaults still answer every read.

local BAGS_SUB, TOTAL_SUB, NAMES_SUB = L["Bags count"], L["Account total"], L["Category names"]
local NUDGE = NS.Constants.MATS_BAR.NUDGE

local FONT_LEAVES = { "font", "fontSize", "fontColor", "useClassColorFont", "fontFlags", "fontShadow",
    "fontFromSkin", "fontColorFromSkin", "fontShadowFromSkin" }
local FONT_KEYS, FONT_LABELS = {}, {
    font = L["Font"], fontSize = L["Font size"], fontColor = L["Font color"],
    useClassColorFont = L["Use class color"], fontFlags = L["Font flags"], fontShadow = L["Font shadow"],
    fontFromSkin = L["Use the skin's font"], fontColorFromSkin = L["Use the skin's color"],
    fontShadowFromSkin = L["Use the skin's shadow"],
}
for _, leaf in ipairs(FONT_LEAVES) do FONT_KEYS[leaf] = leaf:sub(1, 1):upper() .. leaf:sub(2) end
local FONT_TIPS = {
    font = L["The face this number is drawn in. Not read while Use the skin's font is on."],
    fontSize = L["The number's size. While it is drawn in the skin's font, the skin's HUD text size scales it."],
    fontColor = L["The number's color, drawn while Use class color and Use the skin's color are off."],
    useClassColorFont = L["Draw the number in your class's color, ahead of the skin's. The Font color swatch's opacity still applies."],
    fontFlags = L["Outline and monochrome rendering. From skin follows Font outline on the General page > Skin; any other choice is drawn as picked."],
    fontShadow = L["Draw a soft shadow behind the number. Not read while Use the skin's shadow is on."],
    fontFromSkin = L["Draw the number in the skin's HUD font. The Font picker is not read while this is on."],
    fontColorFromSkin = L["Draw the number in the skin's HUD text color. The Font color swatch is not read while this is on, and Use class color comes first."],
    fontShadowFromSkin = L["Draw the number with the skin's shadow. Font shadow is not read while this is on."],
}

-- The check a composed row's type asks for: a value of its dropdown, a number in its range, a color.
local function checkFor(row)
    local C = NS.Settings.Checks
    if row.type == "bool" then return C.isBool end
    if row.type == "color" then return C.isColor end
    if row.type == "number" then return M.wholeIn(row.min, row.max) end
    if type(row.values) == "table" then
        local values = row.values
        return function(v) return type(v) == "string" and values[v] ~= nil end
    end
    return C.nonEmptyString
end

-- A composed row's own dimming (a settings path or a predicate) joined to the page's `dim`.
local function joinDim(own, dim)
    if own == nil then return dim end
    return function(row)
        if dim(row) then return true end
        if type(own) == "function" then return own(row) == true end
        return NS.GetSetting(own) == true
    end
end

-- A composer's rows added to the list M.Collect is filling, each with the page's fields, the check
-- its type asks for, its own dimming joined to `dim`, or to `dims[path]` where a row has a
-- condition of its own on top of the page's, and the `tails` that say what `dim` needs.
local function addComposed(rows, base, dim, dims, tails)
    for _, row in ipairs(rows) do
        row.onChange = base.onChange
        row.validate = row.validate or checkFor(row)
        row.disabledIf = joinDim(row.disabledIf, (dims and dims[row.path]) or dim)
        row.tails = tails
        M.add(row)
    end
end

-- The Font block over `prefix` ("bar.count", "bar.total"), its defaults from defaults/Profile.lua,
-- added to the list M.Collect is filling with the page's fields, `dim` and the `tails` it needs.
local function fontBlock(base, prefix, subgroup, dim, tails)
    local defaults = {}
    for _, leaf in ipairs(FONT_LEAVES) do defaults[leaf] = P.bar[prefix:sub(5) .. FONT_KEYS[leaf]] end
    addComposed(NS.Helpers.FontGroup({ prefix = prefix, keys = FONT_KEYS, page = base.page, group = base.group,
        subgroup = subgroup, labels = FONT_LABELS, tooltips = FONT_TIPS, defaults = defaults,
        classColor = { source = "player" } }), base, dim, nil, tails)
end

-- ── the shared slot look (ML-02, docs/superpowers/specs/2026-12-24-matsbar-look-design.md) ──────
--
-- Every slot (the bar's category buttons, the flyout's slots and the grid's) wears one look: the
-- canonical Border block (O.BorderGroup over bar.slot*, `keys` capitalizing each leaf, so the paths
-- are bar.slotBorderStyle and so on and never collide with bar.slotBorder) and a background color
-- pair (O.ColorPair over bar.slotBg, its companions bar.slotBgClassColor and bar.slotBgFromSkin, the
-- names the spec gives). The border follows the skin's ICON family (fromSkin = "icon": icon.borderStyle
-- and icon.borderSize, a flat 1 px in every shipped skin, and the companion governs the thickness as
-- well), because a slot's edge is an icon edge, not the bar's; the bar family would hand WoW Default's
-- tooltip art to every 46 px icon. Thickness 0 is the skin's (icon.borderSize), and the stored style
-- starts on Solid, so unticking Use the skin's border changes nothing until a row moves. bar.slotBorder
-- keeps its key and its place, relabeled Slot border color: it names where the edge's color comes
-- from (the block's color, the item's quality, the category's accent), so the block's three color
-- rows are dimmed while it names quality or category, the color they set being unread then.

local BORDER_LEAVES = { "borderStyle", "borderSize", "borderColor", "useClassColorBorder", "borderStyleFromSkin",
    "borderColorFromSkin" }
local BORDER_KEYS = { borderStyle = "BorderStyle", borderSize = "BorderSize", borderColor = "BorderColor",
    useClassColorBorder = "UseClassColorBorder" }
local BORDER_LABELS = {
    borderStyle = L["Border style"], borderSize = L["Border thickness (px, 0 = the skin's)"],
    borderColor = L["Border color"], useClassColorBorder = L["Use class color"],
    borderStyleFromSkin = L["Use the skin's border"], borderColorFromSkin = L["Use the skin's color"],
}
local BORDER_TIPS = {
    borderStyle = L["The edge each icon wears. Solid is a flat edge; None draws no edge of ours, leaving the skin's 1 px HUD edge. Not read while Use the skin's border is on."],
    borderSize = L["The edge's width. 0 keeps the skin's 1 px. Not read while Use the skin's border is on."],
    borderColor = L["The edge's color, drawn while Use class color and Use the skin's color are off. Read while Slot border color is The border color below."],
    useClassColorBorder = L["Draw the edge in your class's color, ahead of the skin's. The Border color swatch's opacity still applies."],
    borderStyleFromSkin = L["Draw each icon's edge in the skin's icon border style and thickness, the HUD's 1 px edge. Border style and Border thickness are not read while this is on."],
    borderColorFromSkin = L["Draw the edge in the skin's icon edge color. The Border color swatch is not read while this is on, and Use class color comes first."],
}
local BG_LABELS = { slotBg = L["Background color"], slotBgClassColor = L["Use class color"],
    slotBgFromSkin = L["Use the skin's color"] }
local BG_TIPS = {
    slotBg = L["The color behind each icon, seen where its art is transparent, drawn while Use class color and Use the skin's color are off."],
    slotBgClassColor = L["Fill behind each icon in your class's color, ahead of the skin's. The Background color swatch's opacity still applies."],
    slotBgFromSkin = L["Draw the skin's slot background, which is clear: no background. The Background color swatch is not read while this is on, and Use class color comes first."],
}

-- The Border block and the background pair, after Slot border color, on the page's fields and `dim`.
local function slotLookRows(base, dim)
    local defaults = {}
    for _, leaf in ipairs(BORDER_LEAVES) do
        defaults[leaf] = P.bar["slot" .. (BORDER_KEYS[leaf] or leaf:sub(1, 1):upper() .. leaf:sub(2))]
    end
    local colorDim = offOr(settingNot("bar.slotBorder", "skin"))
    local dims = { ["bar.slotBorderColor"] = colorDim, ["bar.slotUseClassColorBorder"] = colorDim,
        ["bar.slotBorderColorFromSkin"] = colorDim }
    addComposed(NS.Helpers.BorderGroup({ prefix = "bar.slot", keys = BORDER_KEYS, page = base.page,
        group = base.group, subgroup = SLOTS_SUB, labels = BORDER_LABELS, tooltips = BORDER_TIPS,
        defaults = defaults, fromSkin = "icon", classColor = { source = "player" } }), base, dim, dims)
    addComposed(NS.Helpers.ColorPair({ prefix = "bar.", key = "slotBg", companionKey = "slotBgClassColor",
        label = BG_LABELS.slotBg, page = base.page, group = base.group, subgroup = SLOTS_SUB,
        labels = BG_LABELS, tooltips = BG_TIPS, classColor = { source = "player" },
        defaults = { slotBg = P.bar.slotBg, slotBgClassColor = P.bar.slotBgClassColor,
            slotBgFromSkin = P.bar.slotBgFromSkin } }), base, dim)
end

local function slotRows(on)
    local slot = M.with(on, { subgroup = SLOTS_SUB })
    M.pick("bar.slotBorder", P.bar.slotBorder,
        M.choices{ "skin", L["The border color below"], "quality", L["Item quality"], "category", L["Category"] },
        L["Slot border color"],
        L["Where each icon's edge takes its color: the Border color below (with its Use class color and Use the skin's color), the item's quality, or its category's accent."],
        slot)
    slotLookRows(on, offOr())
    M.slider("bar.iconZoom", P.bar.iconZoom, 8, 25, 1, L["Icon zoom (%)"],
        L["How much of each icon's art is cut off each side, so its own dark rim does not read as a second edge. 8% is the least."],
        M.with(slot, { validate = M.wholeIn(8, 25), defaultText = ("%d%%"):format(P.bar.iconZoom) }))
end

-- The category names: their switch, then what they say, where and how big, and the accents.
local function nameRows(on)
    local sub = M.with(on, { subgroup = NAMES_SUB })
    M.bool("bar.labels", P.bar.labels, L["Show category names"], L["Write each category's name by its icon."], sub)
    local label = M.with(sub, { disabledIf = offOr(settingNot("bar.labels", true)),
        tails = { L["Needs Show category names."] } })
    M.pick("bar.labelText", P.bar.labelText, M.choices{ "name", L["Category name"], "short", L["Short name"] },
        L["Label text"], L["The category's name in full, or a shorter form of the longer names."], label)
    M.pick("bar.labelPoint", P.bar.labelPoint, M.choices{ "below", L["Below the slot"], "above", L["Above the slot"] },
        L["Label position"], L["Whether a category's name sits under its icon or over it."], label)
    M.slider("bar.labelSize", P.bar.labelSize, 6, 16, 1, L["Label font size"],
        L["Height of the category names, in points, before the skin's HUD text size scales it."],
        M.with(label, { validate = M.wholeIn(6, 16) }))
    M.bool("bar.accents", P.bar.accents, L["Category accents"],
        L["Write each category's name in its category's color."], label)
end

local POINTS = { "BOTTOMRIGHT", L["Bottom right"], "BOTTOMLEFT", L["Bottom left"], "TOPRIGHT", L["Top right"],
    "TOPLEFT", L["Top left"], "CENTER", L["Center"] }
local TOTAL_POINTS = { "stack", L["Under the count"], "auto", L["Opposite the count"] }
for i = 1, #POINTS do TOTAL_POINTS[#TOTAL_POINTS + 1] = POINTS[i] end
for _, v in ipairs({ "TOP", L["Top"], "BOTTOM", L["Bottom"] }) do TOTAL_POINTS[#TOTAL_POINTS + 1] = v end

-- A counter's X and Y nudge, in whole pixels either way.
-- The count's pair says the stack moves with it (MS-01: under Under the count it does).
local function nudgeRows(prefix, sub)
    local check = M.with(sub, { validate = M.wholeIn(-NUDGE, NUDGE) })
    local isCount = prefix == "bar.count"
    M.slider(prefix .. "X", P.bar[prefix:sub(5) .. "X"], -NUDGE, NUDGE, 1, L["X offset (px)"],
        isCount and L["Moves the count right (positive) or left (negative) from its place. Under the count, the total moves with it."] or L["Moves the number right (positive) or left (negative) from its place."],
        M.with(check, { startsLine = true }))
    M.slider(prefix .. "Y", P.bar[prefix:sub(5) .. "Y"], -NUDGE, NUDGE, 1, L["Y offset (px)"],
        isCount and L["Moves the count up (positive) or down (negative) from its place. Under the count, the total moves with it."] or L["Moves the number up (positive) or down (negative) from its place."], check)
end

local function countsOff() return NS.GetSetting("bar.counts") ~= true end
local function totalIdle() return countsOff() or not NS.MatsBar.AccountActive() end

local NEEDS_COUNTS = { L["Needs Show counts."] }
local NEEDS_ACCOUNT = { L["Needs Show counts."], L["Needs Count the whole account (Mats Bar > Items)."] }

-- Show counts and the gray 0, which touches both numbers, lead the tab unheaded; then one block each.
local function counterRows(on)
    local countDim, totalDim = offOr(countsOff), offOr(totalIdle)
    M.bool("bar.counts", P.bar.counts, L["Show counts"],
        L["Write how many you hold on each icon, and the account total beside it while Count the whole account is on."], on)
    M.bool("bar.awayGray", P.bar.awayGray, L["Gray a 0 held only elsewhere"],
        L["Draws the bags count of a mat you hold only elsewhere (bank, mail, auctions or alts) in gray. Off, its 0 is in the count's own color; the icon is darkened either way."],
        M.with(on, { disabledIf = totalDim, tails = NEEDS_ACCOUNT }))
    local bags = M.with(on, { subgroup = BAGS_SUB, disabledIf = countDim, tails = NEEDS_COUNTS })
    fontBlock(on, "bar.count", BAGS_SUB, countDim, NEEDS_COUNTS)
    M.pick("bar.countPoint", P.bar.countPoint, M.choices(POINTS), L["Count position"],
        L["Which corner of the icon the count sits in."], M.with(bags, { startsLine = true }))
    nudgeRows("bar.count", bags)
    local total = M.with(on, { subgroup = TOTAL_SUB, disabledIf = totalDim, tails = NEEDS_ACCOUNT })
    fontBlock(on, "bar.total", TOTAL_SUB, totalDim, NEEDS_ACCOUNT)
    M.pick("bar.totalPoint", P.bar.totalPoint, M.choices(TOTAL_POINTS), L["Total position"],
        L["Where the account total sits on the icon. Under the count stacks it below the count as /total; Opposite the count takes the corner across from the count. Drawn while Count the whole account is on and Loot History or Syndicator answers."],
        M.with(total, { startsLine = true }))
    nudgeRows("bar.total", total)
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
        L["Opacity of the mats bar in combat. 100% does not change it."],
        M.with(vis, { isPercent = true, masterTail = "alpha" }))
    M.slider("bar.fadeAlpha", P.bar.fadeAlpha, 0, 1, 0.05, L["Faded opacity (%)"],
        L["Opacity of the mats bar while you are not pointing at it or its open flyout. 100% does not fade."],
        M.with(vis, { isPercent = true, masterTail = "alpha" }))
end

-- The tails a row's tooltip ends with (options-ui-§21): what the row itself needs (its `tails`), then
-- the bar's switch, named with its location off the General tab (Dependent rows), then the Master row
-- that multiplies it, last (Rows a Master row multiplies). A function tooltip (LibKa0s#133), so the base
-- sentence stays an enUS key.
local NEEDS_HERE = L["Needs Show the mats bar."]
local NEEDS_ELSEWHERE = L["Needs Show the mats bar (Mats Bar > General)."]
local MULTIPLIED = { scale = L["Multiplied by Master scale on the General page > Master controls."],
                     alpha = L["Multiplied by Master opacity on the General page > Master controls."] }

local function needsBar(row)
    local base, tails = row.tooltip, {}
    for _, tail in ipairs(row.tails or {}) do tails[#tails + 1] = tail end
    tails[#tails + 1] = row.group == GENERAL and NEEDS_HERE or NEEDS_ELSEWHERE
    tails[#tails + 1] = MULTIPLIED[row.masterTail]
    row.masterTail, row.tails = nil, nil
    row.tooltip = function(...)
        local text = type(base) == "function" and base(...) or base
        for _, tail in ipairs(tails) do text = L["%s %s"]:format(text, tail) end
        return text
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
        flyLookRows(look)
        slotRows(look)
        local counts = M.with(on, { group = COUNTS, disabledIf = offOr() })
        counterRows(counts)
        nameRows(counts)
        -- The Items tab's rows (settings/PageMatsBarItems.lua) and the category order: tables written
        -- whole through the seam, drawn by the page's own tabs, never by the flow engine.
        Items.Rows(M.with(on, { group = ITEMS, disabledIf = offOr() }))
    end)
    for _, row in ipairs(declared) do
        if row.path ~= "bar.enabled" and row.type ~= "map" and row.type ~= "note" then needsBar(row) end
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
        local row = { type = "number", label = src.label, tooltip = src.tooltip or src.desc, default = src.default,
            defaultAfter = src.defaultAfter,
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
