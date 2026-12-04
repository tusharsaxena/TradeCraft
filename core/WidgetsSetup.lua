local _, NS = ...
-- core/WidgetsSetup.lua — NS.Widgets from LibKa0s-Widgets-1.0: the three widgets the scaffold's two
-- surfaces use, TestStrip (the Mats tree window's `dock = "title"` strip and the mats bar's
-- `dock = "anchor"` strip), HeaderButtons with HEADER (the window's title-bar marks) and DragHandle
-- (the unlocked mats bar's strip), with honest degraded answers when the library is absent.

local W = LibStub and LibStub("LibKa0s-Widgets-1.0", true)

-- Degrade, never error: no strip and no marks. The window keeps a plain close control
-- (modules/TreeWindow.lua) and says "Test mode" in its title instead of drawing the strip; the
-- mats bar draws no drag strip, and its body still moves it while unlocked (modules/MatsBar.lua).
NS.Widgets = W or {
    TestStrip     = function() return nil end,
    HeaderButtons = function() return nil end,
    DragHandle    = function() return nil end,
    HEADER        = { PAD = 6, GAP = 6, SIZE = 18 },
}

-- NS.Pool, LibKa0s-Pool-1.0's free/active pool (the mats bar's buttons, slots and labels), or,
-- used only when LibKa0s is absent, a local copy of the library's array half (New, Acquire,
-- ReleaseAll parking backward so the order survives a release, Counts) on the same plain
-- `{ free, active }` table (libs/LibKa0s/Pool.lua).
NS.Pool = (LibStub and LibStub("LibKa0s-Pool-1.0", true)) or {
    New = function() return { free = {}, active = {} } end,
    Acquire = function(pool, factory)
        local obj = table.remove(pool.free) or factory()
        pool.active[#pool.active + 1] = obj
        obj:Show()
        return obj
    end,
    ReleaseAll = function(pool)
        for i = #pool.active, 1, -1 do
            pool.active[i]:Hide()
            pool.free[#pool.free + 1] = pool.active[i]
            pool.active[i] = nil
        end
    end,
    Counts = function(pool) return #pool.free, #pool.active end,
}
