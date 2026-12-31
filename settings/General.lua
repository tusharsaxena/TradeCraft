local addonName, NS = ...
-- settings/General.lua — the landing page spec and the General page: Master controls, the Window tab
-- (the fade, LibKa0s#98), the Skin tab and the Keybindings tab (options-ui-§13/§15/§20, skinning-§3).
--
-- LOAD-BEARING: registers FIRST among the pages, because page order is registration order.
local H = NS.Helpers
local L = NS.L
local C = NS.Constants
local P = NS.defaults.profile

-- The landing page (options-ui-§5): logo, tagline and the slash list, drawn by the library.
NS.LANDING = {
    logo     = C.LOGO_PATH,
    notes    = function() return NS.Meta("Notes") or "" end,
    sections = { {
        heading = L["Slash Commands"],
        rows    = function() return NS.Slash:LandingRows() end,
    } },
}

-- The global reset's confirmation (options-ui-§12).
StaticPopupDialogs.TRADECRAFT_RESET_ALL = {
    text         = L["Reset this profile to the addon's defaults? Everything you have configured or added in it is discarded \226\128\148 your other profiles are not affected."],
    button1      = YES,
    button2      = NO,
    timeout      = 0,
    whileDead    = true,
    hideOnEscape = true,
    OnAccept     = function()
        NS.Helpers.RestoreAllDefaults()
        NS.Print(L["All settings reset to defaults."])
    end,
}
local function confirmResetAll() StaticPopup_Show("TRADECRAFT_RESET_ALL") end

-- ---------------------------------------------------------------------------------------------
-- Master controls: one declaration, composed by the library (options-ui-§15). The mats bar is the
-- HUD the block's visibility, scale, opacity, lock and reset position act on; the Recipe tree window
-- is opened by the player and keeps its own place. No Sim mode row: TradeCraft ships no simulator.
-- ---------------------------------------------------------------------------------------------
local DEBUG_CONSOLE_PATH = "state.debugConsole"
local TEST_MODE_PATH     = "state.testMode"

local masterRows, masterTail = H.MasterControls({
    prefix           = "",
    page             = "general",
    addonName        = C.BRAND,
    debugConsolePath = DEBUG_CONSOLE_PATH,
    minimapPath      = C.MINIMAP_PATH,
    testModePath     = TEST_MODE_PATH,
    defaults         = { enabled = P.enabled, visibility = P.visibility, scale = P.scale, alpha = P.alpha,
        locked = P.locked },
    notes            = {
        visibility = L["When the mats bar shows."],
        scale      = L["Scales the mats bar."],
        alpha      = L["Opacity of the mats bar."],
        locked     = L["Locks the mats bar in place and hides its drag handle."],
    },
    onResetPosition  = function() NS.MatsBar.ResetPosition() end,
    onResetAll       = confirmResetAll,
    -- The host's own row after the canonical ones (options-ui-§16): the load-time indexing notice
    -- (LN-AD-TradeCraft, core/AnnounceSetup.lua), read by the library at each line it would print.
    extra            = { {
        path = "announceLoad", type = "bool", default = P.announceLoad, startsLine = true,
        label = L["Announce load-time indexing in chat"],
        tooltip = L["Print one line in chat when load-time indexing is done, with the time each part took. The work shared by Ka0s addons (the ForeverDB load, the recipe index) is announced once, by one addon."],
        validate = function(v) return type(v) == "boolean" end,
    } },
})
-- The host's own row is not stamped by the composer: its default line goes after its words too.
for _, row in ipairs(masterRows) do
    if row.path == "announceLoad" then row.defaultAfter = row.tooltip end
end

-- The reactions, also reached by a write-through on a hollow load (settings/Schema.lua announce).
NS.MasterReactions = {
    enabled    = function()
        NS.SyncEnabledHold()
        NS.ProfessionChoice.WriteBack()   -- not a stand-up step: a performance capture's end runs those too
    end,
    visibility = function() NS.MatsBar.ApplySettings() end,
    scale      = function() NS.MatsBar.ApplySettings() end,
    alpha      = function() NS.MatsBar.ApplySettings() end,
    locked     = function() NS.MatsBar.ApplySettings() end,
}

local function minimapStore()
    local g = NS.db and NS.db.global
    return type(g) == "table" and g.minimap or nil
end

local consoleCheckbox = NS.DebugLog:ConsoleCheckbox()
local rowStorage = {
    -- The label says shown, LibDBIcon's key says hidden: inverted here, once (launcher-§3).
    [C.MINIMAP_PATH] = {
        get = function() local t = minimapStore() return not (t and t.hide) end,
        set = function(v)
            local t = minimapStore()
            if t then t.hide = not v end
            NS.Launcher:SetShown(v and true or false)
        end,
    },
    [DEBUG_CONSOLE_PATH] = consoleCheckbox,
    [TEST_MODE_PATH] = {
        get = function() return NS.IsTestMode() end,
        set = function(v) if (v and true or false) ~= NS.IsTestMode() then NS.ToggleTestMode() end end,
    },
}

for _, row in ipairs(masterRows) do
    row.onChange = NS.MasterReactions[row.path]
    local storage = rowStorage[row.path]
    if storage then row.get, row.set = storage.get, storage.set end
    -- Reset all settings ends test mode: the composed row declares `default = false` itself
    -- (OptionsComposeMaster 2, LibKa0s v1.130.0; options-ui-§15), and the bound set takes a value.
end
NS.RegisterSchemaRows(masterRows)

-- ---------------------------------------------------------------------------------------------
-- The Window tab (FF-2, LibKa0s#98; options-ui: after Master controls, before Skin and
-- Keybindings): the library's fade rows over `general.*` (defaults/Profile.lua), the sliders
-- disabled while the fade is off, and Tool window scale (LibKa0s#167), whose own onChange resizes the
-- library's open windows. The words are the library's, through this addon's locale keys so
-- they translate with the rest of the page. The library composes the scale row's tooltip from what
-- TOOL_SCALE lists (LibKa0s#179): the library windows this addon opens and no others, so a simulator
-- or an export window added here one day joins the list, with its TOOL_WINDOW_ word below. masterScale
-- because Master controls hold a Master scale row.
-- ---------------------------------------------------------------------------------------------
local TOOL_SCALE = {
    windows = { "debugConsole", "copy", "performance", "skinPicker" },
    masterScale = true,
}
NS.RegisterSchemaRows(H.FadeRows({ base = "general", toolScale = TOOL_SCALE, strings = {
    TAB          = L["Window"],
    FADE         = L["Fade windows and displays"],
    FADE_TIP     = L["Fade this addon's windows and displays in when they open and out when they close, instead of showing and hiding them at once."],
    FADE_IN      = L["Fade-in duration (s)"],
    FADE_IN_TIP  = L["How long a window or display takes to fade in, in seconds. 0 shows it at once."],
    FADE_OUT     = L["Fade-out duration (s)"],
    FADE_OUT_TIP = L["How long a window or display takes to fade out, in seconds. 0 hides it at once."],
    TOOL_SCALE        = L["Tool window scale"],
    TOOL_SCALE_NAMED  = L["Scales this addon's %s windows."],
    TOOL_SCALE_COMMA  = L[", "],
    TOOL_SCALE_AND    = L[" and "],
    TOOL_SCALE_MASTER = L["Separate from Master scale."],
    TOOL_WINDOW_DEBUG_CONSOLE = L["debug console"],
    TOOL_WINDOW_COPY          = L["copy"],
    TOOL_WINDOW_PERFORMANCE   = L["performance"],
    TOOL_WINDOW_SKIN_PICKER   = L["skin picker"],
} }))

-- ---------------------------------------------------------------------------------------------
-- The skin choice: stored rows the Skin tab writes through NS.WriteSkinChoice (skipRender: the
-- tab draws them).
-- ---------------------------------------------------------------------------------------------
local SKIN = "Appearance"
local SD = P.skin
NS.RegisterSchemaRows({
    { path = "skin.source", page = "general", group = SKIN, skipRender = true,
      type = "string", widget = "Dropdown", values = NS.SKIN_SOURCE_OPTIONS, default = SD.source,
      label = L["Skin source"],
      desc = L["Where this addon's look comes from: the Ka0s skin chosen below, or EllesmereUI."],
      onChange = function(v) NS.ApplySkinChoice(v, nil) end },
    { path = "skin.skin", page = "general", group = SKIN, skipRender = true,
      type = "string", widget = "Dropdown", values = NS.SKIN_OPTIONS, default = SD.skin,
      label = L["Skin"],
      desc = L["The Ka0s skin this addon wears. Changes the mats bar, the Recipe tree window and the settings pages right away."],
      onChange = function(v) NS.ApplySkinChoice(nil, v) end },
    { path = "skin.ignorePanel", page = "general", group = SKIN, skipRender = true,
      type = "bool", default = SD.ignorePanel, label = L["Ignore settings panel"],
      desc = L["Keep this addon's settings panel in the game's own look. Its other surfaces still wear the skin."],
      onChange = function(v) NS.ApplySkinIgnore(v, nil) end },
    { path = "skin.ignoreFonts", page = "general", group = SKIN, skipRender = true,
      type = "bool", default = SD.ignoreFonts, label = L["Ignore fonts"],
      desc = L["Keep every font in this addon as the game draws it. The skin still colors the text."],
      onChange = function(v) NS.ApplySkinIgnore(nil, v) end },
    { path = "skin.font", page = "general", group = SKIN, skipRender = true,
      type = "string", default = SD.font, label = L["Font"],
      desc = L["The font this addon's text uses, over the skin's own. Empty keeps the skin's."],
      onChange = function(v) NS.ApplySkinOverride(v, nil) end },
    { path = "skin.texture", page = "general", group = SKIN, skipRender = true,
      type = "string", default = SD.texture, label = L["Texture"],
      desc = L["The texture this addon's bars use, over the skin's own. Empty keeps the skin's."],
      onChange = function(v) NS.ApplySkinOverride(nil, v) end },
    { path = "skin.outline", page = "general", group = SKIN, skipRender = true,
      type = "string", widget = "Dropdown", values = NS.SKIN_OUTLINE_OPTIONS, default = SD.outline,
      label = L["Font outline"],
      desc = L["Where the skin outlines this addon's text: all of it, its HUD text only, or nowhere."],
      onChange = function(v) NS.ApplySkinOutline(v) end },
    { path = "skin.pickerSeen", page = "general", group = SKIN, skipRender = true,
      type = "bool", default = SD.pickerSeen, label = L["Skin picker seen"],
      desc = L["Whether the first-run skin picker was closed on this profile."] },
})

local TABS = { tabs = {
    H.AppearanceTab({ owner = addonName, get = NS.SkinChoice, set = NS.WriteSkinChoice }),
    H.KeybindingsTab({ bindings = NS.BINDINGS }),
} }

local function build(mainCategory)
    local ctx = H.CreatePanel("TradeCraftGeneralPanel", "General", {
        pageKey         = "general",
        defaultsButton  = true,
        defaultsTooltip = H.ResetAllTooltip(H.KEYBINDS_UNCHANGED),
    })
    ctx.panel.defaultsOnClick = confirmResetAll
    H.SetRenderer(ctx, function(c)
        H.ClearScroll(c)
        H.RenderTabbedSchema(c, "general", { [H.MASTER_GROUP] = masterTail }, nil, TABS)
    end)
    return Settings.RegisterCanvasLayoutSubcategory(mainCategory, ctx.panel, "General")
end

NS.RegisterOptionsPage("general", "General", build)
