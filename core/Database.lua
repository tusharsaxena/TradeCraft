local addonName, NS = ...
-- core/Database.lua — the AceDB store and the schemaVersion migration runner (savedvariables-§1).
-- The defaults tree is defaults/Profile.lua's NS.defaults, read at InitDB time.

-- The runner's target: the highest step's `to`.
NS.SCHEMA_VERSION = 7

-- Each step is idempotent against a fresh default profile. A profile-scoped step sets
-- `perProfile = true` and runs for every stored profile. A step is handed (sv, profile, from): `from`
-- is the stamp the run started at (0 on a fresh install). TradeCraft starts fresh: nothing is read
-- from any other addon's SavedVariables (library-stack-§6).
-- 1 -> 2 (the window redo's R5): bar.orientation is folded into bar.grow, horizontal right and
-- vertical down; a vertical bar also wraps right (bar.wrapGrow runs across bar.grow). AceDB stores no
-- value equal to its default, so a horizontal bar usually has no orientation stored and takes the
-- default grow, right. A color stored as "@skin" (a pre-release build of R5 kept the skin in the
-- color value) is dropped: its `<color>FromSkin` companion, absent, defaults true and follows the
-- skin. Every other key of the bar, bar.hidden (Never show) among them, is left as it is.
-- 2 -> 3 (round 3 R4): the retired used-in window's drop point, profile.tree's `matsPoint` (drag-only
-- state only that window read), is dropped; every other tree key (point, dock, locked, open, ...) is
-- left as it is.
-- 3 -> 4 (Recipe Tree round 5): tree.open changed meaning. v0.2.0 wrote false on every close (a
-- remembered close); round 5 makes it a drawn preference, `Open the Recipe tree with the Professions
-- window`, that no close writes. A stored false is dropped once, so the default (on) applies and the
-- tree opens with the Professions window again; a player who wants it off turns it off after this.
-- 4 -> 5 (owner feedback round 8, R8-TC3): the `waypoint.arrow` switch is folded into the
-- `waypoint.provider` pick. A stored false (the arrow off: one chat line) becomes "chat"; a stored
-- true or none takes the default ("tomtom": TomTom's arrow, TradeCraft's without TomTom). The old key
-- is retired. A provider already stored is left as it is.
-- 5 -> 6 (owner feedback round 9, R9-TC4): `profession.owner` arrives with the default "ask", so every
-- existing profile is asked once (AceDB supplies the default; nothing is stored). A stored value that
-- is not one of ask / tradecraft / ellesmere is dropped back to the default.
-- 6 -> 7 (LibKa0s#141, the owner's R14): `waypoint.provider` moves onto LibKa0s-WaypointArrow-1.0's one
-- shared list (auto / tomtom / arrow / chat) through its MigrateProvider and the "TradeCraft" map:
-- tomtom, arrow and chat keep their meaning; a value off the list becomes "auto"; nothing saved stays
-- unsaved, so the new shared default ("auto", which resolves as the old "tomtom" did) stands. Without
-- the library a value already on the list is kept, anything else becomes "auto".
local SENTINEL = "@skin"   -- LibKa0s-Skin-1.0's FROM_SKIN, read here only to retire it

local function foldOrientation(_, profile)
    local bar = type(profile) == "table" and profile.bar
    if type(bar) ~= "table" then return end
    if bar.backdropColor == SENTINEL then bar.backdropColor = nil end
    if bar.borderColor == SENTINEL then bar.borderColor = nil end
    if bar.orientation == nil then return end
    local vertical = bar.orientation == "vertical"
    bar.grow = vertical and "down" or "right"
    if vertical then bar.wrapGrow = "right" end
    bar.orientation = nil
end

local function dropMatsPoint(_, profile)
    local tree = type(profile) == "table" and profile.tree
    if type(tree) == "table" then tree.matsPoint = nil end
end

local function resetTreeOpen(_, profile)
    local tree = type(profile) == "table" and profile.tree
    if type(tree) == "table" then tree.open = nil end
end

local function foldWaypointArrow(_, profile)
    local wp = type(profile) == "table" and profile.waypoint
    if type(wp) ~= "table" then return end
    if wp.arrow == false and wp.provider == nil then wp.provider = "chat" end
    wp.arrow = nil
end

local OWNERS = { ask = true, tradecraft = true, ellesmere = true }
local SHARED = { auto = true, tomtom = true, arrow = true, chat = true }

local function sharedProvider(_, profile)
    local wp = type(profile) == "table" and profile.waypoint
    if type(wp) ~= "table" or wp.provider == nil then return end
    local WA = LibStub and LibStub("LibKa0s-WaypointArrow-1.0", true)
    if WA and type(WA.MigrateProvider) == "function" then
        local v = WA.MigrateProvider(wp.provider, "TradeCraft")
        if v ~= nil then wp.provider = v end
    elseif not SHARED[wp.provider] then
        wp.provider = "auto"
    end
end

local function checkOwner(_, profile)
    local pr = type(profile) == "table" and profile.profession
    if type(pr) == "table" and pr.owner ~= nil and not OWNERS[pr.owner] then pr.owner = nil end
end

local STEPS = {
    { to = 1, run = function() end },   -- 0 -> 1: pre-versioning, a no-op
    { to = 2, perProfile = true, run = foldOrientation },
    { to = 3, perProfile = true, run = dropMatsPoint },
    { to = 4, perProfile = true, run = resetTreeOpen },
    { to = 5, perProfile = true, run = foldWaypointArrow },
    { to = 6, perProfile = true, run = checkOwner },
    { to = 7, perProfile = true, run = sharedProvider },
}

function NS:InitDB()
    NS.db = LibStub("AceDB-3.0"):New(addonName .. "DB", NS.defaults, true)
end

function NS:RunMigrations()
    local g, sv = NS.db.global, _G[addonName .. "DB"]
    local from = g.schemaVersion or 0
    for _, step in ipairs(STEPS) do
        if (g.schemaVersion or 0) < step.to then
            if step.perProfile then
                for _, profile in pairs(sv and sv.profiles or {}) do step.run(sv, profile, from) end
            else
                step.run(sv, nil, from)
            end
            g.schemaVersion = step.to   -- the runner owns the stamp; reached only if the step returned
        end
    end
    if from ~= g.schemaVersion then NS.DebugAtEnable("Migrate", "v%s -> v%s", from, g.schemaVersion) end
end
