-- tests/test_recipe_list.lua — NS.RecipeList (modules/RecipeList.lua): the mats pip on each recipe
-- row of the Professions window and the Have mats filter (the plan's M3; Review Focus 4), the name in
-- its difficulty color, the row's profit and the owned hint. The row's tooltip is
-- tests/test_recipe_list_tip.lua's; the fake Professions window both read is tests/recipelist_env.lua's.
local T = _G.TC_TEST
local test, assertEqual, assertTrue, assertFalse = T.test, T.assertEqual, T.assertTrue, T.assertFalse
local Core = dofile("tests/datacore_env.lua")
local E = dofile("tests/recipelist_env.lua")
local I = Core.IDS
local setup, pip, dimmed, keys = E.setup, E.pip, E.dimmed, E.keys
local difficulty, BANDS, prices, holdings = E.difficulty, E.BANDS, E.prices, E.holdings

test("recipe list: attaches once Blizzard_Professions loads, through the ScrollBox's init callback", function()
    -- red under: hooking at file load, or a second callback on a second Attach
    local c, P = setup()
    assertEqual(#P.inits, 1, "one initializer")
    assertTrue(P.inits[1].box == P.box, "on the recipe list's ScrollBox")
    c.NS.RecipeList:Attach()
    P.load()
    assertEqual(#P.inits, 1, "Attach is idempotent")
    assertTrue(c.NS.RecipeList.Chip() ~= nil, "the Have mats chip is built")
    c.fake.restore()
end)

test("recipe list: pip text per state", function()
    -- red under: one text for every state, or a pip drawn for "none"
    local c, P = setup()
    local NS = c.NS
    c.bags[I.bar], c.bags[I.herb] = 5, 3
    local dagger = P.row(I.dagger)
    assertEqual(pip(c, dagger), "×2", "full")
    local d = NS.RecipeList.Deco(dagger)
    assertEqual(select(1, d.text:GetTextColor()), (NS.SkinColor("tc.pipFull")), "full's text token")
    c.bags[I.vial] = 0
    local potion = P.row(I.potion)
    assertEqual(pip(c, potion), "1/2", "partial: satisfied/total slots")
    local enchant = P.row(I.enchant)
    assertEqual(pip(c, enchant), "0/" .. #NS.RecipeFacts:Get(I.enchant).reagents, "none: 0 of its slots (round 5b)")
    c.bags[I.bar], c.bags[I.herb], c.bags[I.ore] = 0, 2, 4
    c.learn(I.smelt)
    c.bump()
    assertEqual(pip(c, dagger), "+2", "sub: extra crafts through a known sub-recipe")
    assertEqual(select(1, d.text:GetTextColor()), (NS.SkinColor("tc.pipSub")), "sub's text token")
    c.fake.restore()
end)

test("recipe list: the pip's number takes the recipe's difficulty color, the state's color without one", function()
    -- red under: a pip always in its state's color (round 5, the owner: "color code the ×39 ... by
    -- difficulty (e.g. mageweave bandage is currently yellow)")
    local c, P = setup()
    local NS = c.NS
    local RL, Compat = NS.RecipeList, NS.Compat
    c.bags[I.bar], c.bags[I.herb] = 5, 3
    local realTh, realSkill = Compat.RecipeSkillThresholds, Compat.ProfessionSkill
    local th, skill = { orange = 1, yellow = 210, green = 240, gray = 270 }, 233
    Compat.RecipeSkillThresholds = function() return th end
    Compat.ProfessionSkill = function() return skill end
    local dagger = P.row(I.dagger)
    local d = RL.Deco(dagger)
    local e = d.pip.eval
    assertEqual(RL.PipToken(I.dagger, e), "tc.diffYellow", "233 in 210..240: yellow")
    assertEqual(select(1, d.text:GetTextColor()), (NS.SkinColor("tc.diffYellow")), "painted yellow")
    skill = 280
    assertEqual(RL.PipToken(I.dagger, e), "tc.diffGray", "past gray")
    skill = 100
    assertEqual(RL.PipToken(I.dagger, e), "tc.diffOrange")
    th = nil
    assertEqual(RL.PipToken(I.dagger, e), "tc.pipFull", "no thresholds: the state's own color")
    th, skill = { orange = 1, yellow = 210, green = 240, gray = 270 }, nil
    assertEqual(RL.PipToken(I.dagger, e), "tc.pipFull", "no skill (another profession): the state's own color")
    Compat.RecipeSkillThresholds, Compat.ProfessionSkill = realTh, realSkill
    c.fake.restore()
end)

test("recipe list: the pip sits left of the row's label", function()
    -- red under: a pip anchored on the row's right edge, where SkillUpForever draws
    local c, P = setup()
    c.bags[I.bar], c.bags[I.herb] = 5, 3
    local row = P.row(I.dagger)
    local point, rel, relPoint = c.NS.RecipeList.Deco(row).pip:GetPoint(1)
    assertEqual(point, "RIGHT")
    assertTrue(rel == row.Label, "anchored to the label")
    assertEqual(relPoint, "LEFT")
    c.fake.restore()
end)

test("recipe list: header rows (no recipeInfo) untouched", function()
    -- red under: a pip or an overlay built for every row the ScrollBox lays out
    local c, P = setup()
    local header = P.row(nil)
    assertTrue(c.NS.RecipeList.Deco(header) == nil, "no decoration on a header")
    c.NS.RecipeList:SetFilter(true)
    assertTrue(c.NS.RecipeList.Deco(header) == nil, "the filter leaves headers alone")
    c.fake.restore()
end)

test("recipe list: no field written to row", function()
    -- red under: state kept on the Blizzard row (row.tcPip = ...) instead of the weak-keyed table
    local c, P = setup()
    local NS = c.NS
    c.bags[I.bar], c.bags[I.herb] = 5, 3
    local before = { list = keys(P.list), box = keys(P.box) }
    local row, rowData = P.make(I.dagger)
    local header, headerData = P.make(nil)
    local rowBefore, headerBefore = keys(row), keys(header)
    P.init(row, rowData)
    P.init(header, headerData)
    NS.RecipeList:SetFilter(true)
    c.bump()
    NS.RecipeList:SetFilter(false)
    NS.RecipeList:Repaint()
    assertEqual(keys(row), rowBefore, "the recipe row")
    assertEqual(keys(header), headerBefore, "the header row")
    assertEqual(keys(P.list), before.list, "the recipe list frame")
    assertEqual(keys(P.box), before.box, "the ScrollBox")
    assertTrue(NS.RecipeList.Deco(row) ~= nil, "the decoration lives in the side table")
    c.fake.restore()
end)

test("recipe list: linked view untouched", function()
    -- red under: pips drawn on someone else's list, or its recipes written to the known cache
    local c, P = setup()
    local NS = c.NS
    P.linked = true
    P.ids = { I.dagger, I.smelt }
    local calls, real = 0, NS.Craft.Evaluate
    NS.Craft.Evaluate = function(...) calls = calls + 1 return real(...) end
    c.bags[I.bar], c.bags[I.herb] = 5, 3
    local row = P.row(I.dagger)
    c.m.__fireEvent("TRADE_SKILL_LIST_UPDATE")
    c.m.__fireTimers()
    NS.RecipeList:SetFilter(true)
    for _ = 1, 5 do c.m.__fireTimers() end
    NS.Craft.Evaluate = real
    assertTrue(NS.RecipeList.Deco(row) == nil, "no pip on a linked view")
    assertEqual(calls, 0, "nothing evaluated for a linked view")
    assertTrue(next(NS.db.char.known) == nil, "no known-cache write")
    assertFalse(NS.RecipeList.Chip():IsShown(), "the chip hides on a linked view")
    c.fake.restore()
end)

test("recipe list: repaint on BAGS_CHANGED", function()
    -- red under: pips painted only when the ScrollBox lays a row out
    local c, P = setup()
    local row = P.row(I.dagger)
    assertEqual(pip(c, row), "0/2", "nothing held")
    c.bags[I.bar], c.bags[I.herb] = 2, 1
    c.bump()
    assertEqual(pip(c, row), "×1", "repainted after the bag generation bumped")
    c.fake.restore()
end)

test("recipe list: list.pips off hides every pip, on brings them back", function()
    -- red under: the row's setting read nowhere, or a change that waits for the next bag bump
    local c, P = setup()
    c.bags[I.bar], c.bags[I.herb] = 2, 1
    local row = P.row(I.dagger)
    c.NS.SetByPath("list.pips", false)
    assertEqual(pip(c, row), nil, "off")
    -- off with the filter off: nothing can show, so nothing is evaluated
    local calls, real = 0, c.NS.Craft.Evaluate
    c.NS.Craft.Evaluate = function(...) calls = calls + 1 return real(...) end
    P.row(I.dagger)
    c.bump()
    c.NS.Craft.Evaluate = real
    assertEqual(calls, 0, "no evaluation while pips are off and the filter is off")
    c.NS.SetByPath("list.pips", true)
    assertEqual(pip(c, row), "×1", "on")
    c.fake.restore()
end)

test("recipe list: filter dims rows with no pip (default mode)", function()
    -- red under: the filter hiding rows, dimming every row, or dimming through the row's own alpha
    local c, P = setup()
    local NS = c.NS
    assertEqual(NS.GetSetting("list.filterMode"), "dim")
    c.bags[I.bar], c.bags[I.herb] = 5, 3
    local dagger, enchant = P.row(I.dagger), P.row(I.enchant)
    assertFalse(dimmed(c, enchant), "the filter starts off")
    local alphaSet = false
    enchant.SetAlpha = function() alphaSet = true end
    assertTrue(NS.RecipeList:SetFilter(true), "on")
    assertTrue(NS.RecipeList:IsFilterOn())
    assertTrue(dimmed(c, enchant), "a row with no pip is dimmed")
    assertFalse(dimmed(c, dagger), "a row with a pip is not")
    assertFalse(alphaSet, "the row's own alpha is never set")
    NS.RecipeList:SetFilter(false)
    assertFalse(dimmed(c, enchant), "off undims")
    c.fake.restore()
end)

test("recipe list: hide mode dims too, until a safe hiding path is probed", function()
    -- red under: hide mode reaching into the list's data provider
    local c, P = setup()
    c.NS.SetByPath("list.filterMode", "hide")
    local enchant = P.row(I.enchant)
    c.NS.RecipeList:SetFilter(true)
    assertTrue(dimmed(c, enchant), "dimmed under hide mode")
    c.fake.restore()
end)

test("recipe list: the chip toggles the filter and sits above Filter", function()
    -- red under: a chip anchored to nothing, hanging off the list's right edge, or a click that does
    -- not reach SetFilter
    local c, P = setup()
    local chip = c.NS.RecipeList.Chip()
    local point, rel, relPoint = chip:GetPoint(1)
    assertTrue(rel == P.list.FilterDropdown, "anchored to the filter dropdown")
    -- above it, right edges aligned: right of it is the SchematicForm, left of it the search box
    assertEqual(point, "BOTTOMRIGHT")
    assertEqual(relPoint, "TOPRIGHT")
    chip:__fire("OnClick")
    assertTrue(c.NS.RecipeList:IsFilterOn(), "a click turns it on")
    chip:__fire("OnClick")
    assertFalse(c.NS.RecipeList:IsFilterOn(), "a second turns it off")
    c.fake.restore()
end)

test("recipe list: the chip's tooltip opens above it through LibKa0s-Tooltip-1.0", function()
    -- red under: a chip with no hint, or one drawn on GameTooltip by hand
    local c = setup()
    local Tip = c.m.LibStub("LibKa0s-Tooltip-1.0")
    local real, seen = Tip.ShowLines, nil
    Tip.ShowLines = function(el, title, lines, kind) seen = { el = el, title = title, n = #lines, kind = kind } end
    local chip = c.NS.RecipeList.Chip()
    chip:__fire("OnEnter")
    Tip.ShowLines = real
    assertTrue(seen ~= nil and seen.el == chip, "shown for the chip")
    assertEqual(seen.title, c.NS.L["Have mats"])
    assertEqual(seen.kind, "chrome", "attached above the chip")
    c.fake.restore()
end)

test("recipe list: a profile switch repaints the rows", function()
    -- red under: list.pips read only when a row is laid out or the bags change
    local c, P = setup()
    c.bags[I.bar], c.bags[I.herb] = 2, 1
    local row = P.row(I.dagger)
    c.NS.db:SetProfile("Other")
    c.NS.db.profile.list.pips = false
    c.NS.db:SetProfile("Default")
    c.NS.db:SetProfile("Other")
    assertEqual(pip(c, row), nil, "repainted from the new profile")
    c.fake.restore()
end)

test("recipe list: the filter's full pass is time-sliced at about 2 ms a frame", function()
    -- red under: one blocking loop over every recipe on each BAGS_CHANGED
    local c, P = setup()
    local NS, m = c.NS, c.m
    P.ids = { I.smelt, I.smeltAlt, I.potion, I.dagger, I.enchant, I.cycleA, I.cycleB }
    c.bags[I.ore], c.bags[I.bar], c.bags[I.herb] = 4, 5, 3
    local real = NS.Craft.Evaluate
    local perFrame, frames = 0, {}
    NS.Craft.Evaluate = function(...)
        m.__profileMs = m.__profileMs + 1   -- each evaluation costs 1 ms here
        perFrame = perFrame + 1
        return real(...)
    end
    NS.RecipeList:SetFilter(true)
    for _ = 1, 20 do
        perFrame = 0
        if m.__fireTimers() == 0 then break end
        if perFrame > 0 then frames[#frames + 1] = perFrame end
    end
    NS.Craft.Evaluate = real
    assertTrue(#frames >= 3, "spread over several frames: " .. #frames)
    for i, n in ipairs(frames) do assertTrue(n <= 2, ("frame %d evaluated %d"):format(i, n)) end
    -- smelt (4 ore), smeltAlt (ore x2), dagger (bars and herb), potion partial (herb) have a pip
    assertEqual(NS.RecipeList.Count(), 4, "the pass counted every recipe with a pip")
    assertTrue(NS.RecipeList.Chip().Text:GetText():find("4", 1, true) ~= nil, "the chip shows the count")
    c.fake.restore()
end)

test("recipe list: a bag change restarts the pass instead of stacking a second", function()
    -- red under: every BAGS_CHANGED starting its own pass alongside the last
    local c, P = setup()
    local NS, m = c.NS, c.m
    P.ids = { I.smelt, I.smeltAlt, I.potion, I.dagger }
    c.bags[I.ore], c.bags[I.bar], c.bags[I.herb] = 4, 5, 3
    NS.RecipeList:SetFilter(true)
    -- two bag changes before the pass has run: each restarts it
    NS.bus:SendMessage(NS.MSG.BAGS_CHANGED, 1)
    NS.bus:SendMessage(NS.MSG.BAGS_CHANGED, 2)
    local calls, real = 0, NS.Craft.Evaluate
    NS.Craft.Evaluate = function(...) calls = calls + 1 return real(...) end
    for _ = 1, 20 do
        if m.__fireTimers() == 0 then break end
    end
    NS.Craft.Evaluate = real
    assertEqual(calls, #P.ids, "one pass over the learned recipes, not one per trigger")
    assertEqual(NS.RecipeList.Count(), 4)
    c.fake.restore()
end)

test("recipe list: a repaint is one rows bracket and a pass slice one filter bracket", function()
    -- red under: a repaint or a slice outside its perf bracket
    local c, P = setup()
    local NS = c.NS
    local seen, realNote = {}, NS.Perf.Note
    NS.Perf.Note = function(key) seen[key] = (seen[key] or 0) + 1 end
    NS.Perf.on = true
    P.ids = { I.dagger }
    P.row(I.dagger)
    NS.RecipeList:Repaint()
    NS.RecipeList:SetFilter(true)
    for _ = 1, 5 do c.m.__fireTimers() end
    NS.Perf.on = false
    NS.Perf.Note = realNote
    assertTrue((seen.rows or 0) >= 1, "rows was never reached")
    assertTrue((seen.filter or 0) >= 1, "filter was never reached")
    c.fake.restore()
end)

test("recipe list: disabled → callback no-ops (latch)", function()
    -- red under: the init callback still painting while stood down on the refused-unregister path
    -- (this fake has no ScrollBoxListMixin, so Compat.RemoveRowInitializer answers false, the
    -- initializer stays registered and only its stood-down gate keeps the row bare)
    local c, P = setup()
    local NS = c.NS
    c.bags[I.bar], c.bags[I.herb] = 5, 3
    local row = P.row(I.dagger)
    NS.RecipeList:SetFilter(true)
    NS.SetByPath("enabled", false)
    assertTrue(NS.IsStoodDown())
    local d = NS.RecipeList.Deco(row)
    assertFalse(d.holder:IsShown(), "the stand-down hides every decoration")
    assertFalse(NS.RecipeList.Chip():IsShown(), "and the chip")
    local late = P.row(I.dagger)
    assertTrue(NS.RecipeList.Deco(late) == nil, "a row laid out while stood down is left alone")
    assertFalse(NS.RecipeList:IsFilterOn(), "the filter is off while stood down")
    NS.SetByPath("enabled", true)
    assertEqual(pip(c, row), "×2", "the stand-up repaints")
    assertTrue(NS.RecipeList.Chip():IsShown(), "and shows the chip")
    c.fake.restore()
end)

test("recipe list: the older initializer shape (frame, elementData) paints too", function()
    -- red under: an initializer that reads only one of the two ScrollUtil call shapes
    local c, P = setup()
    c.bags[I.bar], c.bags[I.herb] = 5, 3
    P.legacy = true
    local legacy = P.row(I.dagger)
    P.legacy = false
    local live = P.row(I.dagger)
    assertEqual(pip(c, legacy), "×2", "(frame, elementData)")
    assertEqual(pip(c, live), "×2", "(owner, frame, elementData)")
    c.fake.restore()
end)

test("recipe list: a switch to a linked view hides the chip with the filter off, and refuses it", function()
    -- red under: the chip repainted only by a pass (the filter on), or SetFilter on someone else's list
    local c, P = setup()
    local NS = c.NS
    local chip = NS.RecipeList.Chip()
    assertTrue(chip:IsShown(), "shown on your own profession")
    P.linked = true
    c.m.__fireEvent("TRADE_SKILL_DATA_SOURCE_CHANGED")
    assertFalse(chip:IsShown(), "hidden on a linked view")
    assertFalse(NS.RecipeList:SetFilter(true), "turning the filter on is refused")
    assertFalse(NS.RecipeList:IsFilterOn(), "and it stays off")
    P.linked = false
    c.m.__fireEvent("TRADE_SKILL_DATA_SOURCE_CHANGED")
    assertTrue(chip:IsShown(), "back on your own profession")
    c.fake.restore()
end)

test("recipe list: a hidden list costs nothing on a bag change, and repaints when shown", function()
    -- red under: the session filter repainting and passing over a closed window on every bag change
    local c, P = setup()
    local NS, m = c.NS, c.m
    P.ids = { I.dagger, I.smelt }
    local row = P.row(I.dagger)
    NS.RecipeList:SetFilter(true)
    for _ = 1, 10 do if m.__fireTimers() == 0 then break end end
    P.list:Hide()
    local calls, real = 0, NS.Craft.Evaluate
    NS.Craft.Evaluate = function(...) calls = calls + 1 return real(...) end
    c.bags[I.bar], c.bags[I.herb] = 2, 1
    c.bump()
    for _ = 1, 10 do if m.__fireTimers() == 0 then break end end
    NS.Craft.Evaluate = real
    assertEqual(calls, 0, "no row repaint and no pass while the list is hidden")
    assertEqual(pip(c, row), "0/2", "the row is stale while hidden")
    P.list:Show()
    P.list:__fire("OnShow")
    assertEqual(pip(c, row), "×1", "the OnShow repaints the rows")
    for _ = 1, 10 do if m.__fireTimers() == 0 then break end end
    assertEqual(NS.RecipeList.Count(), 1, "and runs the pass")
    c.fake.restore()
end)

test("recipe list: a recipe not learned shows its pip but is dimmed and not counted, so the dim and the count agree", function()
    -- red under: an unlearned recipe counted as one you can craft (round 5b: every row shows its pip)
    local c, P = setup()
    local NS, m = c.NS, c.m
    c.bags[I.bar], c.bags[I.herb] = 5, 3
    P.unlearned[I.dagger] = true
    P.ids = { I.dagger }
    local row = P.row(I.dagger)
    assertEqual(pip(c, row), "×2", "its pip shows (round 5b)")
    NS.RecipeList:SetFilter(true)
    for _ = 1, 10 do if m.__fireTimers() == 0 then break end end
    assertTrue(dimmed(c, row), "dimmed under the filter")
    assertEqual(NS.RecipeList.Count(), 0, "and not counted")
    c.fake.restore()
end)

test("recipe list: the pass waits for the list to be ready, then counts", function()
    -- red under: a pass that reads an empty list once and shows "Have mats (0)" until the next bag change
    local c, P = setup()
    local NS, m = c.NS, c.m
    c.bags[I.bar], c.bags[I.herb] = 5, 3
    P.ids = { I.dagger }
    P.ready = false
    NS.RecipeList:SetFilter(true)
    m.__fireTimers()
    m.__fireTimers()
    assertTrue(NS.RecipeList.Count() == nil, "no count while the list is not ready")
    assertEqual(NS.RecipeList.Chip().Text:GetText(), NS.L["Have mats"], "the chip reads plain Have mats")
    P.ready = true
    for _ = 1, 10 do if m.__fireTimers() == 0 then break end end
    assertEqual(NS.RecipeList.Count(), 1, "counted once ready")
    c.fake.restore()
end)

test("recipe list: the pass gives up waiting after a few tries", function()
    -- red under: a list that never readies rescheduling the pass forever
    local c, P = setup()
    local m = c.m
    P.ready = false
    c.NS.RecipeList:SetFilter(true)
    local fired = 0
    for _ = 1, 30 do
        if m.__fireTimers() == 0 then break end
        fired = fired + 1
    end
    assertTrue(fired <= c.NS.Constants.RECIPE_LIST.READY_TRIES + 1, "stopped after " .. fired)
    c.fake.restore()
end)

test("recipe list: a timer left over a stand-down does not start a second pass", function()
    -- red under: the stand-down dropping the pass's handle without canceling it, and a stale step
    -- adopting the live pass's slot
    local c, P = setup()
    local NS, m = c.NS, c.m
    P.ids = { I.smelt, I.smeltAlt, I.potion, I.dagger }
    c.bags[I.ore], c.bags[I.bar], c.bags[I.herb] = 4, 5, 3
    NS.RecipeList:SetFilter(true)
    -- a stand-down that cancels timers selectively (not every timer the addon holds)
    local realCancelAll = NS.addon.CancelAllTimers
    NS.addon.CancelAllTimers = function() end
    NS.SetByPath("enabled", false)
    NS.SetByPath("enabled", true)
    NS.addon.CancelAllTimers = realCancelAll
    NS.RecipeList:SetFilter(true)
    local calls, real = 0, NS.Craft.Evaluate
    NS.Craft.Evaluate = function(...) calls = calls + 1 return real(...) end
    for _ = 1, 20 do if m.__fireTimers() == 0 then break end end
    NS.Craft.Evaluate = real
    assertEqual(calls, #P.ids, "one pass")
    c.fake.restore()
end)

test("recipe list: a hook that failed is tried again on the next data-source change", function()
    -- red under: Attach latching `requested` before the hook succeeded, losing pips for the session
    local c, P = setup({ noList = true })
    local NS = c.NS
    assertFalse(NS.RecipeList:IsAttached(), "no list yet: not attached")
    P.build()
    c.m.__fireEvent("TRADE_SKILL_DATA_SOURCE_CHANGED")
    assertTrue(NS.RecipeList:IsAttached(), "attached on the retry")
    assertEqual(#P.inits, 1, "one initializer")
    c.fake.restore()
end)

test("recipe list: the whole recipe name takes its difficulty color, the client's own back without one", function()
    -- red under: only the pip colored (round 5b, the owner: "make the entire recipe name colored by
    -- difficulty"), a color lost to the client's own OnLeave, or a name left recolored with no band
    local c, P = setup()
    local NS = c.NS
    local diff = difficulty(c, BANDS, 233)
    local row, data = P.make(I.dagger)
    row.Label:SetTextColor(0.9, 0.9, 0.9)                 -- the client's own color
    row:SetScript("OnLeave", function(self) self.Label:SetTextColor(0.9, 0.9, 0.9) end)
    P.init(row, data)
    local yr = NS.SkinColor("tc.diffYellow")
    assertEqual(select(1, row.Label:GetTextColor()), yr, "233 in 210..240: the name is yellow")
    E.hover(c, row, "OnEnter")
    E.hover(c, row, "OnLeave")                            -- the pointer leaves: the poll's leave (TC-37)
    row:__fire("OnLeave")                                 -- the client resets it, after ours
    P.tick()                                              -- the next tick paints it again
    assertEqual(select(1, row.Label:GetTextColor()), yr, "still yellow after the row's own OnLeave")
    diff.th = nil
    P.init(row, data)
    assertEqual(select(1, row.Label:GetTextColor()), 0.9, "no thresholds: the client's own color back")
    diff.th = BANDS
    P.init(row, data)
    NS.SetByPath("enabled", false)
    assertEqual(select(1, row.Label:GetTextColor()), 0.9, "the stand-down gives the client's color back")
    diff.restore()
    c.fake.restore()
end)

test("recipe list: a name the client recolors with no init is painted again by the poll (TC-39)", function()
    -- red under: the name left in the client's color until the pointer crosses the row (2026-12-14,
    -- the owner: Barbaric Harness drew white with its pip green, and turned green only on a hover)
    local c, P = setup()
    local NS = c.NS
    local diff = difficulty(c, BANDS, 233)
    local row, data = P.make(I.dagger)
    row.Label:SetTextColor(0.9, 0.9, 0.9)                 -- the client's own color
    P.init(row, data)
    local yr = NS.SkinColor("tc.diffYellow")
    assertEqual(select(1, row.Label:GetTextColor()), yr, "painted on init")
    row.Label:SetTextColor(0.9, 0.9, 0.9)                 -- the client again, no init callback
    P.tick()                                              -- a second: past NAME_RECHECK
    assertEqual(select(1, row.Label:GetTextColor()), yr, "the poll painted it again, no hover")
    NS.SetByPath("enabled", false)
    assertEqual(select(1, row.Label:GetTextColor()), 0.9, "the stand-down still gives the client's color back")
    diff.restore()
    c.fake.restore()
end)

test("recipe list: the name recheck leaves the hovered row in the client's hover color and repaints the others (TC-39)", function()
    -- red under: a recheck that repaints the hovered row too, fighting the client's own hover color
    -- every NAME_RECHECK while the pointer rests on it (the 2026-12-14 test-sim re-look's TS-4)
    local c, P = setup()
    local NS = c.NS
    local diff = difficulty(c, BANDS, 245)
    local hoveredRow, hoveredData = P.make(I.dagger)
    local other, otherData = P.make(I.potion)
    P.init(hoveredRow, hoveredData)
    P.init(other, otherData)
    local gr = NS.SkinColor("tc.diffGreen")
    assertEqual(select(1, hoveredRow.Label:GetTextColor()), gr, "245 in 240..270: green")
    assertEqual(select(1, other.Label:GetTextColor()), gr, "the other row green too")
    E.hover(c, hoveredRow, "OnEnter")                     -- the pointer rests on the first row
    hoveredRow.Label:SetTextColor(0.9, 0.9, 0.9)          -- the client's hover color
    other.Label:SetTextColor(0.9, 0.9, 0.9)               -- the client again, no init, on a row not hovered
    P.tick()                                              -- a second: past NAME_RECHECK, the pointer still there
    assertEqual(select(1, hoveredRow.Label:GetTextColor()), 0.9, "the hovered row keeps the client's color")
    assertEqual(select(1, other.Label:GetTextColor()), gr, "the other row is green again")
    diff.restore()
    c.fake.restore()
end)

test("recipe list: our own color read back a channel step off is still ours (TC-39)", function()
    -- red under: a client reading GetTextColor back at 8 bits a channel, taken for the client's own
    -- color, so the stand-down kept ours
    local c, P = setup()
    local NS = c.NS
    local diff = difficulty(c, BANDS, 233)
    local row, data = P.make(I.dagger)
    row.Label:SetTextColor(0.9, 0.9, 0.9)
    P.init(row, data)
    local r, g, b = row.Label:GetTextColor()
    row.Label:SetTextColor(r + 1 / 255, g - 1 / 255, b)   -- ours, at the client's precision
    P.init(row, data)                                     -- a reused row's init reads it back
    NS.SetByPath("enabled", false)
    assertEqual(select(1, row.Label:GetTextColor()), 0.9, "the client's own color, not ours, comes back")
    diff.restore()
    c.fake.restore()
end)

test("recipe list: every recipe row with reagents carries a pip, `0/N` when the bags hold none", function()
    -- red under: a pip only where some mat is held (round 5b, the owner: "show the prefix for all
    -- recipe rows")
    local c, P = setup()
    local NS = c.NS
    local enchant = P.row(I.enchant)
    local total = #NS.RecipeFacts:Get(I.enchant).reagents
    assertEqual(pip(c, enchant), NS.L["%d/%d"]:format(0, total), "none: 0 of its slots")
    NS.RecipeList:SetFilter(true)
    assertTrue(dimmed(c, enchant), "still dimmed by Have mats: nothing to craft with")
    c.fake.restore()
end)

test("recipe list: each recipe row shows its profit per craft at its right, the auction house's first, a loss in danger", function()
    -- red under: no profit on the row (round 5b, the owner: "on the RHS of this element (for every row)
    -- put the profit/loss made by crafting this (per craft) ... AH price if available, else vendor")
    local c, P = setup()
    local NS = c.NS
    local restore = prices(c, 1, 500)
    local row, data = P.make(I.dagger)
    P.init(row, data)
    local d = NS.RecipeList.Deco(row)
    local p = NS.RecipeCard.Profit(I.dagger)
    assertEqual(p.bestSource, "auction")
    assertEqual(d.profit:GetText(), NS.TreeCard.Coins(p.best), "the auction profit")
    local pt, rel, rp = d.profit:GetPoint(1)
    assertTrue(pt == "RIGHT" and rel == row and rp == "RIGHT", "right-aligned on the row")
    assertEqual(d.profit:GetJustifyH(), "RIGHT")
    restore()
    restore = prices(c, 1, nil)
    P.init(row, data)
    p = NS.RecipeCard.Profit(I.dagger)
    assertEqual(p.bestSource, "vendor", "no auction data: the vendor's")
    assertTrue(p.best < 0, "a loss at 1c")
    assertEqual(d.profit:GetText(), NS.TreeCard.Coins(p.best))
    assertEqual(select(1, d.profit:GetTextColor()), (NS.SkinColor("sem.danger")), "a loss in danger")
    restore()
    restore = prices(c, nil, nil)
    P.init(row, data)
    assertFalse(d.profit:IsShown(), "no sale price: nothing")
    restore()
    c.fake.restore()
end)

test("recipe list: with Loot History, a hint right after the name reads the crafts from everything owned, its icons saying where", function()
    -- red under: no hint where the bank and an alt make crafts the bags cannot (TradeCraft #1, #3,
    -- the owner's option A), a hint where owning more makes no more, or the pip itself counting the bank
    local c, P = setup()
    local NS = c.NS
    local H = NS.Holdings
    c.bags[I.bar], c.bags[I.herb] = 2, 0
    local restore = holdings(c, { [I.herb] = { Me = { bank = 2 }, Alt = { bags = 1 } } })
    local row, data = P.make(I.dagger)
    P.init(row, data)
    local d = NS.RecipeList.Deco(row)
    assertTrue(d.pip:IsShown(), "the pip")
    assertEqual(d.text:GetText(), "1/2", "the pip still counts the bags")
    assertTrue(d.hint:IsShown(), "the hint shows")
    local text = d.hint:GetText()
    assertTrue(text:find(H.Mark("bank"), 1, true) ~= nil, "the bank icon: " .. text)
    assertTrue(text:find(H.Mark("alts"), 1, true) ~= nil, "the alts icon: " .. text)
    assertTrue(text:find(NS.L["×%d"]:format(1), 1, true) ~= nil, "bars 2 / 2 = 1 craft owned: " .. text)
    -- round 5d, the owner: right after the recipe's name, one space on, not at the row's right
    rawset(row.Label, "GetStringWidth", function() return 120 end)
    rawset(row.Label, "GetWidth", function() return 200 end)
    P.init(row, data)
    local pt, rel, rp, x = d.hint:GetPoint(1)
    assertTrue(pt == "LEFT" and rel == row.Label and rp == "LEFT", "anchored on the name's left")
    assertEqual(x, 120 + NS.Constants.RECIPE_LIST.HINT_GAP, "one space past the name's text")
    rawset(row.Label, "GetStringWidth", function() return 400 end)
    P.init(row, data)
    x = select(4, d.hint:GetPoint(1))
    assertEqual(x, 200 + NS.Constants.RECIPE_LIST.HINT_GAP, "a cut name: past the label's width")
    restore()
    restore = holdings(c, {})
    NS.Holdings:Changed()
    c.m.__fireTimers()
    P.init(row, data)
    assertFalse(d.hint:IsShown(), "owning more makes no more: no hint")
    restore()
    P.init(row, data)
    assertFalse(d.hint:IsShown(), "no Loot History: no hint")
    c.fake.restore()
end)

test("recipe list: the client's [N] count after the name is hidden while our pip shows, and given back", function()
    -- red under: the client's `Linen Bandage [16]` drawn beside our `×16` pip (the owner: "our prefix
    -- denotes this already"), or the count left hidden with pips off or on the stand-down
    local c, P = setup()
    local NS = c.NS
    c.bags[I.bar], c.bags[I.herb] = 5, 3
    local row, data = P.make(I.dagger)
    row.Count = row:CreateFontString(nil, "OVERLAY")
    local alpha = 1
    rawset(row.Count, "SetAlpha", function(_, a) alpha = a end)
    rawset(row.Count, "GetAlpha", function() return alpha end)
    P.init(row, data)
    assertTrue(NS.RecipeList.Deco(row).pip:IsShown(), "our pip")
    assertEqual(alpha, 0, "the client's count hidden")
    NS.SetByPath("list.pips", false)
    assertEqual(alpha, 1, "pips off: the client's count back")
    NS.SetByPath("list.pips", true)
    assertEqual(alpha, 0, "pips on: hidden again")
    NS.RecipeList.RestoreNames()
    assertEqual(alpha, 1, "the stand-down gives it back")
    c.fake.restore()
end)

test("recipe list: every pip draws in one pinned font and size, ×N and a/b alike", function()
    -- red under: the client's font family picking another face for `×8` than for `1/3` (round 5d, the
    -- owner: "make them the same - the correct size is the x8 size")
    local c, P = setup()
    local NS = c.NS
    local LIST = NS.Constants.RECIPE_LIST
    local realFont = _G.GameFontHighlightSmall
    rawset(_G, "GameFontHighlightSmall", { GetFont = function() return "Fonts\\FIXTURE.TTF", 10, "" end })
    local function fontOf(recipeID)
        local row, data = P.make(recipeID)
        local seen
        local d
        P.init(row, data)
        d = NS.RecipeList.Deco(row)
        rawset(d.text, "SetFont", function(_, path, size, flags) seen = { path, size, flags } end)
        P.init(row, data)
        return seen, d.text:GetText()
    end
    c.bags[I.ore] = 5
    local full, fullText = fontOf(I.smelt)
    c.bags[I.herb], c.bags[I.vial] = 2, 0
    local part, partText = fontOf(I.potion)
    assertTrue(fullText:find("×", 1, true) ~= nil and partText:find("/", 1, true) ~= nil, fullText .. " " .. partText)
    assertTrue(full ~= nil and part ~= nil, "a pinned font on both")
    assertEqual(full[2], LIST.PIP_FONT_SIZE, "the ×N size")
    assertEqual(part[2], LIST.PIP_FONT_SIZE, "the a/b size, the same")
    assertEqual(full[1], part[1], "one face")
    rawset(_G, "GameFontHighlightSmall", realFont)
    c.fake.restore()
end)

-- ── the row's right-click menu (R9-TC1) ─────────────────────────────────────────────────────

-- Menu.ModifyMenu as Blizzard_Menu/Menu.lua:2767 takes it: a tag and a callback, kept per tag; the
-- recipe row's menu is MenuUtil.CreateContextMenu(button, ...) with rootDescription:SetTag(
-- "MENU_PROFESSIONS_RECIPE_LIST_FAVORITE") (Blizzard_ProfessionsRecipeList.lua:64-65), and every
-- callback for the tag is run with (ownerRegion, rootDescription) after the game's own entries.
local function fakeMenu(c)
    local M = { byTag = {} }
    c.m.Menu = { ModifyMenu = function(tag, fn)
        M.byTag[tag] = M.byTag[tag] or {}
        table.insert(M.byTag[tag], fn)
    end }
    -- open the menu on `owner`: a root with the game's own Set Favorite, then every registered callback
    function M.open(owner)
        local root = { calls = {} }
        function root:CreateButton(text, onClick)
            local b = { text = text, onClick = onClick, enabled = true }
            b.SetEnabled = function(btn, on) btn.enabled = on end
            self.calls[#self.calls + 1] = b
            return b
        end
        function root:CreateDivider() self.calls[#self.calls + 1] = { divider = true } end
        root:CreateButton("Set Favorite", function() end)
        for _, fn in ipairs(M.byTag[c.NS.RecipeList.MENU_TAG] or {}) do fn(owner, root) end
        return root.calls
    end
    return M
end

-- A recipe row as the ScrollBox hands it to the menu: the frame, its GetElementData the node.
local function menuRow(P, recipeID)
    local frame, data = P.make(recipeID)
    rawset(frame, "GetElementData", function() return data end)
    P.init(frame, data)
    return frame
end

local function captureBus(c)
    local got = {}
    local target = c.NS.NewBusTarget()
    for _, msg in ipairs({ "SHOP_ADD", "TRACK_ADD" }) do
        target:RegisterMessage(c.NS.MSG[msg], function(_, ...)
            got[msg] = got[msg] or {}
            table.insert(got[msg], { ... })
        end)
    end
    return got
end

test("recipe list: the row's right-click menu gains a divider, Add to shopping list and Add to tracker after the game's own", function()
    -- red under: a recipe row whose menu is the game's alone (R9-TC1, the owner: the two actions on
    -- the recipe list's right-click), or our entries above the game's
    local c, P = setup()
    local NS, L = c.NS, c.NS.L
    local M = fakeMenu(c)
    assertTrue(NS.RecipeList.HookMenu(), "hooked")
    assertTrue(NS.RecipeList.HookMenu(), "again: still hooked")
    assertEqual(#(M.byTag["MENU_PROFESSIONS_RECIPE_LIST_FAVORITE"] or {}), 1, "one callback on the recipe row's tag, once")
    local got = captureBus(c)
    local calls = M.open(menuRow(P, I.dagger))
    assertEqual(#calls, 4, "the game's entry, a divider and our two")
    assertEqual(calls[1].text, "Set Favorite", "the game's own first")
    assertTrue(calls[2].divider == true, "then a divider")
    assertEqual(calls[3].text, L["Add to shopping list"])
    assertEqual(calls[4].text, L["Add to tracker"])
    assertTrue(calls[3].enabled and calls[4].enabled, "a learned recipe: both live")
    calls[3].onClick()
    calls[4].onClick()
    assertEqual(got.SHOP_ADD[1][1], I.dagger, "SHOP_ADD the row's recipe")
    assertEqual(got.SHOP_ADD[1][2], 1, "one craft")
    assertEqual(got.TRACK_ADD[1][1], I.dagger, "TRACK_ADD the row's recipe")
    assertEqual(got.TRACK_ADD[1][2], 1, "one craft")
    c.fake.restore()
end)

test("recipe list: the row menu's two entries are gray on an unlearned recipe and send nothing", function()
    -- red under: an unlearned recipe offered to the shopping list or the tracker (the Recipe tree's
    -- rule: only a learned recipe is added)
    local c, P = setup()
    local NS = c.NS
    local M = fakeMenu(c)
    NS.RecipeList.HookMenu()
    local got = captureBus(c)
    P.unlearned[I.potion] = true
    local calls = M.open(menuRow(P, I.potion))
    assertEqual(#calls, 4, "still offered")
    assertFalse(calls[3].enabled, "Add to shopping list disabled")
    assertFalse(calls[4].enabled, "Add to tracker disabled")
    calls[3].onClick()
    calls[4].onClick()
    assertTrue(got.SHOP_ADD == nil and got.TRACK_ADD == nil, "nothing sent")
    c.fake.restore()
end)

test("recipe list: the row menu adds nothing on a header, a linked view or while stood down, and its pick after a stand-down sends nothing", function()
    -- red under: entries on a category header, on a linked or guild profession, or a stood-down addon
    -- still writing the shopping list
    local c, P = setup()
    local NS = c.NS
    local M = fakeMenu(c)
    NS.RecipeList.HookMenu()
    local got = captureBus(c)
    assertEqual(#M.open(menuRow(P, nil)), 1, "a header: the game's alone")
    P.linked = true
    assertEqual(#M.open(menuRow(P, I.dagger)), 1, "a linked view: the game's alone")
    P.linked = false
    local calls = M.open(menuRow(P, I.dagger))
    NS.SetByPath("enabled", false)
    calls[3].onClick()
    assertTrue(got.SHOP_ADD == nil, "a pick after the stand-down sends nothing")
    assertEqual(#M.open(menuRow(P, I.dagger)), 1, "stood down: the game's alone")
    NS.SetByPath("enabled", true)
    assertEqual(#M.open(menuRow(P, I.dagger)), 4, "back")
    c.fake.restore()
end)

test("recipe list: without Menu.ModifyMenu the row menu is left alone and nothing errors", function()
    -- red under: a client with no Blizzard_Menu (or an older one) erroring at the hook
    local c = setup()
    c.m.Menu = nil
    assertFalse(c.NS.RecipeList.HookMenu(), "not hooked")
    c.m.Menu = {}
    assertFalse(c.NS.RecipeList.HookMenu(), "a Menu with no ModifyMenu: not hooked")
    c.fake.restore()
end)

-- ── beside EllesmereUI's profession restyle (R9-TC3) ────────────────────────────────────────

-- EllesmereUI's restyle (EllesmereUIBlizzardSkin, Frames/EUI_BlizzardSkin_ProfessionTabs.lua) drawing
-- this session or not, as Compat.EllesmereProfessions answers; the list's next repaint reads it, and
-- with the profile unanswered the rows step aside. Its reads and the choice are
-- tests/test_profession_choice.lua's.
local function eui(c, on)
    c.NS.Compat.EllesmereProfessions = function() return on end
    c.NS.RecipeList:Repaint()
end

test("recipe list: under EllesmereUI's profession restyle the row draws no profit, and its tooltip still has it", function()
    -- red under: TradeCraft's profit drawn over EllesmereUI's difficulty dot and chance column at the
    -- row's right (round 9, the owner's ruling B: step aside)
    local c, P = setup()
    local NS, L = c.NS, c.NS.L
    local restore = prices(c, 1, 500)
    eui(c, true)
    local row = P.row(I.dagger)
    local d = NS.RecipeList.Deco(row)
    assertFalse(d.profit:IsShown(), "no profit on the row")
    assertEqual(d.profit:GetText(), "", "and no width")
    local lines = {}
    local Tip = c.m.LibStub("LibKa0s-Tooltip-1.0")
    local real = Tip.ShowLines
    Tip.ShowLines = function(_, _, l) lines = l or {} end
    P.pointer = row
    P.tick()
    Tip.ShowLines = real
    local seen = false
    for _, ln in ipairs(lines) do
        if type(ln) == "table" and (ln.left == L["Auction profit"] or ln.left == L["Vendor profit"]) then seen = true end
    end
    assertTrue(seen, "the row tooltip keeps the profit lines")
    eui(c, false)
    P.init(row, P.rows[#P.rows].data)
    assertTrue(d.profit:IsShown(), "without the restyle the profit is back")
    restore()
    c.fake.restore()
end)

test("recipe list: under EllesmereUI's restyle the pip stands at the row's right, clear of the skill-up mark and EllesmereUI's icon", function()
    -- red under: the pip left of the label, where EllesmereUI's 14 px recipe icon now sits right of
    -- the client's SkillUps mark, covering the icon and half the mark (round 9, ruling B)
    local c, P = setup()
    local NS = c.NS
    local LIST = NS.Constants.RECIPE_LIST
    c.bags[I.bar], c.bags[I.herb] = 5, 3
    local row = P.row(I.dagger)
    local d = NS.RecipeList.Deco(row)
    local pt, rel, rp, x = d.pip:GetPoint(1)
    assertTrue(pt == "RIGHT" and rel == row.Label and rp == "LEFT" and x == -LIST.PIP_GAP, "without it: left of the label")
    eui(c, true)
    P.init(row, P.rows[#P.rows].data)
    pt, rel, rp, x = d.pip:GetPoint(1)
    assertTrue(pt == "RIGHT" and rel == d.holder and rp == "RIGHT", "with it: on the row's right (our holder is the row's size)")
    assertEqual(x, -LIST.EUI_PIP_RIGHT, "left of EllesmereUI's dot and chance column")
    assertTrue(d.pip:IsShown(), "still drawn")
    eui(c, false)
    P.init(row, P.rows[#P.rows].data)
    pt, rel, rp, x = d.pip:GetPoint(1)
    assertTrue(pt == "RIGHT" and rel == row.Label and rp == "LEFT" and x == -LIST.PIP_GAP, "back left of the label")
    c.fake.restore()
end)

-- ── the row's parts, each with its own switch (the 2026-12-30 settings review, D-4) ─────────

test("recipe list: Show profit per craft hides the profit alone, and Color names by difficulty the name's color alone; both need the pips", function()
    -- red under: no settings, either one hiding the pip or the other's mark, a name left in our color, a
    -- profile switch that keeps the old profile's answer, or a setting read again for every row
    local c, P = setup()
    local NS = c.NS
    local RL = NS.RecipeList
    c.bags[I.bar], c.bags[I.herb] = 5, 3
    difficulty(c, BANDS, 233)
    local real = NS.RecipeCard.Profit
    NS.RecipeCard.Profit = function() return { best = 250 } end
    local row = P.row(I.dagger)
    row.Label:SetTextColor(0.5, 0.5, 0.5, 1)
    RL:Repaint()
    local d = RL.Deco(row)
    local function named() return (row.Label:GetTextColor()) == (NS.SkinColor("tc.diffYellow")) end
    for _, path in ipairs({ "list.profit", "list.diffColors" }) do
        local schema = NS.FindSchemaRow(path)
        assertTrue(schema ~= nil and schema.default == true, path .. " starts on")
        assertFalse(schema.disabledIf(), path .. " is live with the pips on")
    end
    assertTrue(d.profit:IsShown() and named(), "both by default, as before")
    NS.SetByPath("list.profit", false)
    assertFalse(d.profit:IsShown(), "no profit")
    assertTrue(d.pip:IsShown() and named(), "the pip and the color stay")
    NS.SetByPath("list.profit", true)
    NS.SetByPath("list.diffColors", false)
    assertEqual((row.Label:GetTextColor()), 0.5, "the game's own color given back")
    assertTrue(d.pip:IsShown() and d.profit:IsShown(), "the pip and the profit stay")
    assertEqual((d.text:GetTextColor()), (NS.SkinColor("tc.diffYellow")), "the pip's number keeps its color")
    local reads, get = 0, NS.GetSetting
    NS.GetSetting = function(path, ...)
        if path == "list.profit" or path == "list.diffColors" then reads = reads + 1 end
        return get(path, ...)
    end
    P.row(I.potion)
    P.row(I.enchant)
    NS.GetSetting = get
    assertEqual(reads, 0, "a row laid out reads neither")
    NS.db:SetProfile("Other")
    assertTrue(named(), "the other profile's own answer")
    NS.SetByPath("list.pips", false)
    assertTrue(NS.FindSchemaRow("list.profit").disabledIf() and NS.FindSchemaRow("list.diffColors").disabledIf(),
        "both dim with the pips off")
    RL:SetFilter(true)
    assertFalse(named(), "and the filter alone colors no name")
    NS.RecipeCard.Profit = real
    c.fake.restore()
end)
