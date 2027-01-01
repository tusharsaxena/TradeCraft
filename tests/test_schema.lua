-- tests/test_schema.lua — the schema, the single write seam and the minimap row's inversion.
local T = _G.TC_TEST
local NS = T.NS
local test, assertEqual, assertTrue, assertFalse = T.test, T.assertEqual, T.assertTrue, T.assertFalse

test("schema: every row resolves against the defaults tree", function()
    assertEqual(NS.ValidateSchema(), 0)
end)

-- The settings: every row but the text ones (`type = "note"`, no path and no value).
local function settingRows()
    local out = {}
    for _, row in ipairs(NS.Schema) do if row.type ~= "note" then out[#out + 1] = row end end
    return out
end

test("schema: every row carries a group, a label and a desc (options-ui-§13)", function()
    for _, row in ipairs(settingRows()) do
        assertTrue(type(row.group) == "string", tostring(row.path) .. " has no group")
        assertTrue(type(row.label) == "string", tostring(row.path) .. " has no label")
        -- a function tooltip (LibKa0s#133) counts when it answers a non-empty string
        local tip = row.desc or row.tooltip
        if type(tip) == "function" then tip = tip(row) end
        assertTrue(type(tip) == "string" and tip ~= "", tostring(row.path) .. " has no desc")
    end
end)

test("schema: the Master controls come first, the mats bar's visibility and Test mode present", function()
    local paths = {}
    for i, row in ipairs(settingRows()) do paths[row.path] = i end
    assertEqual(paths.enabled, 1, "Enable Ka0s TradeCraft opens the General page")
    assertTrue(paths.visibility ~= nil, "the visibility row: the mats bar is a HUD")
    assertTrue(paths["state.testMode"] ~= nil, "Test mode row")
    assertTrue(paths[NS.Constants.MINIMAP_PATH] ~= nil, "Minimap button row")
end)

test("schema: a write through the seam lands in the profile and reaches its reaction", function()
    NS.SetByPath("scale", 1.5)
    assertEqual(NS.db.profile.scale, 1.5)
    assertEqual(NS.GetSetting("scale"), 1.5)
    NS.SetByPath("scale", 1)
end)

test("schema: the minimap row says SHOWN while LibDBIcon's stored key says hidden (launcher-§3)", function()
    NS.SetByPath(NS.Constants.MINIMAP_PATH, false)
    assertTrue(NS.db.global.minimap.hide == true, "hide stored")
    assertFalse(NS.GetSetting(NS.Constants.MINIMAP_PATH))
    assertTrue(NS.db.global.minimap.shown == nil, "no `shown` twin is stored")
    NS.SetByPath(NS.Constants.MINIMAP_PATH, true)
    assertFalse(NS.db.global.minimap.hide)
end)

test("schema: the reset-all veto keeps the minimap row and every profile row out of the walk", function()
    NS.SetByPath(NS.Constants.MINIMAP_PATH, false)
    NS.SetByPath("locked", false)
    NS.Helpers.RestoreAllDefaults()
    -- The reset re-arms the first-run picker, whose preview is test mode: close it quietly.
    NS.db.profile.skin.pickerSeen = true
    NS.HideSkinPicker()
    if NS.IsTestMode() then NS.ToggleTestMode() end
    assertTrue(NS.db.global.minimap.hide == true, "the minimap row survived Reset all settings")
    assertTrue(NS.GetSetting("locked"), "the profile reset restored `locked`")
    NS.SetByPath(NS.Constants.MINIMAP_PATH, true)
end)

-- The plan's M8 page list, page by page, in order (the plan's "Settings pages, in order"; the
-- waypoint row joined Shopping and tracker at M8 and moved to Recipe tree > Sources in the settings
-- rework, docs/settings-rework/2026-12-09/; the tracker's lock joined at the M7 review).
local PLAN_PAGES = {
    { "general", { "enabled", "visibility", "scale", "alpha", "locked", "state.testMode", "skin.source", "skin.skin" } },
    { "list",    { "list.pips", "list.filterMode" } },
    { "tree",    { "tree.dock", "tree.depth", "tree.fullDB", "tree.showPredicted", "tree.altClick", "waypoint.provider" } },
    { "bar",     { "bar.enabled", "bar.layout", "bar.grow", "bar.iconSize", "bar.spacing", "bar.labels",
                   "bar.counts", "bar.flyout", "bar.order", "bar.hidden" } },
    { "tooltip", { "tooltip.enabled", "tooltip.shiftDetail" } },
    { "shop",    { "shop.autoOpen", "tracker.toast", "tracker.locked" } },
}

test("schema: every page the plan lists carries its rows, the pages in the plan's order", function()
    -- red under: a plan row missing from its page (M8 added `waypoint.arrow`; the settings rework moved
    -- it to tree), or a page out of order
    local pageOf, order, seen = {}, {}, {}
    for _, row in ipairs(settingRows()) do
        pageOf[row.path] = row.page
        if row.page and not seen[row.page] then
            seen[row.page] = true
            order[#order + 1] = row.page
        end
    end
    local want = {}
    for i, page in ipairs(PLAN_PAGES) do
        want[i] = page[1]
        for _, path in ipairs(page[2]) do
            assertEqual(pageOf[path], page[1], path .. " on the " .. page[1] .. " page")
        end
    end
    assertEqual(table.concat(order, ","), table.concat(want, ","), "the pages in the plan's order")
end)

-- Each feature page's strip and its drawn subsections, in declaration order: a tab reads its group,
-- a subsection "> <subgroup>" the first time it opens. skipRender rows draw nothing and are left out.
local function strip(page)
    local out, lastGroup, lastSub = {}, nil, nil
    for _, row in ipairs(NS.SchemaForPage(page)) do
        if row.group ~= lastGroup then
            out[#out + 1] = row.group
            lastGroup, lastSub = row.group, nil
        end
        if not row.skipRender and row.subgroup and row.subgroup ~= lastSub then
            out[#out + 1] = "> " .. row.subgroup
            lastSub = row.subgroup
        end
    end
    return table.concat(out, " | ")
end

test("schema: a first tab is General only where it holds the page's switch, and the one-tab pages draw their subsections once each", function()
    -- red under: a one-tab page with no switch, identity or acts still named General (options-ui-§13 as
    -- of v2.129.0, G-31; LibKa0s#135's G-31-follow-up undid the settings rework's amendment 1), a
    -- switch-led page not named General, Shopping and tracker's three thin tabs, the Recipe tree's
    -- seven rows with no subsection (options-ui-§7), the waypoint arrow left on Shopping and tracker,
    -- or a per-character skipRender row carrying a subgroup (a heading drawn twice)
    local L = NS.L
    local G = L["General"]
    assertEqual(strip("list"), table.concat({ L["Recipe list"], "> " .. L["Recipe rows"], "> " .. L["Reagents"] }, " | "),
        "Recipe list: one tab named for what it holds, its rows and the reagents apart")
    assertEqual(strip("tree"), table.concat({ L["Recipe tree"], "> " .. L["Window"], "> " .. L["What it shows"],
        "> " .. L["Sources"] }, " | "), "Recipe tree: one Recipe tree tab with Window, What it shows and Sources")
    assertEqual(strip("tooltip"), G, "Tooltips: one General tab, led by the page's switch")
    assertEqual(NS.SchemaForPage("tooltip")[1].path, "tooltip.enabled", "which is its first row")
    assertEqual(strip("shop"), table.concat({ L["Shopping and tracker"], "> " .. L["Shopping list"], "> " .. L["Tracker"] }, " | "),
        "Shopping and tracker: one tab named for what it holds, with two headings")
    assertEqual(NS.FindSchemaRow("waypoint.provider").subgroup, L["Sources"], "the waypoint provider sits under Sources")
    assertEqual(NS.FindSchemaRow("waypoint.arrow"), nil, "the old arrow switch is retired (R8-TC3)")
    for _, path in ipairs({ "char.treeFolded", "char.treeOpen", "char.trackerOpen" }) do
        local row = NS.FindSchemaRow(path)
        assertTrue(row.skipRender == true and row.subgroup == nil, path .. ": drawn by no control, no subgroup")
    end
    local bar = NS.SchemaForPage("bar")
    assertEqual(bar[1].path, "bar.enabled", "the Mats bar's switch is its first row")
    assertEqual(bar[1].subgroup, nil, "and leads the General tab unheaded (options-ui-§7)")
end)

-- The defaults tree's value at a schema path ("global." and "char." paths read their own trees).
local function defaultsNode(path)
    local parts, root, first = {}, NS.defaults.profile, 1
    for seg in path:gmatch("[^%.]+") do parts[#parts + 1] = seg end
    if parts[1] == "global" then root, first = NS.defaults.global, 2 end
    if parts[1] == "char" then root, first = NS.defaults.char, 2 end
    local node = root
    for i = first, #parts do
        if type(node) == "table" then node = node[parts[i]] else node = nil end
    end
    return node
end

-- Whether a function tooltip's answer opens on an enUS key (LibKa0s#133), at 18 letters or more: the
-- sentences it adds are L[...] literals, which test_locale's static scan holds to enUS keys.
local function opensOnKey(L, answer)
    for key in pairs(L) do
        if type(key) == "string" and #key >= 18 and answer:sub(1, #key) == key then return true end
    end
    return false
end

-- Tool window scale's tooltip, as the library composes it (LibKa0s#179), from the enUS keys themselves: a
-- word settings/General.lua does not hand the library, or one with no key, fails here.
local function toolScaleKeys(L)
    local function key(k)
        assertTrue(rawget(L, k) ~= nil, "'" .. k .. "' has an enUS key")
        return k
    end
    local names = { key("debug console"), key("copy"), key("performance") }
    local list = table.concat(names, key(", ")) .. key(" and ") .. key("skin picker")
    return key("Scales this addon's %s windows."):format(list) .. " " .. key("Separate from Master scale.")
end

-- A drawn row's label and desc (or tooltip) are enUS keys; a function tooltip opens on one, and Tool window
-- scale's is composed of them.
local function assertLocaleKeys(L, row)
    assertTrue(rawget(L, row.label) ~= nil, row.path .. ": label '" .. tostring(row.label) .. "' has an enUS key")
    local desc = row.desc or row.tooltip
    if row.path == "general.toolScale" then
        assertTrue(desc == toolScaleKeys(L), row.path .. ": desc is composed of enUS keys: " .. desc)
    elseif type(desc) == "function" then
        assertTrue(opensOnKey(L, desc(row)), row.path .. ": the function tooltip's answer opens on an enUS key")
    else
        assertTrue(rawget(L, desc) ~= nil, row.path .. ": desc has an enUS key")
    end
end

test("schema: every schema row has defaults + enUS", function()
    -- red under: a stored row with no default in defaults/Profile.lua, a default that differs from
    -- the defaults tree, or a label or desc with no locales/enUS.lua key (the raw table, so the
    -- key-on-miss fallback cannot answer). Rows the library composes (Master controls) carry the
    -- library's own words and are checked for their default only.
    local L = NS.L
    local libraryRow = {}
    for _, row in ipairs(NS.Schema) do if row.group == NS.Helpers.MASTER_GROUP then libraryRow[row] = true end end
    for _, row in ipairs(settingRows()) do
        local stored = type(row.get) ~= "function" and not row.sessionOnly and row.page ~= "profiles"
        if stored then
            assertTrue(row.default ~= nil, row.path .. " has a default")
            assertTrue(NS.__schemaLib.SameValue(defaultsNode(row.path), row.default),
                row.path .. ": the row's default is the defaults tree's")
        end
        if not libraryRow[row] then assertLocaleKeys(L, row) end
    end
end)

test("schema: char.treeFolded is a char-scope bool row with a default, drawn by no control", function()
    -- red under: the fold stored in the profile (a profile switch or reset would unfold it), a row with
    -- no default, or one the Recipe Tree page draws
    local Core = dofile("tests/datacore_env.lua")
    local c = Core.new(T)
    local iNS = c.NS
    local row = iNS.FindSchemaRow("char.treeFolded")
    assertTrue(row ~= nil, "the row exists")
    assertEqual(row.type, "bool")
    assertEqual(row.default, false, "unfolded by default")
    assertEqual(iNS.defaults.char.treeFolded, false, "its default in the char defaults")
    assertTrue(row.skipRender == true, "drawn by no control")
    assertEqual(iNS.GetSetting("char.treeFolded"), false)
    assertTrue(iNS.SetByPath("char.treeFolded", true), "written through the seam")
    assertEqual(iNS.db.char.treeFolded, true, "into the AceDB char store")
    assertTrue(iNS.db.profile.char == nil, "never into the profile")
    assertEqual(iNS.GetSetting("char.treeFolded"), true)
    iNS.db.char.treeFolded = nil
    assertEqual(iNS.GetSetting("char.treeFolded"), false, "a missing value reads the char default")
    c.fake.restore()
end)

-- ── the account-wide mats bar's rows (MA-02) ────────────────────────────────────────────────

test("schema: the mats bar counts the whole account by default, every location ticked, in the default order", function()
    -- red under: a missing bar.account / bar.where / bar.whereOrder default, a location off by
    -- default, or a stored order that is not C.LOCATIONS
    local P = NS.defaults.profile.bar
    assertEqual(P.account, true, "bar.account is on by default")
    assertEqual(table.concat(P.whereOrder, ","), table.concat(NS.Constants.LOCATIONS, ","),
        "bar.whereOrder defaults to the location keys in order")
    assertTrue(P.whereOrder ~= NS.Constants.LOCATIONS, "a copy, never the constant itself")
    for _, key in ipairs(NS.Constants.LOCATIONS) do
        assertEqual(P.where[key], true, key .. " is ticked by default")
        local row = NS.FindSchemaRow("bar.where." .. key)
        assertTrue(row ~= nil and row.type == "bool", "bar.where." .. key .. " is a bool row")
        assertTrue(row.skipRender == true, "bar.where." .. key .. " is drawn by the Locations list, not the flow engine")
    end
    assertEqual(NS.FindSchemaRow("bar.account").type, "bool", "bar.account is a bool row")
    local order = NS.FindSchemaRow("bar.whereOrder")
    assertTrue(order ~= nil and order.type == "map" and order.skipRender == true, "bar.whereOrder is a map row")
    assertEqual(order.page, "bar", "on the Mats Bar page")
end)

test("schema: bar.whereOrder takes every location once and nothing else", function()
    -- red under: a check that lets a duplicate, an unknown key, a missing key or a non-list through
    local good = {}
    for i, key in ipairs(NS.Constants.LOCATIONS) do good[i] = key end
    local reversed = {}
    for i = #good, 1, -1 do reversed[#reversed + 1] = good[i] end
    assertTrue(NS.SetByPath("bar.whereOrder", reversed), "any order of the eight keys is stored")
    assertEqual(NS.GetSetting("bar.whereOrder")[1], "altAuctions", "and read back")
    local dup = { "bags", "bags", "mail", "auctions", "altBags", "altBank", "altMail", "altAuctions" }
    assertFalse(NS.SetByPath("bar.whereOrder", dup), "a duplicate is refused")
    local unknown = { "bags", "bank", "mail", "auctions", "altBags", "altBank", "altMail", "guild" }
    assertFalse(NS.SetByPath("bar.whereOrder", unknown), "an unknown key is refused")
    local missing = { "bags", "bank", "mail", "auctions", "altBags", "altBank", "altMail" }
    assertFalse(NS.SetByPath("bar.whereOrder", missing), "a missing key is refused")
    local extra = {}
    for i, key in ipairs(good) do extra[i] = key end
    extra.x = "bags"
    assertFalse(NS.SetByPath("bar.whereOrder", extra), "a non-list is refused")
    assertFalse(NS.SetByPath("bar.whereOrder", "bags"), "a non-table is refused")
    assertEqual(NS.GetSetting("bar.whereOrder")[1], "altAuctions", "nothing refused was stored")
    assertTrue(NS.SetByPath("bar.whereOrder", good), "restored")
end)

test("schema: each mats bar counter is a composed Font block with its place, defaults from the tree (ML-01)", function()
    -- red under: a hand-written font block (options-ui-§16, anti-pattern #73), a leaf stored under the
    -- composer's lower-case name (bar.countfontSize), a companion missing, or the place rows absent
    local P = NS.defaults.profile.bar
    local leaves = { "Font", "FontSize", "FontColor", "UseClassColorFont", "FontFlags", "FontShadow",
        "FontFromSkin", "FontColorFromSkin", "FontShadowFromSkin" }
    for _, who in ipairs({ "count", "total" }) do
        for _, leaf in ipairs(leaves) do
            local path = "bar." .. who .. leaf
            local row = NS.FindSchemaRow(path)
            assertTrue(row ~= nil, path .. " is a schema row")
            assertTrue(NS.__schemaLib.SameValue(row.default, P[who .. leaf]), path .. ": its default is the tree's")
            assertTrue(type(row.validate) == "function", path .. " carries a check")
        end
        for _, leaf in ipairs({ "X", "Y" }) do
            local row = NS.FindSchemaRow("bar." .. who .. leaf)
            assertTrue(row ~= nil and row.min == -20 and row.max == 20 and row.default == 0, "bar." .. who .. leaf .. ": a nudge, 0 by default")
        end
    end
    assertEqual(NS.FindSchemaRow("bar.countFont").dialogControl, "Ka0sMedia_Font", "the composer's font picker")
    assertEqual(NS.FindSchemaRow("bar.countFontColor").classColorSource, "player", "the bar is no unit's: the player's class")
    assertEqual(P.countFontSize, NS.Constants.MATS_BAR.COUNT_SIZE, "the count at 12")
    assertEqual(P.totalFontSize, NS.Constants.MATS_BAR.TOTAL_SIZE, "the total at 10")
    assertEqual(NS.FindSchemaRow("bar.totalPoint").default, "stack", "the total stacks under the count by default (MS-01)")
end)
