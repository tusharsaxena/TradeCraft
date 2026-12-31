-- tests/test_settings_words.lua — the words of the settings pages (the 2026-12-30 settings review,
-- docs/settings/2026-12-30/, D-9 to D-14): the page names in the sidebar and their Defaults tooltips, the
-- default every drawn row says, the shared labels, and what a dimmed row says it needs. What a hover
-- reads is built here as the library builds it: the row's tooltip, then lib.__withDefault.
local T = _G.TC_TEST
local NS = T.NS
local test, assertEqual, assertTrue, assertFalse = T.test, T.assertEqual, T.assertTrue, T.assertFalse
local m = T.mocks
local Options = m.LibStub("LibKa0s-Options-1.0")

local PAGES = { list = "Recipe List", tree = "Recipe Tree", bar = "Mats Bar", tooltip = "Tooltips",
    shop = "Shopping and Tracker" }

local function hover(row)
    local body = row.tooltip or row.desc
    if type(body) == "function" then body = body(row) end
    return Options.__withDefault(row, body)
end

local function drawnRows(page)
    local out = {}
    for _, row in ipairs(NS.SchemaForPage(page)) do
        if row.path and not row.skipRender and row.type ~= "map" then out[#out + 1] = row end
    end
    return out
end

test("settings words: the sidebar names are in Title Case, the tabs in sentence case, and each page's Defaults follows one pattern", function()
    -- red under: Recipe list, Recipe tree, Mats bar and Shopping and tracker in the sidebar (D-9), or a
    -- Defaults tooltip in its own pattern
    for key, title in pairs(PAGES) do
        local ctx = NS.Helpers.__panelFor(key)
        assertEqual(ctx.title or ctx.panel.name, title, key .. "'s name")
        local lead = ("Restore every %s setting on this profile to its default: "):format(title)
        assertEqual(ctx.panel.defaultsTooltip:sub(1, #lead), lead, title .. "'s Defaults")
    end
    assertEqual(NS.FindSchemaRow("list.pips").group, "Recipe list", "a tab keeps sentence case")
end)

test("settings words: a page's Defaults tooltip names every setting the page draws, where it lists them", function()
    -- red under: Profession window left out of the Recipe List's (D-9), or a new row not named
    for key, also in pairs({ list = {}, tooltip = {}, shop = { ["Toast duration (seconds)"] = "Toast duration",
            ["Shopping list scale"] = "the scale of each window", ["Tracker scale"] = "the scale of each window" } }) do
        local tip = NS.Helpers.__panelFor(key).panel.defaultsTooltip
        for _, row in ipairs(drawnRows(key)) do
            assertTrue(tip:find(also[row.label] or row.label, 1, true) ~= nil, PAGES[key] .. " names " .. row.label)
        end
    end
end)

test("settings words: every drawn setting says its default", function()
    -- red under: a hand-written row with no default line (D-10; 75 of them before)
    local without = {}
    for _, page in ipairs({ "general", "list", "tree", "bar", "tooltip", "shop" }) do
        for _, row in ipairs(drawnRows(page)) do
            local text = hover(row)
            local _, n = text:gsub("Default: ", "")
            if n ~= 1 then without[#without + 1] = row.path .. " (" .. n .. ")" end
        end
    end
    assertEqual(table.concat(without, ", "), "", "rows whose tooltip does not say its default once")
end)

test("settings words: the default says what the player sees: a choice's label, a percent, a unit, the skin's color", function()
    -- red under: a raw stored value, or a default typed into a tooltip that would go stale
    for path, want in pairs({
        ["list.filterMode"] = "Default: Dim.", ["tree.fullDB"] = "Default: When the Recipe tree first opens.",
        ["bar.wrapGrow"] = "Default: Down.", ["bar.iconSize"] = "Default: 46 px.", ["bar.combatAlpha"] = "Default: 100%.",
        ["bar.iconZoom"] = "Default: 8%.", ["bar.backdropColor"] = "Default: the skin's color.",
        ["bar.flyBorderColor"] = "Default: the skin's color.", ["bar.flyCloseDelay"] = "Default: 0.3 seconds.",
        ["tracker.toastDuration"] = "Default: 8 seconds.", ["tracker.locked"] = "Default: off.",
    }) do
        local text = hover(NS.FindSchemaRow(path))
        assertTrue(text:find(want, 1, true) ~= nil, path .. " reads " .. want .. " in: " .. text)
    end
end)

test("settings words: the shared labels, none over 40 letters", function()
    -- red under: D-12, D-13 and D-14's old labels, or a label the panel cuts
    for path, want in pairs({
        ["tree.open"] = "Open with the Professions window", ["tree.fullDB"] = "Load the full ForeverDB",
        ["bar.layout"] = "Bar layout", ["bar.grow"] = "Growth direction", ["bar.wrapGrow"] = "Wrap growth direction",
        ["bar.flyGrow"] = "Flyout growth direction", ["bar.flyColumnMax"] = "Maximum items in one column",
        ["bar.flyCols"] = "Items per row after that", ["bar.flySort"] = "Sort the flyout",
        ["bar.flyGap"] = "Flyout spacing (px)", ["bar.flyCloseDelay"] = "Close delay (seconds)",
        ["bar.backdrop"] = "Show bar backdrop", ["bar.border"] = "Show bar border",
        ["bar.flyOwnLook"] = "Use its own backdrop and border", ["bar.flyBackdrop"] = "Show flyout backdrop",
        ["bar.flyBorder"] = "Show flyout border", ["bar.labelSize"] = "Label font size",
    }) do
        assertEqual(NS.FindSchemaRow(path).label, want, path)
    end
    for page in pairs(PAGES) do
        for _, row in ipairs(drawnRows(page)) do assertTrue(#row.label <= 40, row.label .. " fits") end
    end
end)

test("settings words: a dimmed setting names every switch it needs, its own first, and the reset warns of what was added", function()
    -- red under: a row under Show counts, a backdrop or a border switch that names the bar alone (D-14), or
    -- a Reset all settings that says nothing of the lists it deletes (D-11)
    local bar = "Needs Show the mats bar (Mats Bar > General)."
    local account = "Needs Show counts. Needs Count the whole account (Mats Bar > Items). " .. bar
    local own = "Needs Use its own backdrop and border. "
    for path, want in pairs({
        ["bar.wrapGrow"] = "Needs Buttons before wrap (0 = never) above 0. " .. bar,
        ["bar.flyCloseDelay"] = "Needs Opens on set to On hover. " .. bar,
        ["bar.backdropColor"] = "Needs Show bar backdrop. " .. bar,
        ["bar.borderSize"] = "Needs Show bar border. " .. bar,
        ["bar.flyBackdrop"] = own .. bar,
        ["bar.flyBackdropColorFromSkin"] = own .. "Needs Show flyout backdrop. " .. bar,
        ["bar.flyBorderColorClassColor"] = own .. "Needs Show flyout border. " .. bar,
        ["bar.countFontSize"] = "Needs Show counts. " .. bar, ["bar.countX"] = "Needs Show counts. " .. bar,
        ["bar.totalFont"] = account, ["bar.totalPoint"] = account, ["bar.awayGray"] = account,
        ["bar.labelText"] = "Needs Show category names. " .. bar, ["bar.accents"] = "Needs Show category names. " .. bar,
        ["bar.account"] = "Needs Loot History or Syndicator. " .. bar,
        ["tooltip.shiftDetail"] = "Needs Add TradeCraft to item tooltips. Needs Show where it comes from.",
    }) do
        local text = hover(NS.FindSchemaRow(path))
        assertEqual(text:sub(-#want - 2), ". " .. want, path .. " ends so")
    end
    assertTrue(m.StaticPopupDialogs.TRADECRAFT_RESET_ALL.text:find("Everything you have configured or added in it is discarded", 1, true)
        ~= nil, "the reset's question")
end)

test("settings words: Close delay dims while the flyout opens on a click, and Category accents while the names are off", function()
    -- red under: a live setting that does nothing (D-13, D-14)
    local delay, accents = NS.FindSchemaRow("bar.flyCloseDelay"), NS.FindSchemaRow("bar.accents")
    assertFalse(delay.disabledIf(delay))
    assertFalse(accents.disabledIf(accents))
    NS.SetByPath("bar.flyout", "click")
    NS.SetByPath("bar.labels", false)
    assertTrue(delay.disabledIf(delay), "nothing to wait for on a click")
    assertTrue(accents.disabledIf(accents), "no name to color")
    NS.SetByPath("bar.flyout", "hover")
    NS.SetByPath("bar.labels", true)
end)
