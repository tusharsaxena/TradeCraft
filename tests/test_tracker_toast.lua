-- tests/test_tracker_toast.lua — the tracker's Ready to craft card (modules/TrackerToast.lua, owner
-- feedback 2026-12-18, the mockup's variant A): what the card says, its click into the Professions
-- window, and its hover. Built on the data core's fixture (tests/datacore_env.lua). Every id is
-- invented (990000+).
local T = _G.TC_TEST
local test, assertEqual, assertTrue, assertFalse = T.test, T.assertEqual, T.assertTrue, T.assertFalse
local Core = dofile("tests/datacore_env.lua")
local MR = dofile("tests/_kit/mock_recipes.lua")

local KIT, MADE = 990950, 990960

local function setup(opts)
    opts = opts or {}
    local recipes = MR.fixture()
    recipes[KIT] = { skillLine = 165, made = MADE, madeMin = 1, madeMax = 1, name = "Fixture Leggings",
        reagents = { [990001] = 2 } }
    local c = Core.new(T, { recipes = recipes, mock = function(m)
        m.C_Item = m.C_Item or {}
        m.C_Item.GetItemNameByID = function(id) return "Fixture " .. tostring(id) end
        m.C_Item.GetItemIconByID = function() return 134584 end
        m.C_Item.GetItemQualityByID = function() return 2 end
        m.C_Item.GetItemQualityColor = function() return 0.12, 1, 0 end
        m.C_TradeSkillUI = m.C_TradeSkillUI or {}
        m.C_TradeSkillUI.GetProfessionInfoByRecipeID = function()
            return { professionName = "Leatherworking", skillLevel = opts.skill or 262 }
        end
    end })
    local NS = c.NS
    c.th = opts.th or { orange = 240, yellow = 270, green = 285, gray = 300 }
    NS.Compat.RecipeSkillThresholds = function() return c.th end
    if opts.noSkill then NS.Compat.ProfessionSkill = function() return nil end end
    function c.done() c.fake.restore() end
    return c
end

test("tracker toast: the card reads icon, quality name ×N, profession and skill, difficulty, chance and the click hint", function()
    -- red under: today's one line (no icon, no profession, no difficulty), or a hint with no profession
    local c = setup()
    local NS, L = c.NS, c.NS.L
    local m = NS.TrackerToast.Model({ recipeID = KIT, qty = 1 })
    assertEqual(m.icon, 134584, "the made item's icon")
    assertEqual(m.eyebrow, L["Ready to craft"], "the eyebrow")
    assertTrue(m.name:find("Fixture " .. MADE, 1, true) ~= nil and m.name:find("×1", 1, true) ~= nil, "name ×N: " .. m.name)
    assertTrue(m.name:find("|cff1fff00", 1, true) == 1, "the name in its quality color: " .. m.name)
    assertEqual(m.profession, "Leatherworking", "the profession's name")
    assertEqual(m.band, "orange", "262 under yellow 270: orange")
    assertEqual(m.chance, L["%s skill-up"]:format("100%"), "orange: a sure skill-up")
    assertTrue(m.detail:find("Leatherworking 262", 1, true) == 1, "the detail leads with profession and skill: " .. m.detail)
    assertTrue(m.detail:find(L["Orange"], 1, true) ~= nil, "the difficulty word: " .. m.detail)
    assertEqual(m.hint, L["Click to open in %s"]:format("Leatherworking"), "the click hint")
    c.done()
end)

test("tracker toast: a gray recipe says no skill-up; a partial chance reads as a percent", function()
    local c = setup({ skill = 300 })
    local NS, L = c.NS, c.NS.L
    local m = NS.TrackerToast.Model({ recipeID = KIT, qty = 2 })
    assertEqual(m.band, "gray")
    assertEqual(m.chance, L["no skill-up"])
    c.done()
    c = setup({ skill = 285 })
    m = c.NS.TrackerToast.Model({ recipeID = KIT, qty = 1 })
    assertEqual(m.band, "green")
    assertEqual(m.chance, L["%s skill-up"]:format("50%"), "(300-285)/(300-270)")
    c.done()
end)

test("tracker toast: with no skill read the difficulty part drops out and the profession stays", function()
    -- red under: a guessed band, or an error on a nil skill
    local c = setup({ noSkill = true })
    local m = c.NS.TrackerToast.Model({ recipeID = KIT, qty = 1 })
    assertEqual(m.band, nil, "no band")
    assertEqual(m.chance, nil, "no chance")
    assertEqual(m.detail, "Leatherworking", "the profession alone")
    c.done()
end)

test("tracker toast: in combat the hint says it opens when combat ends", function()
    local c = setup()
    c.m.InCombatLockdown = function() return true end
    local m = c.NS.TrackerToast.Model({ recipeID = KIT, qty = 1 })
    assertEqual(m.hint, c.NS.L["Opens when combat ends"])
    c.m.InCombatLockdown = function() return false end
    c.done()
end)

-- Spies on Show in Professions and the toast's Remove.
local function spyClick(c)
    local s = { opened = {}, removed = {} }
    c.NS.TreeNav.ShowInProfessions = function(id) s.opened[#s.opened + 1] = id return s.answer ~= false end
    local toast = c.NS.TrackerToast.Object()
    local real = toast.Remove
    toast.Remove = function(self, key) s.removed[#s.removed + 1] = key return real(self, key) end
    s.restore = function() toast.Remove = real end
    return s
end

test("tracker toast: a left click opens the recipe in Professions and closes the toast", function()
    -- red under: a toast whose click does nothing (the owner's report)
    local c = setup()
    local NS = c.NS
    local s = spyClick(c)
    local toast = NS.TrackerToast.Object()
    toast:Show({ recipeID = KIT, qty = 1 }, { key = KIT })
    local f = toast:FrameFor(KIT)
    assertTrue(f ~= nil, "the card is up")
    f:__fire("OnMouseUp", "RightButton")
    assertEqual(#s.opened, 0, "a right click opens nothing")
    toast:Show({ recipeID = KIT, qty = 1 }, { key = KIT })
    f = toast:FrameFor(KIT)
    f:__fire("OnMouseUp", "LeftButton")
    assertEqual(s.opened[1], KIT, "Show in Professions on the recipe")
    assertEqual(s.removed[1], KIT, "then the toast closes")
    assertEqual(toast:FrameFor(KIT), nil, "gone")
    s.restore()
    toast:Clear()
    c.done()
end)

test("tracker toast: in combat the click waits (TreeNav's line) and the toast stays; a failed open says so", function()
    local c = setup()
    local NS = c.NS
    local s = spyClick(c)
    local printed = {}
    NS.Print = function(t) printed[#printed + 1] = t end
    c.m.InCombatLockdown = function() return true end
    local m = NS.TrackerToast.Model({ recipeID = KIT, qty = 1 })
    assertFalse(NS.TrackerToast.Click(m), "not opened in combat")
    assertEqual(#s.removed, 0, "the toast stays")
    c.m.InCombatLockdown = function() return false end
    s.answer = false
    assertFalse(NS.TrackerToast.Click(m), "the open failed")
    assertEqual(printed[#printed], NS.L["TradeCraft could not open %s in Professions."]:format("Fixture Leggings"), "one line")
    assertEqual(s.removed[1], KIT, "and the toast closes")
    s.restore()
    c.done()
end)

test("tracker toast: test mode's preview never opens anything on a left click (a left drag places it)", function()
    local c = setup()
    local s = spyClick(c)
    local m = c.NS.TrackerToast.Model({ recipeID = KIT, qty = 1, test = true })
    assertTrue(m.eyebrow:find(c.NS.L["Test mode: sample data"], 1, true) == 1, "the eyebrow leads with the marker")
    assertFalse(c.NS.TrackerToast.Click(m), "nothing opens")
    assertEqual(#s.opened, 0)
    assertEqual(#s.removed, 0, "and it stays")
    s.restore()
    c.done()
end)

test("tracker toast: hovering the card shows the made item's tooltip", function()
    local c = setup()
    local NS = c.NS
    local shown = {}
    NS.Tooltip.ShowItem = function(el, id) shown[#shown + 1] = { el = el, id = id } return true end
    local toast = NS.TrackerToast.Object()
    toast:Show({ recipeID = KIT, qty = 1 }, { key = KIT })
    local f = toast:FrameFor(KIT)
    f:__fire("OnEnter")
    assertEqual(shown[1] and shown[1].id, MADE, "the made item's tooltip")
    assertTrue(shown[1].el == f, "on the card")
    f:__fire("OnLeave")
    toast:Clear()
    c.done()
end)

-- ── how long it stays and where (the 2026-12-30 settings review, D-3) ───────────────────────

-- The last timer asked for while `fn` runs, in seconds: the card's countdown, started once it is drawn.
local function delay(c, fn)
    local got, real = {}, c.m.C_Timer.NewTimer
    c.m.C_Timer.NewTimer = function(s, ...) got[#got + 1] = s return real(s, ...) end
    fn()
    c.m.C_Timer.NewTimer = real
    return got[#got]
end

test("tracker toast: Toast duration is how long it stays, 8 seconds by default, 2 to 30, read as each one shows", function()
    -- red under: no setting, another default than the library's 8, or a length read once when the toast is made
    local c = setup()
    local NS = c.NS
    local row = NS.FindSchemaRow("tracker.toastDuration")
    assertTrue(row ~= nil, "a schema row")
    assertEqual(table.concat({ row.min, row.max, row.step, row.default }, ","), "2,30,1,8")
    assertFalse(NS.SetByPath("tracker.toastDuration", 2.5), "whole seconds")
    assertFalse(row.disabledIf(), "live while the toast is on")
    NS.SetByPath("tracker.toast", false)
    assertTrue(row.disabledIf(), "dimmed while it is off")
    NS.SetByPath("tracker.toast", true)
    local toast = NS.TrackerToast.Object()
    assertEqual(delay(c, function() toast:Show({ recipeID = KIT, qty = 1 }, { key = KIT }) end), 8, "as before by default")
    toast:Clear()
    NS.SetByPath("tracker.toastDuration", 20)
    assertEqual(delay(c, function() toast:Show({ recipeID = KIT, qty = 1 }, { key = KIT }) end), 20, "the next one stays 20")
    toast:Clear()
    c.done()
end)

-- The card's anchor, recorded from its SetPoint.
local function anchorOf(f)
    local a = {}
    rawset(f, "SetPoint", function(_, p, _, rp, x, y) a.pt = table.concat({ p, rp, x, y }, ",") end)
    rawset(f, "GetPoint", function() return "LEFT", nil, "LEFT", 40, 25 end)
    return a
end

test("tracker toast: test mode drags it and saves the place; outside test mode it does not move; the page Defaults puts it back", function()
    -- red under: the header's own claim without the code (the preview never moved), a place not saved, a
    -- live toast that drags outside test mode, a saved place lost on a profile switch or by Reset position
    local c = setup()
    local NS = c.NS
    local toast = NS.TrackerToast.Object()
    toast:Show({ recipeID = KIT, qty = 1 }, { key = KIT })
    local f = toast:FrameFor(KIT)
    local at = anchorOf(f)
    toast:Refresh()
    assertEqual(at.pt, "TOP,TOP,0,-160", "where it always was")
    local moved = 0
    rawset(f, "StartMoving", function() moved = moved + 1 end)
    f:__fire("OnDragStart", "LeftButton")
    f:__fire("OnDragStop")
    assertEqual(moved, 0, "it does not drag outside test mode")
    NS.ToggleTestMode()
    f:__fire("OnDragStart", "LeftButton")
    assertEqual(moved, 1, "it drags in test mode")
    f:__fire("OnDragStop")
    assertEqual(table.concat(NS.GetSetting("tracker.toastPoint"), ","), "LEFT,LEFT,40,25", "its place is saved")
    toast:Refresh()
    assertEqual(at.pt, "LEFT,LEFT,40,25", "and used")
    NS.MatsBar.ResetPosition()
    assertEqual(NS.GetSetting("tracker.toastPoint")[1], "LEFT", "Reset position is the mats bar's")
    toast:Show({ recipeID = KIT, qty = 1 }, { key = KIT })
    NS.db:SetProfile("Other")
    assertEqual(at.pt, "TOP,TOP,0,-160", "the other profile's own place, at once")
    NS.SetByPath("tracker.toastPoint", { "LEFT", "LEFT", 1, 2 })
    assertEqual(at.pt, "LEFT,LEFT,1,2")
    assertFalse(NS.SetByPath("tracker.toastPoint", { "NOWHERE", "TOP", 0, 0 }), "a point the client has")
    assertFalse(NS.SetByPath("tracker.toastPoint", { "TOP", "TOP", "0" }), "and two numbers")
    NS.Helpers.RestoreDefaults("shop")
    assertEqual(at.pt, "TOP,TOP,0,-160", "the page's Defaults puts it back")
    NS.ToggleTestMode()
    toast:Clear()
    c.done()
end)

test("tracker toast: letting go of a drag is not a click", function()
    -- red under: a live card dragged in test mode opening Professions as the button comes up
    local c = setup()
    local NS = c.NS
    local s = spyClick(c)
    local toast = NS.TrackerToast.Object()
    toast:Show({ recipeID = KIT, qty = 1 }, { key = KIT })
    local f = toast:FrameFor(KIT)
    NS.ToggleTestMode()
    f.tcModel = NS.TrackerToast.Model({ recipeID = KIT, qty = 1 })
    f:__fire("OnMouseDown", "LeftButton")
    f:__fire("OnDragStart", "LeftButton")
    f:__fire("OnMouseUp", "LeftButton")
    f:__fire("OnDragStop")
    assertEqual(#s.opened, 0, "the drag opens nothing")
    f:__fire("OnMouseDown", "LeftButton")
    f:__fire("OnMouseUp", "LeftButton")
    assertEqual(s.opened[1], KIT, "the next click does")
    NS.ToggleTestMode()
    s.restore()
    toast:Clear()
    c.done()
end)
