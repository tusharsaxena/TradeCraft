-- tests/test_database.lua — the AceDB store and the migration runner (savedvariables-§1).
local T = _G.TC_TEST
local NS = T.NS
local test, assertEqual, assertTrue = T.test, T.assertEqual, T.assertTrue

test("database: the defaults stamp 0 and the runner raises it to the code's target", function()
    assertEqual(NS.defaults.global.schemaVersion, 0, "the default is 0, never the current version")
    assertEqual(NS.db.global.schemaVersion, NS.SCHEMA_VERSION)
end)

test("database: the runner is idempotent", function()
    NS:RunMigrations()
    NS:RunMigrations()
    assertEqual(NS.db.global.schemaVersion, NS.SCHEMA_VERSION)
end)

test("database: the store is the addon's own; nothing names another addon's SavedVariables", function()
    -- library-stack-§6: TradeCraft starts fresh and never reads another addon's store.
    local Loader = dofile("tests/_kit/loader.lua")
    for _, path in ipairs(Loader.tocFiles("TradeCraft.toc")) do
        local f = assert(io.open(path, "rb"))
        local src = f:read("*a")
        f:close()
        assertTrue(not src:find("DropWatcherDB", 1, true), path .. " names DropWatcherDB")
    end
end)

test("database: a fresh profile wears the library's per-client default skin (skinning-§2)", function()
    assertEqual(NS.defaults.profile.skin.skin, NS.DEFAULT_SKIN)
    assertTrue(NS.DEFAULT_SKIN ~= "ka0s", "on the Forever profile the library answers WoW Forever, got "
        .. tostring(NS.DEFAULT_SKIN))
end)

-- Review Focus 4 (the window redo's R5).
test("migration: orientation horizontal becomes grow right, vertical becomes down, and hidden survives", function()
    -- red under: no step for bar.orientation (a vertical bar comes back horizontal), a step that
    -- drops the hidden mats, one that runs for the active profile alone, or one a reset undoes
    local iNS = T.newAddon()
    _G.TradeCraftDB = { global = { schemaVersion = 1 }, profiles = {
        Default = { bar = { orientation = "vertical", hidden = { [990501] = true }, backdropColor = "@skin",
                            borderColor = "@skin" } },
        Wide    = { bar = { orientation = "horizontal", iconSize = 30 } },
        Fresh   = {},
    } }
    iNS.addon:OnInitialize()
    local p = _G.TradeCraftDB.profiles
    assertEqual(iNS.db.global.schemaVersion, iNS.SCHEMA_VERSION, "stamped at the code's target")
    assertEqual(p.Default.bar.grow, "down", "vertical grows down")
    assertEqual(p.Default.bar.wrapGrow, "right", "and wraps across it")
    assertEqual(p.Default.bar.orientation, nil, "the old key is gone")
    assertEqual(p.Default.bar.hidden[990501], true, "the hidden mat is still Never show")
    assertEqual(type(p.Default.bar.backdropColor), "table", "a pre-release \"@skin\" color is dropped for the default")
    assertEqual(type(p.Default.bar.borderColor), "table")
    assertEqual(iNS.GetSetting("bar.backdropColorFromSkin"), true, "and its companion follows the skin")
    assertEqual(type(iNS.GetSetting("bar.borderColor")), "table", "over the plain default color")
    assertEqual(p.Wide.bar.grow, "right", "horizontal grows right")
    assertEqual(p.Wide.bar.iconSize, 30, "the profile's other settings are kept")
    assertEqual(p.Wide.bar.orientation, nil)
    assertEqual(iNS.GetSetting("bar.grow"), "down", "the active profile reads the new key")
    assertEqual(iNS.GetSetting("bar.hidden")[990501], true)
    iNS:RunMigrations()
    assertEqual(p.Default.bar.grow, "down", "a second run changes nothing")
    iNS.db:CopyProfile("Wide")
    assertEqual(iNS.GetSetting("bar.grow"), "right", "a copied profile brings its grow")
    assertEqual(iNS.GetSetting("bar.iconSize"), 30, "and its other settings")
    iNS.db:ResetProfile()
    assertEqual(iNS.GetSetting("bar.grow"), "right", "a reset profile grows right")
    assertEqual(iNS.GetSetting("bar.orientation"), nil, "with no orientation")
    _G.TradeCraftDB = nil
end)

-- Review Focus 5 (round 3 R4): the Mats tree's drop point retires with its window.
test("migration: a stored tree.matsPoint is dropped, every other tree key survives, and the runner stamps 3", function()
    -- red under: no 2 -> 3 step (the dead key lingers in every profile), a step that wipes the whole
    -- tree table, one that runs for the active profile alone, or one a second run changes again
    local iNS = T.newAddon()
    _G.TradeCraftDB = { global = { schemaVersion = 2 }, profiles = {
        Default = { tree = { matsPoint = { "CENTER", "CENTER", 10, -20 }, point = { "TOPLEFT", "BOTTOMLEFT", 300, 700 },
                             dock = false, locked = true } },
        Other   = { tree = { matsPoint = { "TOP", "TOP", 0, 0 } } },
        Fresh   = {},
    } }
    iNS.addon:OnInitialize()
    local p = _G.TradeCraftDB.profiles
    assertTrue(iNS.SCHEMA_VERSION >= 3, "the code's target is 3 or later")
    assertEqual(iNS.db.global.schemaVersion, iNS.SCHEMA_VERSION, "stamped at the target")
    assertEqual(p.Default.tree.matsPoint, nil, "the drop point is gone")
    assertEqual(p.Default.tree.point[3], 300, "tree.point survives")
    assertEqual(p.Default.tree.point[4], 700)
    assertEqual(p.Default.tree.dock, false, "tree.dock survives")
    assertEqual(p.Default.tree.locked, true, "tree.locked survives")
    assertEqual(p.Other.tree.matsPoint, nil, "every stored profile, not the active one alone")
    assertEqual(iNS.GetSetting("tree.locked"), true, "the active profile reads its lock")
    iNS:RunMigrations()
    assertEqual(iNS.db.global.schemaVersion, iNS.SCHEMA_VERSION, "a second run changes nothing")
    assertEqual(p.Default.tree.point[3], 300)
    assertEqual(p.Default.tree.locked, true)
    _G.TradeCraftDB = nil
end)

test("migration: a v0.2.0 tree.open = false (a remembered close) is reset to the default, once, and the runner stamps the target", function()
    -- red under: round 5's drawn preference silently off for every player whose last v0.2.0 act was
    -- closing the tree (the final review's Important 1), or a step a second run repeats
    local iNS = T.newAddon()
    _G.TradeCraftDB = { global = { schemaVersion = 3 }, profiles = {
        Default = { tree = { open = false, dock = false } },
        Other   = { tree = { open = false } },
        Fresh   = {},
    } }
    iNS.addon:OnInitialize()
    local p = _G.TradeCraftDB.profiles
    assertTrue(iNS.SCHEMA_VERSION >= 4, "the code's target is 4 or later")
    assertEqual(iNS.db.global.schemaVersion, iNS.SCHEMA_VERSION, "stamped at the target")
    assertEqual(p.Default.tree.open, nil, "the old close is gone: the default (on) applies")
    assertEqual(p.Default.tree.dock, false, "tree.dock survives")
    assertEqual(p.Other.tree.open, nil, "every stored profile")
    assertEqual(iNS.GetSetting("tree.open"), true, "opens with the Professions window")
    iNS.SetByPath("tree.open", false)            -- the player turns it off on the page, after the step
    iNS:RunMigrations()
    assertEqual(iNS.GetSetting("tree.open"), false, "a second run leaves the player's choice")
    _G.TradeCraftDB = nil
end)

test("migration: waypoint.arrow = false folds into waypoint.provider = chat, the old key is retired, and the runner stamps 5 (R8-TC3)", function()
    -- red under: a player who turned the arrow off getting TomTom's or the arrow after the update, a
    -- stale waypoint.arrow left in the store, a provider the player already chose overwritten, or a
    -- step a second run repeats
    local iNS = T.newAddon()
    _G.TradeCraftDB = { global = { schemaVersion = 4 }, profiles = {
        Off   = { waypoint = { arrow = false } },
        On    = { waypoint = { arrow = true } },
        Chose = { waypoint = { arrow = false, provider = "arrow" } },
        Fresh = {},
    } }
    iNS.addon:OnInitialize()
    local p = _G.TradeCraftDB.profiles
    assertTrue(iNS.SCHEMA_VERSION >= 5, "the code's target is 5 or later")
    assertEqual(iNS.db.global.schemaVersion, iNS.SCHEMA_VERSION, "stamped at the target")
    assertEqual(p.Off.waypoint.provider, "chat", "arrow off: chat only")
    assertEqual(p.Off.waypoint.arrow, nil, "the old key retired")
    assertEqual(p.On.waypoint.provider, nil, "arrow on: the default (TomTom, else the arrow)")
    assertEqual(p.On.waypoint.arrow, nil)
    assertEqual(p.Chose.waypoint.provider, "arrow", "a stored provider is left as it is")
    assertEqual(p.Fresh.waypoint, nil, "a fresh profile untouched")
    iNS.db:SetProfile("On")
    assertEqual(iNS.GetSetting("waypoint.provider"), "auto", "the default reads the shared auto (step 7)")
    iNS.db:SetProfile("Off")
    assertEqual(iNS.GetSetting("waypoint.provider"), "chat")
    iNS.SetByPath("waypoint.provider", "arrow")   -- the player's choice after the step
    iNS:RunMigrations()
    assertEqual(iNS.GetSetting("waypoint.provider"), "arrow", "a second run leaves the player's choice")
    _G.TradeCraftDB = nil
end)

test("migration: every profile reads profession.owner ask after the update, a stray value is dropped, and the runner stamps 6 (R9-TC4)", function()
    -- red under: an existing profile never asked who styles the recipe rows, or an unknown stored value
    -- reaching the chooser's gate
    local iNS = T.newAddon()
    _G.TradeCraftDB = { global = { schemaVersion = 5 }, profiles = {
        Old   = { list = { pips = true } },
        Stray = { profession = { owner = "skillet" } },
        Chose = { profession = { owner = "ellesmere" } },
    } }
    iNS.addon:OnInitialize()
    local p = _G.TradeCraftDB.profiles
    assertTrue(iNS.SCHEMA_VERSION >= 6, "the code's target is 6 or later")
    assertEqual(iNS.db.global.schemaVersion, iNS.SCHEMA_VERSION, "stamped at the target")
    assertEqual(p.Stray.profession.owner, nil, "a stray value dropped")
    assertEqual(p.Chose.profession.owner, "ellesmere", "a choice kept")
    iNS.db:SetProfile("Old")
    assertEqual(iNS.GetSetting("profession.owner"), "ask", "an existing profile is asked")
    iNS.db:SetProfile("Stray")
    assertEqual(iNS.GetSetting("profession.owner"), "ask")
    iNS:RunMigrations()
    iNS.db:SetProfile("Chose")
    assertEqual(iNS.GetSetting("profession.owner"), "ellesmere", "a second run leaves the choice")
    _G.TradeCraftDB = nil
end)

test("migration: waypoint.provider moves onto the library's shared list, and the runner stamps 7 (LibKa0s#141, R14)", function()
    -- red under: no step 7, a stored TomTom / arrow / Chat only pick changed, a value off the shared list
    -- kept (it would read as nothing in the row), or an unset pick written (the shared default stands)
    local iNS = T.newAddon()
    _G.TradeCraftDB = { global = { schemaVersion = 6 }, profiles = {
        TomTom = { waypoint = { provider = "tomtom" } },
        Arrow  = { waypoint = { provider = "arrow" } },
        Chat   = { waypoint = { provider = "chat" } },
        Stray  = { waypoint = { provider = "pin" } },
        Unset  = { waypoint = {} },
        Fresh  = {},
    } }
    iNS.addon:OnInitialize()
    local p = _G.TradeCraftDB.profiles
    assertEqual(iNS.SCHEMA_VERSION, 7, "the code's target is 7")
    assertEqual(iNS.db.global.schemaVersion, 7, "stamped 7")
    assertEqual(p.TomTom.waypoint.provider, "tomtom", "TomTom kept")
    assertEqual(p.Arrow.waypoint.provider, "arrow", "the arrow kept")
    assertEqual(p.Chat.waypoint.provider, "chat", "Chat only kept")
    assertEqual(p.Stray.waypoint.provider, "auto", "off the list: the shared default")
    assertEqual(p.Unset.waypoint.provider, nil, "nothing saved: nothing written")
    assertEqual(p.Fresh.waypoint, nil, "a fresh profile untouched")
    iNS.db:SetProfile("Unset")
    assertEqual(iNS.GetSetting("waypoint.provider"), "auto", "the shared default")
    iNS.db:SetProfile("Chat")
    iNS:RunMigrations()
    assertEqual(iNS.GetSetting("waypoint.provider"), "chat", "a second run changes nothing")
    _G.TradeCraftDB = nil
end)

test("database: a profile switch, copy and reset each drop the settings boxes' unsaved text first (options-ui-§36)", function()
    -- red under: no DropSaveDrafts in reloadProfile, or one after RefreshAllPanels, whose redraw would
    -- bring text typed under the old profile back into the new one's boxes
    local iNS = T.bootAddon()
    local H, order = iNS.Helpers, {}
    local drop, refresh = H.DropSaveDrafts, H.RefreshAllPanels
    H.DropSaveDrafts = function(rows)
        order[#order + 1] = rows == nil and "drop" or "some"
        return drop(rows)
    end
    H.RefreshAllPanels = function(...)
        order[#order + 1] = "refresh"
        return refresh(...)
    end
    iNS.db:SetProfile("Drafts")
    assertEqual(table.concat(order, ","), "drop,refresh", "a switch")
    iNS.db:CopyProfile("Default")
    assertEqual(table.concat(order, ","), "drop,refresh,drop,refresh", "a copy")
    iNS.db:ResetProfile()
    assertEqual(table.concat(order, ","), "drop,refresh,drop,refresh,drop,refresh", "a reset")
end)
