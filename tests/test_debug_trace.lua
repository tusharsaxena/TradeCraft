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

test("debug trace: no debug call builds its text before the gate", function()
    -- red under: tostring, SafeToString, table.concat or :format on an NS.Debug line that no
    -- NS.State.debug guards, at eight sites (DC-1): built with logging off too
    local bad = {}
    for _, path in ipairs(T.loadedAddonFiles) do
        local f = path:find("^libs/") == nil and io.open(path)
        local n, guard = 0, -9   -- the last line that tests the flag: it guards its own line and the next two
        for line in (f and f:lines() or function() end) do
            n = n + 1
            if line:find("NS.State.debug", 1, true) then guard = n end
            local eager = line:find("tostring(", 1, true) or line:find("SafeToString(", 1, true)
                or line:find("concat(", 1, true) or line:find("format(", 1, true)
            if eager and line:find("NS%.Debug%a*%(") and n - guard > 2
                and not line:find("^function NS") and not line:find("^%s*%-%-") then
                bad[#bad + 1] = path .. ":" .. n
            end
        end
        if f then f:close() end
    end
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
local function recipeRows()
    local recipes = {}
    for id, reagents in pairs({ [FULL] = { [I.herb] = 1 }, [PART] = { [I.herb] = 1, [I.vial] = 4 }, [NONE] = { [990998] = 2 } }) do
        recipes[id] = { skillLine = 164, made = id + 50, madeMin = 1, madeMax = 1, name = "Fixture " .. id, reagents = reagents }
    end
    local c, P = ListEnv.setup({ recipes = recipes })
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
