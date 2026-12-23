-- tests/test_announce.lua — the load-time indexing notice (core/AnnounceSetup.lua; LibKa0s-Stepper-1.0
-- minor 2's Announce, Ka0sAddonsCommonTasks docs/2026-12-23-LOAD_NOTICES/ item LN-AD-TradeCraft).
-- TradeCraft registers as an Announce host at OnEnable with the shared jobs it takes part in (the
-- ForeverDB load and the recipe index), behind the profile setting `announceLoad` (default on);
-- its enabled() reads off while the setting is off, stood down, perf-held or in test mode, and the
-- stand-down unhosts it.
--
-- red under: no Announce:Host call; a shared list other than { foreverdb, recipes }; an enabled()
-- that ignores the setting, the latch, the perf hold or test mode; no `announceLoad` row or default;
-- a stand-down that leaves the host registered; a load that raises on a Stepper copy with no Announce.
local T = _G.TC_TEST
local test, assertEqual, assertTrue, assertFalse = T.test, T.assertEqual, T.assertTrue, T.assertFalse

local function stepperOf(m) return m.LibStub("LibKa0s-Stepper-1.0", true) end
local function hostOf(m)
    local A = stepperOf(m).__announce
    return A and A.hosts and A.hosts.TradeCraft or nil
end

test("announce: OnEnable registers TradeCraft with the ForeverDB load and the recipe index as its shared jobs", function()
    local NS, _, m = T.enableAddon()
    local h = hostOf(m)
    assertTrue(h ~= nil, "TradeCraft is an Announce host")
    local keys = {}
    for k in pairs(h.shared) do keys[#keys + 1] = k end
    table.sort(keys)
    assertEqual(table.concat(keys, ","), "foreverdb,recipes", "the shared jobs it takes part in")
    assertTrue(h.L == NS.L, "the library's words go through the addon's locale")
    assertEqual(type(h.label), "function", "a label for its jobs")
    assertEqual(h.label("foreverdb"), "ForeverDB")
    assertEqual(h.label("recipes"), "recipes")
    assertTrue(h.enabled(), "on by default while running")
end)

test("announce: the host prints through the addon's own chat printer", function()
    local NS, _, m = T.enableAddon()
    local got
    NS.Print = function(line) got = line end
    hostOf(m).print("Indexing done: recipes 0.12 s")
    assertEqual(got, "Indexing done: recipes 0.12 s")
end)

test("announce: the setting is a General > Master controls row, a bool defaulting on", function()
    local NS = T.enableAddon()
    assertEqual(NS.defaults.profile.announceLoad, true, "the default")
    local row = NS.SchemaRuntime.FindRow("announceLoad")
    assertTrue(row ~= nil, "a schema row")
    assertEqual(row.type, "bool")
    assertEqual(row.default, true)
    assertEqual(row.page, "general")
    assertEqual(row.label, "Announce load-time indexing in chat")
    assertTrue(type(row.tooltip) == "string" and row.tooltip:find("once", 1, true) ~= nil,
        "the tooltip says the shared work is announced once")
    assertEqual(NS.GetSetting("announceLoad"), true)
end)

test("announce: enabled() reads off while the setting is off", function()
    local NS, _, m = T.enableAddon()
    local h = hostOf(m)
    NS.SetByPath("announceLoad", false)
    assertFalse(h.enabled(), "off with the setting")
    NS.SetByPath("announceLoad", true)
    assertTrue(h.enabled(), "back on")
end)

test("announce: stood down reads off and unhosts; the stand-up hosts again", function()
    local NS, _, m = T.enableAddon()
    local h = hostOf(m)
    NS.SetByPath("enabled", false)
    assertTrue(NS.IsStoodDown(), "stood down")
    assertFalse(h.enabled(), "off while stood down")
    assertTrue(hostOf(m) == nil, "the stand-down unhosts it")
    NS.SetByPath("enabled", true)
    assertTrue(hostOf(m) ~= nil, "the stand-up hosts it again")
    assertTrue(hostOf(m).enabled(), "and it reads on")
end)

test("announce: perf-held reads off", function()
    local NS, _, m = T.enableAddon()
    local h = hostOf(m)
    NS.Lifecycle:Hold(NS.HOLD_PERF)
    assertFalse(h.enabled(), "off while the perf harness holds the addon")
    NS.Lifecycle:Release(NS.HOLD_PERF)
    assertTrue(hostOf(m).enabled(), "on after the release")
end)

test("announce: test mode reads off", function()
    local NS, _, m = T.enableAddon()
    local h = hostOf(m)
    NS.ToggleTestMode()
    assertTrue(NS.IsTestMode())
    assertFalse(h.enabled(), "off in test mode")
    NS.ToggleTestMode()
    assertTrue(h.enabled(), "on again")
end)

test("announce: an older winning Stepper copy with no Announce is left alone", function()
    local NS, _, m = T.bootAddon()
    local S = stepperOf(m)
    S.Announce = nil
    NS.db.profile.skin.pickerSeen = true
    NS.addon:OnEnable()
    assertTrue(S.__announce == nil or next(S.__announce.hosts or {}) == nil, "nothing registered")
    NS.SetByPath("enabled", false)
    NS.SetByPath("enabled", true)
    assertTrue(true, "the stand-down and stand-up do not raise")
end)
