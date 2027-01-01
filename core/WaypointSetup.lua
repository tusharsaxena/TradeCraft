local addonName, NS = ...
-- core/WaypointSetup.lua — NS.Waypoint, the LibKa0s-WaypointArrow-1.0 seam (the plan's M7, the
-- design's §6.4 and §8): a source line the Recipe tree lists (a creature, an object, a vendor) becomes
-- an arrow to the nearest of its ForeverDB spots on the player's continent.
--
-- THE PICK reads LibKa0s-ForeverDB-1.0's Spots only while ForeverDB is already loaded (the library's
-- scheduler loads it, see modules/Classify.lua; a Spots read is a lookup, and a lookup made before that
-- would load its 12 MB in the caller's frame), never in a way that loads it. Each spot is
-- placed in the world through C_Map (the library's MapWorldPos / PlayerWorldPos, NS.Compat's copy of
-- the same read only for the stub): one probe per
-- map tells its instance, and a map on another instance is skipped whole, so a creature with
-- hundreds of spots elsewhere costs one C_Map call per map; the nearest spot on the player's
-- instance wins; with none there (another continent, or the
-- player's position unknown) the first spot of the lowest map id answers, flagged `far`, and the
-- arrow shows its label with no distance.
--
-- Rank places several sources the same way, nearest first, on one read of where the player is (TB-01).
--
-- THE ARROW is the library's, built on the first target (no frame before), with this addon as its
-- skin owner and its words through NS.L. A drag lasts the session (the arrow's own lock and Reset
-- position live on its right-click menu). The stand-down suspends it, forgetting the target; the
-- stand-up resumes it.
--
-- TEST MODE (preview-mode; the test-sim re-look's TS-6): W:ShowSample builds the arrow if need be and
-- shows the library's sample (ShowSample: the arrow at the sample distance, a real target waiting under
-- it). The sample carries its own test strip on the arrow's frame (the descriptor's `sampleStrip`,
-- WaypointArrow 4, LibKa0s v1.130.0: `dock = "hud"`, hidden by HideSample, Suspend and a take-down),
-- so the host draws none (anti-pattern #97, never two). The sample's Clear waypoint ends test mode
-- (`onSampleClear`); W:HideSample takes both down. The sample shows only while the resolved provider is
-- the arrow; under TomTom or Chat only no arrow is built.
--
-- THE PROVIDER (owner feedback round 8, R8-TC3; the row `waypoint.provider`, Recipe tree > Sources,
-- which replaced the M8 switch `waypoint.arrow`, schema 5). Since LibKa0s#141 (the owner's R14,
-- IR-R-TradeCraft) it is the library's one shared list, read from WaypointArrowProvider.lua: "auto" (the
-- default) and "tomtom" hand the spot to TomTom (WA.AddTomTomWaypoint) while TomTom is loaded by its
-- folder name, else draw our arrow; "arrow" draws our arrow, else TomTom's when loaded, else a chat
-- line; "chat" builds no arrow. WA.Resolve is the pure choice and WA.ProviderLabel the name. A TomTom
-- call that raises falls back to the arrow. Every waypoint set, Chat only's included, writes the one
-- shared line, WA.SetLine: "Waypoint set: <title> (<zone>, x, y), shown by <provider>."; TomTom's skips
-- the far-continent notice. Saved picks moved onto the list at schema 7 (core/Database.lua).
--
-- WITHOUT THE LIBRARY the stub keeps the same surface: Pick still answers, and To names the spot in the
-- same one chat line (no arrow and no TomTom adapter to hand it to); nothing raises (the tree's source
-- click calls To unguarded).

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

-- The shared provider surface (WaypointArrowProvider.lua, WaypointArrow 5.3.1), feature-detected: an
-- older library copy without it is no library here.
local P = WA and type(WA.Resolve) == "function" and type(WA.TomTomLoaded) == "function"
    and type(WA.AddTomTomWaypoint) == "function" and type(WA.SetLine) == "function" and WA or nil

-- The shared list's default ("auto"), and its names with ours for "arrow".
W.DEFAULT_PROVIDER = P and P.DEFAULT_PROVIDER or "auto"
W.ARROW_LABEL = L["TradeCraft's arrow"]

--- Who shows the next waypoint now: the library's Resolve over the row, TomTom loaded by its folder
--- name and our arrow. "chat" without the library.
--- @return string
function W.Provider()
    if not P then return "chat" end
    return P.Resolve(NS.GetSetting("waypoint.provider"), P.TomTomLoaded(), true)
end

--- A provider's name as the chat line and the settings row say it (the library's words, our arrow's
--- name).
--- @param provider string
--- @return string
function W.ProviderLabel(provider)
    if P then return P.ProviderLabel(provider, { arrowLabel = W.ARROW_LABEL }) end
    return L["Chat only"]
end

-- The Spots kind each source kind stands as; a container is an item and stands nowhere.
local SPOT_KIND = { drop = "npc", vendor = "npc", skinning = "npc", trainer = "npc", object = "object" }

-- Append `id`'s points to `byMap` ({ [mapID] = { points } }), naming each new map in `maps`.
local function gatherSpots(byMap, maps, kind, id)
    local spots = NS.ForeverDB.Spots(kind, id)
    for map, points in pairs(type(spots) == "table" and spots or {}) do
        if type(map) == "number" and type(points) == "table" then
            if not byMap[map] then byMap[map], maps[#maps + 1] = {}, map end
            for _, p in ipairs(points) do
                if type(p) == "table" and type(p.x) == "number" and type(p.y) == "number" then
                    byMap[map][#byMap[map] + 1] = { mapID = map, x = p.x, y = p.y }
                end
            end
        end
    end
end

-- Every spot of `src` as { mapID, x, y }, a merged row's from all its `ids` (LibKa0s#144): maps in
-- ascending order, the ids in their order within a map, ForeverDB's order within an id.
local function spotsOf(src)
    local kind = type(src) == "table" and SPOT_KIND[src.kind]
    if not (kind and type(src.id) == "number" and NS.ForeverDB.IsLoaded()) then return {} end
    local byMap, maps, out = {}, {}, {}
    for _, id in ipairs(src.ids or { src.id }) do gatherSpots(byMap, maps, kind, id) end
    table.sort(maps)
    for _, map in ipairs(maps) do
        for _, spot in ipairs(byMap[map]) do out[#out + 1] = spot end
    end
    return out
end

-- Where the player is, with the maps found not to be on that instance (mapID -> true): one read shared
-- by every source a call places.
local function playerHere()
    local inst, x, y = playerWorldPos()
    return { inst = inst, x = x, y = y, other = {} }
end

-- The spot nearest the player on the player's instance and its squared distance, or nil. A map whose
-- first spot lands on another instance (or nowhere) is skipped whole: every spot on one map shares its
-- instance.
local function nearestHere(spots, here)
    local inst, px, py, other = here.inst, here.x, here.y, here.other
    if not inst then return nil end
    local best, bestD
    for _, s in ipairs(spots) do
        local si, wx, wy
        if not other[s.mapID] then si, wx, wy = mapWorldPos(s.mapID, s.x, s.y) end
        if si ~= inst then other[s.mapID] = true end
        if si == inst then
            local d = (wx - px) ^ 2 + (wy - py) ^ 2
            if not bestD or d < bestD then best, bestD = s, d end
        end
    end
    return best, bestD
end

-- `src`'s target (Pick's answer) and its squared distance, nil when it is far.
local function place(src, here)
    local spots = spotsOf(src)
    if #spots == 0 then return nil end
    local spot, d = nearestHere(spots, here)
    local far = spot == nil
    spot = spot or spots[1]
    return { mapID = spot.mapID, x = spot.x, y = spot.y, label = src.name, far = far }, d
end

--- The target for `src` (a Classify:Sources entry: kind, id, ids, name): { mapID, x, y, label, far }, the
--- nearest of its spots on the player's continent, else its first spot flagged `far`; nil when it
--- has none, or ForeverDB is not loaded (nothing here loads it).
--- @param src table
--- @return table|nil
function W:Pick(src)
    return (place(src, playerHere()))
end

--- `srcs` with their targets, nearest first: { { src, spot }, ... }, `spot` what Pick answers for it.
--- Those on the player's continent come by distance, then the far ones, then those with no spot, a tie in
--- the given order.
--- @param srcs table
--- @return table
function W:Rank(srcs)
    local here, out, key = playerHere(), {}, {}
    for i, src in ipairs(srcs or {}) do
        local spot, d = place(src, here)
        local r = { src = src, spot = spot }
        out[i], key[r] = r, { class = d and 1 or spot and 2 or 3, d = d or 0, at = i }
    end
    table.sort(out, function(a, b)
        local ka, kb = key[a], key[b]
        if ka.class ~= kb.class then return ka.class < kb.class end
        if ka.d ~= kb.d then return ka.d < kb.d end
        return ka.at < kb.at
    end)
    return out
end

local function build()
    arrow = WA:New({
        addon = addonName, name = "TradeCraftWaypointArrow", skin = addonName,
        strings = { SAMPLE = L["Waypoint"] },
        sampleStrip = { text = L["Test mode: the waypoint arrow shows a sample target."], icon = NS.Icon("info") },
        onSampleClear = function() if NS.IsTestMode() then NS.ToggleTestMode() end end,
        onArrive = function(spec)
            NS.Print(L["You have reached %s."]:format(spec and spec.label or L["the waypoint"]))
        end,
        debug = function(tag, msg) NS.Debug("Waypoint", "%s %s", tag, msg) end,
    })
    return arrow
end

--- The library's arrow, or nil before the first target (and always without the library).
function W:Arrow() return arrow end

-- The one chat line every waypoint set writes, Chat only's included (the library's SetLine, LibKa0s#141,
-- in our localized format): the title, the zone, the spot in map percent and who shows it.
local SET_LINE = L["Waypoint set: %s (%s, %.1f, %.1f), shown by %s."]
local function saySet(spec, provider)
    local title, label = spec.label or L["this source"], W.ProviderLabel(provider)
    local zone = Compat.MapName(spec.mapID) or L["Map %d"]:format(spec.mapID)
    local line = P and P.SetLine({ mapID = spec.mapID, x = spec.x, y = spec.y, title = title, zone = zone },
        label, SET_LINE)
    NS.Debug("Waypoint", "set: %s on map %s, shown by %s", title, spec.mapID, label)
    NS.Print(line or SET_LINE:format(title, zone, spec.x * 100, spec.y * 100, label))
    return true
end

-- Our arrow on `spec`: the far notice when it is on another continent, then the set line.
local function toArrow(spec)
    local ok = (arrow or build()):SetTarget(spec) == true
    if not ok then return false end
    if spec.far then
        NS.Print(L["%s is not on this continent: the arrow shows no distance."]:format(spec.label or L["this source"]))
    end
    return saySet(spec, "arrow")
end

--- Set a waypoint on `src`'s nearest spot through the resolved provider (W.Provider): TomTom's
--- AddWaypoint, our arrow, or one chat line naming it. Refused while stood down; says in one chat line
--- why when there is no spot. TomTom raising falls back to our arrow (else the chat line). Answers
--- whether a waypoint was set (or, Chat only, named).
--- @param src table
--- @return boolean
function W:To(src)
    if NS.IsStoodDown() then return false end
    local spec = self:Pick(src)
    if not spec then
        local known = type(src) == "table"
        NS.Debug("Waypoint", "no position for %s %s", known and src.kind, known and (src.id or src.name))
        NS.Print(L["No map position is recorded for %s."]:format(type(src) == "table" and src.name or L["this source"]))
        return false
    end
    local provider = W.Provider()
    if provider == "tomtom" then
        if P.AddTomTomWaypoint({ mapID = spec.mapID, x = spec.x, y = spec.y, title = spec.label }, "TradeCraft") then
            self:Clear()   -- one waypoint shown: our arrow lets go of an older target
            return saySet(spec, "tomtom")
        end
        NS.Debug("Waypoint", "TomTom refused %s; falling back", spec.label)
        provider = WA and "arrow" or "chat"
    end
    if provider == "arrow" then return toArrow(spec) end
    return saySet(spec, "chat")
end

--- Forget the target (the arrow hides).
function W:Clear()
    if arrow then arrow:Clear() end
end

--- Test mode: the library's sample on the arrow, under the arrow's own test strip. Builds the arrow if
--- need be; nothing unless the resolved provider is our arrow (TomTom or Chat only draw none, and the
--- library absent resolves elsewhere). Answers whether the sample shows.
--- @return boolean
function W:ShowSample()
    if not WA or W.Provider() ~= "arrow" then return false end
    return (arrow or build()):ShowSample() == true
end

--- Test mode ended: the sample and its strip go (the library hides the strip first), and a real target
--- is pointed at again.
function W:HideSample()
    if arrow then arrow:HideSample() end
end

--- The arrow's sample strip (WaypointArrow 4's SampleStrip), or nil before the first sample.
function W:Strip() return arrow and arrow.SampleStrip and arrow:SampleStrip() or nil end

--- Apply the `waypoint.provider` row: a provider other than our arrow clears any arrow already up.
--- Runs from the row's onChange and from every profile switch, copy and reset (core/TradeCraft.lua
--- reloadProfile).
function W:ApplySettings()
    if W.Provider() ~= "arrow" then self:Clear() end
end

-- The stand-down suspends the arrow (the target is forgotten); the stand-up resumes it.
NS.STAND_DOWN = NS.STAND_DOWN or {}
NS.STAND_DOWN[#NS.STAND_DOWN + 1] = function()
    if arrow then arrow:Suspend() end   -- Suspend hides the sample's strip too
end
NS.STAND_UP = NS.STAND_UP or {}
NS.STAND_UP[#NS.STAND_UP + 1] = function() if arrow then arrow:Resume() end end
