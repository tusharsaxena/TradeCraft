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
-- it). The sample carries its own test strip on the arrow's frame (the descriptor's `sampleStrip`,
-- WaypointArrow 4, LibKa0s v1.130.0: `dock = "hud"`, hidden by HideSample, Suspend and a take-down),
-- so the host draws none (anti-pattern #97, never two). The sample's Clear waypoint ends test mode
-- (`onSampleClear`); W:HideSample takes both down. The sample shows only while the resolved provider is
-- the arrow; under TomTom or Chat only no arrow is built.
--
-- THE PROVIDER (owner feedback round 8, R8-TC3; the row `waypoint.provider`, Recipe tree > Sources,
-- which replaced the M8 switch `waypoint.arrow`, schema 5): "tomtom" (the default) hands the spot to
-- TomTom's AddWaypoint (NS.Compat.AddTomTomWaypoint) while TomTom is loaded, else draws our arrow;
-- "arrow" draws our arrow, else TomTom's when loaded, else a chat line; "chat" builds no arrow and says
-- in one chat line where the spot is (its map's name and its position in map percent). W.Resolve is
-- the pure choice (ItemSearch's modules/ItemSearchWaypoint.lua shape). A TomTom call that raises falls
-- back to the arrow. Every waypoint set says so in one chat line, "Waypoint set: <title> (<zone>, x,
-- y), shown by <provider>." (ItemSearch's wording); TomTom's skips the far-continent notice.
--
-- WITHOUT THE LIBRARY the stub keeps the same surface: Pick still answers, To hands the spot to TomTom
-- or names it in one chat line, and nothing raises (the tree's source click calls To unguarded).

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

-- The providers the `waypoint.provider` row offers; anything else reads as the default.
local PROVIDERS = { tomtom = true, arrow = true, chat = true }
W.DEFAULT_PROVIDER = "tomtom"

--- Who shows the next waypoint for `choice` ("tomtom" | "arrow" | "chat"), given whether TomTom is
--- loaded and whether our arrow (the library) is here: "tomtom", "arrow" or "chat". "tomtom" without
--- TomTom draws the arrow; "arrow" without the library goes to TomTom when it is loaded; with neither,
--- chat. An unknown choice reads as the default.
--- @param choice string|nil
--- @param tomtom boolean
--- @param arrowAvailable boolean
--- @return string
function W.Resolve(choice, tomtom, arrowAvailable)
    if not PROVIDERS[choice] then choice = W.DEFAULT_PROVIDER end
    if choice == "chat" then return "chat" end
    if choice == "tomtom" and tomtom then return "tomtom" end
    if arrowAvailable then return "arrow" end
    if tomtom then return "tomtom" end
    return "chat"
end

--- The stored choice, the default for anything the row does not offer.
--- @return string
function W.Choice()
    local v = NS.GetSetting("waypoint.provider")
    return PROVIDERS[v] and v or W.DEFAULT_PROVIDER
end

--- Who shows the next waypoint now: W.Resolve over the row, TomTom's presence and the library's.
--- @return string
function W.Provider()
    return W.Resolve(W.Choice(), Compat.TomTom(), WA ~= nil)
end

--- A provider's name as the chat line and the settings name it.
--- @param provider string
--- @return string
function W.ProviderLabel(provider)
    if provider == "tomtom" then return L["TomTom"] end
    if provider == "arrow" then return L["TradeCraft's arrow"] end
    return L["Chat only"]
end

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
        sampleStrip = { text = L["Test mode: the waypoint arrow shows a sample target."], icon = NS.Icon("info") },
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

-- The one chat line Chat only writes: "<label>: <map> (x, y)", x and y in map percent.
local function sayWhere(spec)
    local map = Compat.MapName(spec.mapID) or L["Map %d"]:format(spec.mapID)
    NS.Print(L["%s: %s (%.1f, %.1f)"]:format(spec.label or L["this source"], map, spec.x * 100, spec.y * 100))
    return true
end

-- The one chat line every waypoint set writes (ItemSearch's wording): the title, the zone, the spot in
-- map percent and who shows it.
local function saySet(spec, provider)
    local zone = Compat.MapName(spec.mapID) or L["Map %d"]:format(spec.mapID)
    NS.Print(L["Waypoint set: %s (%s, %.1f, %.1f), shown by %s."]:format(spec.label or L["this source"], zone,
        spec.x * 100, spec.y * 100, W.ProviderLabel(provider)))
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
        NS.Print(L["No map position is recorded for %s."]:format(type(src) == "table" and src.name or L["this source"]))
        return false
    end
    local provider = W.Provider()
    if provider == "tomtom" then
        if Compat.AddTomTomWaypoint(spec.mapID, spec.x, spec.y, spec.label) then
            self:Clear()   -- one waypoint shown: our arrow lets go of an older target
            return saySet(spec, "tomtom")
        end
        NS.Debug("Waypoint", "TomTom refused %s; falling back", tostring(spec.label))
        provider = WA and "arrow" or "chat"
    end
    if provider == "arrow" then return toArrow(spec) end
    return sayWhere(spec)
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
