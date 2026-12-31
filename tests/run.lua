-- tests/run.lua — Ka0s TradeCraft's headless runner: the load list, the lifecycle kick and the
-- suite list, on the vendored kit (tests/_kit/). Run from the repo root, under the Forever profile
-- only (clients-§6): KA0S_KIT_CLIENT=forever lua tests/run.lua

local Kit        = dofile("tests/_kit/framework.lua")
local Loader     = dofile("tests/_kit/loader.lua")
dofile("tests/client_pin.lua")(Loader)   -- Forever-only: every run is the Forever profile (clients-§9)
local buildMocks = dofile("tests/wow_mock.lua")

local mocks = buildMocks()
local NS = {}
Loader.addonName = "TradeCraft"

-- The vendored library, read out of LibKa0s.xml in XML order (the TOC reaches it through that one
-- .xml, which tocFiles cannot see); a short hand list would test stubs and stay green.
local LIB_FILES = Loader.libKa0sFiles()
-- The addon's own files come from the TOC, so the runner cannot drift from what the client loads.
local ADDON_FILES = Loader.tocFiles("TradeCraft.toc")

Loader.loadAll(LIB_FILES, NS, mocks)
Loader.loadAll(ADDON_FILES, NS, mocks)

-- Mirror the in-game lifecycle: OnInitialize builds the store, applies the skin, registers the
-- slash commands and the settings category.
NS.addon:OnInitialize()
-- The first-run skin picker previews through test mode; the suites that want it open it themselves.
NS.db.profile.skin.pickerSeen = true
NS.HideSkinPicker()

-- The live halves the surface-parity cases compare each degradation stub against.
Kit.setSurfaceSource{
    ["LibKa0s-Options-1.0"]   = NS.Helpers,
    ["LibKa0s-DebugLog-1.0"]  = NS.DebugLog,
    ["LibKa0s-Slash-1.0"]     = NS.Slash,
    ["LibKa0s-Launcher-1.0"]  = NS.Launcher,
    ["LibKa0s-Lifecycle-1.0"] = NS.Lifecycle,
    ["LibKa0s-Bus-1.0"]       = mocks.LibStub("LibKa0s-Bus-1.0", true),
    ["LibKa0s-Schema-1.0"]    = mocks.LibStub("LibKa0s-Schema-1.0", true),
    ["LibKa0s-ForeverDB-1.0"] = mocks.LibStub("LibKa0s-ForeverDB-1.0", true),
    ["LibKa0s-Recipes-1.0"]   = mocks.LibStub("LibKa0s-Recipes-1.0", true),
}

-- FRESH INSTANCES: a case that needs a clean addon (a combat start, a degraded load) builds its own
-- in its own mock (tests/loader.lua over tests/wow_mock.lua), so no file-local state leaks between
-- cases. Each factory returns (NS, env, mock), env and mock the same table.
local loadAddon = dofile("tests/loader.lua")(".", dofile("tests/wow_mock.lua"))

-- Every file loaded; nothing run.
local function newAddon(opts) return loadAddon(opts) end

-- ... plus OnInitialize (ADDON_LOADED), then the one login event LibKa0s-Skin-1.0's EllesmereUI
-- retry frame hears on its own, so it is not left standing in a registration survey.
local function bootAddon(opts)
    local iNS, env, m = newAddon(opts)
    iNS.addon:OnInitialize()
    local skin = m.LibStub("LibKa0s-Skin-1.0", true)
    local retry = skin and skin.__euiEventFrame
    if retry then retry:__fire("OnEvent", "PLAYER_LOGIN") end
    return iNS, env, m
end

-- ... plus OnEnable (PLAYER_LOGIN): events registered and the latch taken from the stored `enabled`
-- path. The first-run skin picker is marked seen first (its preview is test mode, which a case
-- would otherwise find on).
local function enableAddon(opts)
    local iNS, env, m = bootAddon(opts)
    iNS.db.profile.skin.pickerSeen = true
    iNS.addon:OnEnable()
    return iNS, env, m
end

_G.TC_TEST = Kit.expose{
    NS = NS, mocks = mocks, Loader = Loader,
    loadedAddonFiles = ADDON_FILES,
    loadedLibFiles   = LIB_FILES,
    newAddon = newAddon, bootAddon = bootAddon, enableAddon = enableAddon, loadAddon = loadAddon,
    -- TradeCraft runs on WoW Forever alone (clients-§9): every case is a Forever case.
    forever = true,
    root = ".",
}

-- The diagnostics contract's facts (tests/_kit/test_diagnostics_contract.lua).
Kit.diagnostics = {
    brand       = NS.Constants.BRAND,
    dispatch    = function(line) NS.Slash:OnSlash(line) end,
    console     = function() return NS.DebugLog end,
    setDebug    = function(on) NS.State.debug = on and true or false end,
    setDisabled = function(off) NS.SetByPath("enabled", not off) end,
    reset       = function() NS.DebugLog:Clear() end,
}

-- The typed-value gate (skinning-§1): the owner tokens' Ka0s Default values are the only colors
-- this addon writes, and they sit in core/SkinSetup.lua's NS.SKIN_TOKENS, which the gate reads as
-- token declarations. No meaning color and no game art is carried as a value yet. The one row: the
-- skill bar's gloss, shade and needle glow (round 3 R1) are white color textures their gradients tint
-- from the `tc.barGlossHi` / `tc.barGlossLo` / `tc.barNeedleGlow` tokens (through Compat.SetGradient,
-- which the scanner does not read as a tint).
Kit.skinValues = {
    calls = { Colored = { 2, 3, 4 }, Escape = { 2, 3, 4 }, tone = { 2, 3, 4 } },
    rows  = {
        { file = "modules/TreeCardBar.lua", substring = "base:SetColorTexture(1, 1, 1, 1)",
          why = "the white base of the bar's gloss, shade and needle glow, tinted by its gradient in the tc.barGlossHi / tc.barGlossLo / tc.barNeedleGlow tokens",
          category = "white base for tinting" },
        -- R9-TC4: the chooser's EllesmereUI preview copies EllesmereUI's own colors (its difficulty
        -- dots and muted chance, EUI_BlizzardSkin_ProfessionTabs.lua), which follow no Ka0s skin
        { file = "modules/ProfessionChooser.lua", substring = "local EUI_DIFF = {",
          why = "EllesmereUI's difficulty dot colors, copied so its preview shows its look, not a Ka0s skin's",
          cause = "R9-TC4" },
        { file = "modules/ProfessionChooser.lua", substring = "local EUI_MUTED = {",
          why = "EllesmereUI's muted gray for its chance column, copied for the same preview",
          cause = "R9-TC4" },
    },
}

-- The skin-switch test (skinning-§1): every surface this addon paints.
Kit.skinSwitch = {
    owner = "TradeCraft",
    skin  = function() return mocks.LibStub("LibKa0s-Skin-1.0") end,
    surfaces = {
        { name = "the Recipe tree window", build = function()
            NS.RecipeTree.Show()
            return NS.RecipeTree.Frame()
        end, reset = function() NS.RecipeTree.Hide() end },
        { name = "the Recipe tree window in test mode", build = function()
            if not NS.IsTestMode() then NS.ToggleTestMode() end
            return NS.RecipeTree.Frame()
        end, reset = function()
            if NS.IsTestMode() then NS.ToggleTestMode() end
            NS.RecipeTree.Hide()
        end },
        { name = "the mats bar in test mode", build = function()
            if not NS.IsTestMode() then NS.ToggleTestMode() end
            return NS.MatsBar.Frame()
        end, reset = function()
            if NS.IsTestMode() then NS.ToggleTestMode() end
            NS.RecipeTree.Hide()
        end },
        { name = "the profession window chooser", build = function()
            return NS.ProfessionChooser.Show()
        end, reset = function() NS.ProfessionChooser.Hide(true) end },
        { name = "the shopping window", build = function()
            NS.ShoppingWindow.Show({})
            return NS.ShoppingWindow.Frame()
        end, reset = function() NS.ShoppingWindow.Hide() end },
        { name = "the tracker", build = function()
            -- the kit's AceDB fake models no `char` table (tests/datacore_env.lua builds one per case)
            NS.db.char = NS.db.char or { tracked = {} }
            NS.Tracker:Add(990304, 1)
            return NS.Tracker.Frame()
        end, reset = function() NS.Tracker:Remove(990304) end },
        { name = "the debug console", expect = "texture", build = function()
            NS.DebugLog:Show()
            return NS.DebugLog._frameForTest
        end, reset = function() NS.DebugLog:Hide() end },
    },
}

Kit.run{
    dir = "tests/",
    suites = {
        "test_loadorder",
        "test_schema",
        "test_settings_words",
        "test_locale",
        "test_database",
        "test_bus",
        -- the data core (the plan's M2): each case builds its own instance (tests/datacore_env.lua)
        "test_counts",
        "test_holdings",
        "test_known",
        "test_recipe_facts",
        "test_craftability",
        "test_classify",
        "test_matcats",
        -- the recipe-list pips and the Have mats filter (the plan's M3), on the data core's fixture
        "test_recipe_list",
        "test_recipe_list_tip",
        -- who styles the recipe rows beside EllesmereUI's restyle, and its chooser (round 9, R9-TC4)
        "test_profession_choice",
        -- the reagent source badges and the schematic's two buttons (the plan's M4)
        "test_reagent_badges",
        -- the Recipe tree: its model, its view (the plan's M5) and its one window, docked or floating
        -- (v0.2.0's M2)
        "test_tree_model",
        "test_tree_view",
        "test_slash",
        "test_recipe_tree",
        -- the Recipe tree's side button in the Professions window's side-tab column
        "test_tree_reopen",
        "test_tree_chrome",
        -- the round 3 window: the separated right pane and the fold mark (char.treeFolded)
        "test_tree_fold",
        -- a row's moves: the ↗, Ctrl-click, the menu (v0.2.0's M4; the Mats tree retired in round 3 R4)
        "test_tree_nav",
        -- the recipe card and its prices (v0.2.0's M5)
        "test_recipe_card",
        "test_recipe_card_layout",
        -- who teaches an unlearned recipe (TB-01, TradeCraft#8)
        "test_recipe_taught",
        "test_recipe_card_taught",
        "test_reagent_card",
        "test_prices",
        "test_matsbar",
        "test_matsbar_layout",
        "test_matsbar_look",
        "test_matsbar_items",
        -- the Items tab's one box that stores typed text, on the library's save box (SB-TC, options-ui-§36)
        "test_save_boxes",
        "test_matsbar_header",
        -- game icon art cropped 0.08 through the library (IR-R-TradeCraft, skinning-§11)
        "test_icon_crop",
        -- the extras (the plan's M7): waypoints, the item tooltip, the shopping list, the tracker
        "test_waypoint",
        "test_tooltip",
        "test_shopping",
        "test_shopping_window",
        "test_tracker",
        "test_tracker_toast",
        -- the stock minimize mark and its fold on the titled windows (MIN-TC)
        "test_minimize",
        -- the three windows' own scale settings (the 2026-12-30 settings review, D-1)
        "test_window_scale",
        -- the window fade (FF-2, LibKa0s#98): the Window tab and every window and display through the fader
        "test_fade",
        "test_probe",
        "test_test_mode",
        -- the load-time indexing notice (LN-AD-TradeCraft, LibKa0s-Stepper-1.0 minor 2's Announce)
        "test_announce",
        "test_launcher",
        "test_keybinds",
        "test_skinsetup",
        "test_perf",
        "test_surface_parity",
        "test_vendor_sync",
        -- no blanket suppression in .luacheckrc (lint)
        "test_lintconfig",
        -- the doc set against the code and the smoke page (the window redo's R7)
        "test_docs",
        -- slash-commands-§7: drives OnEnable and full disable/enable cycles on the shared
        -- environment, so it runs after every suite that reads a registration set.
        "test_disabled",
        "test_diagnostics",
        "test_debug_trace",
        { name = "test_diagnostics_contract", dir = "tests/_kit/" },
        { name = "test_eol", dir = "tests/_kit/" },
        { name = "test_prose", dir = "tests/_kit/" },
        { name = "test_layout_cap", dir = "tests/_kit/" },
        { name = "test_lizard_sighted", dir = "tests/_kit/" },
        { name = "test_skin_values", dir = "tests/_kit/" },
        { name = "test_skin_switch", dir = "tests/_kit/" },
        { name = "test_client_globals", dir = "tests/_kit/" },
        { name = "test_toc_paths", dir = "tests/_kit/" },
        { name = "test_foreverdb_loads", dir = "tests/_kit/" },
    },
}
