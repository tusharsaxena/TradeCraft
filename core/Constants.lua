local addonName, NS = ...
-- core/Constants.lua — the brand, the logo paths, the monospace face, the one layers table and the
-- two surfaces' metrics.
NS.Constants = NS.Constants or {}
local C = NS.Constants

-- The brand in plain text (launcher-§1): the LDB label, the disabled line's subject, the Options
-- parent title, the key binding's section and the diagnostics markers. Never the TOC ## Title,
-- never the folder name.
C.BRAND = "Ka0s TradeCraft"

-- A real client font as the last rung, never nil (debug-logging-§2).
C.FALLBACK_FONT = "Fonts\\FRIZQT__.TTF"
C.FONT_MONO_NAME = "JetBrains Mono"
C.FONT_MONO = NS.MediaFont and NS.MediaFont(C.FONT_MONO_NAME) or C.FALLBACK_FONT

-- The landing page's logo (300x300) and the icon-sized one (128x128, uncompressed 32-bit) that is
-- also the TOC's ## IconTexture, the minimap button and the broker icon (layout-§4, launcher-§4).
C.LOGO_PATH = ("Interface\\AddOns\\%s\\media\\logos\\%s.logo.tga"):format(addonName, addonName:lower())
C.LOGO_ICON_PATH = ("Interface\\AddOns\\%s\\media\\logos\\%s.logo.128.tga")
    :format(addonName, addonName:lower())

-- The minimap button's visibility as the CLI path reads it (launcher-§3). The stored key stays
-- LibDBIcon's own `global.minimap.hide`; the row's get/set invert onto it.
C.MINIMAP_PATH = "global.minimap.shown"

-- The layers table (frame-layering-§5). Every SetFrameStrata / SetFrameLevel in this addon reads it.
-- This addon's stack, bottom to top (frame-layering-§1 tiers):
--   T1 HUD     the mats bar (modules/MatsBar.lua), MEDIUM; its drag strip and test strip at + HANDLE
--   T4 window  the Mats tree window (modules/TreeWindow.lua), MEDIUM, toplevel, clamped; its
--              title-bar marks at + CHROME and its test strip at + OVERLAY over the window's level
-- Library- and Blizzard-owned tiers this addon relies on (frame-layering-§6): the debug console
-- and perf panel DIALOG, toplevel; the copy window FULLSCREEN; the skin picker and menus
-- FULLSCREEN_DIALOG; the Settings panel HIGH; GameTooltip TOOLTIP.
C.LAYERS = {
    STRATA = { HUD = "MEDIUM", WINDOW = "MEDIUM" },
    LEVEL  = { CONTENT = 2, OVERLAY = 4, CHROME = 10, HANDLE = 50 },
}

-- The Mats tree window (modules/TreeWindow.lua): its global name (the UISpecialFrames entry), its
-- default size, its title bar's height, the body's side margin and the gap between body lines.
C.TREE_WINDOW = { NAME = "TradeCraftTreeWindow", WIDTH = 420, HEIGHT = 480, TITLE_H = 30, INSET = 8, GAP = 6 }

-- The mats bar (modules/MatsBar.lua): its global name and its height at the default icon size
-- (bar.iconSize, defaults/Profile.lua) plus the inner padding on each side.
C.MATS_BAR = { NAME = "TradeCraftMatsBar", PAD = 4, MIN_WIDTH = 160 }

-- The category order (the design spec's §6.2, the plan's Global Constraints): the mats bar's
-- default order and the key set every later classification answers from.
C.CATEGORIES = {
    "Herb", "Ore", "Bar", "Stone", "Cloth", "Leather", "Meat", "Fish", "Egg", "Spice",
    "Elemental", "Enchant", "Parts", "Other",
}
