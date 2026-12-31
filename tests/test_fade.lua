-- tests/test_fade.lua — the window fade (FF-2; LibKa0s#98, Ka0sAddonsCommonTasks
-- docs/2026-12-15-FADE_AND_FOLDED_MARKER calls C1-C5, C8): the General page's Window tab (the fade's
-- `general.fade`, `general.fadeIn`, `general.fadeOut`, and Tool window scale's `general.toolScale`), the owner's config the library reads at every
-- show and hide, and TradeCraft's own windows and HUD displays through LibKa0s-Widgets-1.0's fader: the
-- shopping list, the tracker, the Recipe tree and the mats bar (its opacity the fader's resting alpha).
-- The kit runs fades instant; the ramp cases set the library's live mode, step it with FadeStep and put
-- the mode back. Every id is invented (990000+).
local T = _G.TC_TEST
local test, assertEqual, assertTrue, assertFalse = T.test, T.assertEqual, T.assertTrue, T.assertFalse
local Core = dofile("tests/datacore_env.lua")
local Env = dofile("tests/tree_env.lua")
local SE = dofile("tests/shopping_env.lua")
local RL = dofile("tests/recipelist_env.lua")
local FDBK = dofile("tests/_kit/mock_foreverdb.lua")
local F = FDBK.IDS
local I = Core.IDS

local OWNER = "TradeCraft"   -- the addon's folder, the fade's owner (library-stack-§8)

local function near(a, b) return type(a) == "number" and math.abs(a - b) < 1e-6 end

-- Run `fn(W)` with the library's fades live (stepped by FadeStep), and put the kit's mode back
-- whatever happens. `W` is the instance's LibKa0s-Widgets-1.0.
local function live(NS, fn)
    local W = NS.Widgets
    W.FadeMode("live")
    local ok, err = pcall(fn, W)
    W.FadeFinish()
    W.FadeMode(nil)
    if not ok then error(err, 0) end
end

-- The shared end-state walk for a window or display `f` opened by `open()` and closed by `close()`,
-- with `isShown()` its host's (logical) answer and `toggle()` a press of its own toggle: shown at
-- once and fading in, at `rest` after the fade; logically hidden from the start of the fade-out while
-- still on screen; a toggle pressed then reverses it (never hidden); hidden after a full fade-out
-- with the resting alpha put back.
local function walk(W, s)
    s.open()
    local f = s.frame()
    assertEqual(W.FadeIsFading(f), "in", "fading in")
    assertEqual(W.FaderOf(f).spec.owner, OWNER, "the addon's own config")
    assertTrue(f:IsShown() and s.isShown(), "shown at once")
    W.FadeStep(1)
    assertTrue(W.FadeIsFading(f) == nil and near(f:GetAlpha(), s.rest), "shown at its resting alpha")
    s.close()
    assertEqual(W.FadeIsFading(f), "out", "fading out")
    assertTrue(f:IsShown(), "still on screen while it fades")
    assertFalse(s.isShown(), "logically hidden from the start of the fade-out")
    W.FadeStep(0.05)
    s.toggle()
    assertEqual(W.FadeIsFading(f), "in", "the press reverses the fade-out")
    W.FadeStep(1)
    assertTrue(f:IsShown() and s.isShown() and near(f:GetAlpha(), s.rest), "never hidden, back at rest")
    s.close()
    W.FadeStep(1)
    assertFalse(f:IsShown(), "hidden after the fade-out")
    assertTrue(near(f:GetAlpha(), s.rest), "the resting alpha put back on the hidden frame")
end

-- ── the Window tab ──────────────────────────────────────────────────────────────────────────

test("fade: the General page's Window tab carries the fade rows, after Master controls and before the skin", function()
    -- red under: no Window tab (the three paths unregistered), or a tab after the Skin rows
    local NS = T.enableAddon()
    local at, last = {}, {}
    for i, row in ipairs(NS.Schema) do
        if row.path then at[row.path] = i end   -- a note row has none
        if row.page == "general" then last[row.group or ""] = i end
    end
    for _, key in ipairs({ "fade", "fadeIn", "fadeOut" }) do
        local i = at["general." .. key]
        assertTrue(i ~= nil, "general." .. key .. " registered")
        local row = NS.Schema[i]
        assertEqual(row.page, "general", key .. " on the General page")
        assertEqual(row.group, NS.L["Window"], key .. " on the Window tab")
    end
    assertTrue(at["general.fade"] < at["general.fadeIn"] and at["general.fadeIn"] < at["general.fadeOut"],
        "fade, fade-in, fade-out in that order")
    assertTrue(at["general.fade"] > last[NS.Helpers.MASTER_GROUP], "after Master controls")
    assertTrue(at["general.fadeOut"] < at["skin.source"], "before the Skin tab")
    local row = NS.FindSchemaRow("general.fadeIn")
    assertTrue(row.min == 0 and row.max == 1 and near(row.step, 0.05), "0 to 1 s in 0.05 s steps (C1)")
    local g = NS.db.profile.general
    assertTrue(g.fade == true and near(g.fadeIn, 0.2) and near(g.fadeOut, 0.2), "on, 0.2 s, 0.2 s (C1)")
end)

-- RV-TC (LibKa0s#167, v1.148.0): FadeRows' opt-in fourth row, sizing the library's own windows.
test("window tab: Tool window scale is the fourth row, 0.5 to 2, default 1, in this addon's words", function()
    -- red under: FadeRows without `toolScale = true`, or a profile default without the key
    local NS = T.enableAddon()
    local rows = {}
    for _, row in ipairs(NS.Schema) do
        if row.page == "general" and row.group == NS.L["Window"] then rows[#rows + 1] = row end
    end
    assertEqual(#rows, 4)
    local row = rows[4]
    assertEqual(row.path, "general.toolScale")
    assertEqual(row.type, "number")
    assertTrue(row.min == 0.5 and row.max == 2 and near(row.step, 0.05) and row.default == 1)
    assertTrue(row.disabledIf == nil, "the fade switch does not dim it")
    assertEqual(row.label, rawget(NS.L, "Tool window scale"), "a locale key of this addon's")
    assertEqual(NS.db.profile.general.toolScale, 1, "the profile default")
    NS.SetByPath("general.toolScale", 1.5)
    assertEqual(NS.Widgets.ToolScale(OWNER), 1.5, "the fade source answers it")
end)

-- LK-179 (LibKa0s#179, v1.149.0): the tooltip is composed from the windows settings/General.lua names.
-- TradeCraft opens four of the library's seven, and its Master controls hold a Master scale row.
test("window tab: Tool window scale's tooltip names this addon's own tool windows and Master scale", function()
    -- red under: the old TOOL_SCALE_TIP word (all seven named), `toolScale = true` (none named), a window this
    -- addon cannot open named, one it opens left out, or masterScale left out
    local NS = T.enableAddon()
    local tip = NS.FindSchemaRow("general.toolScale").desc
    for word, here in pairs({ ["debug console"] = true, copy = true, performance = true, ["skin picker"] = true,
        export = false, simulator = false, icon = false }) do
        assertEqual(tip:find(word, 1, true) ~= nil, here, word .. ": " .. tip)
    end
    local master = false
    for _, row in ipairs(NS.Schema) do master = master or row.label == "Master scale" end
    assertTrue(master, "the Master scale row the last sentence speaks of")
    assertEqual(tip, "Scales this addon's debug console, copy, performance and skin picker windows. " ..
        "Separate from Master scale.")
end)

test("window tab: a new Tool window scale reaches the open debug console at once", function()
    -- red under: a host onChange in place of the library's
    local NS = T.enableAddon()
    NS.DebugLog:Show()
    local f = NS.DebugLog._frameForTest
    assertTrue(f ~= nil and f:IsShown(), "the console is open")
    local got = {}
    f.SetScale = function(_, s) got[#got + 1] = s end
    f.GetScale = function() return got[#got] or 1 end
    NS.SetByPath("general.toolScale", 1.5)
    assertTrue(#got == 1 and near(got[1], 1.5), "resized while open")
    NS.SetByPath("general.toolScale", 1)
    assertTrue(#got == 2 and near(got[2], 1), "and back")
end)

test("fade: the owner's config is the profile's Window tab, read at every show and hide", function()
    -- red under: no W.RegisterFade (the library's defaults whatever the profile says)
    local NS = T.enableAddon()
    local W = NS.Widgets
    local on, fin, fout = W.FadeConfig(OWNER)
    assertTrue(on == true and near(fin, 0.2) and near(fout, 0.2), "the defaults")
    NS.SetByPath("general.fadeIn", 0.5)
    NS.SetByPath("general.fade", false)
    on, fin = W.FadeConfig(OWNER)
    assertFalse(on, "the fade switched off")
    assertTrue(near(fin, 0.5), "the fade-in written")
end)

test("fade: the debug console follows the Window tab", function()
    -- red under: no W.RegisterFade (the console fades with the library's defaults)
    local NS = T.enableAddon()
    live(NS, function(W)
        NS.SetByPath("general.fade", false)
        NS.DebugLog:Show()
        local f = NS.DebugLog._frameForTest
        assertTrue(f ~= nil and f:IsShown(), "the console is up")
        assertEqual(W.FadeIsFading(f), nil, "off: shown at once")
        NS.DebugLog:Hide()
        assertFalse(f:IsShown(), "off: hidden at once")
    end)
end)

-- ── the shopping list ───────────────────────────────────────────────────────────────────────

test("fade: the shopping list fades in and out; a second press during the fade-out reverses it", function()
    -- red under: a window shown or hidden by a plain Show / Hide (no fade), or an IsShown that reads
    -- the frame (a press during the fade-out would hide it again)
    local c = SE.setup({ items = { { id = F.ore } } })
    local NS = c.NS
    NS.Shopping:Add(SE.KIT, 1)
    local SW = NS.ShoppingWindow
    live(NS, function(W)
        local f
        walk(W, {
            frame = function() return f end,
            open = function() c.M.open(); f = SW.Frame() end,
            close = function() SW.Hide() end,
            toggle = function() SW.Show({}) end,
            isShown = function() return SW.IsShown() end,
            rest = 1,
        })
    end)
    c.done()
end)

test("fade: 0 s and the setting off show and hide the shopping list at once", function()
    -- red under: a fade that ignores the Window tab's durations or its switch
    local c = SE.setup({ items = { { id = F.ore } } })
    local NS = c.NS
    NS.Shopping:Add(SE.KIT, 1)
    local SW = NS.ShoppingWindow
    live(NS, function(W)
        NS.SetByPath("general.fadeIn", 0)
        c.M.open()
        local f = SW.Frame()
        assertTrue(W.FadeIsFading(f) == nil and f:IsShown() and near(f:GetAlpha(), 1), "0 s: shown at once")
        NS.SetByPath("general.fade", false)
        SW.Hide()
        assertTrue(W.FadeIsFading(f) == nil and not f:IsShown(), "off: hidden at once")
    end)
    c.done()
end)

-- ── the tracker ─────────────────────────────────────────────────────────────────────────────

test("fade: the tracker fades in and out with its toggle; a second press during the fade-out reverses it", function()
    -- red under: the tracker shown or hidden by a plain Show / Hide, or TR.IsShown reading the frame
    local c = Core.new(T, { mock = function(m)
        m.C_Item = m.C_Item or {}
        m.C_Item.GetItemNameByID = function(id) return "Fixture " .. tostring(id) end
    end })
    local NS = c.NS
    local TR = NS.Tracker
    live(NS, function(W)
        local first = true
        local f
        walk(W, {
            frame = function() return f end,
            open = function()
                if first then TR:Add(I.dagger, 1); first = false else TR.Toggle(true) end
                f = TR.Frame()
            end,
            close = function() TR.Toggle(false) end,
            toggle = function() TR.Toggle() end,
            isShown = function() return TR.IsShown() end,
            rest = 1,
        })
    end)
    c.fake.restore()
end)

-- ── the Recipe tree ─────────────────────────────────────────────────────────────────────────

test("fade: the floating Recipe tree fades in and out; a second press reverses; the player's close lands at the fade's end", function()
    -- red under: the tree shown or hidden by a plain Show / Hide, RT.IsShown reading the frame, or a
    -- player's close the fade-out lost (char.treeOpen left true)
    local c = Env.setup(T)
    local NS = c.NS
    local RT = NS.RecipeTree
    NS.SetByPath("tree.dock", false)
    live(NS, function(W)
        local f
        walk(W, {
            frame = function() return f end,
            open = function() RT.Show(); f = RT.Frame() end,
            close = function() RT.Hide() end,
            toggle = function() RT.Toggle() end,
            isShown = function() return RT.IsShown() end,
            rest = 1,
        })
        assertEqual(NS.GetSetting("char.treeOpen"), false, "the player's close is remembered")
    end)
    c.done()
end)

test("fade: a docked Recipe tree closing with the Professions window mid-fade keeps the player's close", function()
    -- red under: the host's quiet hide finishing the player's fade-out as a quiet one (the close lost)
    local c, P = Env.setup(T)
    local NS = c.NS
    local RT = NS.RecipeTree
    P.pf:Show()
    c.m.__fireTimers()
    assertEqual(RT.Placement(), "docked")
    live(NS, function(W)
        W.FadeFinish()
        local f = RT.Frame()
        assertTrue(f:IsShown(), "docked with its host")
        RT.Hide()
        assertEqual(W.FadeIsFading(f), "out", "the player's close fades")
        P.pf:Hide()
        assertFalse(f:IsShown(), "down with its host")
        assertEqual(NS.GetSetting("char.treeOpen"), false, "the player's close is remembered")
    end)
    c.done()
end)

test("fade: the stand-down takes the Recipe tree down at once, writing nothing", function()
    -- red under: a quiet hide routed through the fade-out (its real Hide lands outside the quiet
    -- bracket and reads as the player's close)
    local c = Env.setup(T)
    local NS = c.NS
    local RT = NS.RecipeTree
    NS.SetByPath("tree.dock", false)
    live(NS, function(W)
        RT.Show()
        W.FadeStep(1)
        local f = RT.Frame()
        RT.StandDown()
        assertTrue(W.FadeIsFading(f) == nil and not f:IsShown(), "down at once")
        assertTrue(NS.GetSetting("char.treeOpen") ~= false, "not the player's close")
    end)
    c.done()
end)

-- ── the mats bar ────────────────────────────────────────────────────────────────────────────

test("fade: the mats bar fades in to its opacity and out when it is no longer wanted; a lock press mid-fade reverses", function()
    -- red under: the bar shown or hidden by a plain SetShown, or a bare SetAlpha the next fade
    -- overwrites with a stale resting alpha (the opacity lost)
    local NS = T.enableAddon()
    local MB = NS.MatsBar
    NS.SetByPath("alpha", 0.6)
    live(NS, function(W)
        local f
        walk(W, {
            frame = function() return f end,
            open = function() NS.SetByPath("locked", false); f = MB.Frame() end,
            close = function() NS.SetByPath("locked", true) end,
            toggle = function() NS.SetByPath("locked", false) end,
            isShown = function() return MB.IsShown() end,
            rest = 0.6,
        })
        NS.SetByPath("locked", false)
        W.FadeStep(1)
        NS.SetByPath("alpha", 0.4)
        assertTrue(near(MB.Frame():GetAlpha(), 0.4), "a shown bar takes an opacity change at once")
    end)
end)

-- ── the profession window chooser ───────────────────────────────────────────────────────────

-- The chooser on the recipe list's fake window with EllesmereUI faked, its OnHide run by its real Hide
-- as the client does; `fn(W, NS, f)` with the fades live and the chooser fading in.
local function chooser(fn)
    local c, P = RL.setup()
    local NS, m = c.NS, c.m
    m.C_AddOns = m.C_AddOns or {}
    m.C_AddOns.IsAddOnLoaded = function(name) return name == "EllesmereUIBlizzardSkin" end
    m.EllesmereUI = { PadGamepadUI = function() return false end, BlizzWindowSkinsKilled = function() return false end }
    m.EllesmereUIDB = {}
    NS.Compat.CaptureEllesmere()
    live(NS, function(W)
        P.list:__fire("OnShow")
        local f = NS.ProfessionChooser.Frame()
        assertTrue(f ~= nil, "precondition: the chooser asked")
        local hide = f.Hide
        rawset(f, "Hide", function(self)
            local was = self:IsShown()
            hide(self)
            if was then self:__fire("OnHide") end
        end)
        assertEqual(W.FadeIsFading(f), "in", "it fades in")
        assertTrue(f:IsShown() and NS.ProfessionChooser.IsShown(), "shown at once")
        W.FadeStep(1)
        fn(W, NS, f, P)
    end)
    m.EllesmereUI, m.EllesmereUIDB = nil, nil
    c.fake.restore()
end

test("fade: the profession chooser fades in, and out after a pick, which is not a dismissal", function()
    -- red under: a bare Show or Hide on the chooser (TC-30), an IsShown that reads the frame, a second
    -- pick taken while it fades, or `answered` lost before the fade's OnHide
    chooser(function(W, NS, f, P)
        local PCW, dismissed = NS.ProfessionChooser, 0
        local real = NS.ProfessionChoice.Dismiss
        NS.ProfessionChoice.Dismiss = function() dismissed = dismissed + 1 return real() end
        PCW.Card("ellesmere").button:__fire("OnClick")
        assertEqual(NS.GetSetting("profession.owner"), "ellesmere", "stored at once")
        assertEqual(W.FadeIsFading(f), "out", "fading out")
        assertTrue(f:IsShown(), "still on screen while it fades")
        assertFalse(PCW.IsShown(), "logically down from the start of the fade-out")
        PCW.Card("tradecraft").button:__fire("OnClick")
        assertEqual(NS.GetSetting("profession.owner"), "ellesmere", "one pick a showing")
        W.FadeStep(1)
        assertFalse(f:IsShown(), "hidden after the fade-out")
        assertEqual(dismissed, 0, "a pick is no dismissal")
        -- the close mark's: unanswered, so it is one, once, at the fade's end
        NS.db.profile.profession.owner = "ask"
        P.list:__fire("OnShow")
        W.FadeStep(1)
        f.closeButton:__fire("OnClick")
        assertEqual(W.FadeIsFading(f), "out", "the close mark fades it too")
        W.FadeStep(1)
        assertFalse(f:IsShown())
        assertEqual(dismissed, 1, "closed unanswered")
    end)
end)

test("fade: a silent hide takes the profession chooser down at once, mid-fade included, neither dismissed nor followed by the skin picker", function()
    -- red under: the stand-down's or a profile change's hide routed through the fade-out, whose late
    -- OnHide runs outside the `quiet` bracket and reads as the player's close (TC-30)
    chooser(function(W, NS, f, P)
        local dismissed, offered = 0, 0
        NS.ProfessionChoice.Dismiss = function() dismissed = dismissed + 1 end
        local real = NS.MaybeShowSkinPicker
        NS.MaybeShowSkinPicker = function() offered = offered + 1 end
        NS.ProfessionChooser.Hide(true)
        assertTrue(W.FadeIsFading(f) == nil and not f:IsShown(), "down at once")
        P.list:__fire("OnShow")
        W.FadeStep(1)
        NS.ProfessionChooser.Card("ellesmere").button:__fire("OnClick")
        assertEqual(W.FadeIsFading(f), "out", "precondition: a pick's fade-out under way")
        NS.ProfessionChooser.Hide(true)
        assertTrue(W.FadeIsFading(f) == nil and not f:IsShown(), "a fade-out under way ends too")
        assertEqual(dismissed, 0, "not the player's close")
        assertEqual(offered, 0, "no skin picker behind it")
        NS.MaybeShowSkinPicker = real
    end)
end)

-- ── test mode ───────────────────────────────────────────────────────────────────────────────

test("fade: test mode fades the shopping list, the tracker and the mats bar in and out, and the test-opened Recipe tree in; its hide lands at once (FF-2's quiet hide)", function()
    -- red under: a test-mode show or hide that goes around the fader (a bare Show or Hide on a routed
    -- surface; preview-mode, "A display fades in and out", names a test mode starting it), or a
    -- test-opened tree whose hide fades, so its late Hide reads as the player's close (the 2026-12-16
    -- test-sim re-look's TS-5)
    local NS = T.enableAddon()
    live(NS, function(W)
        assertTrue(NS.ToggleTestMode(), "on")
        local frames = {
            { "the shopping list", NS.ShoppingWindow.Frame() },
            { "the tracker", NS.Tracker.Frame() },
            { "the mats bar", NS.MatsBar.Frame() },
            { "the Recipe tree", NS.RecipeTree.Frame() },
        }
        for _, e in ipairs(frames) do
            assertTrue(e[2] ~= nil and e[2]:IsShown(), e[1] .. ": shown at once")
            assertEqual(W.FadeIsFading(e[2]), "in", e[1] .. ": fading in")
        end
        W.FadeStep(1)
        assertFalse(NS.ToggleTestMode(), "off")
        for i = 1, 3 do
            local e = frames[i]
            assertEqual(W.FadeIsFading(e[2]), "out", e[1] .. ": fading out")
            assertTrue(e[2]:IsShown(), e[1] .. ": still on screen while it fades")
        end
        local tree = frames[4][2]
        assertEqual(W.FadeIsFading(tree), nil, "the Recipe tree: no fade-out")
        assertFalse(tree:IsShown(), "the Recipe tree: hidden at once (NS.HideNow)")
        W.FadeStep(1)
        for i = 1, 3 do assertFalse(frames[i][2]:IsShown(), frames[i][1] .. ": hidden after the fade-out") end
    end)
end)
