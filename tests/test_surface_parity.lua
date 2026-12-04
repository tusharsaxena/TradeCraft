-- tests/test_surface_parity.lua — every degradation stub carries the live surface the addon reaches
-- (testing-§8), checked against a REAL library-absent load, never a hand-stub.
local T = _G.TC_TEST
local NS = T.NS
local test, assertTrue = T.test, T.assertTrue
local loadDegraded = dofile("tests/degraded_env.lua")

test("parity: the Core stub publishes every NS member core/CoreSetup.lua publishes live", function()
    local f = assert(io.open("core/CoreSetup.lua", "rb"))
    local src = f:read("*a")
    f:close()
    local live, n = {}, 0
    for name in src:gmatch("\nNS%.([A-Za-z_]+)%s*=") do
        if NS[name] ~= nil and live[name] == nil then live[name] = NS[name]; n = n + 1 end
    end
    assertTrue(n >= 8, "the derivation found only " .. n .. " publications")
    T.assertSurfaceParity(live, loadDegraded(), "Core stub")
end)

test("parity: the DebugLog stub carries the whole live surface", function()
    T.assertSurfaceParity(loadDegraded().DebugLog, "LibKa0s-DebugLog-1.0",
        { "FormatPlain", "FormatColored", "CopyText", "Text", "_frameForTest", "_toggleClickForTest" })
end)

test("parity: the Options stub carries every helper the degraded build can reach", function()
    T.assertSurfaceParity(loadDegraded().Helpers, "LibKa0s-Options-1.0", {
        -- Layout constants and members only the live renderer reaches, never a page file.
        "ROW_VSPACER", "SECTION_HEADING_H", "BUTTON_PAIR_REL", "PADDING_X", "CHROME_GAP", "TAB_H",
        "BANNER_H", "CreateOptionsPanel", "OpenOptionsPanel", "RegisterOptionsPage",
        "BuildLandingPage", "TextRow", "AceGUI", "RefreshPanel", "Drawer", "CLASS_COLOR_NOTE",
        "FONT_FLAGS", "FONT_FLAGS_SORT", "VISIBILITY_SORT", "VISIBILITY_VALUES", "PageBanner",
        "SubTabStrip", "MASTER_GROUP",
        -- Options 39 (LibKa0s v1.124.0): the icon chooser row and its shared lease; no page file reaches them.
        "IconChooser", "IconChooserLease", "IconChooserStandDown", "IconChooserStandUp",
        "IconChooserIsStoodDown",
    })
end)

test("parity: the Slash stub carries every dispatcher member the addon calls", function()
    T.assertSurfaceParity(loadDegraded().Slash, "LibKa0s-Slash-1.0")
end)

test("parity: the Launcher stub carries the whole live surface", function()
    T.assertSurfaceParity(loadDegraded().Launcher, "LibKa0s-Launcher-1.0")
end)

test("parity: the Lifecycle stub carries the whole live surface", function()
    T.assertSurfaceParity(loadDegraded().Lifecycle, "LibKa0s-Lifecycle-1.0")
end)

test("parity: the Bus stub carries the library's whole surface", function()
    T.assertSurfaceParity(loadDegraded().__busLib, "LibKa0s-Bus-1.0")
end)

test("parity: the Schema stub carries the library's lib-level surface, and its instance a live one's", function()
    local NS2 = loadDegraded()
    T.assertSurfaceParity(NS2.__schemaLib, "LibKa0s-Schema-1.0", { "STRINGS" })
    T.assertSurfaceParity(NS.SchemaRuntime, NS2.SchemaRuntime, "schema instance vs host stub")
end)

test("parity: the Perf and Widgets stubs carry every member the addon reaches", function()
    local NS2 = loadDegraded()
    local reached = {
        Perf    = { "on", "suspended", "Note", "OnCommand" },
        Widgets = { "TestStrip", "HeaderButtons", "HEADER", "DragHandle", "Footer", "FOOTER", "ContextMenu", "CloseMenu",
                    "Bar", "BarStyle" },
    }
    local problems = {}
    for seam, keys in pairs(reached) do
        for _, k in ipairs(keys) do
            if NS[seam][k] == nil then problems[#problems + 1] = seam .. "." .. k .. " missing live" end
            if NS2[seam][k] == nil then problems[#problems + 1] = seam .. "." .. k .. " missing degraded" end
        end
    end
    assertTrue(#problems == 0, table.concat(problems, "; "))
end)

test("parity: the ForeverDB stub carries the library's whole surface (review F-002)", function()
    T.assertSurfaceParity(loadDegraded().ForeverDB, "LibKa0s-ForeverDB-1.0")
end)

test("parity: the Recipes stub carries the library's whole surface, with its empty answers", function()
    -- red under: a member missing from core/RecipesSetup.lua's stand-in, or an answer that differs
    -- from the library's own empty form (Build nil, Count 0, Get and GatherNode nil, empty lists)
    local R = loadDegraded().Recipes
    T.assertSurfaceParity(R, "LibKa0s-Recipes-1.0")
    assertTrue(R.Build() == nil and R.Count() == 0, "Build nil, Count 0")
    assertTrue(R.Get(1) == nil and R.GatherNode("x") == nil, "Get and GatherNode nil")
    assertTrue(#R.ByReagent(1) == 0 and #R.ByMade(1) == 0, "empty lists")
    assertTrue(not pcall(function() R.ByMade(1)[1] = 2 end), "the empty list is read-only, as the library's is")
end)

test("parity: the ForeverDB stub answers the data core's members as the library's Degradation section does", function()
    local F = loadDegraded().ForeverDB
    assertTrue(F.ItemSources(1) == nil, "ItemSources nil")
    assertTrue(F.FullStatus() == "missing", "FullStatus missing")
    local ok, why = F.LoadFull()
    assertTrue(ok == false and why == "missing", "LoadFull false, missing")
    assertTrue(F.Spots("npc", 1) == nil, "Spots nil")
end)

test("parity: the degraded load completes: options, slash, launcher, the window and the bar answer", function()
    local NS2 = loadDegraded()
    NS2.addon:OnInitialize()
    NS2.addon:OnEnable()
    NS2.Slash:OnSlash("help")
    NS2.Slash:OnSlash("diagnostics")
    NS2.RecipeTree.Toggle()
    assertTrue(NS2.RecipeTree.IsShown(), "the window still opens without LibKa0s")
    NS2.RecipeTree.ShowRecipe(990001)
    NS2.ToggleTestMode()
    assertTrue(NS2.MatsBar.IsShown(), "the bar still shows its sample without LibKa0s")
    local rows = NS2.RecipeTree.View():Rows()
    assertTrue(#rows >= 1, "the window still shows the sample rows without LibKa0s")
    rows[1].select:__fire("OnEnter")
    rows[1].select:__fire("OnLeave")
    NS2.ToggleTestMode()
    -- the Mats tree (v0.2.0's M4): a right-click opens no menu (the stub answers nil) and never
    -- errors; the swap and the history answer without the library
    assertTrue(NS2.MatsTree.ShowItem(990203), "the Mats tree still opens without LibKa0s")
    local mrows = NS2.MatsTree.View():Rows()
    assertTrue(#mrows >= 1, "its root row")
    mrows[1].select:__fire("OnClick", "RightButton")
    mrows[1].select:__fire("OnClick", "LeftButton")
    NS2.TreeNav.Swap(NS2.MatsTree.View(), "mats")
    NS2.TreeNav.Swap(NS2.RecipeTree.View(), "recipe")
    assertTrue(NS2.MatsTree.Back() == false, "nothing behind")
    -- the recipe card (v0.2.0's M5): a recipe row selected paints its card, with no bar
    NS2.RecipeTree.ShowRecipe(990001)
    local view = NS2.RecipeTree.View()
    view:Rows()[1].select:__fire("OnClick")
    assertTrue(#NS2.TreeCard.Lines(view) >= 1, "the card paints without LibKa0s")
    assertTrue(NS2.TreeCard.Bar(view) == nil, "with no bar")
    -- the shopping list on the chrome (v0.2.0's M6): it opens, with its title and its close alone
    NS2.ShoppingWindow.Show({})
    assertTrue(NS2.ShoppingWindow.IsShown(), "the shopping list still opens without LibKa0s")
    assertTrue(NS2.ShoppingWindow.Chrome().title:GetText() == "TradeCraft - Shopping List", "titled")
    NS2.ShoppingWindow.Hide()
end)
