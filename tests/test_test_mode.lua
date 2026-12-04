-- tests/test_test_mode.lua — test mode (preview-mode; modules/TestMode.lua, core/TradeCraft.lua):
-- session-only, on until turned off, refused in combat, ended by combat. On, the Mats tree window
-- opens on its sample recipe under its test strip and the mats bar shows its sample mats under its
-- own; off, the window goes back to how the player left it. Nothing is stored.
local T = _G.TC_TEST
local test, assertEqual, assertTrue, assertFalse = T.test, T.assertEqual, T.assertTrue, T.assertFalse

test("test mode: on opens the tree window and the bar on the samples, each with its strip", function()
    local NS = T.enableAddon()
    assertTrue(NS.ToggleTestMode(), "on")
    local W, B = NS.TreeWindow.Frame(), NS.MatsBar.Frame()
    assertTrue(NS.TreeWindow.IsShown(), "the window opened")
    assertTrue(W.strip == nil or W.strip:IsShown(), "the window's strip shows")
    local first = NS.TreeWindow.View():Rows()[1]
    assertTrue(first and first.name:GetText():find("Heavy Linen Bandage", 1, true) ~= nil, "the sample recipe")
    assertTrue(#NS.TreeWindow.View():Rows() > 1, "and its reagents under it")
    assertTrue(NS.MatsBar.IsShown(), "the bar shows")
    assertTrue(B.strip == nil or B.strip:IsShown(), "the bar's strip shows")
    assertEqual(#NS.MatsBar.Icons(), #NS.TestMode.BarModel(), "one icon per sample category")
end)

test("test mode: off takes down the window it opened and leaves one the player opened", function()
    local NS = T.enableAddon()
    NS.ToggleTestMode()
    assertFalse(NS.ToggleTestMode(), "off")
    assertFalse(NS.TreeWindow.IsShown(), "the window test mode opened is down")
    NS.TreeWindow.Show()
    NS.ToggleTestMode()
    NS.ToggleTestMode()
    assertTrue(NS.TreeWindow.IsShown(), "the player's window stays")
end)

test("test mode: refused in combat, and combat ends it", function()
    local NS, _, m = T.enableAddon()
    m.inCombat = true
    assertFalse(NS.ToggleTestMode(), "refused in combat")
    assertFalse(NS.IsTestMode())
    m.inCombat = false
    NS.ToggleTestMode()
    m.inCombat = true
    NS.addon:OnEnterCombat()
    assertFalse(NS.IsTestMode(), "combat ended it")
    assertFalse(NS.TreeWindow.IsShown(), "and took the window it opened down")
end)

test("test mode: the bar sample is real ids with invented counts, its totals and tops worked out", function()
    local NS = T.newAddon()
    for _, cat in ipairs(NS.TestMode.BarModel()) do
        local sum, best = 0, 0
        for _, it in ipairs(cat.items) do
            sum = sum + it.n
            if it.n > best then best = it.n end
        end
        assertEqual(cat.total, sum, cat.key .. " total")
        assertEqual(cat.top.n, best, cat.key .. " top")
    end
end)

test("test mode: nothing is stored", function()
    local NS = T.enableAddon()
    NS.ToggleTestMode()
    assertEqual(NS.db.profile.testMode, nil)
    assertEqual(NS.db.global.testMode, nil)
end)
