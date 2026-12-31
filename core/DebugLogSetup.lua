local addonName, NS = ...
-- core/DebugLogSetup.lua — NS.DebugLog from LibKa0s-DebugLog-1.0 (debug-logging), and the bare
-- gated sink NS.Debug with its gates NS.DebugOnce / NS.DebugChanged / NS.DebugAtEnable, and
-- NS.DebugForget, which re-arms one key of the first two.
--
-- LOAD-BEARING: after core/Constants.lua (FONT_MONO), core/State.lua (the flag) and
-- core/CoreSetup.lua (the printer); before any NS.Debug call.

local lib = LibStub and LibStub("LibKa0s-DebugLog-1.0", true)

--- An open or transition timer (DebugLog 26's OpenTimer; PL-R-TradeCraft MEASURE): `t:Done()` writes
--- one TIMING line in the debug console (`<label>[ (first)]: <ms> ms ... heap <+MB> MB`, over its
--- budget said so: an open 50 ms, a transition 16 ms) and keeps the counts the diagnostics' timing
--- section reports. Inert without the library's timer.
--- @param label string
--- @param kind string "open" | "transition"
--- @return table
function NS.OpenTimer(label, kind)
    local D = NS.DebugLog
    if type(D.OpenTimer) == "function" then return D:OpenTimer(label, kind) end
    return { Mark = function() return nil end, Done = function() return nil end }
end

--- `items` as one short text for a debug line: "a, b, c", past `max` (12 by default) "and N more".
--- It builds a string, so call it only behind `NS.State.debug` (debug-logging-§8).
--- @param items table
--- @param max number|nil
--- @return string
function NS.DebugList(items, max)
    max = max or 12
    local parts = {}
    for i = 1, math.min(#items, max) do parts[i] = NS.SafeToString(items[i]) end
    if #items > max then parts[max + 1] = ("and %d more"):format(#items - max) end
    return table.concat(parts, ", ")
end

if not lib then
    -- Degrade, never error: every member the addon calls. SetEnabled still flips OUR flag and says
    -- so; what is lost is the window, said once. No formatter, no color code.
    local missing = NS.L["%s, so the debug console window is unavailable."]:format(NS.LIBKA0S_MISSING)
    local said = false
    local function sayOnce()
        if said then return end
        said = true
        NS.Print(missing)
    end
    local noop = function() end
    local function diagnosticsAbsent()
        NS.Print(NS.L["%s is unavailable: the LibKa0s library did not load."]:format(NS.SLASH .. " diagnostics"))
        return 0
    end
    NS.DebugLog = {
        buffer          = {},
        Add             = noop,
        Debug           = noop,
        DebugOnce       = function() return false end,
        DebugChanged    = function() return false end,
        DebugForget     = noop,
        DebugAtEnable   = function() return false end,
        Clear           = noop,
        Show            = sayOnce,
        Hide            = noop,
        Toggle          = sayOnce,
        IsShown         = function() return false end,
        IsEnabled       = function() return NS.State.debug == true end,
        SetEnabled      = function(_, on)
            on = not not on
            NS.State.debug = on
            NS.Print(on and NS.L["debug logging ON"] or NS.L["debug logging OFF"])
            if on then sayOnce() end
        end,
        RefreshHeader   = noop,
        ShowCopy        = sayOnce,
        UpdateScrollBar = noop,
        UpdateStatus    = noop,
        BufferSize      = function() return 0 end,
        LastLine        = function() return nil end,
        FindLine        = function() return nil end,
        MakeCloseButton = function() return nil end,
        RunDiagnostics  = function() return diagnosticsAbsent() end,
        BuildDiagnostics = function() return { lines = {}, dropped = 0, capped = false, capsHit = false } end,
        -- Report and Serialize (DebugLog minor 23), the library's suggested stub: with no console the
        -- report streams to chat with no pointer, and a serialize answers one line.
        Report          = function(_, _, _, fn)
            local n = 0
            if type(fn) == "function" then
                fn(function(line)
                    n = n + 1
                    NS.Print(NS.SafeToString(line))
                end)
            end
            return n
        end,
        -- DebugLog 26 (LibKa0s v1.137.0): no console, so no report fills a step at a time and no
        -- open is timed; the timer answers an inert one so a host bracket still runs.
        CancelReport    = function() return 0 end,
        OpenTimer       = function()
            return { Mark = function() return nil end, Done = function() return nil end }
        end,
        TimingNote      = noop,
        Timings         = function() return {} end,
        TimingSection   = noop,
        WatchLongFrames = noop,
        Serialize       = function(_, v)
            return { NS.SafeToString(type(v) == "table" and "<table>" or v) }
        end,
        DebugVerb       = function(self, rest)
            local word = (((rest or ""):match("^%s*(%S*)")) or ""):lower()
            if word == "diagnostics" then diagnosticsAbsent() return true end
            if word == "on" or word == "off" then self:SetEnabled(word == "on") return true end
            return false
        end,
        ConsoleCheckbox = function()
            return {
                label   = NS.L["Debug console"],
                tooltip = missing,
                get     = function() return false end,
                set     = sayOnce,
            }
        end,
    }
    NS.Debug         = NS.DebugLog.Debug
    NS.DebugOnce     = NS.DebugLog.DebugOnce
    NS.DebugChanged  = NS.DebugLog.DebugChanged
    NS.DebugAtEnable = NS.DebugLog.DebugAtEnable
    NS.DebugForget   = NS.DebugLog.DebugForget
    return
end

NS.DebugLog = lib:New({
    name      = addonName,   -- seeds the frame globals and the UISpecialFrames entries
    addonName = addonName,   -- the FOLDER the console's close / copy / clear marks are drawn from
    -- The console's title is TradeCraft's own in-game window title, "TradeCraft - Debug" (owner
    -- ruling 7): the short brand and the window name through the windows' "%s - %s" key, with the
    -- library's own " — Debug" suffix set empty (L.TITLE_SUFFIX below). The diagnostics markers
    -- (brandName) and chat keep the full brand.
    title     = NS.L["%s - %s"]:format(NS.Constants.BRAND_SHORT, NS.L["Debug"]),
    font      = NS.Constants.FONT_MONO,
    slash     = NS.SLASH,
    -- performance-§13: a report past REPORT_SYNC_LINES (a long /tc probe, a diagnostics report with
    -- long lists) writes its header in the verb's frame and the rest a step a frame; the stand-down calls
    -- CancelReport (core/TradeCraft.lua NS.StandDown).
    stepReports = true,

    -- The flag stays the addon's, session-only (debug-logging-§5).
    isEnabled  = function() return NS.State.debug == true end,
    setEnabled = function(on) NS.State.debug = on and true or false end,

    -- Call-time forwarders: NS.Print is reclaimed from AceConsole in a later file.
    print        = function(line) NS.Print(line) end,
    safeToString = function(v) return NS.SafeToString(v) end,

    initSummary = function()
        local db = NS.db
        local line = ("%s v%s, schema v%s, profile '%s'"):format(NS.name, NS.Version(),
            NS.SafeToString(db and db.global and db.global.schemaVersion),
            NS.SafeToString(db and db:GetCurrentProfile()))
        if #NS.rejectedEvents > 0 then
            line = line .. ", rejected events: " .. table.concat(NS.rejectedEvents, ", ")
        end
        return line
    end,

    onVisibilityChanged = function()
        if NS.Helpers and NS.Helpers.RefreshAllPanels then NS.Helpers.RefreshAllPanels() end
    end,

    -- The diagnostics dump (debug-logging-§14): the full brand in both markers; the sections are
    -- modules/Diagnostics.lua's, read at RUN time because that file loads after this one.
    brandName   = NS.Constants.BRAND,
    diagnostics = function() return NS.Diagnostics and NS.Diagnostics.Sections() or {} end,
    L = {
        DIAG_WRITTEN = NS.L["Diagnostic report written to the debug console: %d lines. Use Copy to share it."],
        -- D:Report's one chat pointer (DebugLog minor 23), for a report verb this addon adds later.
        REPORT_WRITTEN = NS.L["%s: %d lines written to the debug console. Use Copy to share it."],
        TITLE_SUFFIX = "",   -- the title above already names the window (owner ruling 7)
    },
})

-- The long-frame watch (DebugLog 26, LibKa0s#149; performance-§13): a frame over 100 ms writes one
-- `long frame:` line naming the last timed open. It runs only while logging is on.
if type(NS.DebugLog.WatchLongFrames) == "function" then NS.DebugLog:WatchLongFrames(true) end

NS.Debug         = NS.DebugLog.Debug
NS.DebugOnce     = NS.DebugLog.DebugOnce
NS.DebugChanged  = NS.DebugLog.DebugChanged
NS.DebugAtEnable = NS.DebugLog.DebugAtEnable
NS.DebugForget   = NS.DebugLog.DebugForget
