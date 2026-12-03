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
