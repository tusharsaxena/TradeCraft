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
