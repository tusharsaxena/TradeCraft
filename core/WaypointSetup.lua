local addonName, NS = ...
-- core/WaypointSetup.lua — NS.Waypoint, the LibKa0s-WaypointArrow-1.0 seam (the plan's M7, the
-- design's §6.4 and §8): a source line the Recipe tree lists (a creature, an object, a vendor) becomes
-- an arrow to the nearest of its ForeverDB spots on the player's continent.
--
-- THE PICK reads LibKa0s-ForeverDB-1.0's Spots only while ForeverDB is already loaded (the tree or
-- the reagent badges loaded it; a Spots read is a lookup, and the first lookup loads 12 MB), never
-- in a way that loads it. Each spot is placed in the world through C_Map (the library's
-- MapWorldPos / PlayerWorldPos, NS.Compat's copy of the same read only for the stub): one probe per
-- map tells its instance, and a map on another instance is skipped whole, so a creature with
-- hundreds of spots elsewhere costs one C_Map call per map; the nearest spot on the player's
-- instance wins; with none there (another continent, or the
-- player's position unknown) the first spot of the lowest map id answers, flagged `far`, and the
-- arrow shows its label with no distance.
--
-- THE ARROW is the library's, built on the first target (no frame before), with this addon as its
-- skin owner and its words through NS.L. A drag lasts the session (the arrow's own lock and Reset
-- position live on its right-click menu). The stand-down suspends it, forgetting the target; the
-- stand-up resumes it.
--
-- TEST MODE (preview-mode; the test-sim re-look's TS-6): W:ShowSample builds the arrow if need be and
-- shows the library's sample (ShowSample: the arrow at the sample distance, a real target waiting under
-- it), and docks a test strip on the arrow's frame (`dock = "hud"`), because the library's sample draws
-- no marker of its own (anti-pattern #97). The sample's Clear waypoint ends test mode
-- (`onSampleClear`); W:HideSample takes both down. With `waypoint.arrow` off no arrow is built.
--
-- THE ROW `waypoint.arrow` (the plan's M8, Shopping and tracker page): off, To builds no arrow and
-- says in one chat line where the spot is (its map's name and its position in map percent).
--
-- WITHOUT THE LIBRARY the stub keeps the same surface: Pick still answers, To says in one chat line
-- that there is no arrow, and nothing raises (the tree's source click calls To unguarded).

local L = NS.L
local Compat = NS.Compat
local WA = LibStub and LibStub("LibKa0s-WaypointArrow-1.0", true)

-- The world-position reads: the library's (minor 1.1) when it is here, else NS.Compat's copy.
local mapWorldPos = WA and WA.MapWorldPos or Compat.MapWorldPos
local playerWorldPos = WA and WA.PlayerWorldPos or Compat.PlayerWorldPos

NS.Waypoint = NS.Waypoint or {}
local W = NS.Waypoint
W.available = WA ~= nil

local arrow   -- the library instance, built on the first target
local strip   -- the test strip on the arrow's frame, built with the first sample

-- The Spots kind each source kind stands as; a container is an item and stands nowhere.
local SPOT_KIND = { drop = "npc", vendor = "npc", skinning = "npc", object = "object" }

-- Every spot of `src` as { mapID, x, y }, maps in ascending order, ForeverDB's order within a map.
local function spotsOf(src)
    local kind = type(src) == "table" and SPOT_KIND[src.kind]
    if not (kind and type(src.id) == "number" and NS.ForeverDB.IsLoaded()) then return {} end
    local spots = NS.ForeverDB.Spots(kind, src.id)
    local maps, out = {}, {}
    if type(spots) ~= "table" then return out end
    for map in pairs(spots) do if type(map) == "number" then maps[#maps + 1] = map end end
    table.sort(maps)
    for _, map in ipairs(maps) do
        for _, p in ipairs(type(spots[map]) == "table" and spots[map] or {}) do
            if type(p) == "table" and type(p.x) == "number" and type(p.y) == "number" then
                out[#out + 1] = { mapID = map, x = p.x, y = p.y }
            end
        end
    end
    return out
end

-- The spot nearest the player on the player's instance, or nil. A map whose first spot lands on
-- another instance (or nowhere) is skipped whole: every spot on one map shares its instance.
local function nearestHere(spots)
    local inst, px, py = playerWorldPos()
    if not inst then return nil end
    local best, bestD
    local other = {}   -- mapID -> true: a map not on the player's instance
    for _, s in ipairs(spots) do
        local si, wx, wy
        if not other[s.mapID] then si, wx, wy = mapWorldPos(s.mapID, s.x, s.y) end
        if si ~= inst then other[s.mapID] = true end
        if si == inst then
            local d = (wx - px) ^ 2 + (wy - py) ^ 2
            if not bestD or d < bestD then best, bestD = s, d end
        end
    end
    return best
end

--- The target for `src` (a Classify:Sources entry: kind, id, name): { mapID, x, y, label, far }, the
--- nearest of its spots on the player's continent, else its first spot flagged `far`; nil when it
--- has none, or ForeverDB is not loaded (nothing here loads it).
--- @param src table
--- @return table|nil
function W:Pick(src)
    local spots = spotsOf(src)
    if #spots == 0 then return nil end
    local spot, far = nearestHere(spots), false
    if not spot then spot, far = spots[1], true end
    return { mapID = spot.mapID, x = spot.x, y = spot.y, label = src.name, far = far }
end

local function build()
    arrow = WA:New({
        addon = addonName, name = "TradeCraftWaypointArrow", skin = addonName,
        strings = { SAMPLE = L["Waypoint"] },
        onSampleClear = function() if NS.IsTestMode() then NS.ToggleTestMode() end end,
        onArrive = function(spec)
            NS.Print(L["You have reached %s."]:format(spec and spec.label or L["the waypoint"]))
        end,
        debug = function(tag, msg) NS.Debug("Waypoint", "%s %s", tostring(tag), tostring(msg)) end,
    })
    return arrow
end

--- The library's arrow, or nil before the first target (and always without the library).
function W:Arrow() return arrow end

-- The one chat line `waypoint.arrow` off writes: "<label>: <map> (x, y)", x and y in map percent.
local function sayWhere(spec)
    local map = Compat.MapName(spec.mapID) or L["Map %d"]:format(spec.mapID)
    NS.Print(L["%s: %s (%.1f, %.1f)"]:format(spec.label or L["this source"], map, spec.x * 100, spec.y * 100))
    return true
end

--- Point the arrow at `src`'s nearest spot (with `waypoint.arrow` off, name it in one chat line).
--- Refused while stood down; says in one chat line why when there is no arrow or no spot. Answers
--- whether a target was set (or, with the arrow off, named).
--- @param src table
--- @return boolean
function W:To(src)
    if NS.IsStoodDown() then return false end
    local arrowOff = NS.GetSetting("waypoint.arrow") == false
    if not (WA or arrowOff) then
        NS.Print(L["Waypoints need the LibKa0s library, which did not load."])
        return false
    end
    local spec = self:Pick(src)
    if not spec then
        NS.Print(L["No map position is recorded for %s."]:format(type(src) == "table" and src.name or L["this source"]))
        return false
    end
    if arrowOff then return sayWhere(spec) end
    local ok = (arrow or build()):SetTarget(spec) == true
    if ok and spec.far then
        NS.Print(L["%s is not on this continent: the arrow shows no distance."]:format(spec.label or L["this source"]))
    end
    return ok
end

--- Forget the target (the arrow hides).
function W:Clear()
    if arrow then arrow:Clear() end
end

--- Test mode: the library's sample on the arrow, under a test strip on its frame. Builds the arrow if
--- need be; nothing with the library absent or `waypoint.arrow` off. Answers whether the sample shows.
--- @return boolean
function W:ShowSample()
    if not WA or NS.GetSetting("waypoint.arrow") == false then return false end
    local a = arrow or build()
    if not a:ShowSample() then return false end
    if not strip and NS.Widgets and NS.Widgets.TestStrip then
        local f = a:Frame()
        strip = NS.Widgets.TestStrip(f, {
            text = L["Test mode: the waypoint arrow shows a sample target."], owner = addonName,
            icon = NS.Icon("info"), dock = "hud", target = f,
        })
    end
    if strip then strip:Show() end
    return true
end

--- Test mode ended: the sample and its strip go, and a real target is pointed at again.
function W:HideSample()
    if strip then strip:Hide() end
    if arrow then arrow:HideSample() end
end

--- The test strip on the arrow's frame, or nil before the first sample.
function W:Strip() return strip end

--- Apply the `waypoint.arrow` row: off clears any arrow already up. Runs from the row's onChange
--- and from every profile switch, copy and reset (core/TradeCraft.lua reloadProfile).
function W:ApplySettings()
    if NS.GetSetting("waypoint.arrow") == false then self:Clear() end
end

-- The stand-down suspends the arrow (the target is forgotten); the stand-up resumes it.
NS.STAND_DOWN = NS.STAND_DOWN or {}
NS.STAND_DOWN[#NS.STAND_DOWN + 1] = function()
    if strip then strip:Hide() end
    if arrow then arrow:Suspend() end
end
NS.STAND_UP = NS.STAND_UP or {}
NS.STAND_UP[#NS.STAND_UP + 1] = function() if arrow then arrow:Resume() end end
