-- tests/test_keybinds.lua — the Show window key binding (launcher-§6).
local T = _G.TC_TEST
local NS, M = T.NS, T.mocks
local test, assertEqual, assertTrue = T.test, T.assertEqual, T.assertTrue

test("keybinds: Bindings.xml is one CLICK line in this addon's category, no header, no default", function()
    local list = T.assertBindingsXml("Bindings.xml", {
        category = "BINDING_HEADER_TRADECRAFT",
        commands = NS.BINDINGS,
        brand    = NS.Constants.BRAND,
        env      = M,
    })
    assertEqual(#list, 1)
    assertEqual(NS.BINDINGS[1].command, "CLICK TradeCraftToggleTree:LeftButton", "Show window is the one row")
end)

test("keybinds: the binding keeps TradeCraftToggleTree and reads Toggle Recipe tree", function()
    -- red under: the binding label still naming the v0.1.0 "Mats tree", or a renamed button (the name
    -- is permanent; the plan's M1)
    assertEqual(NS.BINDINGS[1].command, "CLICK TradeCraftToggleTree:LeftButton")
    assertEqual(_G["BINDING_NAME_CLICK TradeCraftToggleTree:LeftButton"], NS.L["Toggle Recipe tree"])
    assertEqual(NS.L["Toggle Recipe tree"], "Toggle Recipe tree")
    assertEqual(_G.BINDING_HEADER_TRADECRAFT, "Ka0s TradeCraft", "the category keeps the full brand (owner ruling 6)")
end)

test("keybinds: the bound button is plain and runs the window's one toggle handler", function()
    NS.TreeWindow.Hide()
    local button = NS.TreeWindow.__toggleButton
    assertTrue(button ~= nil, "the binding button exists by its permanent name")
    assertEqual(button.__name, "TradeCraftToggleTree", "the permanent name")
    assertEqual(button.__template, nil, "a plain button, no secure template")
    button:GetScript("OnClick")(button, "LeftButton")
    assertTrue(NS.TreeWindow.IsShown(), "one press shows the window")
    button:GetScript("OnClick")(button, "LeftButton")
    assertTrue(not NS.TreeWindow.IsShown(), "a second press hides it")
end)

test("keybinds: a press while stood down refuses on the toggle verb's line", function()
    NS.TreeWindow.Hide()
    NS.SetByPath("enabled", false)
    M.__resetPrinted()
    local button = NS.TreeWindow.__toggleButton
    button:GetScript("OnClick")(button, "LeftButton")
    local printed = M.__printed()
    NS.SetByPath("enabled", true)
    assertTrue(not NS.TreeWindow.IsShown(), "the press showed the window while stood down")
    assertEqual(#printed, 1, "the press refuses on one line")
    assertTrue(printed[1]:find(NS.Slash:DisabledLine(), 1, true) ~= nil, printed[1])
end)

test("keybinds: the General page ends with the Keybindings tab over NS.BINDINGS (options-ui-§20)", function()
    local rows = NS.Helpers.KeybindRows and NS.Helpers.KeybindRows({ bindings = NS.BINDINGS })
    assertTrue(rows ~= nil, "the library draws the tab's rows from NS.BINDINGS")
end)
