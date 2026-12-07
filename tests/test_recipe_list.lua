-- tests/test_recipe_list.lua — NS.RecipeList (modules/RecipeList.lua): the mats pip on each recipe
-- row of the Professions window and the Have mats filter (the plan's M3; Review Focus 4).
--
-- The Professions window is a fake built here: the kit has no ScrollBox, so `professions(m)` seeds
-- `ProfessionsFrame.CraftingPage.RecipeList` (a ScrollBox with ForEachFrame, a FilterDropdown),
-- `ScrollUtil.AddInitializedFrameCallback` (records the callback), `EventUtil.ContinueOnAddOnLoaded`
-- (holds the callback until the case "loads" Blizzard_Professions) and the trade-skill reads. A row
-- is the shape the client hands an initializer: a frame with a `Label`, and a tree node whose
-- GetData() answers `{ recipeInfo = { recipeID } }`, or `{ categoryInfo }` for a header. The
-- initializer is called as Retail's live ScrollUtil wrapper calls it, (owner, frame, elementData)
-- (wow-ui-source@7e99107 Blizzard_SharedXML/Shared/Scroll/ScrollUtil.lua:26-28); `P.legacy` calls it
-- the older way, (frame, elementData). `opts.noList` starts with no RecipeList built yet.
local T = _G.TC_TEST
local test, assertEqual, assertTrue, assertFalse = T.test, T.assertEqual, T.assertTrue, T.assertFalse
local Core = dofile("tests/datacore_env.lua")
local I = Core.IDS

-- The kit's frames answer GetPoint with the frame itself; record the anchors, so a case can read
-- where the pip and the chip were put.
local function recordPoints(m)
    local create = m.CreateFrame
    m.CreateFrame = function(...)
        local f = create(...)
        local pts = {}
        rawset(f, "SetPoint", function(_, ...) pts[#pts + 1] = { ... } end)
        rawset(f, "ClearAllPoints", function() pts = {} end)
        rawset(f, "GetPoint", function(_, i) return unpack(pts[i or 1] or {}) end)
        return f
    end
end

local function professions(m, opts)
    recordPoints(m)
    local P = { inits = {}, waiting = {}, rows = {}, ids = {}, linked = false, ready = true, unlearned = {} }
    local list = m.CreateFrame("Frame")
    local box = m.CreateFrame("Frame", nil, list)
    list.ScrollBox = box
    list.FilterDropdown = m.CreateFrame("Frame", nil, list)
    function box.ForEachFrame(_, fn)
        for _, r in ipairs(P.rows) do
            if fn(r.frame, r.data) then return end
        end
    end
    m.ProfessionsFrame = { CraftingPage = { RecipeList = not opts.noList and list or nil } }
    function P.build() m.ProfessionsFrame.CraftingPage.RecipeList = list end
    m.ScrollUtil = {
        AddInitializedFrameCallback = function(sb, cb, owner)
            P.inits[#P.inits + 1] = { box = sb, cb = cb, owner = owner }
        end,
    }
    m.EventUtil = {
        -- as EventUtil does: at once when loaded, else once on the load
        ContinueOnAddOnLoaded = function(name, fn)
            if P.loaded then return fn() end
            P.waiting[#P.waiting + 1] = { name = name, fn = fn }
        end,
    }
    m.C_TradeSkillUI = {
        IsTradeSkillReady  = function() return P.ready end,
        IsTradeSkillLinked = function() return P.linked end,
        IsTradeSkillGuild  = function() return false end,
        GetChildProfessionInfo = function() return { parentProfessionID = 164 } end,
        GetAllRecipeIDs    = function() return P.ids end,
        GetRecipeInfo      = function(id) return { recipeID = id, learned = not P.unlearned[id] } end,
    }
    P.list, P.box = list, box
    function P.load()
        P.loaded = true
        local waiting = P.waiting
        P.waiting = {}
        for _, w in ipairs(waiting) do
            if w.name == "Blizzard_Professions" then w.fn() end
        end
    end
    -- A row as the ScrollBox acquires it (not yet laid out), and the layout: every initializer
    -- handed the frame and its node.
    function P.make(recipeID)
        local frame = m.CreateFrame("Button", nil, box)
        frame.Label = frame:CreateFontString(nil, "OVERLAY")
        local payload = recipeID and { recipeInfo = { recipeID = recipeID } } or { categoryInfo = { name = "Axes" } }
        local data = { GetData = function() return payload end }
        P.rows[#P.rows + 1] = { frame = frame, data = data }
        return frame, data
    end
    function P.init(frame, data)
        for _, h in ipairs(P.inits) do
            if P.legacy then h.cb(frame, data) else h.cb(h.owner, frame, data) end
        end
        return frame
    end
    function P.row(recipeID) return P.init(P.make(recipeID)) end
    return P
end

local function setup(opts)
    opts = opts or {}
    local P
    local c = Core.new(T, { mock = function(m) P = professions(m, opts) end, recipes = opts.recipes })
    c.P = P
    P.load()
    return c, P
end

local function pip(c, row)
    local d = c.NS.RecipeList.Deco(row)
    return d and d.holder:IsShown() and d.pip:IsShown() and d.text:GetText() or nil
end

local function dimmed(c, row)
    local d = c.NS.RecipeList.Deco(row)
    return d ~= nil and d.holder:IsShown() and d.dim:IsShown()
end

-- The row's own keys, the kit's `__` recorder fields left out.
local function keys(f)
    local out = {}
    for k in pairs(f) do
        if not (type(k) == "string" and k:sub(1, 2) == "__") then out[#out + 1] = tostring(k) end
    end
    table.sort(out)
    return table.concat(out, ",")
end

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
    -- red under: the init callback (kept registered by choice) still painting while stood down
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

-- Round 5b: the thresholds and skill every row reads, stubbed; `restore` puts the client's back.
local function difficulty(c, th, skill)
    local Compat = c.NS.Compat
    local realTh, realSkill = Compat.RecipeSkillThresholds, Compat.ProfessionSkill
    local cur = { th = th, skill = skill }
    Compat.RecipeSkillThresholds = function() return cur.th end
    Compat.ProfessionSkill = function() return cur.skill end
    function cur.restore() Compat.RecipeSkillThresholds, Compat.ProfessionSkill = realTh, realSkill end
    return cur
end

local BANDS = { orange = 1, yellow = 210, green = 240, gray = 270 }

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
    row:__fire("OnLeave")                                 -- the client resets it, our hook after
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

-- Round 5b: prices every reagent at 10c a unit, the made item `sell` at a vendor and `auction` there.
local function prices(c, sell, auction)
    local P = c.NS.Prices
    local real = { P.Unit, P.Sell, P.Auction, c.NS.Compat.ItemSellPrice }
    P.Unit = function() return 10, "vendor" end
    P.Sell = function() return sell end
    P.Auction = function() return auction end
    c.NS.Compat.ItemSellPrice = function() return sell or 0 end
    return function() P.Unit, P.Sell, P.Auction, c.NS.Compat.ItemSellPrice = real[1], real[2], real[3], real[4] end
end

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

-- TradeCraft #1, #3: Loot History's API over `byItem` ({ [itemID] = { [holder] = { [container] = n } } }),
-- "Me" the current character.
local function holdings(c, byItem)
    c.m.LootHistory = { API = { v1 = {
        IsAvailable = function() return true end,
        HolderInfo = function(h) return { name = h, isCurrent = h == "Me" } end,
        ItemCount = function(id) return 0, byItem[id] or {} end,
    } } }
    return function() c.m.LootHistory = nil end
end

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
