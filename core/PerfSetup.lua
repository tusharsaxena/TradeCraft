local addonName, NS = ...
-- core/PerfSetup.lua — NS.Perf from LibKa0s-Perf-1.0 (performance): the declared buckets, the
-- capture ring TradeCraftPerfDB, and the `perf` verb's act. No `decorate` hook: the library draws
-- the panel's close control from addonName.
--
-- LOAD-BEARING: before every module that takes `local bracket = NS.PerfBracket` as a load-time
-- upvalue (the data core, the Professions window's surfaces, the Recipe tree and the mats bar).

-- OBSERVED PARENTS (performance-§3): the open bracket's key, set only while a bracket took a stamp
-- and put back to the one it found on the same exit, so a nested note can name the bracket it ran
-- inside. A table field rather than an upvalue, so every reader shares one table read.
NS.PerfParent = { key = false }

-- NS.PerfBracket(key, fn): `fn` inside one `key` bracket, the key put back on exit and on an error
-- (performance-§3), the error raised again, and the note naming the bracket it ran inside (the key
-- it found) or `false` for top level, the OBSERVED containment the record carries beside any
-- declared `within` (LibKa0s-Perf-1.0 `Note(key, ms, parentKey)`). Every subscriber of BAGS_CHANGED
-- runs inside the `bags` bump, so the report shows the bar, the rows, the tracker and the shopping
-- list observed inside `bags` as well as at top level; none declares a `within`, because each also
-- runs on its own. Built once NS.Perf exists, over load-time upvalues (performance-§2), so every
-- module shares one bracket instead of copying it.
local function defineBracket()
    local Perf, PerfParent = NS.Perf, NS.PerfParent
    function NS.PerfBracket(key, fn)
        local t0 = Perf.on and debugprofilestop()
        if not t0 then return fn() end
        local prev = PerfParent.key
        PerfParent.key = key
        local ok, err = pcall(fn)
        PerfParent.key = prev
        Perf.Note(key, debugprofilestop() - t0, prev)
        if not ok then error(err, 0) end
    end
end

local lib = LibStub and LibStub("LibKa0s-Perf-1.0", true)
if not lib then
    NS.Perf = {
        on        = false,
        suspended = false,
        Note      = function() end,
        OnCommand = function()
            return { NS.L["%s, so performance measurement is unavailable."]:format(NS.LIBKA0S_MISSING) }
        end,
    }
    defineBracket()
    return
end

NS.Perf = lib:New({
    name      = addonName,
    addonName = addonName,
    -- The panel's title is TradeCraft's own in-game window title, "TradeCraft - Perf" (owner ruling
    -- 7): the short brand and the window name through the windows' "%s - %s" key, with the library's
    -- own " — Perf Run" suffix set empty (L.PANEL_TITLE_SUFFIX below).
    title     = NS.L["%s - %s"]:format(NS.Constants.BRAND_SHORT, NS.L["Perf"]),
    slash     = NS.SLASH,
    version   = NS.version,
    L         = { PANEL_TITLE_SUFFIX = "" },
    sv        = addonName .. "PerfDB",
    -- Declared in report order. Each is reached by a real bracket (tests/test_perf.lua,
    -- tests/test_counts.lua, tests/test_known.lua, tests/test_recipe_list.lua, tests/test_tooltip.lua,
    -- tests/test_tracker.lua, tests/test_perf.lua for `shop`).
    buckets = {
        { key = "tree" },   -- modules/RecipeTree.lua Refresh, one repaint of the Recipe tree, either placement
        { key = "bar" },    -- modules/MatsBar.lua Refresh, one rebuild of the mats bar
        { key = "bags" },   -- modules/Counts.lua, one debounced bag-generation bump and its message
        { key = "known" },  -- modules/Known.lua, one debounced known-recipe refresh
        { key = "rows" },   -- modules/RecipeList.lua Repaint, one pass over the recipe rows on screen
        { key = "filter" }, -- modules/RecipeList.lua, one slice of the Have mats filter's full pass
        { key = "badges" }, -- modules/ReagentBadges.lua Refresh, one pass over the schematic's reagent slots
        { key = "tooltip" },-- modules/Tooltip.lua, one item tooltip fill (LibKa0s-TooltipBlock's Guard)
        { key = "tracker" },-- modules/Tracker.lua, one re-check and repaint on BAGS_CHANGED / KNOWN_CHANGED
        { key = "shop" },   -- modules/Shopping.lua, one reconcile on BAGS_CHANGED, or one merchant pass
    },
    -- The stand-down latch: a capture holds `perf`, which is the same teardown as `disabled`.
    lifecycle = NS.Lifecycle,
    log = function(line)
        if NS.DebugLog and NS.DebugLog.Add then NS.DebugLog:Add("Perf", line) else NS.Print(line) end
    end,
    print   = function(line) NS.Print(line) end,
    showLog = function()
        if NS.DebugLog and NS.DebugLog.Show and not NS.DebugLog:IsShown() then NS.DebugLog:Show() end
    end,
})
defineBracket()
