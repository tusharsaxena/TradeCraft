-- tests/test_debug_trace.lua — what the addon's flows write in the debug console
-- (debug-logging-§8 to §10; docs/debug-coverage/2026-12-30/ DC-1..DC-21): each action, refusal and
-- held step has one line naming its ids and its reason, an unchanged repeat adds none, and with
-- logging off nothing is written or built. Every id is invented (990000+).
local T = _G.TC_TEST
local test, assertTrue, assertEqual = T.test, T.assertTrue, T.assertEqual
local Core = dofile("tests/datacore_env.lua")
local TreeEnv = dofile("tests/tree_env.lua")

-- Logging on, a clean console, and every line from here on in write order ("[Tag] text"), read at the
-- sink. `log.n(text)` counts the lines holding `text`; `log.wipe()` forgets the lines, not the gates.
local function trace(NS)
    local D, log = NS.DebugLog, {}
    D:Clear()
    NS.State.debug = true
    local add = D.Add
    function D.Add(self, tag, msg, ...)
        log[#log + 1] = "[" .. tostring(tag) .. "] " .. tostring(msg)
        return add(self, tag, msg, ...)
    end
    function log.n(text)
        local n = 0
        for _, line in ipairs(log) do if line:find(text, 1, true) then n = n + 1 end end
        return n
    end
    function log.wipe() for i = #log, 1, -1 do log[i] = nil end end
    function log.all() return table.concat(log, "\n") end
    return log
end

-- Exactly `n` (1 by default) lines hold `text`.
local function wrote(log, text, n)
    assertEqual(log.n(text), n or 1, "'" .. text .. "' in:\n" .. log.all())
end

-- Whether `line` hands a debug call text it built itself.
local BUILDERS = { "tostring(", "SafeToString(", "concat(", "format(" }
local function eager(line)
    if not line:find("NS%.Debug%a*%(") or line:find("^function NS") or line:find("^%s*%-%-") then return false end
    for _, name in ipairs(BUILDERS) do if line:find(name, 1, true) then return true end end
    return false
end

-- `path`'s eager lines into `bad`. A line that tests the flag guards itself and the next two.
local function scan(path, bad)
    local f = assert(io.open(path))
    local n, guard = 0, -9
    for line in f:lines() do
        n = n + 1
        if line:find("NS.State.debug", 1, true) then guard = n end
        if eager(line) and n - guard > 2 then bad[#bad + 1] = path .. ":" .. n end
    end
    f:close()
end

test("debug trace: no debug call builds its text before the gate", function()
    -- red under: tostring, SafeToString, table.concat or :format on an NS.Debug line that no
    -- NS.State.debug guards, at eight sites (DC-1): built with logging off too
    local bad = {}
    for _, path in ipairs(T.loadedAddonFiles) do scan(path, bad) end
    assertEqual(table.concat(bad, ", "), "")
end)

test("debug trace: a handler of a shared event that raises is named with its error", function()
    -- red under: the line gone, or an error value the sink cannot read (DC-1's raw values)
    local c = Core.new(T)
    local log = trace(c.NS)
    c.NS.addon.OnKnownRefresh = function() error("bad list") end
    pcall(c.m.__fireEvent, "TRADE_SKILL_DATA_SOURCE_CHANGED")
    wrote(log, "[Init] TRADE_SKILL_DATA_SOURCE_CHANGED: OnKnownRefresh raised: ")
    wrote(log, "bad list")
    c.fake.restore()
end)

-- ── the data core (DC-2, DC-5, DC-15) ─────────────────────────────────────────────────────────

test("debug trace: the learned recipes say how many changed, or why nothing was recorded", function()
    -- red under: "learned set replaced" with no count, and three silent refusals (DC-2)
    local c = Core.new(T)
    local NS, m = c.NS, c.m
    local ready, linked, parent, ids = true, false, 164, { 990001, 990002 }
    m.C_TradeSkillUI = {
        IsTradeSkillReady = function() return ready end, IsTradeSkillLinked = function() return linked end,
        IsTradeSkillGuild = function() return false end,
        GetChildProfessionInfo = function() return parent and { parentProfessionID = parent } or nil end,
        GetAllRecipeIDs = function() return ids end, GetRecipeInfo = function(id) return { recipeID = id, learned = true } end,
    }
    local log = trace(NS)
    NS.Known:Refresh()
    wrote(log, "[Known] profession 164: 2 learned (was none)")
    ids = { 990001, 990002, 990003 }
    NS.Known:Refresh()
    wrote(log, "[Known] profession 164: 3 learned (was 2)")
    log.wipe()
    for _ = 1, 100 do NS.Known:Refresh() end
    assertEqual(#log, 0, "100 unchanged updates: " .. log.all())
    linked = true
    for _ = 1, 3 do NS.Known:Refresh() end
    wrote(log, "[Known] not recorded: a linked or guild view")
    linked, ready = false, false
    for _ = 1, 3 do NS.Known:Refresh() end
    wrote(log, "[Known] not recorded: the list is not ready")
    ready, parent = true, nil
    for _ = 1, 3 do NS.Known:Refresh() end
    wrote(log, "[Known] not recorded: the profession cannot be read")
    assertEqual(#log, 3, log.all())
    c.fake.restore()
end)

test("debug trace: a ForeverDB ask, its wait, its answer and its withdrawal pair up", function()
    -- red under: only "ForeverDB base: true nil" at the end of a load (DC-5)
    local c = TreeEnv.setup(T)
    local log = trace(c.NS)
    c.NS.Classify:RequestSources()
    c.NS.Classify:RequestSources()
    wrote(log, "[Data] ForeverDB asked for: loads on a later frame")
    c.m.__fireTimers()
    c.m.__fireTimers()
    wrote(log, "[Data] ForeverDB loaded")
    assertEqual(log.n("[Data]"), 2, log.all())
    c.done()
    c = TreeEnv.setup(T, { inCombat = true })
    log = trace(c.NS)
    c.NS.Classify:RequestSources()
    wrote(log, "[Data] ForeverDB asked for: waits for combat to end")
    c.NS.SetByPath("enabled", false)
    wrote(log, "[Data] ForeverDB request withdrawn")
    c.done()
end)

test("debug trace: a ForeverDB that cannot be had writes one line for 100 asks", function()
    -- red under: no line at all without ForeverDB installed (DC-5)
    local c = TreeEnv.setup(T, { preset = "missing" })
    local log = trace(c.NS)
    for _ = 1, 100 do c.NS.Classify:RequestSources() end
    wrote(log, "[Data] ForeverDB not available: missing")
    assertEqual(log.n("[Data]"), 1, log.all())
    c.done()
    c = TreeEnv.setup(T, { full = "loadfails" })
    log = trace(c.NS)
    c.NS.Classify:RequestSources(true)
    for _ = 1, 4 do c.m.__now = (c.m.__now or 0) + 0.05; c.m.__fireTimers() end
    for _ = 1, 100 do c.NS.Classify:RequestSources(true) end
    wrote(log, "[Data] ForeverDB_Full load failed: ")
    wrote(log, "[Data] ForeverDB_Full", 2)   -- the ask and its answer, and none for the asks refused after
    c.done()
end)

test("debug trace: the bank-and-alts source, held from login, and each error of it once", function()
    -- red under: no [Holdings] line, and a source that raises on every read passing for an empty one (DC-15)
    local c = Core.new(T)
    local NS, m = c.NS, c.m
    NS.DebugLog:SetEnabled(true)
    assertTrue(NS.DebugLog:FindLine("no source: the bags alone count") ~= nil, "held from the stand-up")
    local log = trace(NS)
    m.LootHistory = { API = { v1 = { IsAvailable = function() return true end,
        ItemCount = function() error("reshaped") end, HolderInfo = function() error("bad holder") end,
        Holders = function() return { "Me" } end, Holdings = function() return {} end } } }
    for id = 990100, 990199 do NS.Holdings:Elsewhere(id) end
    wrote(log, "[Holdings] counting with loothistory")
    wrote(log, "[Holdings] loothistory ItemCount failed: ")
    wrote(log, "reshaped")
    NS.Holdings:AccountItems()
    wrote(log, "[Holdings] loothistory HolderInfo failed: ")
    m.LootHistory = nil
    NS.Holdings:Source()
    wrote(log, "[Holdings] no source: the bags alone count")
    assertEqual(log.n("[Holdings]"), 4, log.all())
    c.fake.restore()
end)

-- ── the Professions window: marks, tags, the Have mats filter and the questions (DC-3, DC-4,
-- DC-14, DC-16, DC-17, DC-21) ───────────────────────────────────────────────────────────────────

local ListEnv = dofile("tests/recipelist_env.lua")
local FDB = dofile("tests/_kit/mock_foreverdb.lua")
local I, F = Core.IDS, FDB.IDS

-- A recipe list of three rows (full, partial and none in hand) and a header, over an invented table.
local FULL, PART, NONE = 990901, 990902, 990903
local function recipeRows(opts)
    local recipes = {}
    for id, reagents in pairs({ [FULL] = { [I.herb] = 1 }, [PART] = { [I.herb] = 1, [I.vial] = 4 }, [NONE] = { [990998] = 2 } }) do
        recipes[id] = { skillLine = 164, made = id + 50, madeMin = 1, madeMax = 1, name = "Fixture " .. id, reagents = reagents }
    end
    local c, P = ListEnv.setup({ recipes = recipes, noLoad = opts and opts.noLoad })
    c.bags[I.herb] = 5
    P.ids = { FULL, PART, NONE }
    for _, id in ipairs(P.ids) do P.row(id) end
    P.row(nil)
    return c, P
end

test("debug trace: the recipe list's marks are one line per change, or why the rows stay plain", function()
    -- red under: no line for a repaint, so "no numbers on my recipes" has no answer (DC-3)
    local c, P = recipeRows()
    local log = trace(c.NS)
    for _ = 1, 100 do c.NS.RecipeList:Repaint() end
    wrote(log, "[List] 3 rows: 1 full, 0 with sub-crafts, 1 partial, 1 none (drawn by tradecraft)")
    assertEqual(#log, 1, log.all())
    P.linked = true
    c.NS.RecipeList:Repaint()
    wrote(log, "[List] rows left plain: a linked or guild view")
    P.linked = false
    c.NS.ProfessionChoice.RowMode = function() return "bare" end
    c.NS.RecipeList:Repaint()
    wrote(log, "[List] rows left plain: EllesmereUI draws them")
    c.NS.ProfessionChoice.RowMode = function() return "aside" end
    c.NS.RecipeList:Repaint()
    wrote(log, "(drawn by tradecraft beside EllesmereUI)")
    c.NS.SetByPath("list.pips", false)
    c.NS.RecipeList:Repaint()
    wrote(log, "[List] rows left plain: the marks are turned off")
    c.fake.restore()
end)

test("debug trace: a recipe list the client refuses to hook at an enable says so, and its marks are not counted", function()
    -- red under: a stand-up that drops the refusal, "1 rows: 1 full, ... (drawn by tradecraft)" in its
    -- place (docs/debug-coverage/2026-12-31-2/ DC-1). The window first loads while disabled (TC-40), so
    -- the hook is asked for at the enable
    local REFUSED = "[List] row marks unavailable on new rows: the client took no row hook"
    for _, case in ipairs({ { gone = true, log = true }, { gone = false, log = true }, { gone = true, log = false } }) do
        local c, P = recipeRows({ noLoad = true })
        local NS, enabled = c.NS, "enabled"
        NS.SetByPath(enabled, false)
        P.load()
        if case.gone then c.m.ScrollUtil.AddInitializedFrameCallback = nil end
        local log = trace(NS)
        NS.State.debug = case.log
        NS.SetByPath(enabled, true)
        for _ = 1, 100 do NS.RecipeList:Repaint() end
        -- what the words rest on: a repaint marks the rows on screen, a row laid out later stays plain
        assertTrue(NS.RecipeList.Deco(P.rows[1].frame) ~= nil, "a row on screen is marked by the repaint")
        assertEqual(NS.RecipeList.Deco(P.row(FULL)) ~= nil, not case.gone, "a new row's mark")
        local said = case.gone and case.log
        wrote(log, REFUSED, said and 1 or 0)
        wrote(log, "[List] rows not counted: no row hook, marks at a repaint only", said and 1 or 0)
        wrote(log, "(drawn by tradecraft)", case.log and not case.gone and 1 or 0)
        if not case.log then assertEqual(#NS.DebugLog.buffer, 0, "logging off") end
        NS.SetByPath(enabled, false)
        NS.SetByPath(enabled, true)
        wrote(log, REFUSED, said and 2 or 0)   -- once per enable
        c.fake.restore()
    end
end)

test("debug trace: the marks' line comes after the window opens, when the client has laid its rows", function()
    -- red under: a line only on a bag change, none for a list just opened (DC-3)
    local c, P = recipeRows()
    local log = trace(c.NS)
    P.list:__fire("OnShow")
    for _ = 1, 3 do c.m.__fireTimers() end
    wrote(log, "[List] 3 rows: ")
    c.NS.State.debug = false
    log.wipe()
    P.list:__fire("OnShow")
    for _ = 1, 3 do c.m.__fireTimers() end
    assertEqual(#log, 0, log.all())
    c.fake.restore()
end)

test("debug trace: the Have mats count is written on a change alone, and a refusal says why", function()
    -- red under: the count after every bag update (100 lines for 100), no line for a refusal or for
    -- a list that never came ready (DC-14, DC-21)
    local c, P = recipeRows()
    local log = trace(c.NS)
    local function pass()
        c.bump()
        for _ = 1, 6 do c.m.__fireTimers() end
    end
    c.NS.RecipeList:SetFilter(true)
    for _ = 1, 100 do pass() end
    wrote(log, "Have mats pass: 2 of 3 learned recipes have a pip")
    c.bags[990998] = 2
    pass()
    wrote(log, "Have mats pass: 3 of 3 learned recipes have a pip")
    c.NS.RecipeList:SetFilter(false)
    P.linked = true
    c.NS.RecipeList:SetFilter(true)
    wrote(log, "[List] Have mats refused: a linked or guild view")
    P.linked, P.ready = false, false
    c.NS.RecipeList:SetFilter(true)
    for _ = 1, 20 do c.m.__fireTimers() end
    wrote(log, "[List] Have mats: the list was never ready, no count")
    c.fake.restore()
end)

-- A schematic form with one slot per item of `items`, attached to `c`'s Professions window.
local function schematic(c, P, items)
    local form = c.m.CreateFrame("Frame", nil, P.pf)
    form.Reagents = c.m.CreateFrame("Frame", nil, form)
    local slots = {}
    for i, id in ipairs(items) do
        local s = c.m.CreateFrame("Frame", nil, form.Reagents)
        s.Name = s:CreateFontString()
        s.GetReagentSlotSchematic = function()
            return { reagentType = 1, quantityRequired = 1, reagents = { { itemID = id } } }
        end
        slots[i] = s
    end
    form.reagentSlotPool = { EnumerateActive = function()
        local n = 0
        return function() n = n + 1; return slots[n] end
    end }
    function form.Init() end
    function form.GetRecipeInfo() return nil end
    function form.RegisterCallback() end
    c.m.ProfessionsRecipeSchematicFormMixin = { Event = { AllocationsModified = 2 } }
    c.m.ProfessionsFrame.CraftingPage = { SchematicForm = form }
    P.load()
end

test("debug trace: a schematic form the client refuses to hook at an enable says so, once per enable", function()
    -- red under: a stand-up that drops the refusal (docs/debug-coverage/2026-12-31-2/ DC-1)
    local REFUSED = "[Badges] AllocationsModified unavailable: badges follow Init only"
    for _, case in ipairs({ { gone = true, log = true }, { gone = false, log = true }, { gone = true, log = false } }) do
        local c, P = TreeEnv.setup(T, { noLoad = true })
        c.NS.SetByPath("enabled", false)
        schematic(c, P, { F.ore })
        if case.gone then c.m.ProfessionsRecipeSchematicFormMixin.Event = {} end
        local log = trace(c.NS)
        c.NS.State.debug = case.log
        for _ = 1, 2 do
            c.NS.SetByPath("enabled", true)
            c.NS.SetByPath("enabled", false)
        end
        wrote(log, REFUSED, case.gone and case.log and 2 or 0)
        if not case.log then assertEqual(#c.NS.DebugLog.buffer, 0, "logging off") end
        c.done()
    end
end)

test("debug trace: a recipe's source tags are one line, naming the reagents with no source", function()
    -- red under: picking a recipe writes nothing, and an untagged reagent goes unsaid (DC-4)
    local c, P = TreeEnv.setup(T, { noLoad = true })
    schematic(c, P, { F.ore, I.herb, 990998 })
    P.pf:Show()
    local log = trace(c.NS)
    for _ = 1, 100 do c.NS.ReagentBadges:Refresh(990001) end
    wrote(log, "[Badges] recipe 990001: 3 reagents, 1 tagged; no source for " .. F.ore .. ", 990998 (ForeverDB loading)")
    c.m.__fireTimers()
    c.m.__fireTimers()
    wrote(log, "[Badges] recipe 990001: 3 reagents, 2 tagged; no source for 990998")
    assertEqual(log.n("[Badges]"), 2, log.all())
    c.NS.SetByPath("list.badges", false)
    c.NS.ReagentBadges:Refresh(990001)
    wrote(log, "[Badges] recipe 990001: the source tags are turned off")
    c.done()
end)

test("debug trace: a reagent list that cannot be read is said once, and again after a good read", function()
    -- red under: the line at every repaint, 100 for 100 (docs/debug-coverage/2026-12-31/ DC-2), or
    -- one that stays silent when the list breaks a second time
    local c, P = TreeEnv.setup(T, { noLoad = true })
    schematic(c, P, { F.ore })
    P.pf:Show()
    local pool = c.m.ProfessionsFrame.CraftingPage.SchematicForm.reagentSlotPool
    local good = pool.EnumerateActive
    local function broken() error("pool gone") end
    local BAD = "[Badges] reagent slot pool unreadable: no badges"
    pool.EnumerateActive = broken
    c.NS.State.debug = false
    c.NS.DebugLog:Clear()
    c.NS.ReagentBadges:Refresh(990001)
    assertEqual(#c.NS.DebugLog.buffer, 0, "logging off")
    local log = trace(c.NS)
    for _ = 1, 100 do c.NS.ReagentBadges:Refresh(990001) end
    wrote(log, BAD)
    pool.EnumerateActive = good
    c.NS.ReagentBadges:Refresh(990001)
    pool.EnumerateActive = broken
    c.NS.ReagentBadges:Refresh(990001)
    wrote(log, BAD, 2)
    c.done()
end)

test("debug trace: the window question and the skin picker say what holds them back", function()
    -- red under: both waiting or skipped in silence (DC-16)
    local c = Core.new(T)
    local NS = c.NS
    local fighting, holding = true, false
    NS.Compat.InCombatLockdown = function() return fighting end
    NS.ProfessionChoice.Due = function() return true end
    NS.ProfessionChoice.Holding = function() return holding end
    NS.ProfessionChooser.Show = function() return {} end
    local log = trace(NS)
    NS.ProfessionChoice.MaybeAsk()
    NS.ProfessionChoice.MaybeAsk()
    wrote(log, "[List] profession window question waits for combat to end")
    NS.db.profile.skin.pickerSeen = false
    NS.MaybeShowSkinPicker()
    wrote(log, "[Skin] picker not shown: in combat")
    fighting, holding = false, true
    NS.MaybeShowSkinPicker()
    wrote(log, "[Skin] picker not shown: behind the profession window question")
    c.fake.restore()
end)

test("debug trace: what the login found is held until logging is on, each line once", function()
    -- red under: the tooltip hook, the missing row menu and the write to EllesmereUI's option lost at
    -- login, and the menu line again on every profession switch (DC-17)
    local c = ListEnv.setup()
    local NS = c.NS
    NS.Compat.EllesmereProfessionsAvailable = function() return true end
    NS.Compat.SetEllesmereTabs = function() return true end
    c.m.StaticPopup_Show = function() end
    NS.ProfessionChoice.Apply("tradecraft")
    NS.DebugLog:SetEnabled(true)
    local text = table.concat(NS.DebugLog.buffer, "\n")
    for _, needle in ipairs({ "hook: ", "Menu.ModifyMenu missing", "EllesmereUI Profession Tabs off for profession.owner tradecraft" }) do
        assertTrue(text:find(needle, 1, true) ~= nil, "missing '" .. needle .. "' in:\n" .. text)
    end
    local log = trace(NS)
    for _ = 1, 3 do c.m.__fireEvent("TRADE_SKILL_DATA_SOURCE_CHANGED") end
    assertEqual(log.n("Menu.ModifyMenu"), 0, log.all())
    c.fake.restore()
end)

-- ── the Recipe tree, a row's moves and the waypoint (DC-6, DC-7, DC-19) ─────────────────────────

test("debug trace: the Recipe tree says why it opened, or stayed closed, with the Professions window", function()
    -- red under: no line at all, with four settings that can keep it closed (DC-6)
    local function visit(set)
        local c, P = TreeEnv.setup(T)
        if set then set(c, P) end
        local log = trace(c.NS)
        P.pf:Show()
        c.done()
        return log
    end
    wrote(visit(), "[Tree] opened with Professions (docked)")
    wrote(visit(function(c) c.NS.SetByPath("char.treeOpen", false) end), "[Tree] stays closed: closed by the player")
    wrote(visit(function(c) c.NS.SetByPath("tree.open", false) end), "[Tree] stays closed: set not to open")
    wrote(visit(function(c) c.NS.SetByPath("tree.dock", false) end), "[Tree] stays closed: set not to dock")
end)

test("debug trace: a pinned Recipe tree says once that it does not follow the list", function()
    -- red under: a pick in the list that moves nothing, unexplained (DC-6)
    local c, P = TreeEnv.setup(T)
    P.pf:Show()
    local log = trace(c.NS)
    c.NS.RecipeTree.ShowItem(F.ore)
    for _ = 1, 3 do P.select(990001) end
    wrote(log, "[Tree] not following the list: pinned to item " .. F.ore)
    c.NS.RecipeTree.ShowRecipe(990002)
    c.NS.RecipeTree.ShowItem(F.ore)
    P.select(990001)
    wrote(log, "[Tree] not following the list: pinned to item " .. F.ore, 2)   -- a new pin says it again
    c.done()
end)

test("debug trace: a tree build is one line: its rows, the items with no source and the names loading", function()
    -- red under: only the TIMING line, with no recipe, size or unplaced item (DC-7)
    local KIT = 990950
    local c, P = TreeEnv.setup(T, { recipes = { [KIT] = { skillLine = 164, made = 990960, madeMin = 1, madeMax = 1,
        name = "Fixture Kit", reagents = { [F.ore] = 3, [990998] = 1 } } } })
    c.NS.ForeverDB.Available()
    P.pf:Show()
    local log = trace(c.NS)
    c.NS.RecipeTree.ShowRecipe(KIT)
    wrote(log, "[Tree] recipe 990950 x1: 3 rows, 1 with no source (990998), 2 names still loading")
    c.bump()   -- the first one says what the mats bar holds
    log.wipe()
    for _ = 1, 100 do c.bump() end
    assertEqual(#log, 0, log.all())
    c.done()
end)

test("debug trace: the refusals chat shows have a log line with the id", function()
    -- red under: chat alone says why, and a pasted log carries no chat (DC-19)
    local c = TreeEnv.setup(T)
    local NS = c.NS
    local log = trace(NS)
    NS.Waypoint:To({ kind = "object", id = 990731, name = "Fixture Box" })
    wrote(log, "[Waypoint] no position for object 990731")
    NS.Waypoint.Pick = function() return { mapID = 990, x = 0.5, y = 0.25, label = "Fixture Vendor" } end
    NS.Waypoint.Provider = function() return "chat" end
    NS.Waypoint:To({ kind = "vendor", id = 990732 })
    wrote(log, "[Waypoint] set: Fixture Vendor on map 990, shown by ")
    NS.Compat.ItemLink = function() return nil end
    NS.TreeNav.LinkItem(990100)
    wrote(log, "[Nav] item 990100 not linked: still loading")
    NS.Compat.ItemLink = function() return "[link]" end
    NS.Compat.InsertLink = function() return false end
    NS.TreeNav.LinkItem(990100)
    wrote(log, "[Nav] item 990100 not linked: no chat box is open")
    NS.Compat.InCombatLockdown = function() return true end
    NS.TreeNav.ShowInProfessions(990001)
    wrote(log, "[Nav] Show in Professions refused: in combat (recipe 990001)")
    NS.Compat.InCombatLockdown = function() return false end
    NS.Compat.OpenRecipe = function() return false end
    NS.TreeNav.ShowInProfessions(990001)
    wrote(log, "[Nav] Show in Professions failed (recipe 990001)")
    NS.Compat.OpenRecipe = function() return true end
    NS.TreeNav.ShowInProfessions(990001)
    wrote(log, "[Nav] Show in Professions opened recipe 990001")
    NS.RecipeTree.ShowItem("zzz")
    wrote(log, "[Tree] zzz names no item")
    c.done()
end)

test("debug trace: a category of the player's own that is refused has its reason in the log too", function()
    -- red under: chat alone says why (docs/debug-coverage/2026-12-31-2/ DC-2)
    local Bar = dofile("tests/matsbar_env.lua")
    local B = Bar.bags(Bar.HELD)
    local NS, L = B.NS, B.NS.L
    NS.MatsBarItems.AddCategory("Alchemy supplies")
    local view = Bar.renderTab(B, L["Items"])
    local name, remove = view.all("EditBox", L["New category name"])[1], nil
    for _, w in ipairs(view.made) do
        if w.type == "Button" and w.text == L["Remove"] then remove = w end
    end
    local chat = {}
    NS.Print = function(line) chat[#chat + 1] = line end
    local function refuse()
        B.m.inCombat = false
        name:__fire("OnEnterPressed", "")
        name:__fire("OnEnterPressed", "alchemy SUPPLIES")
        B.m.inCombat = true
        name:__fire("OnEnterPressed", "Smithing supplies")
        remove:__fire("OnClick")
        B.m.inCombat = false
    end
    NS.DebugLog:Clear()
    NS.State.debug = false
    refuse()
    assertEqual(#NS.DebugLog.buffer, 0, "logging off")
    assertEqual(#chat, 4, "chat says each refusal")
    local log = trace(NS)
    refuse()
    assertEqual(#chat, 8, "and still does with logging on")
    wrote(log, "[Bar] category not added: " .. L["Name the category first."])
    wrote(log, "[Bar] category not added: " .. L["There is already a category named %s."]:format("alchemy SUPPLIES"))
    wrote(log, "[Bar] category change refused: in combat", 2)
    assertEqual(log.n("[Bar]"), 4, log.all())
end)

-- ── the shopping list (DC-8 to DC-11) ──────────────────────────────────────────────────────────

local ShopEnv = dofile("tests/shopping_env.lua")

test("debug trace: an add to the shopping list has one line for each way it can end", function()
    -- red under: chat alone says what an add did, with no item named (DC-8)
    local c = ShopEnv.setup({})
    local log = trace(c.NS)
    c.NS.Shopping:Add(ShopEnv.KIT, 1)
    wrote(log, "[Shop] add recipe 990950 x1: " .. F.ore .. " need 3 (3 to buy)")
    c.NS.Shopping:Clear()
    c.bags[F.ore] = 9
    c.bump()
    log.wipe()
    c.NS.Shopping:Add(ShopEnv.KIT, 1)
    wrote(log, "[Shop] add recipe 990950 x1: all held, " .. F.ore .. " need 3 (0 to buy)")
    c.NS.Shopping:Add(990001, 2)
    wrote(log, "[Shop] add recipe 990001 x2: nothing to add, 0 of ")
    wrote(log, " mats are vendor mats")
    c.done()
end)

test("debug trace: an add that waits for ForeverDB is queued, then replayed, dropped or refused", function()
    -- red under: a queued add with no line, and a dropped one that never says so (DC-8)
    local c = ShopEnv.setup({ load = false })
    local log = trace(c.NS)
    c.NS.Shopping:Add(ShopEnv.KIT, 1)
    c.NS.Shopping:Add(ShopEnv.CASING, 1)
    wrote(log, "[Shop] add recipe 990950 x1: queued, ForeverDB is loading")
    c.m.__fireTimers()
    c.m.__fireTimers()
    wrote(log, "[Shop] 2 queued adds replayed")
    c.done()
    c = ShopEnv.setup({ load = false })
    log = trace(c.NS)
    c.NS.Shopping:Add(ShopEnv.KIT, 1)
    c.NS.bus:SendMessage(c.NS.MSG.FDB_LOADED, false, "corrupt", "base")
    wrote(log, "[Shop] 1 queued adds dropped: ForeverDB did not load")
    c.done()
    c = TreeEnv.setup(T, { preset = "missing" })
    log = trace(c.NS)
    c.NS.Shopping:Add(990001, 1)
    wrote(log, "[Shop] add recipe 990001 x1: refused, no ForeverDB")
    c.done()
end)

test("debug trace: an entry leaving the shopping list says what took it off", function()
    -- red under: an entry the bags cover, removed, changed or cleared, gone without a line (DC-9)
    local c = ShopEnv.setup({})
    local SH = c.NS.Shopping
    SH:Add(ShopEnv.KIT, 1)
    local log = trace(c.NS)
    c.bump()   -- the first one says what the mats bar holds
    log.wipe()
    for _ = 1, 100 do c.bump() end
    assertEqual(#log, 0, log.all())
    c.bags[F.ore] = 3
    c.bump()
    wrote(log, "[Shop] bags cover " .. F.ore .. ": off the list")
    c.bags[F.ore] = 0
    c.bump()
    SH:Add(ShopEnv.BLADE_KIT, 1)
    SH:SetNeed(F.ore, 5)
    wrote(log, "[Shop] need of " .. F.ore .. " set to 5")
    SH:Remove(F.ore)
    wrote(log, "[Shop] removed " .. F.ore)
    SH:Clear()
    wrote(log, "[Shop] cleared 1 entries")
    -- the bank covers it: hidden, and shown again when the bank count goes
    local owned = 0
    c.NS.Holdings.Owned = function(_, id) return c.NS.Counts:Have(id) + owned end
    SH:Add(ShopEnv.KIT, 1)
    owned = 3
    c.bump()
    wrote(log, "[Shop] hidden, held in bank or alts: " .. F.ore)
    owned = 0
    c.bump()
    wrote(log, "[Shop] to buy again: " .. F.ore)
    c.done()
end)

test("debug trace: a vendor visit says why the shopping window opened, or did not", function()
    -- red under: nothing at a vendor that sells none of the list, or with the setting off (DC-10)
    local c = ShopEnv.setup({ items = { { id = F.ore, price = 60 }, { id = 990997, price = 5 } } })
    local M = c.M
    local log = trace(c.NS)
    M.open()
    wrote(log, "[Shop] vendor: the list is empty")
    M.close()
    c.NS.Shopping:Add(ShopEnv.KIT, 1)
    local items = M.items
    M.items = { items[2] }
    M.open()
    for _ = 1, 100 do
        c.m.__fireEvent("MERCHANT_UPDATE")
        c.m.__fireTimers()
    end
    wrote(log, "[Shop] vendor: none of 1 entries sold here (1 items read)")
    M.close()
    M.items = items
    M.open()
    wrote(log, "[Shop] vendor: 1 of 1 entries sold here, window opened")
    M.close()
    c.NS.SetByPath("shop.autoOpen", false)
    M.open()
    wrote(log, "[Shop] vendor: opening is turned off")
    M.close()
    c.done()
end)

test("debug trace: a Buy click says what it asked for, and why it asked for less or nothing", function()
    -- red under: no line in any of the plays, and a row the vendor no longer sells skipped unsaid (DC-11)
    local c = ShopEnv.setup({ items = { { id = F.ore, price = 60 }, { id = F.blade, price = 25 } } })
    local M = c.M
    c.NS.Shopping:Add(ShopEnv.BLADE_KIT, 1)
    M.open()
    local log = trace(c.NS)
    local fighting = true
    c.NS.Compat.InCombatLockdown = function() return fighting end
    c.buy()
    wrote(log, "[Shop] buy refused: in combat")
    fighting = false
    M.money = 0
    c.buy()
    wrote(log, "[Shop] buy: 0 of 2 rows asked for, 0c; short of money for " .. F.blade .. ", " .. F.ore)
    M.money, M.deliver = 1000000, false
    M.items[2] = { id = 990997, price = 5 }
    c.buy()
    wrote(log, "[Shop] buy: 1 of 2 rows asked for, 60c; no longer sold: " .. F.blade)
    c.buy()
    wrote(log, "[Shop] buy ignored: the last one is still settling")
    c.m.__fireTimers()
    c.m.MerchantFrame:Hide()
    c.buy()
    wrote(log, "[Shop] buy refused: no vendor is open")
    c.done()
end)

-- ── the tracker, the mats bar and the setting values (DC-12, DC-13, DC-18) ─────────────────────

test("debug trace: a tracked recipe is followed from its add to its message and its removal", function()
    -- red under: no line, so "I never got the message" has no answer (DC-12)
    local c = ShopEnv.setup({})
    local TR, CASING = c.NS.Tracker, ShopEnv.CASING
    local log = trace(c.NS)
    TR:Add(CASING, 1)
    wrote(log, "[Track] added 990952 x1")
    TR:Add(CASING, 2)
    wrote(log, "[Track] 990952 set to x2")
    c.bags[F.ore] = 4
    c.bump()
    wrote(log, "[Track] 990952 x2 is craftable: message shown")
    wrote(log, "toast shown")   -- the message library's own line
    log.wipe()
    for _ = 1, 100 do c.bump() end
    assertEqual(log.n("[Track]"), 0, log.all())
    c.bags[F.ore] = 0
    c.bump()
    wrote(log, "[Track] 990952 fell short again")
    c.NS.SetByPath("tracker.toast", false)
    c.bags[F.ore] = 4
    c.bump()
    wrote(log, "[Track] 990952 x2 is craftable: message is turned off")
    TR:Remove(CASING)
    wrote(log, "[Track] removed 990952")
    c.done()
end)

test("debug trace: a tracked list a fight hides says so once per fight, and the report gives the reason", function()
    -- red under: Hide in combat takes the list down with no line, "my tracked recipes disappeared"
    -- (docs/debug-coverage/2026-12-31/ DC-1); a line per bag update of the fight; a second fight unsaid
    local c = ShopEnv.setup({})
    local NS, m = c.NS, c.m
    local function fight(on)
        m.InCombatLockdown = function() return false end   -- still false inside the start event
        m.__fireEvent(on and "PLAYER_REGEN_DISABLED" or "PLAYER_REGEN_ENABLED")
        m.InCombatLockdown = function() return on end
    end
    local function report()
        local out = {}
        for i, line in ipairs(NS.DebugLog:BuildDiagnostics().lines) do out[i] = tostring(line[2]) end
        return table.concat(out, "\n")
    end
    local HIDDEN = "[Track] list hidden: in combat"
    NS.Tracker:Add(ShopEnv.CASING, 1)
    NS.State.debug = false
    NS.DebugLog:Clear()
    NS.SetByPath("tracker.hideInCombat", true)
    fight(true)
    fight(false)
    assertEqual(#NS.DebugLog.buffer, 0, "logging off")
    NS.SetByPath("tracker.hideInCombat", false)
    local log = trace(NS)
    for _ = 1, 100 do fight(true) fight(false) end
    assertEqual(log.n("[Track]"), 0, "the setting off: " .. log.all())
    NS.SetByPath("tracker.hideInCombat", true)
    fight(true)
    for _ = 1, 100 do NS.Tracker.Refresh() end
    wrote(log, HIDDEN)
    assertTrue(report():find("tracker hidden: in combat", 1, true) ~= nil, report())
    fight(false)
    assertTrue(report():find("tracker hidden", 1, true) == nil, "back on screen: no reason")
    fight(true)
    wrote(log, HIDDEN, 2)
    fight(false)
    NS.Tracker.Toggle(false)
    fight(true)
    wrote(log, HIDDEN, 2)   -- put away by hand: its [Set] line has said so
    fight(false)
    c.done()
end)

test("debug trace: the mats bar says what it shows, or what hides it, on a change alone", function()
    -- red under: "my mats bar is gone" with five settings that can cause it and no line (DC-13)
    local E = dofile("tests/matsbar_env.lua")
    local B = E.bags(E.HELD)
    local NS = B.NS
    local log = trace(NS)
    for _ = 1, 100 do
        B.bump()
        B.m.__fireEvent("PLAYER_REGEN_DISABLED")
        B.m.__fireEvent("PLAYER_REGEN_ENABLED")
    end
    wrote(log, "[Bar] shown: 2 categories, 3 mats (bags)")
    assertEqual(log.n("[Bar]"), 1, log.all())
    local function because(path, value, why)
        NS.SetByPath(path, value)
        wrote(log, "[Bar] hidden: " .. why)
        NS.SetByPath(path, NS.SchemaRuntime.Default(path))
        log.wipe()
    end
    because("bar.enabled", false, "turned off")
    because("visibility", "never", "visibility is set to never")
    because("visibility", "inCombat", "visible in combat only")
    NS.SetByPath("bar.show", "nocombat")
    log.wipe()
    B.m.__fireEvent("PLAYER_REGEN_DISABLED")
    B.m.__fireEvent("PLAYER_REGEN_ENABLED")
    wrote(log, "[Bar] hidden: in combat")
    assertEqual(log.n("[Bar]"), 2, log.all())
    for i = #B.slots, 1, -1 do B.slots[i] = nil end
    B.bump()
    wrote(log, "[Bar] empty: no mats held")
end)

test("debug trace: a written list or color shows its value, never a table address", function()
    -- red under: "[Set] bar.hidden = table: 0x..." (DC-18)
    local E = dofile("tests/matsbar_env.lua")
    local B = E.bags(E.HELD)
    local NS = B.NS
    local log = trace(NS)
    NS.SetByPath("bar.hidden", { [990501] = true })
    wrote(log, "[Set] bar.hidden = {990501}")
    NS.SetByPath("bar.order", NS.MatsBar.Order())
    wrote(log, "[Set] bar.order = " .. NS.MatsBar.Order()[1] .. ", ")
    NS.SetByPath("bar.custom", { { key = "c1", name = "Fixture" } })
    wrote(log, "[Set] bar.custom = {key=c1, name=Fixture}")
    NS.SetByPath("bar.catOf", { [990501] = "c1" })
    wrote(log, "[Set] bar.catOf = 990501=c1")
    NS.SetByPath("bar.custom", {})
    wrote(log, "[Set] bar.custom = {}")
    NS.SetByPath("bar.labels", true)
    wrote(log, "[Set] bar.labels = true")
    local color
    for _, row in ipairs(NS.Schema) do
        if row.type == "color" then color = color or row.path end
    end
    assertTrue(color ~= nil, "a color row")
    NS.SetByPath(color, { 0.25, 0.5, 1, 1 })
    wrote(log, "[Set] " .. color .. " = 0.25, 0.50, 1, 1")
    assertEqual(log.n("table:"), 0, log.all())
end)

test("debug trace: with logging off a session writes nothing and builds no list", function()
    -- red under: a tally, a list or a line built before the gate (debug-logging-§8)
    local c = ShopEnv.setup({ items = { { id = F.ore, price = 60 } } })
    local NS, lists = c.NS, 0
    local real = NS.DebugList
    NS.DebugList = function(...) lists = lists + 1 return real(...) end
    NS.DebugLog:Clear()
    NS.State.debug = false
    NS.Shopping:Add(ShopEnv.KIT, 1)
    NS.Tracker:Add(ShopEnv.CASING, 1)
    NS.RecipeTree.ShowRecipe(ShopEnv.KIT)
    c.M.open()
    c.buy()
    c.bump()
    c.M.close()
    NS.Shopping:Clear()
    NS.SetByPath("bar.hidden", { [990501] = true })
    assertEqual(#NS.DebugLog.buffer, 0, "lines written with logging off")
    assertEqual(lists, 0, "lists built with logging off")
    c.done()
end)
