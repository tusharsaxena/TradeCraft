-- tests/test_waypoint.lua — NS.Waypoint (core/WaypointSetup.lua, the plan's M7): a source picked
-- from the Recipe tree becomes a target for LibKa0s-WaypointArrow-1.0 at the nearest of its ForeverDB
-- spots on the player's continent, and the wrapper's stub answers when the library is absent.
--
-- The maps are a fake C_Map: map A (the fixture's 9901) sits on instance 1 and map B (9902) on
-- instance 2, each 0..1 point at world (x * 1000, y * 1000). The spots are the ForeverDB fake's
-- (tests/_kit/mock_foreverdb.lua): the gnoll stands at (0.5, 0.25) and (0.123, 0.877) on map A, the
-- crate at (1, 0) on map B. Every id is invented (990000+).
--
-- R8-TC3: the provider pick (`waypoint.provider`, TomTom / TradeCraft's arrow / Chat only) and its
-- pure W.Resolve; TomTom is a fake C_AddOns plus a fake TomTom global recording AddWaypoint.
local T = _G.TC_TEST
local test, assertEqual, assertTrue, assertFalse = T.test, T.assertEqual, T.assertTrue, T.assertFalse
local Core = dofile("tests/datacore_env.lua")
local FDBK = dofile("tests/_kit/mock_foreverdb.lua")
local F = FDBK.IDS

local INSTANCE = { [F.mapA] = 1, [F.mapB] = 2 }

-- A fake C_Map: the player stands at (px, py) on `P.map`; every map's point maps to the world.
local function maps(m, P)
    m.CreateVector2D = function(x, y) return { x = x, y = y } end
    m.C_Map = {
        GetBestMapForUnit = function() return P.map end,
        GetPlayerMapPosition = function(map)
            if map ~= P.map then return nil end
            return { GetXY = function() return P.x, P.y end }
        end,
        GetWorldPosFromMapPos = function(map, v)
            local inst = INSTANCE[map]
            if not inst then return nil end
            return inst, { x = v.x * 1000, y = v.y * 1000 }
        end,
        GetMapInfo = function(map) return { name = "Fixture Map " .. tostring(map) } end,
    }
end

local function setup(opts)
    opts = opts or {}
    local P = { map = F.mapA, x = 0.1, y = 0.9 }
    local c = Core.new(T, { mock = function(m) maps(m, P) end })
    c.P = P
    c.fdb = FDBK.install(c.m, { preset = "present", client = "forever" })
    if opts.load ~= false then c.NS.Classify:LoadSources() end
    function c.done()
        c.fdb.restore()
        c.fake.restore()
    end
    return c
end

local GNOLL = { kind = "drop", id = F.gnoll, name = "Fixture Gnoll" }

-- A fake TomTom, loaded (C_AddOns.IsAddOnLoaded("TomTom")) with an AddWaypoint that records each call,
-- or raises with `raise`.
local function tomtom(m, raise)
    local calls = {}
    -- over the ForeverDB fake's own C_AddOns (its IsAddOnLoaded answers for ForeverDB)
    local real = m.C_AddOns and m.C_AddOns.IsAddOnLoaded
    m.C_AddOns = setmetatable({ IsAddOnLoaded = function(name)
        if name == "TomTom" then return true end
        return real and real(name) or false
    end }, { __index = m.C_AddOns })
    m.TomTom = { AddWaypoint = function(self, map, x, y, opts)
        if raise then error("fixture TomTom raise") end
        calls[#calls + 1] = { self = self, map = map, x = x, y = y, opts = opts }
        return #calls
    end }
    return calls
end

local function setLine(c, title, zone, x, y, provider)
    return c.NS.L["Waypoint set: %s (%s, %.1f, %.1f), shown by %s."]:format(title, zone, x, y, provider)
end

test("waypoint: nearest spot on the player's continent", function()
    -- red under: the first spot in ForeverDB's order, or a distance read on the wrong axis
    local c = setup()
    local spec = c.NS.Waypoint:Pick(GNOLL)
    assertTrue(spec ~= nil, "a spot")
    assertEqual(spec.mapID, F.mapA)
    assertEqual(spec.x, 0.123, "the spot nearer (0.1, 0.9)")
    assertEqual(spec.y, 0.877)
    assertEqual(spec.label, "Fixture Gnoll")
    c.P.x, c.P.y = 0.5, 0.3
    spec = c.NS.Waypoint:Pick(GNOLL)
    assertEqual(spec.x, 0.5, "the other spot once the player moved")
    assertEqual(spec.y, 0.25)
    c.done()
end)

test("waypoint: a source on another continent still answers, flagged far", function()
    -- red under: a spot from another instance ranked by its raw map distance as if it were near
    local c = setup()
    c.P.map, c.P.x, c.P.y = F.mapB, 0.5, 0.5
    local spec = c.NS.Waypoint:Pick(GNOLL)
    assertTrue(spec ~= nil)
    assertEqual(spec.mapID, F.mapA, "its only map")
    assertTrue(spec.far, "not on the player's continent")
    c.done()
end)

test("waypoint: a map on another instance is probed once, not once per spot", function()
    -- red under: one C_Map call per spot on a map the first spot already placed elsewhere
    local c = setup()
    c.P.map, c.P.x, c.P.y = F.mapB, 0.5, 0.5
    local real, calls = c.m.C_Map.GetWorldPosFromMapPos, {}
    c.m.C_Map.GetWorldPosFromMapPos = function(map, v)
        calls[map] = (calls[map] or 0) + 1
        return real(map, v)
    end
    c.NS.Waypoint:Pick(GNOLL)                  -- two gnoll spots, both on map A (instance 1)
    c.m.C_Map.GetWorldPosFromMapPos = real
    assertEqual(calls[F.mapA], 1, "map A probed once")
    c.done()
end)

test("waypoint: objects read object spots, a container has none", function()
    local c = setup()
    local spec = c.NS.Waypoint:Pick({ kind = "object", id = F.crate, name = "Fixture Crate" })
    assertEqual(spec and spec.mapID, F.mapB, "the crate's object spots")
    assertEqual(c.NS.Waypoint:Pick({ kind = "container", id = F.coffer }), nil, "a container stands nowhere")
    c.done()
end)

test("waypoint: never loads ForeverDB to find a spot", function()
    -- red under: Spots read before ForeverDB was loaded (its first lookup loads 12 MB)
    local c = setup({ load = false })
    assertEqual(c.NS.Waypoint:Pick(GNOLL), nil, "nothing to read yet")
    assertEqual(c.fdb.loads, 0, "no load")
    c.done()
end)

test("waypoint: To points the arrow at the picked spot", function()
    local c = setup()
    assertTrue(c.NS.Waypoint.available, "the library is vendored")
    assertTrue(c.NS.Waypoint:To(GNOLL), "a target set")
    local target = c.NS.Waypoint:Arrow():Target()
    assertEqual(target.mapID, F.mapA)
    assertEqual(target.x, 0.123)
    assertEqual(target.label, "Fixture Gnoll")
    c.NS.Waypoint:Clear()
    assertEqual(c.NS.Waypoint:Arrow():Target(), nil, "cleared")
    c.done()
end)

test("waypoint: To on a source with no spot says so and sets nothing", function()
    local c = setup()
    local before = #c.m.__printed()
    assertFalse(c.NS.Waypoint:To({ kind = "container", id = F.coffer, name = "Fixture Coffer" }))
    assertEqual(#c.m.__printed(), before + 1, "one chat line")
    local a = c.NS.Waypoint:Arrow()
    assertTrue(a == nil or a:Target() == nil, "no target (no arrow is built for nothing)")
    c.done()
end)

test("waypoint: the stand-down suspends the arrow and the stand-up resumes it", function()
    local c = setup()
    c.NS.Waypoint:To(GNOLL)
    c.NS.SetByPath("enabled", false)
    assertTrue(c.NS.Waypoint:Arrow():Suspended(), "suspended while stood down")
    assertEqual(c.NS.Waypoint:Arrow():Target(), nil, "the target forgotten")
    assertFalse(c.NS.Waypoint:To(GNOLL), "refused while stood down")
    c.NS.SetByPath("enabled", true)
    assertFalse(c.NS.Waypoint:Arrow():Suspended(), "resumed")
    assertTrue(c.NS.Waypoint:To(GNOLL))
    c.done()
end)

test("waypoint: stub when library missing", function()
    -- red under: NS.Waypoint nil (the tree's source click would raise) or a To that errors
    local NS, _, m = T.enableAddon({
        skip = { "libs/LibKa0s/WaypointArrow.lua", "libs/LibKa0s/WaypointArrowSettings.lua" },
    })
    assertFalse(NS.Waypoint.available, "no library")
    assertEqual(NS.Waypoint:Arrow(), nil)
    local before = #m.__printed()
    assertFalse(NS.Waypoint:To(GNOLL), "no arrow to point")
    assertEqual(#m.__printed(), before + 1, "one chat line says why")
    NS.Waypoint:Clear()
    NS.SetByPath("enabled", false)
    NS.SetByPath("enabled", true)
end)

test("waypoint: Chat only says where in one chat line and builds no arrow", function()
    -- red under: an arrow built (or targeted) while the row says Chat only, or no line naming the spot
    local c = setup()
    c.NS.SetByPath("waypoint.provider", "chat")
    local before = #c.m.__printed()
    assertTrue(c.NS.Waypoint:To(GNOLL), "the spot was found")
    local out = c.m.__printed()
    assertEqual(#out, before + 1, "one chat line")
    local line = out[#out]
    assertTrue(line:find("Fixture Gnoll", 1, true) ~= nil, line)
    assertTrue(line:find("Fixture Map " .. F.mapA, 1, true) ~= nil, "names the map: " .. line)
    assertTrue(line:find("12.3, 87.7", 1, true) ~= nil, "and the spot in map percent: " .. line)
    assertEqual(c.NS.Waypoint:Arrow(), nil, "no arrow built")
    c.NS.SetByPath("waypoint.provider", "arrow")
    assertTrue(c.NS.Waypoint:To(GNOLL))
    assertTrue(c.NS.Waypoint:Arrow():Target() ~= nil, "the arrow again once the row says so")
    c.done()
end)

test("waypoint: Resolve picks TomTom, the arrow or chat from the choice and what is loaded (R8-TC3)", function()
    -- red under: TomTom chosen but not loaded with no arrow fallback, the arrow chosen with TomTom
    -- loaded handed to TomTom, chat ever drawing anything, or an unknown choice not read as the default
    local c = setup()
    local W = c.NS.Waypoint
    local cases = {
        { "tomtom", true,  true,  "tomtom" }, { "tomtom", false, true,  "arrow" },
        { "tomtom", true,  false, "tomtom" }, { "tomtom", false, false, "chat" },
        { "arrow",  true,  true,  "arrow" },  { "arrow",  false, true,  "arrow" },
        { "arrow",  true,  false, "tomtom" }, { "arrow",  false, false, "chat" },
        { "chat",   true,  true,  "chat" },   { "chat",   false, false, "chat" },
        { "bogus",  true,  true,  "tomtom" }, { nil,      false, true,  "arrow" },
    }
    for _, k in ipairs(cases) do
        assertEqual(W.Resolve(k[1], k[2], k[3]), k[4],
            ("%s, tomtom=%s, arrow=%s"):format(tostring(k[1]), tostring(k[2]), tostring(k[3])))
    end
    assertEqual(W.DEFAULT_PROVIDER, "tomtom")
    assertEqual(c.NS.GetSetting("waypoint.provider"), "tomtom", "TomTom by default")
    c.done()
end)

test("waypoint: with TomTom loaded the default hands the spot to TomTom, draws no arrow and says so in one chat line (R8-TC3)", function()
    -- red under: TomTom ignored, our arrow drawn as well, x and y not 0..1, the far notice under TomTom,
    -- or no chat line naming TomTom
    local c = setup()
    local calls = tomtom(c.m)
    assertTrue(c.NS.Compat.TomTom(), "TomTom loaded")
    local before = #c.m.__printed()
    assertTrue(c.NS.Waypoint:To(GNOLL), "a waypoint set")
    assertEqual(#calls, 1, "one TomTom waypoint")
    local w = calls[1]
    assertTrue(w.self == c.m.TomTom, "called as a method")
    assertEqual(w.map, F.mapA)
    assertEqual(w.x, 0.123, "x as 0..1")
    assertEqual(w.y, 0.877)
    assertEqual(w.opts.title, "Fixture Gnoll")
    assertEqual(w.opts.from, "TradeCraft")
    assertEqual(c.NS.Waypoint:Arrow(), nil, "no arrow built")
    local out = c.m.__printed()
    assertEqual(#out, before + 1, "one chat line")
    local want = setLine(c, "Fixture Gnoll", "Fixture Map " .. F.mapA, 12.3, 87.7, c.NS.L["TomTom"])
    assertTrue(out[#out]:sub(-#want) == want, "the set line naming TomTom: " .. out[#out])
    -- another continent: TomTom takes it, with no far notice
    c.P.map, c.P.x, c.P.y = F.mapB, 0.5, 0.5
    before = #c.m.__printed()
    assertTrue(c.NS.Waypoint:To(GNOLL))
    assertEqual(#c.m.__printed(), before + 1, "the set line alone, no far notice")
    c.done()
end)

test("waypoint: TomTom chosen but not loaded draws the arrow and names it in chat; the arrow chosen with TomTom loaded draws the arrow (R8-TC3)", function()
    -- red under: no waypoint without TomTom, a chat line naming the wrong provider, or TomTom used when
    -- the player chose the arrow
    local c = setup()
    local before = #c.m.__printed()
    assertTrue(c.NS.Waypoint:To(GNOLL), "a waypoint set")
    assertTrue(c.NS.Waypoint:Arrow():Target() ~= nil, "on the arrow")
    local out = c.m.__printed()
    assertEqual(#out, before + 1, "one chat line")
    local want = setLine(c, "Fixture Gnoll", "Fixture Map " .. F.mapA, 12.3, 87.7, c.NS.L["TradeCraft's arrow"])
    assertTrue(out[#out]:sub(-#want) == want, "the set line naming the arrow: " .. out[#out])
    c.done()
    c = setup()
    local calls = tomtom(c.m)
    c.NS.SetByPath("waypoint.provider", "arrow")
    assertTrue(c.NS.Waypoint:To(GNOLL))
    assertEqual(#calls, 0, "TomTom not used")
    assertEqual(c.NS.Waypoint:Arrow():Target().label, "Fixture Gnoll", "the arrow")
    c.done()
end)

test("waypoint: TomTom raising falls back to the arrow (R8-TC3)", function()
    -- red under: an error out of a raising AddWaypoint, or no waypoint at all
    local c = setup()
    tomtom(c.m, true)
    assertTrue(c.NS.Waypoint:To(GNOLL), "a waypoint set")
    assertEqual(c.NS.Waypoint:Arrow():Target().label, "Fixture Gnoll", "on the arrow")
    local out = c.m.__printed()
    assertTrue(out[#out]:find(c.NS.L["TradeCraft's arrow"], 1, true) ~= nil, "the chat line names the arrow")
    c.done()
end)

test("waypoint: a provider other than the arrow clears an arrow already up", function()
    -- red under: the row's onChange dropped, so the arrow stays on screen until the next To
    local c = setup()
    assertTrue(c.NS.Waypoint:To(GNOLL))
    assertTrue(c.NS.Waypoint:Arrow():Target() ~= nil, "an arrow up")
    c.NS.SetByPath("waypoint.provider", "chat")
    assertEqual(c.NS.Waypoint:Arrow():Target(), nil, "cleared by the row")
    c.done()
end)

test("waypoint: a profile switch to one with Chat only clears the arrow", function()
    -- red under: reloadProfile without NS.Waypoint:ApplySettings (the row's onChange never runs on
    -- a switch, copy or reset)
    local c = setup()
    local db = c.NS.db
    db:SetProfile("ChatOnly")
    c.NS.SetByPath("waypoint.provider", "chat")
    db:SetProfile("Default")
    assertTrue(c.NS.Waypoint:To(GNOLL))
    assertTrue(c.NS.Waypoint:Arrow():Target() ~= nil, "an arrow up")
    db:SetProfile("ChatOnly")
    assertEqual(c.NS.Waypoint:Arrow():Target(), nil, "cleared by the switch")
    db:SetProfile("Default")
    c.done()
end)

test("test mode: the waypoint arrow shows its sample under a strip, and off hides it, a real target waiting under it", function()
    -- red under: an arrow test mode never shows (preview-mode: a HUD display the player drags; the
    -- library's ShowSample was never called), a sample with no marker (the library's draws none, so
    -- the host owes the strip: anti-pattern #97), or a sample left up after test mode ends
    local c = setup()
    local NS, W = c.NS, c.NS.Waypoint
    assertTrue(NS.ToggleTestMode(), "on")
    local a = W:Arrow()
    assertTrue(a ~= nil and a:SampleShown(), "the arrow shows its sample")
    local strip = W:Strip()
    assertTrue(strip ~= nil and strip:IsShown(), "under its test strip")
    assertTrue(strip == a:SampleStrip(), "the arrow's own strip (WaypointArrow 4's sampleStrip), never a second one")
    assertTrue(a:Stats().sampleStrip == true, "the arrow reports it shown")
    assertTrue(W:To(GNOLL), "a real target can be set under the sample")
    assertTrue(a:SampleShown(), "and waits under it")
    assertFalse(NS.ToggleTestMode(), "off")
    assertFalse(a:SampleShown(), "the sample is gone")
    assertFalse(strip:IsShown(), "and its strip")
    assertTrue(a:Stats().sampleStrip == false, "the arrow reports it hidden")
    assertEqual(a:Target().label, "Fixture Gnoll", "the real target is pointed at again")
    -- the arrow menu's Clear waypoint under the sample ends test mode
    NS.ToggleTestMode()
    for _, item in ipairs(a:MenuItems()) do if item.id == "clear" then item.onClick() end end
    assertFalse(NS.IsTestMode(), "the sample's Clear ends test mode")
    -- under Chat only, or TomTom while it is loaded, test mode builds no arrow and shows no sample
    local c2 = setup()
    c2.NS.SetByPath("waypoint.provider", "chat")
    c2.NS.ToggleTestMode()
    assertEqual(c2.NS.Waypoint:Arrow(), nil, "no arrow built under Chat only")
    c2.NS.ToggleTestMode()
    c2.done()
    local c3 = setup()
    tomtom(c3.m)
    c3.NS.ToggleTestMode()
    assertEqual(c3.NS.Waypoint:Arrow(), nil, "no arrow built while TomTom shows waypoints")
    c3.NS.ToggleTestMode()
    c3.done()
    c.done()
end)

test("test mode: the waypoint sample shows only while the arrow shows waypoints: an arrow already built stays dark under Chat only and under TomTom loaded (R8-TC3)", function()
    -- red under: a ShowSample with its provider guard removed (core/WaypointSetup.lua W:ShowSample), so
    -- an arrow built earlier under TradeCraft's arrow draws the sample after the player picked Chat only
    -- or TomTom (the 2026-12-16 test-sim re-look's TS-4; the case above covers the arrow never built)
    for _, pick in ipairs({ "chat", "tomtom" }) do
        local c = setup()
        local NS, W = c.NS, c.NS.Waypoint
        assertTrue(W:To(GNOLL), pick .. ": a real target first, under the arrow")
        local a = W:Arrow()
        assertTrue(a ~= nil, pick .. ": the arrow is built")
        if pick == "tomtom" then tomtom(c.m) else NS.SetByPath("waypoint.provider", "chat") end
        assertTrue(W.Provider() ~= "arrow", pick .. ": the arrow no longer shows waypoints")
        assertTrue(NS.ToggleTestMode(), pick .. ": test mode on")
        assertFalse(W:ShowSample(), pick .. ": ShowSample answers no sample")
        assertFalse(a:SampleShown(), pick .. ": the built arrow draws no sample")
        local strip = W:Strip()
        assertTrue(strip == nil or not strip:IsShown(), pick .. ": and no strip")
        NS.ToggleTestMode()
        c.done()
    end
end)

test("test mode: the stand-down hides the waypoint arrow's sample strip, and a second sample reuses it", function()
    -- red under: a host strip the stand-down forgets (the arrow's Suspend hides its own sampleStrip;
    -- WaypointArrow 4), or a strip built anew on each sample (two marks on one frame)
    local c = setup()
    local NS, W = c.NS, c.NS.Waypoint
    assertTrue(NS.ToggleTestMode(), "on")
    local strip = W:Strip()
    assertTrue(strip ~= nil and strip:IsShown(), "the sample's strip shows")
    NS.StandDown()
    assertFalse(strip:IsShown(), "the stand-down hides it")
    NS.StandUp()
    assertTrue(NS.ToggleTestMode(), "on again")
    assertTrue(W:Strip() == strip and strip:IsShown(), "the same strip, shown again")
    NS.ToggleTestMode()
    c.done()
end)
