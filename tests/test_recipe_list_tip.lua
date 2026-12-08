-- tests/test_recipe_list_tip.lua — the recipe row's tooltip (modules/RecipeList.lua, THE ROW'S
-- TOOLTIP): its hooks on the row and the prefix, its title and reagent lines, the mini skill bar, the
-- one width, the profit lines, the bank and alts prefixes and its placement beside the Professions
-- window. The fake Professions window is tests/recipelist_env.lua's.
local T = _G.TC_TEST
local test, assertEqual, assertTrue, assertFalse = T.test, T.assertEqual, T.assertTrue, T.assertFalse
local Core = dofile("tests/datacore_env.lua")
local E = dofile("tests/recipelist_env.lua")
local I = Core.IDS
local setup = E.setup
local difficulty, BANDS, prices, holdings = E.difficulty, E.BANDS, E.prices, E.holdings

test("recipe list: the row tooltip survives the client re-setting the row's OnEnter, hooked once per script", function()
    -- red under: a one-time HookScript the client's re-init SetScript("OnEnter") drops (round 5, the
    -- owner: no tooltip on Forever), or a re-hook on every init that stacks the tooltip
    local c, P = setup()
    local NS = c.NS
    local RL = NS.RecipeList
    c.bags[I.bar], c.bags[I.herb], c.bags[I.vial] = 5, 3, 0
    local row, data = P.make(I.potion)
    row.Label:SetText("Fixture Potion")
    P.init(row, data)
    local Tip = c.m.LibStub("LibKa0s-Tooltip-1.0")
    local real, shown = Tip.ShowLines, 0
    Tip.ShowLines = function() shown = shown + 1 end
    row:SetScript("OnEnter", function() end)   -- the client's initializer, on reuse
    P.init(row, data)
    row:__fire("OnEnter")
    assertEqual(shown, 1, "the tooltip after the client's SetScript")
    P.init(row, data)                          -- a reuse with no SetScript
    row:__fire("OnEnter")
    assertEqual(shown, 2, "once per hover, no stacked hook")
    assertEqual(RL.Rehooks(), 1, "one re-hook counted")
    local probed = false
    for _, line in ipairs(NS.Probe.Lines()) do probed = probed or line:find(NS.L["Recipe row tooltip re-hooks"], 1, true) ~= nil end
    assertTrue(probed, "/tc probe reports the re-hooks")
    Tip.ShowLines = real
    c.fake.restore()
end)

test("recipe list: another addon hooking the row after TradeCraft never stacks the row tooltip, and the re-hooks are capped", function()
    -- red under: a re-hook test on GetScript identity alone (2026-12-08 TC-34): a second addon that
    -- HookScripts the row after TradeCraft changes GetScript's answer, so each init hooked rowEnter and
    -- rowLeave again and every hover built the tooltip once per stacked hook, the chain growing unbounded
    local c, P = setup()
    local NS = c.NS
    local RL = NS.RecipeList
    c.bags[I.bar], c.bags[I.herb], c.bags[I.vial] = 5, 3, 0
    local row, data = P.make(I.potion)
    row.Label:SetText("Fixture Potion")
    -- the other addon: hooks the row on every init whose OnEnter is not the one it saw last
    local seen = nil
    local function other() end
    local function initBoth()
        P.init(row, data)
        if row:GetScript("OnEnter") ~= seen then
            row:HookScript("OnEnter", other)
            seen = row:GetScript("OnEnter")
        end
    end
    local Tip = c.m.LibStub("LibKa0s-Tooltip-1.0")
    local real, shown = Tip.ShowLines, 0
    Tip.ShowLines = function() shown = shown + 1 end
    for _ = 1, 4 do initBoth() end   -- the first init and three re-inits
    row:__fire("OnEnter")
    assertEqual(shown, 1, "the tooltip built once per hover")
    -- the ping-pong at length: the chain stops growing at the cap
    for _ = 1, 40 do initBoth() end
    assertTrue(RL.Rehooks() <= NS.Constants.RECIPE_LIST.REHOOK_CAP, "re-hooks capped per row")
    shown = 0
    row:__fire("OnEnter")
    assertEqual(shown, 1, "still once per hover at the cap")
    local capped = false
    for _, line in ipairs(NS.Probe.Lines()) do
        capped = capped or line:find(NS.L["Recipe rows at the re-hook cap"] .. ": 1", 1, true) ~= nil
    end
    assertTrue(capped, "/tc probe reports the rows at the cap")
    -- the client re-setting the scripts of a row under the cap still gets the tooltip back
    local fresh, fdata = P.make(I.potion)
    fresh.Label:SetText("Fixture Potion")
    P.init(fresh, fdata)
    fresh:SetScript("OnEnter", function() end)
    P.init(fresh, fdata)
    shown = 0
    fresh:__fire("OnEnter")
    assertEqual(shown, 1, "a client reset re-hooks the row")
    Tip.ShowLines = real
    c.fake.restore()
end)

test("recipe list: hovering anywhere on a recipe row shows `<recipe> (<pip>)` and a check or cross, the name and held/needed per reagent", function()
    -- red under: a tooltip on the pip alone (round 4, the owner: "anywhere on the recipe name row"),
    -- commentary lines, a header that is not the recipe's name, a reagent line with no mark or count
    -- or in another color than the tree's Have column, a field written onto the Blizzard row, or a
    -- tooltip on a row with no pip
    local c, P = setup()
    local NS, L = c.NS, c.NS.L
    local RL = NS.RecipeList
    c.bags[I.bar], c.bags[I.herb], c.bags[I.vial] = 5, 3, 0
    local dagger, potion = P.row(I.dagger), P.row(I.potion)
    potion.Label:SetText("Fixture Potion")
    dagger.Label:SetText("Fixture Dagger")
    local Tip = c.m.LibStub("LibKa0s-Tooltip-1.0")
    local real, hide, seen, hidden = Tip.ShowLines, Tip.HideFor, nil, 0
    Tip.ShowLines = function(el, title, lines, kind) seen = { el = el, title = title, lines = lines, kind = kind } end
    Tip.HideFor = function() hidden = hidden + 1 end
    potion:__fire("OnEnter")
    assertTrue(seen ~= nil and seen.el == potion, "the row's own hover shows it")
    assertEqual(seen.title, L["%s (%s)"]:format("Fixture Potion", "1/2"), "titled with the recipe and its pip")
    assertEqual(seen.kind, "body", "beside the Professions window")
    local facts = NS.RecipeFacts:Get(I.potion)
    assertEqual(#seen.lines, #facts.reagents + 2, "the header's gap, a line per reagent, then the vendor profit")
    assertEqual(seen.lines[1], " ", "the header's gap (round 5c)")
    local colors = {}
    for i, slot in ipairs(facts.reagents) do
        local line, have = seen.lines[i + 1], NS.Counts:Have(slot.item)
        local ok = have >= slot.count
        assertEqual(line.right, L["%d/%d"]:format(have, slot.count), "reagent " .. i .. ": held/needed")
        assertEqual(line.rightToken, ok and "tc.pipFull" or "tc.pipPartial", "reagent " .. i .. ": the Have color")
        assertTrue(line.left:find(ok and "ReadyCheck%-Ready" or "ReadyCheck%-NotReady") ~= nil, "reagent " .. i .. ": its mark")
        colors[#colors + 1] = line.rightToken
    end
    local joined = table.concat(colors, ",")
    assertTrue(joined:find("tc.pipFull", 1, true) and joined:find("tc.pipPartial", 1, true), "one reagent held, one short")
    potion:__fire("OnLeave")
    assertEqual(hidden, 1, "the leave hides it")
    seen = nil
    dagger:__fire("OnEnter")
    assertEqual(seen.title, L["%s (%s)"]:format("Fixture Dagger", "×2"), "a craftable recipe: its count")
    local enchant = P.row(I.enchant)
    seen = nil
    enchant:__fire("OnEnter")
    assertTrue(seen ~= nil and seen.title:find("0/", 1, true) ~= nil, "nothing held: the tooltip still shows, 0/N (round 5b)")
    assertEqual((RL.PipTip({ state = "none", total = 0 }, nil, "X")), "X", "no reagents: the name alone")
    local title = RL.PipTip({ state = "sub", now = 0, extra = 3, satisfied = 0, total = 2 }, I.dagger, "X")
    assertEqual(title, L["%s (%s)"]:format("X", "+3"), "sub")
    NS.SetByPath("enabled", false)
    seen = nil
    potion:__fire("OnEnter")
    assertEqual(seen, nil, "nothing while stood down")
    Tip.ShowLines, Tip.HideFor = real, hide
    c.fake.restore()
end)

test("recipe list: the prefix area under the pointer shows the row's tooltip, not the client's skill-up one", function()
    -- red under: the client's SkillUps tooltip ("Guaranteed chance of gaining 1 skill ups") over the
    -- pip (round 5b), or a cover that eats the row's click
    local c, P = setup()
    local NS = c.NS
    c.bags[I.bar], c.bags[I.herb] = 5, 3
    local create = c.m.CreateFrame
    c.m.CreateFrame = function(...)
        local f = create(...)
        rawset(f, "SetMouseClickEnabled", function(self, v) rawset(self, "__mouseClick", v) end)
        return f
    end
    local row = P.row(I.dagger)
    c.m.CreateFrame = create
    row.Label:SetText("Fixture Dagger")
    local d = NS.RecipeList.Deco(row)
    assertTrue(d.cover ~= nil, "a cover over the prefix area")
    local _, rel, relPoint = d.cover:GetPoint(3)
    assertTrue(rel == row.Label and relPoint == "LEFT", "up to the label's left")
    assertTrue(rawget(d.cover, "__mouseClick") == false, "clicks pass through to the row")
    local Tip = c.m.LibStub("LibKa0s-Tooltip-1.0")
    local real, hide, seen, hidden = Tip.ShowLines, Tip.HideFor, nil, 0
    Tip.ShowLines = function(el, title) seen = { el = el, title = title } end
    Tip.HideFor = function() hidden = hidden + 1 end
    d.cover:__fire("OnEnter")
    assertTrue(seen ~= nil and seen.el == row, "the row's tooltip, for the row")
    d.cover:__fire("OnLeave")
    assertEqual(hidden, 1, "hidden on leave")
    Tip.ShowLines, Tip.HideFor = real, hide
    c.fake.restore()
end)

test("recipe list: the row tooltip carries a mini skill bar under the reagents, none without thresholds", function()
    -- red under: no skill bar in the tooltip (round 5b, the owner: "add a mini version of this"), a bar
    -- left over another tooltip after the leave, or room reserved with nothing in it
    local c, P = setup()
    local NS = c.NS
    local RL, LIST = NS.RecipeList, NS.Constants.RECIPE_LIST
    local diff = difficulty(c, BANDS, 233)
    c.bags[I.bar], c.bags[I.herb] = 5, 3
    local row = P.row(I.dagger)
    local Tip = c.m.LibStub("LibKa0s-Tooltip-1.0")
    local real, seen = Tip.ShowLines, nil
    Tip.ShowLines = function(_, _, lines) seen = { lines = lines } end
    local create, scale = NS.TreeCardBar.Create, nil
    NS.TreeCardBar.Create = function(...)
        local b = create(...)
        rawset(b, "SetScale", function(_, v) scale = v end)
        return b
    end
    row:__fire("OnEnter")
    NS.TreeCardBar.Create = create
    local bar = RL.TipBar()
    local reagents = #NS.RecipeFacts:Get(I.dagger).reagents
    assertTrue(bar ~= nil and bar:IsShown(), "the bar shows")
    assertTrue(bar:GetParent() == c.m.GameTooltip, "inside the tooltip")
    assertEqual(bar.model and bar.model.skill, 233, "the recipe's bar at the player's skill")
    assertEqual(#seen.lines, reagents + LIST.TIP_BAR_LINES + 2, "the gap, room reserved under the reagents, the vendor profit after")
    assertEqual(seen.lines[reagents + 2], " ", "blank lines")
    assertEqual(scale, LIST.TIP_BAR_SCALE, "a mini version")
    row:__fire("OnLeave")
    assertFalse(bar:IsShown(), "gone with the tooltip")
    diff.th = nil
    row:__fire("OnEnter")
    assertFalse(bar:IsShown(), "no thresholds: no bar")
    assertEqual(#seen.lines, reagents + 2, "and no room for one: the vendor profit right after")
    Tip.ShowLines = real
    diff.restore()
    c.fake.restore()
end)

test("recipe list: the row tooltip opens left of the Professions window, the docked tree in its group", function()
    -- red under: the tooltip opening right, over the docked Recipe tree (round 5b, the owner)
    local c, P = setup()
    local NS = c.NS
    c.bags[I.bar], c.bags[I.herb] = 5, 3
    local row = P.row(I.dagger)
    local Tip = c.m.LibStub("LibKa0s-Tooltip-1.0")
    local real, seen = Tip.ShowLines, nil
    Tip.ShowLines = function(_, _, _, kind, opts) seen = { kind = kind, opts = opts } end
    row:__fire("OnEnter")
    assertEqual(seen.kind, "body")
    assertEqual(seen.opts.place and seen.opts.place.prefer, "left", "left first")
    local RT = NS.RecipeTree
    local tree = c.m.CreateFrame("Frame")
    local isShown, placement, frame = RT.IsShown, RT.Placement, RT.Frame
    RT.IsShown, RT.Placement, RT.Frame = function() return true end, function() return "docked" end, function() return tree end
    local g = type(seen.opts.group) == "function" and seen.opts.group() or seen.opts.group
    assertTrue(type(g) == "table" and g.main == NS.Compat.ProfessionsFrame(), "the Professions window first")
    assertTrue(g.panels and g.panels[1] == tree, "the docked tree with it, so the fallback stands past it")
    RT.Placement = function() return "floating" end
    g = seen.opts.group()
    assertTrue(g == NS.Compat.ProfessionsFrame(), "a floating tree is not in the group")
    -- round 5d, the owner: the right-hand fallback overlapped the side tabs on the window's right edge
    local dockX = RT.DockX
    RT.DockX = function() return 40 + NS.Constants.RECIPE_TREE.GAP end
    g = seen.opts.group()
    local col = g.panels and g.panels[1]
    assertTrue(g.main == NS.Compat.ProfessionsFrame() and col ~= nil, "the side-tab column in the group")
    local width
    rawset(col, "SetWidth", function(_, w) width = w end)
    seen.opts.group()
    assertEqual(width, 40, "as wide as the tabs reach")
    assertTrue(col:IsShown(), "shown, so the placer counts it")
    local pt, rel, rp = col:GetPoint(1)
    assertTrue(pt == "TOPLEFT" and rel == NS.Compat.ProfessionsFrame() and rp == "TOPRIGHT", "on the window's right edge")
    RT.DockX = function() return NS.Constants.RECIPE_TREE.GAP end
    g = seen.opts.group()
    assertTrue(g == NS.Compat.ProfessionsFrame(), "no side tabs: the window alone")
    assertTrue(not col:IsShown(), "the column hidden")
    RT.DockX = dockX
    RT.IsShown, RT.Placement, RT.Frame = isShown, placement, frame
    Tip.ShowLines = real
    c.fake.restore()
end)

test("recipe list: RL.Fit cuts a line to a width with an ellipsis, keeping a suffix", function()
    -- red under: a long recipe name widening the tooltip (round 5b, the owner: "truncate the first row")
    local NS = T.newAddon()
    local RL = NS.RecipeList
    local function measure(s) return #s * 6 end
    assertEqual(RL.Fit("Short", " (0/3)", 200, measure), "Short (0/3)", "fits: untouched")
    local out = RL.Fit("A Very Long Recipe Name Indeed", " (0/3)", 120, measure)
    assertTrue(measure(out) <= 120, "fits the width: " .. out)
    assertTrue(out:find(NS.L["…"], 1, true) ~= nil, "an ellipsis")
    assertTrue(out:sub(-6) == " (0/3)", "the pip kept")
end)

test("recipe list: the row tooltip is one width, the profit under the skill bar, vendor always, auction when priced", function()
    -- red under: a tooltip as wide as its name (round 5b, the owner: "make the recipe row tooltip a
    -- constant width"), or no profit in it ("add the profit loss below the skill up bar")
    local c, P = setup()
    local NS, L = c.NS, c.NS.L
    local RL, LIST = NS.RecipeList, NS.Constants.RECIPE_LIST
    local diff = difficulty(c, BANDS, 233)
    local restore = prices(c, 1, 500)
    local row = P.row(I.dagger)
    local tip = c.m.GameTooltip
    local minW
    rawset(tip, "SetMinimumWidth", function(_, w) minW = w end)
    rawset(tip, "GetName", function() return "GameTooltip" end)
    local reagents = #NS.RecipeFacts:Get(I.dagger).reagents
    local blank = c.m.CreateFrame("Frame"):CreateFontString(nil, "OVERLAY")
    rawset(blank, "GetTop", function() return nil end)   -- not laid out: the bar's fixed gap
    _G["GameTooltipTextLeft" .. (reagents + 3)] = blank   -- the client's named tooltip line
    local Tip = c.m.LibStub("LibKa0s-Tooltip-1.0")
    local real, seen = Tip.ShowLines, nil
    Tip.ShowLines = function(_, _, lines) seen = lines end
    row:__fire("OnEnter")
    assertEqual(minW, RL.TipWidth(), "the one width")
    assertTrue(RL.TipWidth() >= LIST.TIP_MIN_W, "at least TIP_MIN_W")
    local n = #seen
    assertEqual(seen[n - 1].left, L["Auction profit"], "auction profit when priced")
    assertEqual(seen[n].left, L["Vendor profit"], "vendor profit always, last")
    assertEqual(seen[reagents + 2], " ", "the bar's room right after the reagents")
    local _, rel = RL.TipBar():GetPoint(1)
    assertTrue(rel == blank, "the bar laid on its first blank line, so the profit sits under it")
    row:__fire("OnLeave")
    tip:__fire("OnHide")
    assertEqual(minW, 0, "the width given back when the tooltip hides")
    restore()
    restore = prices(c, 1, nil)
    row:__fire("OnEnter")
    assertEqual(seen[#seen].left, L["Vendor profit"])
    assertTrue(seen[#seen - 1].left ~= L["Auction profit"], "no auction data: no auction line")
    restore()
    restore = prices(c, nil, nil)
    row:__fire("OnEnter")
    assertEqual(seen[#seen].right, L["no price"], "no vendor price: says so")
    Tip.ShowLines = real
    _G["GameTooltipTextLeft" .. (reagents + 3)] = nil
    restore()
    diff.restore()
    c.fake.restore()
end)

test("recipe list: the row tooltip spaces its header and its bar, the bar as wide as the tooltip's text", function()
    -- red under: the reagents tight under the title, the bar tight against the reagents or the profit,
    -- or a bar narrower than the tooltip (round 5c, the owner: "span the width of the tooltip (account
    -- for LHS and RHS gutter gap)", "a small gap below the header", "above and below the skill bar")
    local c, P = setup()
    local NS = c.NS
    local RL, LIST, CARD = NS.RecipeList, NS.Constants.RECIPE_LIST, NS.Constants.CARD
    local diff = difficulty(c, BANDS, 233)
    local row = P.row(I.dagger)
    local tip = c.m.GameTooltip
    rawset(tip, "GetName", function() return "GameTooltip" end)
    rawset(tip, "GetWidth", function() return 300 end)
    local reagents = #NS.RecipeFacts:Get(I.dagger).reagents
    local first = reagents + 3                       -- the title, the header's gap, the reagents
    local after = first + LIST.TIP_BAR_LINES         -- the first profit line
    local holder = c.m.CreateFrame("Frame")
    local top = holder:CreateFontString(nil, "OVERLAY")
    local below = holder:CreateFontString(nil, "OVERLAY")
    rawset(top, "GetTop", function() return 200 end)
    rawset(below, "GetTop", function() return 140 end)
    _G["GameTooltipTextLeft" .. first], _G["GameTooltipTextLeft" .. after] = top, below
    local Tip = c.m.LibStub("LibKa0s-Tooltip-1.0")
    local real, seen = Tip.ShowLines, nil
    Tip.ShowLines = function(_, _, lines) seen = lines end
    row:__fire("OnEnter")
    local bar, width = RL.TipBar(), nil
    rawset(bar, "SetWidth", function(_, w) width = w end)
    row:__fire("OnEnter")
    assertEqual(seen[1], " ", "a gap under the header")
    for i = first - 1, after - 2 do assertEqual(seen[i], " ", "the bar's room, line " .. i) end
    local s = LIST.TIP_BAR_SCALE
    assertTrue(math.abs(width - (300 - 2 * LIST.TIP_INSET) / s) < 1e-6, "the tooltip's width less its gutters: " .. tostring(width))
    local pt, rel, rp, x, y = bar:GetPoint(1)
    assertTrue(pt == "TOPLEFT" and rel == top and rp == "TOPLEFT" and x == 0, "on its first line")
    local gap = (60 - CARD.BAR_LINE_H * s) / 2
    assertTrue(gap > 0, "room to spare in the fixture")
    local want = -(CARD.OUTER + CARD.TRI_H + 1 + gap / s)
    assertTrue(math.abs(y - want) < 1e-6, "centered in its room, an even gap above and below: " .. tostring(y))
    Tip.ShowLines = real
    _G["GameTooltipTextLeft" .. first], _G["GameTooltipTextLeft" .. after] = nil, nil
    diff.restore()
    c.fake.restore()
end)

test("recipe list: the row tooltip skips a forbidden GameTooltip, widens and re-places only where it can", function()
    -- red under: a refactor of rowEnter (review 2026-12-07 C05) that shows on a forbidden tooltip,
    -- skips the Show and Tip.Replace after the one width, calls them on a tooltip with no
    -- SetMinimumWidth, or stops showing the lines there
    local c, P = setup()
    local NS = c.NS
    local RL = NS.RecipeList
    local row = P.row(I.dagger)
    local tip = c.m.GameTooltip
    local Tip = c.m.LibStub("LibKa0s-Tooltip-1.0")
    local realShow, realReplace = Tip.ShowLines, Tip.Replace
    local shown, replaced, shows, minW = 0, {}, 0, nil
    Tip.ShowLines = function() shown = shown + 1 end
    Tip.Replace = function(t) replaced[#replaced + 1] = t end
    local realTipShow = tip.Show
    rawset(tip, "Show", function(self, ...) shows = shows + 1 return realTipShow(self, ...) end)
    rawset(tip, "IsForbidden", function() return true end)
    row:__fire("OnEnter")
    assertEqual(shown, 0, "a forbidden tooltip shows nothing")
    rawset(tip, "IsForbidden", function() return false end)
    rawset(tip, "SetMinimumWidth", function(_, w) minW = w end)
    row:__fire("OnEnter")
    assertEqual(shown, 1, "the lines shown")
    assertEqual(minW, RL.TipWidth(), "the one width")
    assertEqual(shows, 1, "laid out again at the one width")
    assertTrue(#replaced == 1 and replaced[1] == tip, "re-placed once, the tooltip itself")
    row:__fire("OnLeave")
    rawset(tip, "SetMinimumWidth", false)   -- a client without it (the kit's frame carries one)
    shows, replaced = 0, {}
    row:__fire("OnEnter")
    assertEqual(shown, 2, "no SetMinimumWidth: the lines still shown")
    assertEqual(shows, 0, "no SetMinimumWidth: no second layout")
    assertEqual(#replaced, 0, "no SetMinimumWidth: no re-place")
    row:__fire("OnLeave")
    Tip.ShowLines, Tip.Replace = realShow, realReplace
    rawset(tip, "Show", nil)
    rawset(tip, "IsForbidden", nil)
    rawset(tip, "SetMinimumWidth", nil)
    c.fake.restore()
end)

test("recipe list: the row tooltip prefixes each reagent's bank and alts counts and closes on the owned crafts", function()
    -- red under: no bank or alt counts in the tooltip (TradeCraft #1, #3, the owner's option 1), the
    -- held/needed taking the bank, or the closing line with nothing owned elsewhere
    local c, P = setup()
    local NS, L = c.NS, c.NS.L
    local H = NS.Holdings
    c.bags[I.bar], c.bags[I.herb] = 2, 0
    local restore = holdings(c, { [I.herb] = { Me = { bank = 2 }, Alt = { bags = 1 } } })
    local row = P.row(I.dagger)
    local Tip = c.m.LibStub("LibKa0s-Tooltip-1.0")
    local real, seen = Tip.ShowLines, nil
    Tip.ShowLines = function(_, _, lines) seen = lines end
    row:__fire("OnEnter")
    local herb
    for _, ln in ipairs(seen) do
        if type(ln) == "table" and ln.item == I.herb then herb = ln end
    end
    assertTrue(herb ~= nil, "the herb's line")
    assertTrue(herb.right:find(H.Mark("bank") .. " 2", 1, true) ~= nil, "the bank's 2: " .. herb.right)
    assertTrue(herb.right:find(H.Mark("alts") .. " 1", 1, true) ~= nil, "the alt's 1: " .. herb.right)
    assertTrue(herb.right:find(L["%d/%d"]:format(0, 1), 1, true) ~= nil, "held/needed from the bags: " .. herb.right)
    -- the prefix and its trailing separator in tc.elsewhere, then held/needed (pinned through C13)
    local note = H.Mark("bank") .. " 2" .. L[" · "] .. H.Mark("alts") .. " 1" .. L[" · "]
    assertEqual(herb.right, NS.SkinEscape("tc.elsewhere", note) .. L["%d/%d"]:format(0, 1), "the whole line")
    local last = seen[#seen]
    assertTrue(last.left:find(H.Mark("bank"), 1, true) ~= nil, "the closing line names where: " .. last.left)
    assertEqual(last.right, L["×%d"]:format(1), "the owned crafts")
    restore()
    row:__fire("OnEnter")
    assertEqual(seen[#seen].left, L["Vendor profit"], "no Loot History: no closing line")
    Tip.ShowLines = real
    c.fake.restore()
end)
