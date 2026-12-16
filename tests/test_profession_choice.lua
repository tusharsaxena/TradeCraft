-- tests/test_profession_choice.lua — NS.ProfessionChoice and NS.ProfessionChooser
-- (modules/ProfessionChoice.lua, modules/ProfessionChooser.lua): who styles the Professions window's
-- recipe rows beside EllesmereUI's profession restyle (owner feedback round 9, R9-TC4). EllesmereUI
-- is mocked as its globals: EllesmereUI (its gate functions), EllesmereUIDB (professionTabs,
-- reskinProfessions) and C_AddOns.IsAddOnLoaded("EllesmereUIBlizzardSkin"); the Professions window is
-- tests/recipelist_env.lua's fake.
local T = _G.TC_TEST
local test, assertEqual, assertTrue, assertFalse = T.test, T.assertEqual, T.assertTrue, T.assertFalse
local Core = dofile("tests/datacore_env.lua")
local E = dofile("tests/recipelist_env.lua")
local I = Core.IDS
local setup, pip, prices, difficulty, BANDS = E.setup, E.pip, E.prices, E.difficulty, E.BANDS

-- EllesmereUI installed with its Professions card at its default (restyle on), `db` its stored keys;
-- then the session's reading taken, as the login takes it.
local function ellesmere(c, db, opts)
    opts = opts or {}
    local m = c.m
    m.C_AddOns = m.C_AddOns or {}
    local real = m.C_AddOns.IsAddOnLoaded
    m.C_AddOns.IsAddOnLoaded = function(name) return name == "EllesmereUIBlizzardSkin" and opts.loaded ~= false end
    m.EllesmereUI = { PadGamepadUI = function() return false end, BlizzWindowSkinsKilled = function() return false end }
    m.EllesmereUIDB = db or {}
    m.__reloads = 0
    m.ReloadUI = function() m.__reloads = m.__reloads + 1 end
    c.NS.Compat.CaptureEllesmere()
    return function()
        m.C_AddOns.IsAddOnLoaded, m.EllesmereUI, m.EllesmereUIDB, m.ReloadUI = real, nil, nil, nil
    end
end

local function popups(c, name)
    local n = 0
    for _, p in ipairs(c.m.__popups) do if p == name then n = n + 1 end end
    return n
end

-- The window's close as the client runs it: Hide, then its OnHide.
local function close(f)
    f:Hide()
    f:__fire("OnHide")
end

test("compat: EllesmereUI available, its Profession Tabs option and the session's restyle are three reads", function()
    -- red under: a profile that chose TradeCraft (Profession Tabs off) no longer offered the choice, the
    -- restyle read as on with the card at Blizz Default, window skins off or the gamepad style
    -- (EUI_BlizzardSkin_ProfessionTabs.lua:1-35), or a Profession Tabs write this session changing how
    -- the rows paint before the reload
    local c = setup()
    local Compat, m = c.NS.Compat, c.m
    local undo = ellesmere(c, {})
    assertTrue(Compat.EllesmereProfessionsAvailable(), "loaded, defaults: available")
    assertTrue(Compat.EllesmereProfessions(), "and drawing this session")
    assertTrue(Compat.EllesmereTabs(), "Profession Tabs nil reads on")
    m.EllesmereUIDB.professionTabs = false
    assertTrue(Compat.EllesmereProfessionsAvailable(), "Profession Tabs off: still available")
    assertFalse(Compat.EllesmereTabs(), "and the option reads off")
    assertTrue(Compat.EllesmereProfessions(), "the session's reading holds until the reload")
    assertFalse(Compat.CaptureEllesmere(), "a new session's reading: not drawing")
    m.EllesmereUIDB.professionTabs, m.EllesmereUIDB.reskinProfessions = nil, false
    assertFalse(Compat.EllesmereProfessionsAvailable(), "the card at Blizz Default")
    m.EllesmereUIDB.reskinProfessions = nil
    m.EllesmereUI.PadGamepadUI = function() return true end
    assertFalse(Compat.EllesmereProfessionsAvailable(), "the gamepad style")
    m.EllesmereUI.PadGamepadUI = function() error("boom") end
    assertFalse(Compat.EllesmereProfessionsAvailable(), "an erroring gate reads off, with no error")
    m.EllesmereUI.PadGamepadUI = function() return false end
    m.EllesmereUI.BlizzWindowSkinsKilled = function() return true end
    assertFalse(Compat.EllesmereProfessionsAvailable(), "window skins off")
    m.EllesmereUI.BlizzWindowSkinsKilled = function() return false end
    m.EUI_CLIENT_BLOCKED = true
    assertFalse(Compat.EllesmereProfessionsAvailable(), "the client gate blocked it")
    m.EUI_CLIENT_BLOCKED = nil
    m.C_AddOns.IsAddOnLoaded = function() return false end
    assertFalse(Compat.EllesmereProfessionsAvailable(), "the skin addon not loaded")
    undo()
    assertFalse(Compat.EllesmereProfessionsAvailable(), "no EllesmereUI")
    assertFalse(Compat.SetEllesmereTabs(false), "no EllesmereUIDB: nothing written")
    c.fake.restore()
end)

test("compat: Profession Tabs writes false for off and clears the key for on, and never touches reskinProfessions", function()
    -- red under: true stored for on (EllesmereUI's default is the key absent), a write that changes
    -- nothing reported as a change, or the Professions card's own key written
    local c = setup()
    local Compat, m = c.NS.Compat, c.m
    local undo = ellesmere(c, { reskinProfessions = true })
    assertFalse(Compat.SetEllesmereTabs(true), "already on: no change")
    assertTrue(Compat.SetEllesmereTabs(false), "off: a change")
    assertEqual(m.EllesmereUIDB.professionTabs, false)
    assertFalse(Compat.SetEllesmereTabs(false), "off again: no change")
    assertTrue(Compat.SetEllesmereTabs(true), "on: a change")
    assertEqual(m.EllesmereUIDB.professionTabs, nil, "the key cleared")
    assertEqual(m.EllesmereUIDB.reskinProfessions, true, "the card's key untouched")
    undo()
    c.fake.restore()
end)

test("choice: no EllesmereUI, its card at Blizz Default, or its skin addon not loaded never asks", function()
    -- red under: the chooser over a window EllesmereUI does not restyle
    local c, P = setup()
    local NS = c.NS
    P.list:__fire("OnShow")
    assertFalse(NS.ProfessionChooser.IsShown(), "no EllesmereUI: not asked")
    local undo = ellesmere(c, { reskinProfessions = false })
    P.list:__fire("OnShow")
    assertFalse(NS.ProfessionChooser.IsShown(), "the card at Blizz Default: not asked")
    undo()
    undo = ellesmere(c, {}, { loaded = false })
    P.list:__fire("OnShow")
    assertFalse(NS.ProfessionChooser.IsShown(), "the skin addon not loaded: not asked")
    undo()
    assertEqual(NS.GetSetting("profession.owner"), "ask", "the profile still unanswered")
    c.fake.restore()
end)

test("choice: the window's first open asks once; × leaves ask and quiets it for the session, a pick never asks again", function()
    -- red under: the chooser at login, on every open after a ×, or after the profile chose
    local c, P = setup()
    local NS = c.NS
    local undo = ellesmere(c, {})
    assertFalse(NS.ProfessionChooser.IsShown(), "not at login")
    P.list:__fire("OnShow")
    local f = NS.ProfessionChooser.Frame()
    assertTrue(NS.ProfessionChooser.IsShown(), "the first open asks")
    assertEqual(f:GetFrameStrata(), NS.Constants.LAYERS.STRATA.DIALOG, "a dialog, over the window")
    close(f)
    assertEqual(NS.GetSetting("profession.owner"), "ask", "× leaves the profile unanswered")
    P.list:__fire("OnShow")
    assertFalse(NS.ProfessionChooser.IsShown(), "not asked again this session")
    NS.ProfessionChoice.ProfileChanged()   -- a new profile (or the next session) asks again
    P.list:__fire("OnShow")
    assertTrue(NS.ProfessionChooser.IsShown(), "asked again")
    NS.ProfessionChooser.Card("ellesmere").button:__fire("OnClick")
    f:__fire("OnHide")
    assertEqual(NS.GetSetting("profession.owner"), "ellesmere", "the pick stored")
    NS.ProfessionChoice.ProfileChanged()
    P.list:__fire("OnShow")
    assertFalse(NS.ProfessionChooser.IsShown(), "an answered profile is never asked")
    undo()
    c.fake.restore()
end)

test("choice: a show in combat waits for the fight's end", function()
    -- red under: the chooser opened in combat, or the refused show lost
    local c, P = setup()
    local NS, m = c.NS, c.m
    local undo = ellesmere(c, {})
    m.inCombat = true
    P.list:__fire("OnShow")
    assertFalse(NS.ProfessionChooser.IsShown(), "not in combat")
    assertTrue(NS.ProfessionChoice.Pending(), "waiting")
    m.inCombat = false
    m.__fireEvent("PLAYER_REGEN_ENABLED")
    assertTrue(NS.ProfessionChooser.IsShown(), "shown when the fight ends")
    assertFalse(NS.ProfessionChoice.Pending())
    NS.ProfessionChooser.Hide(true)
    undo()
    c.fake.restore()
end)

test("choice: the skin picker waits behind the chooser and comes back when it closes", function()
    -- red under: two first-run windows on top of each other, or the skin picker lost behind the chooser
    local c, P = setup()
    local NS = c.NS
    local undo = ellesmere(c, {})
    NS.db.profile.skin.pickerSeen = false
    P.list:__fire("OnShow")
    assertTrue(NS.ProfessionChooser.IsShown())
    assertEqual(NS.MaybeShowSkinPicker(), nil, "the picker waits while the chooser is up")
    local f = NS.ProfessionChooser.Frame()
    f:Hide()
    assertTrue(NS.MaybeShowSkinPicker() ~= nil, "offered once the chooser is down")
    NS.HideSkinPicker()
    undo()
    c.fake.restore()
end)

test("choice: Use TradeCraft turns Profession Tabs off, offers a reload, and the rows step aside until it", function()
    -- red under: EllesmereUI's option left on, no reload offered, or TradeCraft's profit drawn over
    -- EllesmereUI's still-running restyle before the reload
    local c, P = setup()
    local NS, m = c.NS, c.m
    local restore = prices(c, 1, 500)
    local undo = ellesmere(c, {})
    c.bags[I.bar], c.bags[I.herb] = 5, 3
    P.list:__fire("OnShow")
    NS.ProfessionChooser.Card("tradecraft").button:__fire("OnClick")
    assertEqual(NS.GetSetting("profession.owner"), "tradecraft")
    assertEqual(m.EllesmereUIDB.professionTabs, false, "Profession Tabs off")
    assertEqual(popups(c, NS.ProfessionChoice.POPUP), 1, "a reload offered")
    m.StaticPopupDialogs[NS.ProfessionChoice.POPUP].OnAccept()
    assertEqual(m.__reloads, 1, "Reload reloads")
    assertEqual(NS.ProfessionChoice.RowMode(), "aside", "this session: stepped aside")
    local row = P.row(I.dagger)
    assertFalse(NS.RecipeList.Deco(row).profit:IsShown(), "no row profit yet")
    NS.Compat.CaptureEllesmere()           -- the reload
    NS.RecipeList:Repaint()
    P.init(row, P.rows[#P.rows].data)
    assertEqual(NS.ProfessionChoice.RowMode(), "tradecraft", "after it: TradeCraft's rows")
    assertTrue(NS.RecipeList.Deco(row).profit:IsShown(), "the profit back")
    assertTrue(pip(c, row) ~= nil, "the pip")
    restore()
    undo()
    c.fake.restore()
end)

test("choice: Use EllesmereUI leaves its option on, needs no reload, and TradeCraft paints no row but keeps the tooltip's pip and the dim", function()
    -- red under: a pip, profit, hint or name color over EllesmereUI's row, a reload offered for no
    -- change, or the row's tooltip and Have mats dim lost with the paint
    local c, P = setup()
    local NS, m = c.NS, c.m
    local restore = prices(c, 1, 500)
    local undo = ellesmere(c, {})
    local diff = difficulty(c, BANDS, 233)
    c.bags[I.bar], c.bags[I.herb] = 5, 3
    P.list:__fire("OnShow")
    NS.ProfessionChooser.Card("ellesmere").button:__fire("OnClick")
    assertEqual(NS.GetSetting("profession.owner"), "ellesmere")
    assertEqual(m.EllesmereUIDB.professionTabs, nil, "Profession Tabs left on")
    assertEqual(popups(c, NS.ProfessionChoice.POPUP), 0, "no reload")
    assertEqual(NS.ProfessionChoice.RowMode(), "bare")
    local row, data = P.make(I.dagger)
    row.Label:SetTextColor(0.9, 0.9, 0.9)                 -- the client's own (EllesmereUI's quality color)
    P.init(row, data)
    local d = NS.RecipeList.Deco(row)
    assertFalse(d.pip:IsShown(), "no pip")
    assertFalse(d.profit:IsShown(), "no profit")
    assertFalse(d.hint:IsShown(), "no hint")
    assertTrue(d.holder:IsShown(), "the holder stays for the tooltip and the dim")
    assertTrue(d.pip.eval ~= nil, "the tooltip's title keeps the evaluation")
    assertEqual(select(1, row.Label:GetTextColor()), 0.9, "the name keeps its color")
    diff.restore()
    restore()
    undo()
    c.fake.restore()
end)

test("choice: the login writes the profile's choice back in both directions and offers a reload", function()
    -- red under: an account-wide option left as the last profile set it, when this profile chose the other
    local c = setup()
    local NS, m = c.NS, c.m
    local undo = ellesmere(c, {})
    NS.db.profile.profession = { owner = "tradecraft" }
    NS.ProfessionChoice.Login()
    assertEqual(m.EllesmereUIDB.professionTabs, false, "TradeCraft: turned off")
    assertEqual(popups(c, NS.ProfessionChoice.POPUP), 1, "a reload offered")
    NS.db.profile.profession.owner = "ellesmere"
    NS.ProfessionChoice.Login()
    assertEqual(m.EllesmereUIDB.professionTabs, nil, "EllesmereUI: turned back on")
    assertEqual(popups(c, NS.ProfessionChoice.POPUP), 2)
    NS.ProfessionChoice.Login()
    assertEqual(popups(c, NS.ProfessionChoice.POPUP), 2, "nothing to change: no popup")
    NS.db.profile.profession.owner = "ask"
    m.EllesmereUIDB.professionTabs = false
    NS.ProfessionChoice.Login()
    assertEqual(m.EllesmereUIDB.professionTabs, false, "ask: nothing written")
    m.EllesmereUIDB.reskinProfessions = false
    NS.db.profile.profession.owner = "ellesmere"
    NS.ProfessionChoice.Login()
    assertEqual(m.EllesmereUIDB.professionTabs, false, "EllesmereUI not available: nothing written")
    undo()
    c.fake.restore()
end)

test("settings: the Profession window row is live only with EllesmereUI available, and a change applies it", function()
    -- red under: a row that writes EllesmereUI's option with EllesmereUI absent, or a change that
    -- leaves the option and the reload to the next login
    local c = setup()
    local NS, m = c.NS, c.m
    local row = NS.FindSchemaRow("profession.owner")
    assertTrue(row ~= nil, "on the Recipe list page")
    assertTrue(row.disabledIf(row) == true, "grayed without EllesmereUI")
    local undo = ellesmere(c, {})
    assertTrue(row.disabledIf(row) == false, "live with it")
    NS.SetByPath("profession.owner", "tradecraft")
    assertEqual(m.EllesmereUIDB.professionTabs, false, "the option written")
    assertEqual(popups(c, NS.ProfessionChoice.POPUP), 1, "a reload offered")
    NS.SetByPath("profession.owner", "ellesmere")
    assertEqual(m.EllesmereUIDB.professionTabs, nil)
    assertEqual(popups(c, NS.ProfessionChoice.POPUP), 2)
    undo()
    c.fake.restore()
end)

test("chooser: two cards, each with a live four-row preview under its header, its bullets and its button", function()
    -- red under: a card missing, a preview that is not drawn by TradeCraft's own row painter, or
    -- EllesmereUI's sample rows without their icon, dot and chance
    local c, P = setup()
    local NS = c.NS
    local undo = ellesmere(c, {})
    P.list:__fire("OnShow")
    local tc, eu = NS.ProfessionChooser.Card("tradecraft"), NS.ProfessionChooser.Card("ellesmere")
    assertEqual(#tc.rows, 4, "TradeCraft: four sample rows")
    assertEqual(#eu.rows, 4, "EllesmereUI: four sample rows")
    local d = rawget(tc.rows[1], "__tcSample")
    assertTrue(d ~= nil and d.pip:IsShown(), "TradeCraft's sample drawn by the list's painter, with its pip")
    assertTrue(d.profit:IsShown(), "and its profit")
    assertTrue(NS.RecipeList.Deco(tc.rows[1]) == nil, "kept out of the live list's rows")
    for i, row in ipairs(eu.rows) do
        assertTrue(row.icon ~= nil and row.dot ~= nil and row.pct ~= nil, "EllesmereUI row " .. i .. ": icon, dot, chance")
    end
    assertEqual(eu.rows[1].pct:GetText(), "100%")
    assertEqual(eu.rows[4].pct:GetText(), "", "a gray recipe shows no chance")
    NS.ProfessionChooser.Hide(true)
    undo()
    c.fake.restore()
end)

test("chooser: the card previews sit under an amber PREVIEW strip under the title band, and nothing is covered", function()
    -- red under: no strip (the 2026-12-16 test-sim re-look's TS-1: a preview that is not the test mode
    -- wears the test strip, preview-mode; anti-pattern #97), a strip in another flavor, an end mark that
    -- would dismiss the question, or a body left under the strip
    local c, P = setup()
    local NS = c.NS
    local undo = ellesmere(c, {})
    P.list:__fire("OnShow")
    local f = NS.ProfessionChooser.Frame()
    local strip = f.strip
    assertTrue(strip ~= nil, "the chooser carries a strip")
    assertEqual(strip.kind, "test", "the amber test flavor")
    assertEqual(strip.text:GetText(), NS.L["PREVIEW: the cards show sample recipes, not yours."])
    assertTrue(strip:IsShown(), "shown while the chooser shows")
    local _, under = strip:GetPoint(1)
    assertTrue(under == f.titleBar, "docked under the title band")
    assertTrue(strip:GetScript("OnMouseUp") == nil, "no end mark: the × closes it")
    strip:__setGeom(600, 18)   -- the kit answers geometry only where a case arms it
    strip:__fire("OnShow")     -- the dock tells the chooser its offset on each show
    local _, rel, _, _, y = f.body:GetPoint(1)
    assertTrue(rel == f.top, "the body hangs from the chrome's top")
    local h = NS.Constants.CHOOSER.PAD + strip:BodyOffset()
    assertTrue(strip:BodyOffset() > 0, "the strip takes room")
    assertEqual(y, -h, "the body moved down by the strip's height")
    NS.ProfessionChooser.Hide(true)
    undo()
    c.fake.restore()
end)

test("choice: the stand-down takes the chooser down without answering it", function()
    -- red under: the chooser left on screen while TradeCraft stands down, or the stand-down read as ×
    local c, P = setup()
    local NS = c.NS
    local undo = ellesmere(c, {})
    P.list:__fire("OnShow")
    assertTrue(NS.ProfessionChooser.IsShown())
    NS.SetByPath("enabled", false)
    assertFalse(NS.ProfessionChooser.IsShown(), "down")
    assertEqual(NS.GetSetting("profession.owner"), "ask")
    NS.SetByPath("enabled", true)
    undo()
    c.fake.restore()
end)
