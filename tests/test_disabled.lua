-- tests/test_disabled.lua — slash-commands-§7's ten steps: disabled means not running.
local T = _G.TC_TEST
local NS, M = T.NS, T.mocks
local test, assertEqual, assertTrue, assertFalse = T.test, T.assertEqual, T.assertTrue, T.assertFalse

-- The bank and alt counts' data addons (modules/Holdings.lua): a Loot History API v1 and a
-- Syndicator whose callback registries record into `sources` (source|event -> { owner, fn }), so
-- the registration set below carries their callbacks and a stand-down that leaves one registered
-- goes red. Each unregister takes the owner's registration alone (CallbackHandler for Loot
-- History, CallbackRegistryMixin for Syndicator).
local function installSources(m, sources)
    local function unreg(key, owner)
        if sources[key] and sources[key].owner == owner then sources[key] = nil end
    end
    m.LootHistory = { API = { v1 = {
        Version = function() return 1 end,
        IsAvailable = function() return true end,
        Holders = function() return { "Me" } end,
        HolderInfo = function(h) return { name = h, isCurrent = true } end,
        ItemCount = function() return 0, {} end,
        RegisterCallback = function(owner, event, fn)
            sources["loothistory|" .. event] = { owner = owner, fn = fn }
            return true
        end,
        UnregisterCallback = function(owner, event) unreg("loothistory|" .. event, owner) end,
    } } }
    m.Syndicator = {
        API = {
            IsReady = function() return true end,
            GetCurrentCharacter = function() return "Me-Realm" end,
            GetInventoryInfoByItemID = function() return { characters = {} } end,
        },
        CallbackRegistry = {
            RegisterCallback = function(_, event, fn, owner)
                sources["syndicator|" .. event] = { owner = owner, fn = fn }
            end,
            UnregisterCallback = function(_, event, owner) unreg("syndicator|" .. event, owner) end,
        },
    }
end
local sources   -- the shared instance's data-addon registrations, once bringUp installs them

local function regKey(r)
    return ("%s|%s|%s|%s"):format(r.kind, tostring(r.event), tostring(r.unit), tostring(r.target or r.owner))
end
local function regSet()
    local out = {}
    for i, r in ipairs(M.__registrations()) do out[i] = regKey(r) end
    for key, r in pairs(sources or {}) do out[#out + 1] = "source|" .. key .. "|" .. tostring(r.owner) end
    table.sort(out)
    return out
end
local function joined(list) return table.concat(list, "\n  ") end

--- The addon's own top-level frames on screen: parented to UIParent (or to nothing) and shown.
--- A child's own shown flag outlives its hidden parent, so only the top of each tree is read.
local function shownTop()
    local out = {}
    for _, f in ipairs(M.__shownFrames()) do
        local parent = f.GetParent and f:GetParent()
        if parent == nil or parent == M.UIParent then out[f] = true end
    end
    return out
end
local function shownTopOf(mock)
    local out = {}
    for _, f in ipairs(mock.__shownFrames()) do
        local parent = f.GetParent and f:GetParent()
        if parent == nil or parent == mock.UIParent then out[f] = true end
    end
    return out
end
local function count(set)
    local n = 0
    for _ in pairs(set) do n = n + 1 end
    return n
end
--- Frames in `after` that `before` did not have: the shows a step caused.
local function newShows(before, after)
    local out = {}
    for f in pairs(after) do
        if not before[f] then out[#out + 1] = tostring(f.GetName and f:GetName() or f) end
    end
    return out
end
--- Every addon surface that can be on screen while enabled: the Recipe tree window, and the mats bar
--- (unlocked, so it stays up with nothing to show).
local function showEverything()
    NS.RecipeTree.Show()
    NS.SetByPath("locked", false)
end
local function hideEverything()
    NS.RecipeTree.Hide()
    NS.SetByPath("locked", true)
end
local function disable() NS.SetByPath("enabled", false) end
local function enable() NS.SetByPath("enabled", true) end

local function bringUp()
    -- Both data addons answer before the baseline, so their callbacks are in it.
    if not sources then
        sources = {}
        installSources(M, sources)
    end
    -- The skin library's EllesmereUI retry frame waits on PLAYER_LOGIN; the client fires it once.
    local skinLib = M.LibStub("LibKa0s-Skin-1.0", true)
    local retry = skinLib and skinLib.__euiEventFrame
    if retry then retry:__fire("OnEvent", "PLAYER_LOGIN") end
    -- LibKa0s v1.137.0: the ForeverDB load scheduler's frame and the stepper's idle frame are the
    -- library's, and each hears PLAYER_ENTERING_WORLD until it first fires; the client fires it once,
    -- before a player can reach the enabled toggle.
    local fdbLib = M.LibStub("LibKa0s-ForeverDB-1.0", true)
    local stepLib = M.LibStub("LibKa0s-Stepper-1.0", true)
    for _, f in ipairs({ fdbLib and fdbLib.__loadFrame or false, stepLib and stepLib.__idleFrame or false }) do
        if f and f.__frameEvents and f.__frameEvents.PLAYER_ENTERING_WORLD then
            f:__fire("OnEvent", "PLAYER_ENTERING_WORLD")
        end
    end
    enable()
    NS.db.profile.skin.pickerSeen = true
    NS.addon:OnEnable()
    -- Timers an earlier suite left queued (a library window's deferred paint) are not this addon's.
    for i = #M.__timers, 1, -1 do M.__timers[i] = nil end
    return regSet()
end

test("disabled 1: the enabled addon registers something to stand down from", function()
    local R_on = bringUp()
    assertTrue(#R_on > 0, "the baseline registration set is empty")
    assertTrue(sources["loothistory|HoldingsChanged"] ~= nil and sources["syndicator|BagCacheUpdate"] ~= nil
        and sources["syndicator|MailCacheUpdate"] ~= nil, "the baseline misses the data addons' callbacks")
    -- The other two baselines: the armed timers and the frames on screen.
    NS.addon:ScheduleTimer(function() end, 5)
    showEverything()
    local T_on, F_on = #M.__timers(), shownTop()
    assertTrue(T_on > 0, "the baseline armed-timer set is empty")
    assertTrue(count(F_on) >= 1, "the baseline shown-frame set misses an addon surface")
    for i = #M.__timers, 1, -1 do M.__timers[i] = nil end
    hideEverything()
end)

test("disabled 2-3: writing `enabled` through the seam leaves NOTHING registered", function()
    -- red under: drop addon:UnregisterAllEvents() (or NS.BusStandDown()) from NS.StandDown
    -- (core/TradeCraft.lua): the addon's events or the window's bus target survive the disable.
    -- red under: a Holdings STAND_DOWN step without H:Unhook (modules/Holdings.lua): Loot History's
    -- HoldingsChanged and Syndicator's BagCacheUpdate / MailCacheUpdate survive the disable.
    bringUp()
    disable()
    assertEqual(#regSet(), 0, "survivors:\n  " .. joined(regSet()))
    enable()
end)

test("disabled 4: no timer is left armed", function()
    bringUp()
    NS.addon:ScheduleTimer(function() end, 5)
    disable()
    assertEqual(#M.__timers(), 0, "timers left armed on a stood-down addon")
    enable()
end)

test("disabled 5: every frame that was on screen is hidden, and Show refuses", function()
    bringUp()
    local before = shownTop()
    showEverything()
    local F_on = {}
    for f in pairs(shownTop()) do if not before[f] then F_on[f] = true end end
    assertTrue(NS.RecipeTree.IsShown(), "precondition: the window is up")
    assertTrue(count(F_on) >= 1, "precondition: every addon surface is up")
    disable()
    for f in pairs(F_on) do
        assertFalse(f.__shown, tostring(f.GetName and f:GetName() or f) .. " survived the stand-down")
    end
    M.__resetPrinted()
    NS.RecipeTree.Show()
    assertFalse(NS.RecipeTree.IsShown(), "Show let the window back while disabled")
    enable()
    hideEverything()
end)

test("disabled 6: firing every baseline event writes nothing, says nothing, shows nothing", function()
    bringUp()
    -- event -> every target registered for it: the addon object, and any module's own tracked
    -- bus target.
    local events = {}
    for _, r in ipairs(M.__registrations()) do
        -- an EventRegistry callback (kind "callback", no target) is no game event; the stand-down
        -- unregisters it, which disabled 9's registration set checks
        if r.kind ~= "message" and r.kind ~= "callback" then
            events[r.event] = events[r.event] or {}
            events[r.event][r.target] = true
        end
    end
    assertTrue(events.PLAYER_REGEN_DISABLED, "the combat-entry event is in the baseline by name")
    -- red under: drop addon:UnregisterAllEvents() from NS.StandDown (core/TradeCraft.lua):
    -- OnEnterCombat runs on PLAYER_REGEN_DISABLED, ends test mode and prints.
    disable()
    M.__resetSvWrites()
    M.__resetPrinted()
    local shown = shownTop()
    for event in pairs(events) do M.__fire(event) end
    assertEqual(#M.__svWrites(), 0, "SavedVariables writes from a game event")
    assertEqual(#M.__printed(), 0, "lines printed: " .. joined(M.__printed()))
    assertEqual(joined(newShows(shown, shownTop())), "", "frames shown by a game event")
    -- Each fire must be shown to reach a handler, or the silence above is the harness's.
    for event, targets in pairs(events) do
        local reached = 0
        for target in pairs(targets) do reached = reached + M.__fireUnconditional(target, event) end
        assertTrue(reached >= 1, event .. " reached no handler, so step 6 proved nothing")
    end
    assertEqual(#M.__printed(), 0, "lines printed by a handler fired after the stand-down")
    assertEqual(#M.__svWrites(), 0, "SavedVariables writes by a handler fired after the stand-down")
    assertEqual(joined(newShows(shown, shownTop())), "", "frames shown by a handler fired after the stand-down")
    enable()
end)

test("disabled 7: every live verb answers, and each feature verb refuses on one line", function()
    local LIVE = {
        help = true, config = true, version = true, enable = true, disable = true, debug = true,
        perf = true, get = true, set = true, list = true, reset = true, resetall = true,
        diagnostics = true,
    }
    local realOpen, opened = NS.OpenOptionsPanel, 0
    NS.OpenOptionsPanel = function() opened = opened + 1 end
    bringUp()
    local refusal = NS.Slash:DisabledLine()
    for _, entry in ipairs(NS.COMMANDS) do
        local verb = entry[1]
        disable()
        M.__resetPrinted()
        NS.Slash:OnSlash(verb)
        local out = M.__printed()
        if verb == "help" then
            -- help prints the whole index while disabled (the library heads it with the notice).
            assertTrue(#out > 2, "/tc help prints the index while disabled: " .. joined(out))
        elseif LIVE[verb] then
            for _, line in ipairs(out) do
                assertFalse(line:find(refusal, 1, true) ~= nil, "/tc " .. verb .. " refused: " .. line)
            end
        else
            assertEqual(#out, 1, "/tc " .. verb .. " refuses on ONE line: " .. joined(out))
            assertTrue(out[1]:find(refusal, 1, true) ~= nil, "/tc " .. verb .. ": " .. tostring(out[1]))
        end
    end
    -- The reserved verbs' other forms: `debug diagnostics` answers as `diagnostics` does.
    for _, line in ipairs({ "debug diagnostics", "diagnostics" }) do
        disable()
        M.__resetPrinted()
        NS.Slash:OnSlash(line)
        local out = M.__printed()
        assertTrue(#out >= 1, "/tc " .. line .. " printed nothing while disabled")
        for _, l in ipairs(out) do
            assertFalse(l:find(refusal, 1, true) ~= nil, "/tc " .. line .. " refused: " .. l)
        end
    end
    NS.DebugLog:Hide()
    disable()
    opened = 0
    NS.Slash:OnSlash("")
    assertEqual(opened, 1, "a bare /tc opens the settings panel while disabled")
    NS.OpenOptionsPanel = realOpen
    enable()
    -- Under the perf hold alone, a feature verb answers the capture line, never the disabled one.
    NS.Lifecycle:Hold(NS.HOLD_PERF)
    M.__resetPrinted()
    NS.Slash:OnSlash("show")
    NS.Lifecycle:Release(NS.HOLD_PERF)
    local out = M.__printed()
    assertEqual(#out, 1, joined(out))
    assertTrue(out[1]:find("Not available during a performance capture.", 1, true) ~= nil, out[1])
    assertFalse(out[1]:find(refusal, 1, true) ~= nil, "the perf hold answered the disabled line")
    NS.RecipeTree.Hide()
end)

test("disabled 7b: under the perf hold alone every feature verb refuses on the capture line, writing nothing", function()
    -- red under: a dispatcher with no isPerfHeld (LibKa0s-Slash-1.0 24), so a feature verb whose
    -- handler has no stand-down check of its own runs and writes under the perf hold
    local LIVE = {
        help = true, config = true, version = true, enable = true, disable = true, debug = true,
        perf = true, get = true, set = true, list = true, reset = true, resetall = true,
        diagnostics = true,
    }
    bringUp()
    local line = NS.Slash:PerfHeldLine()
    T.assertLibraryConstant(line, "LibKa0s-Slash-1.0", "PERF_HELD_LINE")
    local shown, bad = shownTop(), {}
    for _, entry in ipairs(NS.COMMANDS) do
        local verb = entry[1]
        if not LIVE[verb] then
            NS.Lifecycle:Hold(NS.HOLD_PERF)
            M.__resetPrinted()
            M.__resetSvWrites()
            NS.Slash:OnSlash(verb)
            local out, writes = M.__printed(), #M.__svWrites()
            NS.Lifecycle:Release(NS.HOLD_PERF)
            if #out ~= 1 or not out[1]:find(line, 1, true) or writes ~= 0 then
                bad[#bad + 1] = ("/tc %s: %d line(s), %d write(s): %s"):format(verb, #out, writes, joined(out))
            end
        end
    end
    assertEqual(joined(bad), "", "each feature verb answers the capture line on one line and writes nothing")
    assertEqual(joined(newShows(shown, shownTop())), "", "a verb showed a frame under the perf hold")
    hideEverything()
end)

--- A headless MenuUtil: CreateContextMenu runs the generator on a recording root and answers it.
local function menuMock()
    local root = { rows = {} }
    local function entry(kind, label)
        local e = { kind = kind, label = label, enabled = true }
        function e.SetEnabled(_, on) e.enabled = on and true or false end
        root.rows[#root.rows + 1] = e
        return e
    end
    function root.CreateTitle(_, label) return entry("title", label) end
    function root.CreateCheckbox(_, label) return entry("checkbox", label) end
    function root.CreateButton(_, label) return entry("button", label) end
    return { CreateContextMenu = function(owner, gen) gen(owner, root) end }, root
end

test("disabled 8: the launcher's clicks and the key bindings while disabled", function()
    -- red under: a launcher whose isEnabled accessor reads the stand-down instead of the stored
    -- `enabled` (Enabled grays too), or a binding handler that toggles without the stand-down check.
    bringUp()
    disable()
    local realOpen, opened = NS.OpenOptionsPanel, 0
    NS.OpenOptionsPanel = function() opened = opened + 1 end
    M.__resetSvWrites()
    local shown = shownTop()
    NS.Launcher:Object().OnClick(nil, "LeftButton")
    assertEqual(opened, 1, "left-click opens the panel while disabled")
    assertEqual(joined(newShows(shown, shownTop())), "", "the left-click showed a frame")
    -- Right: the options menu, Enabled clickable and every other entry grayed.
    local realMU = M.MenuUtil
    local mu, root = menuMock()
    M.MenuUtil = mu
    opened = 0
    NS.Launcher:Object().OnClick(nil, "RightButton")
    M.MenuUtil = realMU
    NS.OpenOptionsPanel = realOpen
    assertEqual(opened, 0, "right-click opens the menu, not the panel")
    local checks = 0
    for _, e in ipairs(root.rows) do
        if e.kind == "checkbox" then
            checks = checks + 1
            if e.label == "Enabled" then
                assertTrue(e.enabled, "Enabled is clickable while disabled: " .. e.label)
            else
                assertFalse(e.enabled, "grayed while disabled: " .. e.label)
            end
        end
    end
    assertEqual(checks, 5, "the menu lists Enabled, Locked, Test mode, Show window and Mats bar")
    assertEqual(#M.__svWrites(), 0, "opening the menu wrote SavedVariables")
    assertEqual(joined(newShows(shown, shownTop())), "", "opening the menu showed a frame")
    -- The binding (Show window) refuses on one line, toggles nothing, writes nothing.
    for _, button in ipairs({ NS.RecipeTree.__toggleButton }) do
        M.__resetPrinted()
        button:GetScript("OnClick")(button, "LeftButton")
        assertFalse(NS.RecipeTree.IsShown(), "a binding showed the window while disabled")
        assertEqual(#M.__printed(), 1, "the binding refuses on one line")
        assertTrue(M.__printed()[1]:find(NS.Slash:DisabledLine(), 1, true) ~= nil, M.__printed()[1])
    end
    assertEqual(#M.__svWrites(), 0, "a SavedVariables write while disabled")
    assertEqual(joined(newShows(shown, shownTop())), "", "a binding showed a frame")
    -- Enabled, under the perf hold alone: no toggle, the capture line, never the disabled one.
    enable()
    NS.Lifecycle:Hold(NS.HOLD_PERF)
    for _, button in ipairs({ NS.RecipeTree.__toggleButton }) do
        M.__resetPrinted()
        button:GetScript("OnClick")(button, "LeftButton")
        local out = M.__printed()
        assertFalse(NS.RecipeTree.IsShown(), "a binding toggled under the perf hold")
        assertEqual(#out, 1, "one line under the perf hold: " .. joined(out))
        assertTrue(out[1]:find("Not available during a performance capture.", 1, true) ~= nil, out[1])
        assertFalse(out[1]:find(NS.Slash:DisabledLine(), 1, true) ~= nil, "the perf hold answered the disabled line")
    end
    NS.Lifecycle:Release(NS.HOLD_PERF)
end)

test("disabled 9: re-enabling restores the registration set from current state", function()
    local R_on = bringUp()
    disable()
    NS.SetByPath("scale", 1.25)   -- one setting changed while disabled
    local f = NS.MatsBar.Frame()
    local realScale, scale = f.SetScale, nil
    f.SetScale = function(_, s) scale = s end
    -- red under: an NS.StandUp that skips NS.MatsBar.ApplySettings (the bar keeps the scale it had
    -- when it stood down); nothing here calls OnEnable, so only the stand-up can apply it.
    enable()
    assertEqual(joined(regSet()), joined(R_on))
    f.SetScale = realScale
    assertEqual(scale, 1.25, "the rebuilt bar reads the setting changed while disabled")
    hideEverything()
    NS.SetByPath("scale", 1)
end)

test("disabled 10: releasing ONE hold does not resurrect an addon the other holds down", function()
    -- red under: an enable path, or a perf resume, that calls NS.StandUp() directly instead of
    -- releasing its hold - the registration set comes back non-empty under the other hold.
    bringUp()
    T.assertLatchHoldOrder{
        lifecycle = NS.Lifecycle, perfHold = NS.HOLD_PERF,
        setEnabled = function(on) NS.SetByPath("enabled", on) end,
        regSet = regSet, label = "TradeCraft",
    }
    -- The data-addon fakes leave the shared mock with the shared-instance steps.
    NS.Holdings:Unhook()
    M.LootHistory, M.Syndicator, sources = nil, nil, nil
end)

-- ── step 11: every surface added since the scaffold ─────────────────────────────────────────
--
-- The ten steps above run on the shared instance, where no Professions window exists, so the recipe
-- list, the reagent badges and the docked panel never attach there. This step builds a fresh
-- instance on a fake Professions window (the recipe list's ScrollBox, the SchematicForm, the frame
-- the docked panel hangs on), a fake TooltipDataProcessor, a fake C_Map and the ForeverDB fake, brings
-- up every surface M3 to M8 added, disables, and then drives each surface's own entry points (the row
-- initializer, the form's Init and AllocationsModified, the selection callback, the tooltip post call,
-- the bus messages, the merchant and item events): nothing may paint, print, write SavedVariables or
-- show a frame.

local Core = dofile("tests/datacore_env.lua")
local FDBK = dofile("tests/_kit/mock_foreverdb.lua")

local function professionsWindow(m, P)
    m.hooksecurefunc = function(t, name, fn)
        local orig = t[name]
        t[name] = function(...) orig(...) fn(...) end
    end
    local pf = m.CreateFrame("Frame")
    local list = m.CreateFrame("Frame", nil, pf)
    local box = m.CreateFrame("Frame", nil, list)
    list.ScrollBox, list.FilterDropdown = box, m.CreateFrame("Frame", nil, list)
    function box.ForEachFrame(_, fn) for _, r in ipairs(P.rows) do if fn(r.frame, r.data) then return end end end
    local form = m.CreateFrame("Frame", nil, pf)
    form.Reagents = m.CreateFrame("Frame", nil, form)
    form.reagentSlotPool = { EnumerateActive = function()
        local i = 0
        return function() i = i + 1 return P.slots[i] end
    end }
    function form.Init() end
    function form.GetRecipeInfo() return P.current end
    -- An owner-keyed CallbackRegistry, as Blizzard's: RegisterCallback(event, fn, owner) and
    -- UnregisterCallback(event, owner). The form's holds AllocationsModified, the ScrollBox's the row
    -- initializer (ScrollUtil.AddInitializedFrameCallback registers on the box under its owner).
    local function registry(t, into)
        function t.RegisterCallback(_, event, fn, owner)
            into[event] = into[event] or {}
            into[event][owner] = fn
        end
        function t.UnregisterCallback(_, event, owner)
            if into[event] then into[event][owner] = nil end
        end
    end
    registry(box, P.inits)
    registry(form, P.alloc)
    pf.CraftingPage = { RecipeList = list, SchematicForm = form }
    m.ProfessionsFrame = pf
    m.ProfessionsRecipeSchematicFormMixin = { Event = { AllocationsModified = 2 } }
    m.ScrollBoxListMixin = { Event = { OnInitializedFrame = "OnInitializedFrame" } }
    m.ScrollUtil = { AddInitializedFrameCallback = function(sb, cb, owner)
        sb:RegisterCallback(m.ScrollBoxListMixin.Event.OnInitializedFrame, cb, owner)
    end }
    m.EventUtil = { ContinueOnAddOnLoaded = function(_, fn) return fn() end }
    m.C_TradeSkillUI = {
        IsTradeSkillReady = function() return true end, IsTradeSkillLinked = function() return false end,
        IsTradeSkillGuild = function() return false end,
        GetChildProfessionInfo = function() return { parentProfessionID = 186 } end,
        GetAllRecipeIDs = function() return { P.recipe } end,
        GetRecipeInfo = function(id) return { recipeID = id, learned = true } end,
    }
    m.Enum = m.Enum or {}
    m.Enum.TooltipDataType = { Item = 0 }
    m.TooltipDataProcessor = { AddTooltipPostCall = function(_, fn) P.posts[#P.posts + 1] = fn end }
    m.CreateVector2D = function(x, y) return { x = x, y = y } end
    m.C_Map = {
        GetBestMapForUnit = function() return 9901 end,
        GetPlayerMapPosition = function() return { GetXY = function() return 0.1, 0.9 end } end,
        GetWorldPosFromMapPos = function(_, v) return 1, { x = v.x * 1000, y = v.y * 1000 } end,
        GetMapInfo = function(map) return { name = "Fixture Map " .. map } end,
    }
    P.pf, P.list, P.form = pf, list, form
end

-- A recipe row as the ScrollBox lays it out, and a reagent slot on the form.
local function row(m, P, recipeID)
    local f = m.CreateFrame("Button", nil, P.list.ScrollBox)
    f.Label = f:CreateFontString(nil, "OVERLAY")
    local data = { recipeInfo = { recipeID = recipeID } }
    local node = { GetData = function() return data end }
    P.rows[#P.rows + 1] = { frame = f, data = node }
    return f, node
end
local function slot(m, P, itemID)
    local sl = m.CreateFrame("Frame", nil, P.form.Reagents)
    sl.Name = sl:CreateFontString(nil, "BORDER")
    function sl.GetReagentSlotSchematic()
        return { reagentType = 1, quantityRequired = 1, reagents = { { itemID = itemID } } }
    end
    P.slots[#P.slots + 1] = sl
    return sl
end
local function tip(m)
    local t = m.__stubFrame()
    t.lines = {}
    rawset(t, "AddLine", function(self, text) self.lines[#self.lines + 1] = text end)
    rawset(t, "AddDoubleLine", function(self, l) self.lines[#self.lines + 1] = l end)
    rawset(t, "NumLines", function(self) return #self.lines end)
    rawset(t, "IsForbidden", function() return false end)
    rawset(t, "GetName", function() return "TradeCraftDisabledFixtureTooltip" end)
    return t
end

-- Every surface case 11 brings up, as { label, frame } pairs.
local function surfacesOf(TC, r1, s1)
    local treeBtn, shopBtn = TC.ReagentBadges.Buttons()
    local listDeco, badgeDeco = TC.RecipeList.Deco(r1), TC.ReagentBadges.Deco(s1)
    return {
        { "the recipe list's pip", listDeco and listDeco.holder },
        { "the Have mats chip", TC.RecipeList.Chip() },
        { "the reagent badge", badgeDeco and badgeDeco.holder },
        { "the Recipe tree button", treeBtn }, { "the Add to shopping list button", shopBtn },
        { "the Recipe tree (docked)", TC.RecipeTree.Frame() }, { "the mats bar", TC.MatsBar.Frame() },
        { "the shopping window", TC.ShoppingWindow.Frame() }, { "the tracker", TC.Tracker.Frame() },
        { "the waypoint arrow", TC.Waypoint:Arrow():Frame() },
    }
end

-- Case 11's entry points after the stand-down: a row laid out, a slot shown, the form's init and
-- allocations, a recipe selected, a tooltip filled and every feature message sent. Returns the row,
-- the slot and the tooltip, for the case to read.
local function driveEntryPoints(TC, m, P, I)
    local r2, n2 = row(m, P, I.smelt)
    for owner, cb in pairs(P.inits.OnInitializedFrame or {}) do cb(owner, r2, n2) end
    local s2 = slot(m, P, I.ore)
    P.form:Init(P.current)
    for owner, fn in pairs(P.alloc[2] or {}) do fn(owner, P.form) end
    TC.RecipeTree.OnRecipeSelected({ recipeID = I.smelt })
    local after = tip(m)
    for _, fn in ipairs(P.posts) do fn(after, { id = I.ore }) end
    for _, msg in ipairs({ "BAGS_CHANGED", "KNOWN_CHANGED", "TRACK_ADD", "SHOP_ADD", "TREE_TOGGLE", "RECIPE_SELECTED",
                           "FDB_LOADED", "TEST_MODE_CHANGED" }) do
        TC.bus:SendMessage(TC.MSG[msg], I.smelt, 1)
    end
    return r2, s2, after
end

test("disabled 11: every surface since the scaffold stands down, and no handler of theirs fires", function()
    -- red under: any module's STAND_DOWN step or running() gate missing: the recipe list's pips and
    -- chip, the reagent badges and their buttons, the Recipe tree (docked),
    -- the mats bar, the tooltip block, the shopping window, the tracker or the waypoint arrow left up,
    -- or one of their entry points painting, printing or writing after the stand-down
    local I = Core.IDS
    local P = { rows = {}, slots = {}, inits = {}, alloc = {}, posts = {}, recipe = I.smelt }
    local held = {}   -- the data addons' registrations (installSources)
    local c = Core.new(T, { mock = function(m) professionsWindow(m, P) installSources(m, held) end })
    local TC, m = c.NS, c.m
    local fdb = FDBK.install(m, { preset = "present", client = "forever" })
    TC.ForeverDB.Available()
    TC.MAT_CATEGORIES[I.ore] = "Ore"
    c.bags[I.ore] = 3
    c.learn(I.smelt)
    m.__fireTimers()

    -- every hook attached
    assertTrue(held["loothistory|HoldingsChanged"] ~= nil and held["syndicator|BagCacheUpdate"] ~= nil,
        "precondition: the data addons' callbacks registered")
    local heldFns = {}
    for _, r in pairs(held) do heldFns[#heldFns + 1] = r.fn end
    assertTrue(TC.RecipeList:IsAttached(), "precondition: the recipe list attached")
    assertTrue(TC.ReagentBadges:IsAttached(), "precondition: the reagent badges attached")
    assertTrue(TC.RecipeTree.IsAttached(), "precondition: the Recipe tree's follower attached")
    assertEqual(TC.Tooltip.Mode(), "processor", "precondition: the tooltip post call")
    local function rowInit() return (P.inits.OnInitializedFrame or {})[TC.RecipeList] end
    local function allocCb() return (P.alloc[2] or {})[TC.ReagentBadges] end
    assertTrue(rowInit() ~= nil, "precondition: the row initializer registered under NS.RecipeList")
    assertTrue(allocCb() ~= nil, "precondition: AllocationsModified registered under NS.ReagentBadges")

    -- every surface up
    local r1, n1 = row(m, P, I.smelt)
    for owner, cb in pairs(P.inits.OnInitializedFrame or {}) do cb(owner, r1, n1) end
    TC.RecipeList:SetFilter(true)
    local s1 = slot(m, P, I.ore)
    P.current = { recipeID = I.smelt }
    P.form:Init(P.current)
    TC.RecipeTree.OnRecipeSelected({ recipeID = I.smelt })
    TC.RecipeTree.Show()
    TC.SetByPath("locked", false)
    TC.Tracker:Add(I.smelt, 2)
    TC.ShoppingWindow:Show({})
    assertTrue(TC.Waypoint:To({ kind = "drop", id = FDBK.IDS.gnoll, name = "Fixture Gnoll" }), "precondition: an arrow")
    local hovered = tip(m)
    for _, fn in ipairs(P.posts) do fn(hovered, { id = I.ore }) end
    assertTrue(#hovered.lines > 0, "precondition: the tooltip block writes")
    local surfaces = surfacesOf(TC, r1, s1)
    for _, sf in ipairs(surfaces) do
        assertTrue(sf[2] ~= nil and sf[2]:IsShown(), "precondition: " .. sf[1] .. " is up")
    end

    -- the stand-down (this instance's, not the shared one the steps above drive)
    TC.SetByPath("enabled", false)
    for _, sf in ipairs(surfaces) do
        assertFalse(sf[2]:IsShown(), sf[1] .. " survived the stand-down")
    end
    assertTrue(TC.Waypoint:Arrow():Suspended(), "the arrow suspended")
    assertFalse(TC.RecipeList:IsFilterOn(), "the Have mats filter off")
    assertEqual(next(held), nil, "a data addon's callback left registered")
    -- red under: a Blizzard CallbackRegistry registration left in place and only gated by running()
    -- (the row initializer or AllocationsModified kept registered while stood down, slash-commands-§7)
    assertEqual(rowInit(), nil, "the row initializer left registered on the ScrollBox")
    assertEqual(allocCb(), nil, "AllocationsModified left registered on the SchematicForm")

    -- the Professions window closed and shown again, and a data addon's callback fired, while stood down: no
    -- timer armed. Read before m.__fireTimers() below, which would empty the queue and hide it.
    -- red under: RT.OnHostShown's ScheduleTimer without the running() gate (modules/RecipeTree.lua)
    for i = #m.__timers, 1, -1 do m.__timers[i] = nil end
    local follower = TC.RecipeTree.Follower()   -- this mock's Show runs no OnShow: fire its scripts
    follower:__fire("OnHide")
    follower:__fire("OnShow")
    for _, fn in ipairs(heldFns) do fn("HoldingsChanged", "Me") end
    assertEqual(#m.__timers(), 0, "a timer armed while stood down")

    -- every entry point, after the stand-down: nothing paints, prints, writes or shows
    m.__resetPrinted()
    m.__resetSvWrites()
    local shown = shownTopOf(m)
    local r2, s2, after = driveEntryPoints(TC, m, P, I)
    -- every feature event passes the one dispatcher, which counts it through NS.Probe.Seen first:
    -- a spy there proves no handler of theirs ran, not only that nothing visible happened
    local dispatched = {}
    local realSeen = TC.Probe.Seen
    TC.Probe.Seen = function(event) dispatched[#dispatched + 1] = event return realSeen(event) end
    local events = { "MERCHANT_SHOW", "MERCHANT_UPDATE", "ITEM_DATA_LOAD_RESULT", "ZONE_CHANGED_NEW_AREA",
                     "TRADE_SKILL_DATA_SOURCE_CHANGED", "BAG_UPDATE_DELAYED" }
    for _, event in ipairs(events) do m.__fireEvent(event, I.ore, true) end
    m.__fireTimers()
    assertEqual(table.concat(dispatched, ","), "", "feature events dispatched while stood down")
    assertEqual(TC.RecipeList.Deco(r2), nil, "a row laid out while stood down got a pip")
    assertEqual(TC.ReagentBadges.Deco(s2), nil, "a slot shown while stood down got a badge")
    assertEqual(#after.lines, 0, "the tooltip block wrote while stood down")
    assertFalse(TC.Waypoint:To({ kind = "drop", id = FDBK.IDS.gnoll, name = "Fixture Gnoll" }), "the arrow refuses")
    assertEqual(#TC.Tracker:List(), 1, "TRACK_ADD while stood down tracked nothing")
    assertEqual(#m.__printed(), 0, "lines printed: " .. joined(m.__printed()))
    assertEqual(#m.__svWrites(), 0, "SavedVariables written while stood down")
    assertEqual(joined(newShows(shown, shownTopOf(m))), "", "frames shown while stood down")
    for _, sf in ipairs(surfaces) do assertFalse(sf[2]:IsShown(), sf[1] .. " came back while stood down") end

    -- and back: the docked panel, the bar and the tracker return from current state
    TC.SetByPath("enabled", true)
    assertTrue(TC.RecipeTree.Frame():IsShown(), "the docked Recipe tree is back")
    assertEqual(TC.RecipeTree.Placement(), "docked", "docked beside the Professions window")
    assertTrue(TC.Tracker.IsShown(), "the tracker is back")
    assertFalse(TC.Waypoint:Arrow():Suspended(), "the arrow resumed")
    assertTrue(rowInit() ~= nil, "the row initializer registered again on the stand-up")
    assertTrue(allocCb() ~= nil, "AllocationsModified registered again on the stand-up")
    m.__fireEvent("BAG_UPDATE_DELAYED")
    assertTrue(#dispatched > 0, "the spy sees a feature event once stood up (the check above can fail)")
    TC.Probe.Seen = realSeen
    fdb.restore()
    c.fake.restore()
end)

-- ── step 12: another addon's saved settings ─────────────────────────────────────────────────

test("disabled 12: a login or a profile change while disabled leaves EllesmereUI's option alone, and enabling applies the profile's choice once", function()
    -- red under: PC.Login or PC.ProfileChanged calling PC.Apply without the running() check
    -- (modules/ProfessionChoice.lua), or an enable that leaves the choice to the next login (TC-28)
    local c = Core.new(T)
    local TC, m = c.NS, c.m
    m.C_AddOns = m.C_AddOns or {}
    m.C_AddOns.IsAddOnLoaded = function(name) return name == "EllesmereUIBlizzardSkin" end
    m.EllesmereUI = { PadGamepadUI = function() return false end, BlizzWindowSkinsKilled = function() return false end }
    m.EllesmereUIDB = {}
    TC.db.profile.skin.pickerSeen = true
    local PC = TC.ProfessionChoice
    local function popups()
        local n = 0
        for _, p in ipairs(m.__popups) do if p == PC.POPUP then n = n + 1 end end
        return n
    end

    TC.SetByPath("enabled", false)
    TC.db.profile.profession = { owner = "tradecraft" }
    m.__resetPrinted()
    TC.addon:OnEnable()   -- the login
    assertTrue(TC.IsStoodDown(), "precondition: logged in disabled")
    assertTrue(TC.Compat.EllesmereProfessions(), "the session's reading is still taken")
    assertEqual(m.EllesmereUIDB.professionTabs, nil, "the login wrote EllesmereUI's option")
    assertEqual(popups(), 0, "the login offered a reload")
    PC.ProfileChanged()
    assertEqual(m.EllesmereUIDB.professionTabs, nil, "a profile change while disabled wrote it")
    assertEqual(popups(), 0)
    assertEqual(#m.__printed(), 0, "lines printed: " .. joined(m.__printed()))

    -- a performance capture ending is not an enable: the hold left is the disabled one
    TC.Lifecycle:Hold(TC.HOLD_PERF)
    TC.Lifecycle:Release(TC.HOLD_PERF)
    assertEqual(m.EllesmereUIDB.professionTabs, nil)

    TC.SetByPath("enabled", true)
    assertEqual(m.EllesmereUIDB.professionTabs, false, "enabling applies the profile's choice")
    assertEqual(popups(), 1, "with one reload offered")
    TC.addon:OnEnable()
    assertEqual(popups(), 1, "the next login finds nothing to change")

    -- a switch from a disabled profile to an enabled one takes the hold off and writes once
    TC.SetByPath("enabled", false)
    m.EllesmereUIDB.professionTabs = nil
    TC.db.profile.enabled = true
    TC.SyncEnabledHold()   -- reloadProfile's order (core/TradeCraft.lua): the hold, then the choice
    PC.ProfileChanged()
    assertEqual(m.EllesmereUIDB.professionTabs, false)
    assertEqual(popups(), 2, "written once, one reload offered")
    m.EllesmereUI, m.EllesmereUIDB = nil, nil
    c.fake.restore()
end)

-- ── step 13: the Professions window loading after the disable ───────────────────────────────

test("disabled 13: a Professions window that first loads while disabled registers nothing, and enabling registers each callback once", function()
    -- red under: RL:Hook or RB:Hook registering its callback without the running() check
    -- (modules/RecipeList.lua, modules/ReagentBadges.lua): the wait on Blizzard_Professions cannot be
    -- canceled, so it attaches a disabled addon too (TC-40)
    local I = Core.IDS
    local P = { rows = {}, slots = {}, inits = {}, alloc = {}, posts = {}, recipe = I.smelt }
    local waits = {}   -- the callbacks held until Blizzard_Professions loads
    local c = Core.new(T, { mock = function(m)
        professionsWindow(m, P)
        m.EventUtil = { ContinueOnAddOnLoaded = function(_, fn) waits[#waits + 1] = fn end }
    end })
    local TC, m = c.NS, c.m
    c.learn(I.smelt)
    TC.db.profile.skin.pickerSeen = true
    m.__fireTimers()
    assertTrue(#waits >= 2, "precondition: the attaches wait for the window's addon")
    assertFalse(TC.RecipeList:IsAttached(), "precondition: the list not attached yet")
    local function rowInits() return count(P.inits.OnInitializedFrame or {}) end
    local function allocs() return count(P.alloc[2] or {}) end

    TC.SetByPath("enabled", false)
    for i = #m.__timers, 1, -1 do m.__timers[i] = nil end
    m.__resetPrinted()
    m.__resetSvWrites()
    local shown = shownTopOf(m)
    for _, fn in ipairs(waits) do fn() end   -- the player opens the window for the first time
    assertEqual(rowInits(), 0, "the row initializer registered on a stood-down addon")
    assertEqual(allocs(), 0, "AllocationsModified registered on a stood-down addon")
    assertEqual(#m.__timers(), 0, "a timer armed while stood down")
    assertEqual(joined(newShows(shown, shownTopOf(m))), "", "frames shown while stood down")
    local treeBtn, shopBtn = TC.ReagentBadges.Buttons()
    assertFalse(treeBtn:IsShown(), "the Recipe tree button shown while stood down")
    assertFalse(shopBtn:IsShown(), "the Add to shopping list button shown while stood down")
    assertEqual(#m.__printed(), 0, "lines printed: " .. joined(m.__printed()))
    assertEqual(#m.__svWrites(), 0, "SavedVariables written while stood down")
    -- the list shown again with debug logging on (this mock's Show runs no OnShow: fire the script)
    -- red under: noteRowsSoon's ScheduleTimer without the running() check (modules/RecipeList.lua, TC-41)
    TC.State.debug = true
    P.list:__fire("OnShow")
    TC.State.debug = false
    assertEqual(#m.__timers(), 0, "a debug timer armed while stood down")
    -- a registration put off is a finished attach: nothing is left to hook the frames a second time
    assertTrue(TC.RecipeList:IsAttached(), "the list attached")
    assertTrue(TC.ReagentBadges:IsAttached(), "the form attached")

    local waited = #waits
    TC.SetByPath("enabled", true)
    assertEqual(#waits, waited, "the enable waits for the window again")
    assertEqual(rowInits(), 1, "one row initializer after the enable")
    assertEqual(allocs(), 1, "one AllocationsModified callback after the enable")
    local r1, n1 = row(m, P, I.smelt)
    for owner, cb in pairs(P.inits.OnInitializedFrame) do cb(owner, r1, n1) end
    assertTrue(TC.RecipeList.Deco(r1) ~= nil, "a row laid out after the enable is decorated")
    TC.SetByPath("enabled", false)
    assertEqual(rowInits() + allocs(), 0, "and the next disable takes both off again")
    c.fake.restore()
end)
