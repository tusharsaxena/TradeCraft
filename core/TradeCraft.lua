local addonName, NS = ...
-- core/TradeCraft.lua — AceAddon registration (NS promoted to the addon object), the lifecycle
-- callbacks, the stand-down / stand-up pair and test mode.
--
-- LOAD-BEARING: NewAddon(NS, ...) stamps AceConsole's :Print over NS.Print at FILE SCOPE, so this
-- follows core/CoreSetup.lua and reclaims the printer straight after.

local addon = LibStub("AceAddon-3.0"):NewAddon(NS, addonName, "AceEvent-3.0", "AceTimer-3.0", "AceConsole-3.0")
NS.addon = addon
NS.Print = NS.Util.print   -- the reclaim: the same object every settings file captured (architecture-§2)

-- ---------------------------------------------------------------------------------------------
-- The game events, declared once. Every module appends its rows `{ event, method }` (a method of
-- NS.addon) and its teardown and rebuild steps (NS.STAND_DOWN / NS.STAND_UP) at file load, so
-- OnEnable and every stand-up register exactly the same list and the stand-down takes exactly that
-- list down (slash-commands-§7). AceEvent keeps one handler per event per object, so an event two
-- modules declare is registered once, on the dispatcher, which calls every declared handler in row
-- order, each under pcall: one that raises costs only itself, and the first error is raised once
-- the loop is done.
-- ---------------------------------------------------------------------------------------------
NS.FEATURE_EVENTS = NS.FEATURE_EVENTS or {}
NS.FEATURE_EVENTS[#NS.FEATURE_EVENTS + 1] = { "PLAYER_REGEN_DISABLED", "OnEnterCombat" }
NS.STAND_DOWN = NS.STAND_DOWN or {}
NS.STAND_UP   = NS.STAND_UP or {}

local sharedHandlers = {}

--- The declared events, each once, in the order of their first row, with their handlers.
--- @return table names, table byEvent
function NS.FeatureEvents()
    local names, by = {}, {}
    for _, row in ipairs(NS.FEATURE_EVENTS) do
        local list = by[row[1]]
        if not list then
            list = {}
            by[row[1]] = list
            names[#names + 1] = row[1]
        end
        list[#list + 1] = row[2]
    end
    return names, by
end

--- Every feature event lands here first: counted for `/tc probe` (NS.Probe.Seen), then handed to
--- its one handler, or to every handler of a shared event.
function addon:OnFeatureEvent(event, ...)
    NS.Probe.Seen(event)
    local list = sharedHandlers[event]
    if list and #list == 1 then return self[list[1]](self, event, ...) end
    return self:OnSharedFeatureEvent(event, ...)
end

function addon:OnSharedFeatureEvent(event, ...)
    local first
    for _, method in ipairs(sharedHandlers[event] or {}) do
        local ok, err = pcall(self[method], self, event, ...)
        if not ok then
            NS.Debug("Init", "%s: %s raised: %s", tostring(event), tostring(method), NS.SafeToString(err))
            if first == nil then first = err end
        end
    end
    if first ~= nil then error(first, 0) end
end

local function runAll(list)
    for _, fn in ipairs(list) do fn() end
end

-- ---------------------------------------------------------------------------------------------
-- Test mode (preview-mode): session-only, on until turned off, ended by combat. Three surfaces,
-- one handler: the `test` verb, the launcher's Test mode entry and the Master-controls checkbox.
-- On, the mats bar shows its sample mats under its test strip and the Recipe tree window and the
-- shopping window open on their samples, and the waypoint arrow shows its sample; off, each goes back
-- to how the player left it.
-- Nothing is stored.
-- ---------------------------------------------------------------------------------------------

function NS.IsTestMode() return NS.State.testMode == true end

local openedForTest = false   -- test mode put the window up, so turning it off takes it down
local shopOpenedForTest = false   -- the same for the shopping window (the test-sim re-look's TS-5)

local function announceTestMode(on)
    if NS.bus and NS.MSG then NS.bus:SendMessage(NS.MSG.TEST_MODE_CHANGED, on) end
    NS.MatsBar.Refresh()
    NS.RecipeTree.Refresh()
    if NS.Helpers and NS.Helpers.RefreshScalars then NS.Helpers.RefreshScalars() end
end

-- Test mode ended (turned off, or by combat): the window it opened comes down.
local function endTestMode()
    NS.State.testMode = false
    if openedForTest then
        openedForTest = false
        NS.RecipeTree.Hide({ quiet = true })   -- not the player's close: the tree is not kept closed this visit
    end
    if shopOpenedForTest then
        shopOpenedForTest = false
        NS.ShoppingWindow.Hide()
    else
        NS.ShoppingWindow.Refresh()   -- the player's own window goes back to their list
    end
    NS.Waypoint:HideSample()
    announceTestMode(false)
end

--- Flip test mode. Refuses while stood down (the one refusal helper) and refuses to START in
--- combat, printed once, before anything flips, so the verb, the launcher entry and the
--- Master-controls box refuse alike and the box re-reads unticked. Answers the new state.
function NS.ToggleTestMode()
    local refusal = NS.StoodDownRefusal()
    if refusal then NS.Print(refusal) return NS.IsTestMode() end
    if NS.IsTestMode() then
        NS.Debug("Test", "test mode off")
        endTestMode()
        return false
    end
    if NS.Compat.InCombatLockdown() then
        NS.Print(NS.L["Test mode cannot start in combat."])
        NS.Debug("Test", "start refused (in combat)")
        return false
    end
    NS.State.testMode = true
    NS.Debug("Test", "test mode on")
    openedForTest = not NS.RecipeTree.IsShown()
    if openedForTest then NS.RecipeTree.Show({ quiet = true }) end
    shopOpenedForTest = not NS.ShoppingWindow.IsShown()
    if shopOpenedForTest then NS.ShoppingWindow.Show() else NS.ShoppingWindow.Refresh() end
    NS.Waypoint:ShowSample()   -- the arrow's sample under its strip, with the arrow row on (TS-6)
    announceTestMode(true)
    return true
end

--- Combat ends test mode (preview-mode).
function addon:OnEnterCombat()
    if not NS.IsTestMode() then return end
    NS.Debug("Test", "test mode ended by combat")
    endTestMode()
end

-- ---------------------------------------------------------------------------------------------
-- Runtime registrations, and the teardown the stand-down latch drives (slash-commands-§7).
-- ---------------------------------------------------------------------------------------------

--- Every game-event registration the running addon holds, made from CURRENT state.
function NS.RegisterRuntime()
    local names, by = NS.FeatureEvents()
    sharedHandlers = by
    for _, event in ipairs(names) do
        NS.SafeRegisterEvent(addon, event, "OnFeatureEvent", NS.rejectedEvents)
    end
end

--- Disabled means not running: frames hidden, every event and message unregistered, every timer
--- canceled. The latch logs the edge; nothing here logs one of its own.
function NS.StandDown()
    NS.State.testMode = false
    openedForTest, shopOpenedForTest = false, false
    runAll(NS.STAND_DOWN)
    NS.DebugLog:CancelReport()   -- a long report still filling stops (performance-§13)
    NS.RecipeTree.StandDown()
    NS.TreeNav.CloseMenu()   -- the shared row menu, should a window's hide not have closed it
    NS.MatsBar.StandDown()
    NS.HideSkinPicker()
    addon:UnregisterAllEvents()
    addon:CancelAllTimers()
    NS.BusStandDown()
end

--- Rebuild from current state.
function NS.StandUp()
    NS.BusStandUp()
    NS.RegisterRuntime()
    runAll(NS.STAND_UP)
    NS.RecipeTree.ApplySettings()
    NS.MatsBar.ApplySettings()
end

-- ---------------------------------------------------------------------------------------------
-- Profiles: a switch, copy or reset re-reads everything from the new profile.
-- ---------------------------------------------------------------------------------------------

local function reloadProfile()
    -- First (options-ui-§36): text typed into a settings box under the old profile and not saved is
    -- dropped, or the redraw below would bring it back into the new profile's box.
    NS.Helpers.DropSaveDrafts()
    NS.HideSkinPicker()
    NS:RunMigrations()
    NS.SyncEnabledHold()
    NS.ApplySkinChoice()
    NS.RecipeTree.ApplySettings()
    NS.MatsBar.ApplySettings()
    NS.RecipeList:Repaint()
    NS.ReagentBadges.ApplySettings()   -- list.badges from the new profile (D-5)
    NS.Waypoint:ApplySettings()
    NS.Tracker.Refresh()        -- its lock mark reads tracker.locked from the new profile
    NS.TrackerToast.Refresh()   -- tracker.toastPoint from the new profile (D-3)
    NS.ShoppingWindow.ApplyScale()  -- shop.scale from the new profile, before the fold's height (D-1)
    NS.ShoppingWindow.ApplyFold()   -- shop.minimized from the new profile (MIN-TC)
    NS.ProfessionChoice.ProfileChanged()   -- the new profile's profession.owner written back (R9-TC4)
    if NS.Helpers and NS.Helpers.RefreshAllPanels then NS.Helpers.RefreshAllPanels() end
    NS.MaybeShowSkinPicker()
end

function addon:OnInitialize()
    NS:InitDB()
    NS:RunMigrations()          -- before anything reads NS.db.profile (savedvariables-§1)
    NS.RegisterFadeConfig()     -- the General > Window tab drives every fade (core/WidgetsSetup.lua)
    local db = NS.db
    db.RegisterCallback(addon, "OnProfileChanged", function(_, _, key)
        NS.Debug("Set", "switched to profile '%s'", key)
        reloadProfile()
    end)
    db.RegisterCallback(addon, "OnProfileCopied", function(_, _, source)
        NS.Debug("Set", "copied profile '%s' into '%s'", source, db:GetCurrentProfile())
        reloadProfile()
    end)
    db.RegisterCallback(addon, "OnProfileReset", function()
        NS.Debug("Set", "reset profile '%s' to defaults", db:GetCurrentProfile())
        reloadProfile()
    end)
    NS.ApplySkinChoice()
    NS.RegisterSlash()
    NS.CreateOptionsPanel()     -- eager category, lazy body (options-ui-§1, §5)
end

function addon:OnEnable()
    NS.Launcher:Register()
    NS.SyncEnabledHold()
    if not NS.IsStoodDown() then
        NS.RegisterRuntime()
        runAll(NS.STAND_UP)
    end
    NS.MatsBar.ApplySettings()
    NS.ProfessionChoice.Login()   -- EllesmereUI's restyle read for the session; the choice written back while enabled (R9-TC4)
    NS.MaybeShowSkinPicker()
end
