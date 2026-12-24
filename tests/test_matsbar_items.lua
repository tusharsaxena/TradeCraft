-- tests/test_matsbar_items.lua — the mats bar's items (the window redo's R6, spec 9 and 10):
-- NS.MatsBarItems (modules/MatsBarItems.lua, the resolver: Always show, Never show, the category
-- overrides and the player's own categories), the model reading it, the grayed slots, the empty
-- whitelist's hint (Review Focus 3), the Items tab's add boxes, the custom categories on the Order tab,
-- and the slot and category right-click menus, in and out of combat (Review Focus 5). The fixture is
-- tests/matsbar_env.lua's.
local T = _G.TC_TEST
local test, assertEqual, assertTrue, assertFalse = T.test, T.assertEqual, T.assertTrue, T.assertFalse
local E = dofile("tests/matsbar_env.lua")
local bags, HELD = E.bags, E.HELD
local HERB_A, HERB_B, CLOTH, STONE = E.HERB_A, E.HERB_B, E.CLOTH, E.STONE

-- The item `id` in the model, with its category's key.
local function itemIn(B, id)
    for _, c in ipairs(B.model()) do
        for _, it in ipairs(c.items) do if it.itemID == id then return it, c.key end end
    end
end

-- Every NS.Widgets.ContextMenu call, recorded instead of opened.
local function spyMenu(NS)
    local menus = {}
    NS.Widgets.ContextMenu = function(anchor, rows, opts)
        menus[#menus + 1] = { anchor = anchor, rows = rows, opts = opts }
        return {}
    end
    return menus
end

local function values(rows)
    local out = {}
    for i, r in ipairs(rows) do out[i] = tostring(r.value) end
    return table.concat(out, ",")
end

local function row(rows, value)
    for _, r in ipairs(rows) do if r.value == value then return r end end
end

local function isOn(r, field)
    if type(r[field]) == "function" then return r[field](r) == true end
    return r[field] == true
end

local function pick(r) return r.onClick(r.value, r) end

-- ── the resolver ────────────────────────────────────────────────────────────────────────────

test("mats bar items: an override moves an item to another category, built-in or custom", function()
    -- red under: a model still grouping by NS.Classify alone, an override key nothing validates, or a
    -- custom category the bar cannot name
    local B = bags(HELD)
    local NS, MI = B.NS, B.NS.MatsBarItems
    assertEqual(MI.CategoryOf(HERB_B), "Herb", "the natural category with no override")
    assertTrue(MI.SetCategory(HERB_B, "Cloth"), "moved to a built-in category")
    assertEqual(MI.CategoryOf(HERB_B), "Cloth")
    assertEqual(NS.GetSetting("bar.catOf")[HERB_B], "Cloth", "written to bar.catOf through the seam")
    local _, key = itemIn(B, HERB_B)
    assertEqual(key, "Cloth", "the bar lists it under Cloth")
    assertEqual(B.cat("Cloth").total, 38, "Cloth counts it")
    assertEqual(B.cat("Herb").total, 15, "and Herb no longer does")
    local custom = MI.AddCategory("Alchemy supplies")
    assertTrue(type(custom) == "string", "a custom category gets a key")
    assertEqual(NS.GetSetting("bar.custom")[1].name, "Alchemy supplies")
    assertTrue(MI.SetCategory(HERB_A, custom), "moved to the custom category")
    _, key = itemIn(B, HERB_A)
    assertEqual(key, custom, "the bar lists it under the custom category")
    assertEqual(NS.MatsBarSlot.CategoryLabel(custom), "Alchemy supplies", "the bar names it")
    assertEqual(B.cat(custom).total, 15)
    assertTrue(MI.SetCategory(HERB_B, "Herb"), "moved back to its natural category")
    assertEqual(NS.GetSetting("bar.catOf")[HERB_B], nil, "which clears the override")
    assertFalse(MI.SetCategory(CLOTH, "Nowhere"), "an unknown category is refused")
    assertFalse(NS.SetByPath("bar.catOf", { [HERB_A] = "Nowhere" }), "the schema refuses an unknown key too")
    assertFalse(NS.SetByPath("bar.custom", { { key = "c1", name = "" } }), "and a category with no name")
end)

test("mats bar items: always-show items stay at count 0, grayed", function()
    -- red under: an always-show item dropped from a bag scan that never saw it, or drawn in full color
    local held = {}
    for i, s in ipairs(HELD) do held[i] = s end   -- this case adds to the bags: not the shared list
    local B = bags(held)
    local NS, MI = B.NS, B.NS.MatsBarItems
    assertTrue(MI.SetAlways(STONE, true), "added to Always show")
    assertEqual(NS.GetSetting("bar.always")[STONE], true, "written to bar.always through the seam")
    local it, key = itemIn(B, STONE)
    assertTrue(it ~= nil, "on the bar though none is held")
    assertEqual(key, "Stone")
    assertEqual(it.n, 0, "at count 0")
    assertTrue(it.grayed == true, "grayed")
    local show, grayed = MI.Visible(STONE, 0)
    assertTrue(show and grayed, "the resolver says shown and grayed")
    NS.SetByPath("bar.layout", "grid")
    local slot = B.slotFor(STONE)
    assertTrue(slot ~= nil, "the grid draws its slot")
    assertTrue(slot.icon:IsDesaturated(), "desaturated")
    assertEqual(slot.count:GetText(), "0", "its count reads 0")
    assertFalse(B.slotFor(HERB_B).icon:IsDesaturated(), "a held mat keeps its color")
    NS.SetByPath("bar.layout", "bar")
    local stoneButton
    for _, b in ipairs(NS.MatsBar.Icons()) do
        local i = NS.MatsBarSlot.Info(b)
        if i.cat.key == "Stone" then stoneButton = b end
    end
    assertTrue(stoneButton ~= nil and stoneButton.icon:IsDesaturated(), "a category of grayed items is grayed too")
    B.slots[#B.slots + 1] = { STONE, 3 }
    B.bump()
    it = itemIn(B, STONE)
    assertEqual(it.n, 3, "held again, it counts")
    assertFalse(it.grayed == true, "and is no longer grayed")
end)

test("mats bar items: mode always shows only the whitelist; an empty whitelist shows a one-line hint", function()
    -- Review Focus 3. red under: an empty bar hidden (or a broken zero-size frame) under "only my
    -- Always show list", or a held mat that is not on the list still drawn
    local B = bags(HELD)
    local NS, MI, L = B.NS, B.NS.MatsBarItems, B.NS.L
    local modeRow = NS.FindSchemaRow("bar.mode")
    assertTrue(modeRow ~= nil and modeRow.page == "bar" and modeRow.group == L["Items"], "bar.mode is an Items row")
    for _, path in ipairs({ "bar.mode", "bar.always", "bar.catOf", "bar.custom" }) do
        local r = NS.FindSchemaRow(path)
        assertTrue(r ~= nil and r.default ~= nil, path .. " is a schema row with a default")
    end
    assertEqual(MI.Hint(), nil, "no hint while the bar shows every mat held")
    assertTrue(NS.SetByPath("bar.mode", "always"))
    assertEqual(#B.model(), 0, "nothing is on the list yet")
    local f = NS.MatsBar.Frame()
    assertTrue(NS.MatsBar.IsShown(), "the locked bar stays on screen")
    assertEqual(MI.Hint(), L["Always show is empty. Add mats on Mats bar > Items."])
    assertTrue(f.hint:IsShown(), "it shows the hint")
    assertEqual(f.hint:GetText(), MI.Hint())
    assertTrue(f.hint:CanWordWrap() == false, "on one line")
    local w, h   -- the kit's frames record no size: the laid-out SetSize, recorded
    rawset(f, "SetSize", function(_, x, y) w, h = x, y end)
    NS.MatsBar.Refresh()
    rawset(f, "SetSize", nil)
    assertTrue(w >= NS.Constants.MATS_BAR.MIN_WIDTH and h > 0, "a real frame, not a broken one")
    MI.SetAlways(CLOTH, true)
    assertEqual(E.keys(B.model()), "Cloth", "only the whitelist")
    assertEqual(B.cat("Cloth").total, 8)
    assertFalse(f.hint:IsShown(), "the hint goes once the list has an item")
    assertEqual(MI.Hint(), nil)
    local show = MI.Visible(HERB_B, 30)
    assertFalse(show, "a held mat off the list is not shown")
    NS.SetByPath("bar.mode", "held")
    assertEqual(E.keys(B.model()), "Herb,Cloth", "every mat held again")
end)

test("mats bar items: never show hides, and Alt-click adds to it", function()
    -- red under: an item on both lists drawn, or Alt-click leaving it on Always show
    local B = bags(HELD)
    local NS, MI = B.NS, B.NS.MatsBarItems
    MI.SetAlways(HERB_B, true)
    NS.SetByPath("bar.layout", "grid")
    B.alt = true
    B.slotFor(HERB_B):__fire("OnClick", "LeftButton")
    B.alt = false
    assertEqual(NS.GetSetting("bar.hidden")[HERB_B], true, "Alt-click wrote Never show")
    assertEqual(NS.GetSetting("bar.always")[HERB_B], nil, "and took it off Always show")
    assertEqual(itemIn(B, HERB_B), nil, "it left the bar")
    assertFalse((MI.Visible(HERB_B, 30)), "never show wins")
    NS.SetByPath("bar.mode", "always")
    assertFalse((MI.Visible(HERB_B, 30)), "in either mode")
    NS.SetByPath("bar.mode", "held")
    assertTrue(MI.SetAlways(HERB_B, true), "Always show brings it back")
    assertEqual(NS.GetSetting("bar.hidden")[HERB_B], nil, "off Never show")
    assertTrue(itemIn(B, HERB_B) ~= nil)
end)

test("mats bar items: removing a custom category returns its items to their natural category and the order list stays valid", function()
    -- Review Focus 3. red under: an override left pointing at a category that is gone, an order list
    -- still naming it (or refused by the schema with it), or an Order tab with no row for a custom one
    local B = bags(HELD)
    local NS, MI, MB = B.NS, B.NS.MatsBarItems, B.NS.MatsBar
    local key = MI.AddCategory("Alchemy supplies")
    MI.SetCategory(HERB_A, key)
    local order = MB.Order()
    assertEqual(#order, #NS.Constants.CATEGORIES + 1, "the custom category joins the order")
    assertEqual(order[#order], key, "at the end")
    assertTrue(MB.MoveCategoryTo(#order, 1), "and it moves like a built-in one")
    assertEqual(NS.GetSetting("bar.order")[1], key, "the stored order names it")
    assertEqual(B.model()[1].key, key, "the bar lays it first")
    E.renderTab(B, NS.L["Order"])
    local drawn = NS.Settings.MatsBarPage.OrderRows()
    assertEqual(#drawn, #order, "the Order tab draws one drag row per category")
    assertTrue(drawn[1]:find("Alchemy supplies", 1, true) ~= nil, "the custom one first, by its name")
    assertTrue(MI.RemoveCategory(key), "removed")
    assertEqual(#NS.GetSetting("bar.custom"), 0)
    assertEqual(NS.GetSetting("bar.catOf")[HERB_A], nil, "its override is gone")
    assertEqual(MI.CategoryOf(HERB_A), "Herb", "its item is back in its natural category")
    assertEqual(B.cat("Herb").total, 45)
    local stored = NS.GetSetting("bar.order")
    assertEqual(#stored, #NS.Constants.CATEGORIES, "the stored order lost it")
    for _, k in ipairs(stored) do assertTrue(k ~= key, "and names it nowhere") end
    assertEqual(#MB.Order(), #NS.Constants.CATEGORIES)
    assertTrue(MB.MoveCategoryTo(5, 4), "the order list still moves")
    assertFalse(MI.RemoveCategory("Herb"), "a built-in category cannot be removed")
    assertFalse(MI.RemoveCategory(key), "nor one already gone")
end)

test("mats bar items: the add box takes a name, an id or a link; an unknown name is refused with a line", function()
    -- red under: an Items tab with no Always show box, a box that takes ids only, or an unknown name
    -- added silently
    local B = bags(HELD)
    local NS, L = B.NS, B.NS.L
    local function box()
        local view = E.renderTab(B, L["Items"])
        return view.all("EditBox", L["Show a mat"])[1], view
    end
    local eb, view = box()
    assertTrue(eb ~= nil, "the Always show list has an add box")
    assertTrue(view.has(L["Bar shows"]), "the Items tab draws Bar shows")
    assertTrue(view.has(L["Category for an item"]) and view.has(L["My categories"]), "and its other sections")
    eb:__fire("OnEnterPressed", "Amberweed")
    assertEqual(NS.GetSetting("bar.always")[HERB_B], true, "a name")
    eb = box()
    eb:__fire("OnEnterPressed", tostring(CLOTH))
    assertEqual(NS.GetSetting("bar.always")[CLOTH], true, "an id")
    eb = box()
    eb:__fire("OnEnterPressed", "|cffffffff|Hitem:" .. STONE .. "::::::::|h[Grit]|h|r")
    assertEqual(NS.GetSetting("bar.always")[STONE], true, "a link")
    eb, view = box()
    eb:__fire("OnEnterPressed", "Nonesuch")
    local said = false
    for _, w in ipairs(view.all("Label")) do
        if type(w.text) == "string" and w.text:find("Nonesuch", 1, true) then said = true end
    end
    assertTrue(said, "an unknown name is refused with a line")
    local n = 0
    for _ in pairs(NS.GetSetting("bar.always")) do n = n + 1 end
    assertEqual(n, 3, "and nothing was added")
    -- the category box: the dropdown's category, then the item
    local move = view.all("EditBox", L["Move a mat"])[1]
    local into = view.labeled(L["Move it to"])
    assertTrue(move ~= nil and into ~= nil, "the category box has its dropdown")
    into:__fire("OnValueChanged", "Cloth")
    move:__fire("OnEnterPressed", "Bitterleaf")
    assertEqual(NS.GetSetting("bar.catOf")[HERB_A], "Cloth", "the item went to the chosen category")
    -- my categories: a name, refused when empty or taken
    local name = E.renderTab(B, L["Items"]).all("EditBox", L["New category name"])[1]
    assertTrue(name ~= nil, "My categories has a name box")
    name:__fire("OnEnterPressed", "Tailoring supplies")
    assertEqual(NS.GetSetting("bar.custom")[1].name, "Tailoring supplies")
    local lines = {}
    local print_ = NS.Print
    NS.Print = function(line) lines[#lines + 1] = line end
    E.renderTab(B, L["Items"]).all("EditBox", L["New category name"])[1]:__fire("OnEnterPressed", "tailoring SUPPLIES")
    NS.Print = print_
    assertEqual(#NS.GetSetting("bar.custom"), 1, "a taken name is refused")
    assertEqual(#lines, 1, "with a line")
end)

-- ── the menus ───────────────────────────────────────────────────────────────────────────────

test("mats bar: a slot's right-click menu offers Move to category, Always show, Never show and Open the shopping list; a category button's offers Open the shopping list and Mats bar settings", function()
    -- red under: a right-click that does nothing, a menu missing an entry, or a Move to category
    -- submenu without the custom categories
    local B = bags(HELD)
    local NS, MI = B.NS, B.NS.MatsBarItems
    local menus = spyMenu(NS)
    local custom = MI.AddCategory("Alchemy supplies")
    NS.SetByPath("bar.layout", "grid")
    B.slotFor(HERB_B):__fire("OnClick", "RightButton")
    assertEqual(#menus, 1, "a right-click opens the menu")
    local rows = menus[1].rows
    assertEqual(values(rows), "move,always,never,shop", "the slot's entries, in order")
    assertTrue(menus[1].opts.cursor == true, "at the pointer")
    local move = row(rows, "move")
    assertEqual(#move.submenu, #NS.MatsBar.Order(), "one entry per category")
    assertEqual(move.submenu[#move.submenu].value, custom, "the custom category among them")
    local herb, cloth
    for _, r in ipairs(move.submenu) do
        if r.value == "Herb" then herb = r elseif r.value == "Cloth" then cloth = r end
    end
    assertTrue(isOn(herb, "selected"), "its category is ticked")
    pick(cloth)
    assertEqual(MI.CategoryOf(HERB_B), "Cloth", "a pick moves it")
    B.slotFor(HERB_B):__fire("OnClick", "RightButton")
    rows = menus[#menus].rows
    assertFalse(isOn(row(rows, "always"), "selected"), "Always show is not ticked yet")
    pick(row(rows, "always"))
    assertEqual(NS.GetSetting("bar.always")[HERB_B], true, "Always show")
    B.slotFor(HERB_B):__fire("OnClick", "RightButton")
    assertTrue(isOn(row(menus[#menus].rows, "always"), "selected"), "and it reads ticked")
    pick(row(menus[#menus].rows, "shop"))
    assertTrue(NS.ShoppingWindow.IsShown(), "Open the shopping list toggles the window")
    pick(row(menus[#menus].rows, "shop"))
    assertFalse(NS.ShoppingWindow.IsShown(), "and closes it")
    pick(row(menus[#menus].rows, "never"))
    assertEqual(NS.GetSetting("bar.hidden")[HERB_B], true, "Never show")
    assertEqual(NS.GetSetting("bar.always")[HERB_B], nil)
    NS.SetByPath("bar.layout", "bar")
    local opened
    local open_ = NS.OpenOptionsPanel
    NS.OpenOptionsPanel = function(key) opened = key end
    NS.MatsBar.Icons()[1]:__fire("OnClick", "RightButton")
    rows = menus[#menus].rows
    assertEqual(values(rows), "shop,settings", "the category button's entries")
    pick(row(rows, "settings"))
    NS.OpenOptionsPanel = open_
    assertEqual(opened, "bar", "Mats bar settings opens the page")
    assertFalse(NS.RecipeTree.IsShown(), "a right-click opens no tree")
end)

test("mats bar: in combat the menu opens but writes nothing protected", function()
    -- Review Focus 5. red under: a menu refused in combat, a settings panel opened in combat, or a
    -- secure template anywhere on the bar
    local B = bags(HELD)
    local NS = B.NS
    local menus = spyMenu(NS)
    NS.SetByPath("bar.layout", "grid")
    B.m.inCombat = true
    B.m.__fireEvent("PLAYER_REGEN_DISABLED")
    B.slotFor(HERB_B):__fire("OnClick", "RightButton")
    assertEqual(#menus, 1, "the menu opens in combat")
    pick(row(menus[1].rows, "always"))
    assertEqual(NS.GetSetting("bar.always")[HERB_B], true, "a list write is profile data, not protected")
    NS.SetByPath("bar.layout", "bar")
    local opened = false
    local open_ = NS.OpenOptionsPanel
    NS.OpenOptionsPanel = function() opened = true end
    NS.MatsBar.Icons()[1]:__fire("OnClick", "RightButton")
    local settings = row(menus[#menus].rows, "settings")
    assertTrue(isOn(settings, "disabled"), "Mats bar settings is disabled in combat")
    assertTrue(type(settings.tooltip) == "string", "and says why")
    pick(settings)
    NS.OpenOptionsPanel = open_
    assertFalse(opened, "a pick in combat opens no settings panel")
    for _, rec in ipairs(B.made) do
        assertFalse(type(rec.template) == "string" and rec.template:find("Secure", 1, true) ~= nil,
            "no secure template on the bar")
    end
    B.m.inCombat = false
end)

-- ── the review's edges ──────────────────────────────────────────────────────────────────────

-- Every NS.Print line while `fn` runs.
local function printed(NS, fn)
    local lines, print_ = {}, NS.Print
    NS.Print = function(line) lines[#lines + 1] = line end
    local ok, err = pcall(fn)
    NS.Print = print_
    if not ok then error(err, 0) end
    return lines
end

test("mats bar items: a category name is counted in letters, not bytes", function()
    -- red under: a name length read with #, which refuses an accented name the box let through
    local B = bags(HELD)
    local NS, MI, BAR = B.NS, B.NS.MatsBarItems, B.NS.Constants.MATS_BAR
    local e = "\195\169"   -- one letter, two bytes
    local full = string.rep(e, BAR.NAME_MAX)
    assertEqual(MI.Letters(full), BAR.NAME_MAX, "counted in letters")
    local key, why = MI.AddCategory(full)
    assertTrue(key ~= nil, "a name of exactly the most letters is taken: " .. tostring(why))
    assertEqual(NS.GetSetting("bar.custom")[1].name, full, "and stored through the schema's check")
    local over, refusal = MI.AddCategory(string.rep("\195\182", BAR.NAME_MAX + 1))
    assertEqual(over, nil, "one letter more is refused")
    assertEqual(refusal, NS.L["A category name is at most %d letters."]:format(BAR.NAME_MAX))
end)

test("mats bar items: the empty whitelist's hint follows the label size", function()
    -- red under: a hint whose font is set once at build, so a new label size leaves it stale
    local B = bags(HELD)
    local NS = B.NS
    NS.SetByPath("bar.mode", "always")
    local f = NS.MatsBar.Frame()
    assertTrue(f.hint:IsShown(), "the hint is up")
    local _, before = f.hint:GetFont()
    NS.SetByPath("bar.labelSize", 16)
    local _, after = f.hint:GetFont()
    assertTrue(type(before) == "number" and type(after) == "number" and after > before,
        "the hint grew with the label size: " .. tostring(before) .. " -> " .. tostring(after))
end)

test("mats bar items: a non-mat on Never show reads Other; an unknown id is refused; a mat added to its own category says so", function()
    -- red under: a Never show entry with no category, a bogus id kept as a blank slot, or a silent
    -- add that stores nothing
    local B = bags(HELD)
    local NS, MI, L = B.NS, B.NS.MatsBarItems, B.NS.L
    MI.SetNever(E.SWORD, true)
    local view = E.renderTab(B, L["Items"])
    local tagged = false
    for _, w in ipairs(view.made) do
        local t = type(w.text) == "string" and w.text or ""
        if t:find(E.NAMES[E.SWORD], 1, true) and t:find(L["Other"], 1, true) then tagged = true end
    end
    assertTrue(tagged, "the non-mat on Never show carries Other")
    local BOGUS = 123456789
    assertFalse(MI.SetAlways(BOGUS, true), "an id the game does not know is refused for Always show")
    assertFalse(MI.SetCategory(BOGUS, "Cloth"), "and for a category")
    assertEqual(NS.GetSetting("bar.always")[BOGUS], nil)
    assertTrue(MI.SetAlways(BOGUS, false), "taking it off is still fine")
    local lines = printed(NS, function()
        view.all("EditBox", L["Show a mat"])[1]:__fire("OnEnterPressed", tostring(BOGUS))
    end)
    assertEqual(NS.GetSetting("bar.always")[BOGUS], nil, "the add box adds nothing")
    assertEqual(#lines, 1, "and says why in one line")
    view = E.renderTab(B, L["Items"])
    view.labeled(L["Move it to"]):__fire("OnValueChanged", "Herb")
    lines = printed(NS, function()
        view.all("EditBox", L["Move a mat"])[1]:__fire("OnEnterPressed", tostring(HERB_A))
    end)
    assertEqual(NS.GetSetting("bar.catOf")[HERB_A], nil, "nothing is stored for its own category")
    assertEqual(#lines, 1, "one line")
    assertEqual(lines[1], L["%s is already in %s."]:format(E.NAMES[HERB_A], L["Herb"]))
end)

test("mats bar items: the Items tab dims while the bar is off, and My categories refuses in combat", function()
    -- Review Focus 5 and R5's bar-off rule. red under: a list editor live while the bar is off, or a
    -- category added or removed in combat
    local B = bags(HELD)
    local NS, MI, L = B.NS, B.NS.MatsBarItems, B.NS.L
    local key = MI.AddCategory("Alchemy supplies")
    MI.SetCategory(HERB_A, key)
    NS.SetByPath("bar.enabled", false)
    local view = E.renderTab(B, L["Items"])
    for _, label in ipairs({ L["Show a mat"], L["Hide a mat"], L["Move a mat"], L["New category name"] }) do
        local eb = view.all("EditBox", label)[1]
        assertTrue(eb ~= nil and eb.disabled == true, label .. " is dimmed while the bar is off")
    end
    assertTrue(view.labeled(L["Move it to"]).disabled == true, "and Move it to")
    assertTrue(view.button(L["Remove"]).disabled == true, "and a category's Remove")
    NS.SetByPath("bar.enabled", true)
    view = E.renderTab(B, L["Items"])
    assertFalse(view.all("EditBox", L["New category name"])[1].disabled == true, "live again with the bar on")
    local custom, order, catOf = NS.GetSetting("bar.custom"), NS.GetSetting("bar.order"), NS.GetSetting("bar.catOf")
    B.m.inCombat = true
    B.m.__fireEvent("PLAYER_REGEN_DISABLED")
    local remove
    for _, w in ipairs(view.made) do
        if w.type == "Button" and w.text == L["Remove"] then remove = w end
    end
    local lines = printed(NS, function()
        view.all("EditBox", L["New category name"])[1]:__fire("OnEnterPressed", "Smithing supplies")
        remove:__fire("OnClick")
    end)
    B.m.inCombat = false
    assertEqual(#NS.GetSetting("bar.custom"), 1, "no category added in combat")
    assertEqual(NS.GetSetting("bar.custom")[1].key, key, "and none removed")
    assertTrue(NS.GetSetting("bar.custom") == custom and NS.GetSetting("bar.order") == order
        and NS.GetSetting("bar.catOf") == catOf, "bar.custom, bar.order and bar.catOf untouched")
    local said = 0
    for _, l in ipairs(lines) do if l == L["Categories change out of combat."] then said = said + 1 end end
    assertEqual(said, 2, "each refused act says so")
end)

test("mats bar: Mats bar settings follows combat while its menu is open", function()
    -- red under: a disabled flag read once when the menu opens, so it stays dimmed after combat
    local B = bags(HELD)
    local NS = B.NS
    local menus = spyMenu(NS)
    B.m.inCombat = true
    NS.MatsBar.Icons()[1]:__fire("OnClick", "RightButton")
    local settings = row(menus[#menus].rows, "settings")
    assertTrue(isOn(settings, "disabled"), "disabled in combat")
    B.m.inCombat = false
    assertFalse(isOn(settings, "disabled"), "and enabled once combat ends, the menu still open")
end)

test("mats bar page: no note sits flush on the control under it, on any tab (LibKa0s#127)", function()
    -- red under: the Order tab's note drawn with a bare TextRow over the drag list's holder (0 px
    -- between them; OptionsWidgets 47's gapBelow gives the row gap)
    local B = bags(HELD)
    local NS, L = B.NS, B.NS.L
    -- The Items tab's three empty-list lines are LibKa0s-Options-1.0's own O.IdList `emptyText`, drawn
    -- inside the library maker over its add row: not a host TextRow, so not the host's gap to give
    -- (recorded in docs/revendor/2026-12-08-v1.129.0/03_DECISIONS.md).
    local libraryOwned = {
        [L["No mats are on Always show."]] = true,
        [L["No mats are hidden. Alt+click a mat on the bar to hide it."]] = true,
        [L["No mats are moved to another category."]] = true,
    }
    for _, tab in ipairs({ L["General"], L["Layout"], L["Look"], L["Items"], L["Order"] }) do
        E.renderTab(B, tab)
        local scroll = NS.Helpers.__panelFor("bar").scroll
        assertTrue(scroll ~= nil, tab .. ": the page's scroll")
        -- the spacer record of this suite's own library copy (B.m), not the shared run's
        local flush = T.flushNotes(scroll, libraryOwned, B.m.LibStub("LibKa0s-Options-1.0").__isSpacer)
        local texts = {}
        for _, f in ipairs(flush) do texts[#texts + 1] = tostring(f.text) .. " -> " .. tostring(f.next) end
        assertEqual(#flush, 0, tab .. ": a note sits flush: " .. table.concat(texts, " | "))
    end
end)

test("mats bar page: Defaults confirms first, names the curated lists, and refuses in combat (options-ui-§13)", function()
    -- red under: a Defaults that wipes Always show, Never show, the category moves, My categories and
    -- the category order on the click (options-ui-§13, v2.129.0: a page Defaults reaching player-curated
    -- data MUST confirm), a popup without the house pair, or a press or accept that writes in combat
    -- (O.RefuseInCombat, options-ui-§2)
    local B = bags(HELD)
    local NS, MI, L, m = B.NS, B.NS.MatsBarItems, B.NS.L, B.m
    E.renderTab(B, L["General"])
    local ctx = NS.Helpers.__panelFor("bar")
    MI.SetCategory(HERB_B, "Cloth")
    local popups = #m.__popups
    -- the press parks the popup and writes nothing
    ctx.panel.defaultsOnClick()
    assertEqual(#m.__popups, popups + 1, "the press shows one popup")
    assertEqual(m.__popups[#m.__popups], "TRADECRAFT_RESET_MATSBAR_PAGE", "the Mats bar page's own")
    assertEqual(NS.GetSetting("bar.catOf")[HERB_B], "Cloth", "nothing reset on the press")
    local d = m.StaticPopupDialogs.TRADECRAFT_RESET_MATSBAR_PAGE
    assertTrue(d ~= nil, "the dialog is declared")
    assertEqual(d.button1, m.YES, "Yes")
    assertEqual(d.button2, m.NO, "No")
    assertEqual(d.timeout, 0, "no timeout")
    assertTrue(d.whileDead == true and d.hideOnEscape == true, "whileDead and hideOnEscape")
    for _, name in ipairs({ "Mats bar", "Always show", "Never show", "My categories", "category order" }) do
        assertTrue(d.text:find(name, 1, true) ~= nil, "the popup names " .. name)
    end
    -- an accept under the combat lock writes nothing
    m.inCombat = true
    m.__fireEvent("PLAYER_REGEN_DISABLED")
    d.OnAccept(nil, ctx)
    assertEqual(NS.GetSetting("bar.catOf")[HERB_B], "Cloth", "an accept in combat resets nothing")
    -- nor does a press in combat show the popup
    popups = #m.__popups
    ctx.panel.defaultsOnClick()
    assertEqual(#m.__popups, popups, "a press in combat shows no popup")
    m.inCombat = false
    m.__fireEvent("PLAYER_REGEN_ENABLED")
    -- the accept out of combat resets the page, curated lists with it
    d.OnAccept(nil, ctx)
    assertEqual(NS.GetSetting("bar.catOf")[HERB_B], nil, "the category move is gone")
    assertEqual(MI.CategoryOf(HERB_B), "Herb", "and the mat is back in its own category")
end)

-- ── the account-wide bar's settings (MA-02) ─────────────────────────────────────────────────

local function keysOf(list)
    local out = {}
    for i, e in ipairs(list) do out[i] = e.key end
    return table.concat(out, ",")
end

test("mats bar: Locations lists the stored order with each tick, and repairs an old or partial list", function()
    -- red under: a Locations that ignores bar.whereOrder, loses a tick, keeps an unknown key, or drops a
    -- location an older or hand-edited list lacks
    local B = bags(HELD)
    local NS, MB = B.NS, B.NS.MatsBar
    local LOC = NS.Constants.LOCATIONS
    assertEqual(keysOf(MB.Locations()), table.concat(LOC, ","), "the default order")
    for _, e in ipairs(MB.Locations()) do assertTrue(e.on == true, e.key .. " ticked by default") end
    local order = { "altMail", "bags", "bank", "mail", "auctions", "altBags", "altBank", "altAuctions" }
    assertTrue(NS.SetByPath("bar.whereOrder", order), "a new order stored through the seam")
    assertTrue(NS.SetByPath("bar.where.bank", false), "Bank unticked through the seam")
    local list = MB.Locations()
    assertEqual(keysOf(list), table.concat(order, ","), "the stored order")
    assertTrue(list[3].key == "bank" and list[3].on == false, "Bank reads unticked")
    assertTrue(list[1].on == true, "the others stay ticked")
    -- an older or hand-edited SavedVariables list, read past the seam's check
    NS.db.profile.bar.whereOrder = { "mail", "guild", "bags", "mail" }
    assertEqual(keysOf(MB.Locations()), "mail,bags,bank,auctions,altBags,altBank,altMail,altAuctions",
        "unknown and repeated keys dropped, missing ones appended in the default order")
    NS.db.profile.bar.whereOrder = "junk"
    assertEqual(keysOf(MB.Locations()), table.concat(LOC, ","), "a non-list reads as the default order")
end)

test("mats bar: AccountActive needs the switch on and a source that can enumerate", function()
    -- red under: an AccountActive that ignores bar.account, or answers true with no data source
    local B = bags(HELD)
    local NS, MB = B.NS, B.NS.MatsBar
    assertTrue(NS.Holdings:AccountItems() == nil, "the fixture has neither Loot History nor Syndicator")
    assertFalse(MB.AccountActive(), "no source: inactive, though the switch is on")
    local saved = NS.Holdings.AccountItems
    NS.Holdings.AccountItems = function() return {} end
    assertTrue(MB.AccountActive(), "a source and the switch on: active")
    assertTrue(NS.SetByPath("bar.account", false), "the switch off through the seam")
    assertFalse(MB.AccountActive(), "the switch off: inactive, though a source answers")
    NS.Holdings.AccountItems = saved
end)

-- ── the Locations list on the Items tab (MA-05) ─────────────────────────────────────────────

-- The Locations list's rows top to bottom: the box labels, and "1" a ticked row's, "0" an unticked one's.
local function locationLabels(NS)
    local out = {}
    for i, r in ipairs(NS.Helpers.__panelFor("bar").tcLocationOrder.rows) do
        if r:IsShown() then out[i] = r.check.labelText end
    end
    return table.concat(out, ",")
end

local function locationTicks(NS)
    local out = {}
    for i, r in ipairs(NS.Helpers.__panelFor("bar").tcLocationOrder.rows) do
        if r:IsShown() then out[i] = r.check:GetValue() and "1" or "0" end
    end
    return table.concat(out)
end

-- A bags fixture whose account source answers (MA-01's read stubbed: AccountActive is the switch).
local function accountBags()
    local B = bags(HELD)
    B.NS.Holdings.AccountItems = function() return {} end
    return B
end

local DEFAULT_LABELS = "Bags,Bank,Mail,Auctions,Alts' bags,Alts' banks,Alts' mail,Alts' auctions"

test("locations list: Moved is pure, and moves one entry", function()
    -- red under: a Moved that edits the stored order in place, or loses an entry on a bad index
    local B = bags(HELD)
    local LL = B.NS.Settings.LocationList
    local order = { "bags", "bank", "mail" }
    assertEqual(table.concat(LL.Moved(order, 1, 3), ","), "bank,mail,bags")
    assertEqual(table.concat(LL.Moved(order, 3, 1), ","), "mail,bags,bank")
    assertEqual(table.concat(order, ","), "bags,bank,mail", "the order handed in is not changed")
    assertEqual(table.concat(LL.Moved(order, 9, 1), ","), "bags,bank,mail", "an index past the list moves nothing")
    assertEqual(table.concat(LL.Moved(order, 2, 99), ","), "bags,mail,bank", "a target past the end clamps")
end)

test("locations list: the Items tab leads with Locations: the switch, the help, then the list in the stored order", function()
    -- red under: no Locations section, the switch left undrawn, the help missing, or rows drawn in
    -- the default order whatever bar.whereOrder holds
    local B = accountBags()
    local NS, L = B.NS, B.NS.L
    local view = E.renderTab(B, L["Items"])
    local heads = {}
    for _, w in ipairs(view.made) do if w.type == "Heading" then heads[#heads + 1] = w.text end end
    assertEqual(heads[1], L["Locations"], "Locations is the tab's first section: " .. table.concat(heads, ","))
    assertTrue(view.labeled(L["Count the whole account"]) ~= nil, "the switch is drawn")
    assertTrue(view.has(L["Tick a location to count the mats it holds. Drag a location by its handle to set the priority: each mat shows by the highest location that holds it. Mail and auctions count as of each character's last visit."]),
        "the help line")
    assertEqual(locationLabels(NS), DEFAULT_LABELS, "the default order")
    assertEqual(locationTicks(NS), "11111111", "every location ticked")
    NS.SetByPath("bar.whereOrder", { "altMail", "bags", "bank", "mail", "auctions", "altBags", "altBank", "altAuctions" })
    E.renderTab(B, L["Items"])
    assertEqual(locationLabels(NS), "Alts' mail,Bags,Bank,Mail,Auctions,Alts' bags,Alts' banks,Alts' auctions",
        "the drawn labels follow the stored order")
end)

test("locations list: a move stores the whole order, a box stores its own location's tick", function()
    -- red under: a move that stores one key, a box that writes the row's place instead of its
    -- location, or a list rebuilt (rows made again) on each render
    local B = accountBags()
    local NS, L = B.NS, B.NS.L
    local LL, spec = NS.Settings.LocationList, NS.Settings.MatsBarItems.LocationSpec
    E.renderTab(B, L["Items"])
    local ctx = NS.Helpers.__panelFor("bar")
    local list = ctx.tcLocationList
    assertTrue(list ~= nil and type(list.Stats) == "function", "the library's pooled ReorderPool")
    local built = list:Stats().built
    assertTrue(LL.Move(spec, 1, 3), "Bags moved under Mail")
    assertEqual(table.concat(NS.GetSetting("bar.whereOrder"), ","),
        "bank,mail,bags,auctions,altBags,altBank,altMail,altAuctions", "the whole order stored")
    E.renderTab(B, L["Items"])
    assertEqual(locationLabels(NS), "Bank,Mail,Bags,Auctions,Alts' bags,Alts' banks,Alts' mail,Alts' auctions")
    assertTrue(ctx.tcLocationList == list, "the same list across renders")
    assertEqual(list:Stats().built, built, "a render makes no row")
    -- untick the second row, Mail: its own switch, and the tick follows Mail through a move
    ctx.tcLocationOrder.rows[2].check:__fire("OnValueChanged", false)
    assertEqual(NS.GetSetting("bar.where.mail"), false, "bar.where.mail written")
    assertEqual(locationTicks(NS), "10111111")
    assertTrue(LL.Toggle(spec, "altBank", false), "Toggle stores a location's tick")
    assertEqual(NS.GetSetting("bar.where.altBank"), false)
    assertTrue(LL.Move(spec, 2, 8), "Mail to the end")
    E.renderTab(B, L["Items"])
    assertEqual(locationTicks(NS), "11110110", "the tick is the location's, not the row's")
    -- a write from elsewhere (/tc set, a profile switch) reaches the boxes through the refresher
    NS.SetByPath("bar.where.bank", false)
    NS.Helpers.RefreshPanel(ctx)
    assertEqual(locationTicks(NS), "01110110")
end)

test("locations list: in combat a move and a box write nothing", function()
    -- red under: a drop or a tick stored under the combat lock (options-ui-§2)
    local B = accountBags()
    local NS, L = B.NS, B.NS.L
    local LL, spec = NS.Settings.LocationList, NS.Settings.MatsBarItems.LocationSpec
    E.renderTab(B, L["Items"])
    local ctx = NS.Helpers.__panelFor("bar")
    local order = NS.GetSetting("bar.whereOrder")
    B.m.inCombat = true
    B.m.__fireEvent("PLAYER_REGEN_DISABLED")
    printed(NS, function()
        assertFalse(LL.Move(spec, 1, 3), "the move is refused")
        assertFalse(LL.Toggle(spec, "bank", false), "the tick is refused")
        ctx.tcLocationOrder.rows[1].check:__fire("OnValueChanged", false)
    end)
    B.m.inCombat = false
    B.m.__fireEvent("PLAYER_REGEN_ENABLED")
    assertTrue(NS.GetSetting("bar.whereOrder") == order, "bar.whereOrder untouched")
    assertEqual(NS.GetSetting("bar.where.bank"), true, "bar.where.bank untouched")
    assertEqual(NS.GetSetting("bar.where.bags"), true, "bar.where.bags untouched")
    assertEqual(locationTicks(NS), "11111111", "the box goes back to the stored value")
end)

test("locations list: rows dim while the account count is inactive, and the tooltip says why", function()
    -- red under: live boxes with no source or with Count the whole account off, or a dimmed row whose
    -- tooltip does not say what it needs
    local B = bags(HELD)
    local NS, L = B.NS, B.NS.L
    E.renderTab(B, L["Items"])
    local rows = NS.Helpers.__panelFor("bar").tcLocationOrder.rows
    assertTrue(rows[1].check.disabled == true, "dimmed with no source")
    rows[1].check:__fire("OnEnter")
    assertTrue(B.tipHas(L["Bags"]), "the location's label heads the tooltip")
    local body = B.m.GameTooltip.lines[#B.m.GameTooltip.lines]
    assertTrue(body:find(L["This character's bags."], 1, true) ~= nil, "the hint: " .. tostring(body))
    assertTrue(body:find(L["Needs Count the whole account, and Loot History or Syndicator."], 1, true) ~= nil,
        "and why it is dimmed: " .. tostring(body))
    NS.Holdings.AccountItems = function() return {} end
    E.renderTab(B, L["Items"])
    assertFalse(rows[1].check.disabled == true, "live with a source and the switch on")
    rows[3].check:__fire("OnEnter")
    body = B.m.GameTooltip.lines[#B.m.GameTooltip.lines]
    assertEqual(body, L["This character's mail, as of the last mailbox visit."], "Mail's hint, no tail while live")
    rows[4].check:__fire("OnEnter")
    body = B.m.GameTooltip.lines[#B.m.GameTooltip.lines]
    assertEqual(body, L["This character's auctions, as of the last auction house visit."], "Auctions' hint")
    -- the switch drawn above the list dims it at once (the page's refreshers)
    local view = E.renderTab(B, L["Items"])
    view.labeled(L["Count the whole account"]):__fire("OnValueChanged", false)
    assertEqual(NS.GetSetting("bar.account"), false, "the switch wrote bar.account")
    NS.Helpers.RefreshPanel(NS.Helpers.__panelFor("bar"))
    assertTrue(rows[1].check.disabled == true, "dimmed with the switch off")
    -- and with the bar off, as every editor on the tab is
    NS.SetByPath("bar.account", true)
    NS.SetByPath("bar.enabled", false)
    E.renderTab(B, L["Items"])
    assertTrue(rows[1].check.disabled == true, "dimmed with the bar off")
end)

test("locations list: the page's Park parks the list's host with the Order tab's", function()
    -- red under: a Park that leaves the Locations host on its placeholder, or rebuilds the list
    local B = accountBags()
    local NS, L = B.NS, B.NS.L
    E.renderTab(B, L["Items"])
    local ctx = NS.Helpers.__panelFor("bar")
    local host, list = ctx.tcLocationOrder.host, ctx.tcLocationList
    assertTrue(host:IsShown(), "hosted on the Items tab")
    NS.Settings.MatsBarPage.Park(ctx)
    assertFalse(list:IsDragging(), "no drag survives the park")
    assertFalse(host:IsShown(), "hidden")
    assertTrue(host:GetParent() == ctx.panel, "parked on the panel")
    E.renderTab(B, L["Items"])
    assertTrue(host:IsShown(), "re-hosted on the next render")
    assertTrue(ctx.tcLocationList == list and ctx.tcLocationOrder.host == host, "built once")
end)
