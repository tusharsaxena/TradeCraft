-- tests/test_mats_bar.lua — the mats bar's scaffold (modules/MatsBar.lua): the switch and its verb,
-- the Master controls' visibility, scale, opacity and lock, the empty model, and the reset position.
local T = _G.TC_TEST
local test, assertEqual, assertTrue, assertFalse = T.test, T.assertEqual, T.assertTrue, T.assertFalse

test("mats bar: the model is empty outside test mode, so a locked bar hides", function()
    local NS = T.enableAddon()
    assertEqual(#NS.MatsBar.Model(), 0)
    assertFalse(NS.MatsBar.IsShown())
end)

test("mats bar: unlocked, it stays on screen to be placed, its drag strip shown", function()
    local NS = T.enableAddon()
    NS.SetByPath("locked", false)
    assertTrue(NS.MatsBar.IsShown())
    local h = NS.MatsBar.Frame().handle
    assertTrue(h == nil or h:IsShown(), "the drag strip shows")
    NS.SetByPath("locked", true)
    assertFalse(NS.MatsBar.IsShown())
end)

test("mats bar: `/tc bar` flips bar.enabled through the seam", function()
    local NS = T.enableAddon()
    NS.Slash:OnSlash("bar")
    assertEqual(NS.GetSetting("bar.enabled"), false)
    NS.Slash:OnSlash("bar")
    assertEqual(NS.GetSetting("bar.enabled"), true)
end)

test("mats bar: visibility follows combat", function()
    local NS, _, m = T.enableAddon()
    NS.SetByPath("locked", false)
    NS.SetByPath("visibility", "inCombat")
    assertFalse(NS.MatsBar.IsShown(), "out of combat")
    m.inCombat = true
    NS.addon:OnMatsBarCombat()
    assertTrue(NS.MatsBar.IsShown(), "in combat")
    NS.SetByPath("visibility", "never")
    assertFalse(NS.MatsBar.IsShown(), "never")
end)

test("mats bar: scale and opacity from the Master controls", function()
    local NS = T.enableAddon()
    NS.SetByPath("locked", false)
    local f = NS.MatsBar.Frame()
    local scale, alpha
    f.SetScale = function(_, v) scale = v end
    f.SetAlpha = function(_, v) alpha = v end
    NS.SetByPath("scale", 1.5)
    NS.SetByPath("alpha", 0.5)
    assertEqual(scale, 1.5)
    assertEqual(alpha, 0.5)
end)

test("mats bar: reset position forgets the drop point", function()
    local NS = T.enableAddon()
    NS.SetByPath("locked", false)
    NS.db.profile.bar.point = { "TOPLEFT", "TOPLEFT", 10, -10 }
    NS.MatsBar.ResetPosition()
    assertEqual(NS.db.profile.bar.point, nil)
end)

test("mats bar: SetLayout writes bar.layout and refuses a bad value", function()
    local NS = T.enableAddon()
    assertTrue(NS.MatsBar.SetLayout("grid"))
    assertEqual(NS.GetSetting("bar.layout"), "grid")
    assertFalse(NS.MatsBar.SetLayout("ring"))
end)
