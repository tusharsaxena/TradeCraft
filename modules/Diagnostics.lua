local addonName, NS = ...
-- modules/Diagnostics.lua — this addon's sections of `/tc diagnostics` (debug-logging-§14). The
-- library writes the markers, the identity header, a pcall per section and the cap.
NS.Diagnostics = NS.Diagnostics or {}

local TAG = "Diag"

-- Read state, never act: no hold, no event, no timer. `out:add` formats %s only, so raw values.
local function identity(out)
    local db, LC = NS.db, NS.Lifecycle
    out:add(TAG, "schema stored=%s code=%s", db.global.schemaVersion, NS.SCHEMA_VERSION)
    out:add(TAG, "profile=%s", db:GetCurrentProfile())
    out:add(TAG, "enabled=%s stoodDown=%s", NS.GetSetting("enabled"), NS.IsStoodDown())
    out:joined(TAG, "holds", LC:Holds())
end

local function settings(out)
    -- get(row) is handed the row: read its path.
    out:nonDefaults(NS.Schema, function(row) return NS.GetSetting(row.path) end,
        function(row) return row.default end, nil, { always = { "enabled", "skin.source", "skin.skin" } })
end

local function state(out)
    if NS.IsStoodDown() then out:add(TAG, "stood down: runtime state released") return end
    out:add(TAG, "tree shown=%s item=%s", NS.TreeWindow.IsShown(), NS.TreeWindow.ShownItem())
    out:add(TAG, "tree panel attached=%s collapsed=%s offset=%s recipe=%s loadPending=%s",
        NS.TreePanel:IsAttached(), NS.TreePanel:IsCollapsed(), NS.TreePanel:Offset(),
        NS.TreePanel.Current(), NS.TreeView.LoadPending())
    out:add(TAG, "bar shown=%s wanted=%s locked=%s testMode=%s layout=%s categories=%d buttons=%d slots=%d",
        NS.MatsBar.IsShown(), NS.MatsBar.Wanted(), NS.GetSetting("locked"), NS.IsTestMode(),
        NS.GetSetting("bar.layout"), #NS.MatsBar.Model(), #NS.MatsBar.Icons(), #NS.MatsBar.Slots())
    out:add(TAG, "shopping items=%d window=%s rows=%d", #NS.Shopping:List(), NS.ShoppingWindow.IsShown(),
        #NS.ShoppingWindow.Rows())
    out:add(TAG, "tracker recipes=%d shown=%s lines=%d", #NS.Tracker:List(), NS.Tracker.IsShown(), #NS.Tracker.Rows())
end

local function skin(out)
    local lib = LibStub and LibStub("LibKa0s-Skin-1.0", true)
    out:add(TAG, "skin engine=%s", lib and lib.MINOR or "absent")
    if not lib then return end
    local source, key = NS.SkinChoice()
    local appliedSource, appliedKey = lib:GetChoice(addonName)
    out:add(TAG, "stored=%s:%s applied=%s:%s", source, key, appliedSource, appliedKey)
end

local function rejected(out)
    out:list(TAG, "rejected events", NS.rejectedEvents or {})
end

-- A read that never raises: its answer, "unreadable" on an error, "unavailable" with no function.
local function read(fn, ...)
    if type(fn) ~= "function" then return "unavailable" end
    local ok, v = pcall(fn, ...)
    if not ok then return "unreadable" end
    return v
end

-- The data TradeCraft reads: ForeverDB's state and ForeverDB_Full's (the library's FullStatus), the
-- Full policy, and the recipe library's presence. Never a load: Available() is the call that loads
-- ForeverDB (some 12 MB), so the report reads IsLoaded and Status alone (clients-§11).
local function data(out)
    local FDB = NS.ForeverDB
    local status = read(FDB.Status)
    status = type(status) == "table" and status or {}
    out:add(TAG, "foreverDB: present=%s loaded=%s", status.present, read(FDB.IsLoaded))
    out:add(TAG, "foreverDB: full=%s fullDB=%s", read(FDB.FullStatus), NS.GetSetting("tree.fullDB"))
    local recipes = LibStub and LibStub("LibKa0s-Recipes-1.0", true)
    out:add(TAG, "recipes: library=%s", recipes and "LibKa0s-Recipes-1.0" or "absent")
end

-- The launcher, the recipe list's hook (the plan's M3), the reagent badges' hook (M4), the tooltip's
-- hook and the waypoint arrow (M7) and the probe's presence facts, each by presence alone.
local function integrations(out)
    local Lc = NS.Launcher
    out:add(TAG, "launcher: registered=%s shown=%s", Lc and read(Lc.IsRegistered, Lc), Lc and read(Lc.IsShown, Lc))
    local RL = NS.RecipeList
    out:add(TAG, "recipe list: attached=%s filter=%s passCount=%s", read(RL.IsAttached, RL),
        read(RL.IsFilterOn, RL), tostring(RL.Count()))
    local RB = NS.ReagentBadges
    out:add(TAG, "reagent badges: attached=%s recipe=%s loadPending=%s", read(RB.IsAttached, RB),
        tostring(RB.Current()), tostring(RB.LoadPending()))
    local arrow = NS.Waypoint:Arrow()
    out:add(TAG, "tooltip hook=%s waypoint library=%s target=%s", NS.Tooltip.Mode(), NS.Waypoint.available,
        arrow and arrow:Target() ~= nil or false)
    for _, fact in ipairs(NS.Probe.PATHS) do
        out:add(TAG, "probe: %s=%s", fact[1], NS.Compat.PathType(fact[2]))
    end
end

--- The sections, in report order (read at RUN time by core/DebugLogSetup.lua's descriptor).
function NS.Diagnostics.Sections()
    return {
        { "identity", identity },
        { "settings", settings },
        { "state", state },
        { "data", data },
        { "integrations", integrations },
        { "skin", skin },
        { "rejected", rejected },
    }
end
