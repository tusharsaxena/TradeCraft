-- tests/test_bus.lua — the message catalog (architecture-§4).
local T = _G.TC_TEST
local NS = T.NS
local test, assertEqual, assertTrue = T.test, T.assertEqual, T.assertTrue

test("bus: the message is declared once, PascalCase on the wire", function()
    assertEqual(NS.MSG.TEST_MODE_CHANGED, "Ka0s_TradeCraft_TestModeChanged")
end)

test("bus: the catalog is strict, so a misspelled constant raises instead of going silent", function()
    local ok = pcall(function() return NS.MSG.TEST_MODE_CHANGD end)
    assertTrue(not ok, "NS.MSG.TEST_MODE_CHANGD answered instead of raising")
end)

test("bus: a subscriber on its own target receives a published message", function()
    local target = NS.NewBusTarget()
    local got
    target:RegisterMessage(NS.MSG.TEST_MODE_CHANGED, function(_, on) got = on end)
    NS.bus:SendMessage(NS.MSG.TEST_MODE_CHANGED, true)
    assertEqual(got, true)
    target:UnregisterAllMessages()
end)

test("bus: the data core's six messages are declared, PascalCase on the wire (the plan's M2)", function()
    -- red under: a message left out of the catalog, or a wire name off the Ka0s_TradeCraft_ prefix
    local want = {
        BAGS_CHANGED    = "Ka0s_TradeCraft_BagsChanged",
        KNOWN_CHANGED   = "Ka0s_TradeCraft_KnownChanged",
        RECIPE_SELECTED = "Ka0s_TradeCraft_RecipeSelected",
        TRACK_CHANGED   = "Ka0s_TradeCraft_TrackChanged",
        SHOP_CHANGED    = "Ka0s_TradeCraft_ShopChanged",
        FDB_LOADED      = "Ka0s_TradeCraft_ForeverDBLoaded",
    }
    for name, wire in pairs(want) do
        assertEqual(NS.Bus[name], wire, name)
    end
end)

test("bus: the reagent badges' two buttons send TREE_TOGGLE and SHOP_ADD (the plan's M4)", function()
    -- red under: a message left out of the catalog, or a wire name off the Ka0s_TradeCraft_ prefix
    assertEqual(NS.Bus.TREE_TOGGLE, "Ka0s_TradeCraft_TreeToggle")
    assertEqual(NS.Bus.SHOP_ADD, "Ka0s_TradeCraft_ShopAdd")
end)
