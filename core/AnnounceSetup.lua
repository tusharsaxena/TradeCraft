local addonName, NS = ...
-- core/AnnounceSetup.lua — the load-time indexing notice (LibKa0s-Stepper-1.0 minor 2's Announce;
-- Ka0sAddonsCommonTasks docs/2026-12-23-LOAD_NOTICES/, item LN-AD-TradeCraft). The owner, 2026-12-23:
-- whatever indexing runs at load gets a start and an end line in chat, with the time taken.
--
-- TradeCraft runs no load-time job of its own: the ForeverDB base load and the recipe index (the
-- idle recipe warm, modules/Tooltip.lua's WhenIdle) are the library's shared jobs, announced by the
-- library's own seams. This file registers TradeCraft as a host that takes part in those two, so
-- they are printed under its chat prefix when it is the first registered host that wants them; any
-- other Ka0s addon taking part prints them instead, never both. Nothing here begins or ends a job.
--
-- The host is registered at every stand-up (OnEnable runs NS.STAND_UP when not stood down) and
-- forgotten at every stand-down, because the stand-down unhooks everything the addon holds
-- (slash-commands-§7). An older winning Stepper copy has no Announce: then nothing happens.

local HOST = addonName

-- The two shared jobs' names, through this addon's locale; every other word is the library's,
-- read off NS.L (rawget, English where the locale has no ANNOUNCE_* key).
local LABELS = {
    foreverdb = function() return NS.L["ForeverDB"] end,
    recipes   = function() return NS.L["recipes"] end,
}
local SHARED = { "foreverdb", "recipes" }

local function announcer()
    local S = LibStub and LibStub("LibKa0s-Stepper-1.0", true)
    local A = S and S.Announce
    if type(A) ~= "table" or type(A.Host) ~= "function" then return nil end
    return A
end

--- Whether a load-time notice may print now: the setting on, the addon running (no hold), the perf
--- harness not holding it, and test mode off. Read by the library at each Begin and line.
function NS.AnnounceEnabled()
    if NS.GetSetting("announceLoad") == false then return false end
    if NS.IsStoodDown() then return false end
    local latch = NS.Lifecycle
    if latch and latch:IsHeld(NS.HOLD_PERF) then return false end
    return not NS.IsTestMode()
end

local opts = {
    print   = function(line) NS.Print(line) end,
    enabled = function() return NS.AnnounceEnabled() end,
    label   = function(jobKey)
        local fn = LABELS[jobKey]
        return fn and fn() or nil
    end,
    L       = NS.L,
    shared  = SHARED,
}

NS.STAND_UP = NS.STAND_UP or {}
NS.STAND_UP[#NS.STAND_UP + 1] = function()
    local A = announcer()
    if A then A:Host(HOST, opts) end
end
NS.STAND_DOWN = NS.STAND_DOWN or {}
NS.STAND_DOWN[#NS.STAND_DOWN + 1] = function()
    local A = announcer()
    if A and type(A.Unhost) == "function" then A:Unhost(HOST) end
end
