local addonName, NS = ...
-- core/Database.lua — the AceDB store and the schemaVersion migration runner (savedvariables-§1).
-- The defaults tree is defaults/Profile.lua's NS.defaults, read at InitDB time.

-- The runner's target: the highest step's `to`.
NS.SCHEMA_VERSION = 2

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

local STEPS = {
    { to = 1, run = function() end },   -- 0 -> 1: pre-versioning, a no-op
    { to = 2, perProfile = true, run = foldOrientation },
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
