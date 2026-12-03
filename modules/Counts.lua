local _, NS = ...
-- modules/Counts.lua — NS.Counts, how many of an item the bags hold (the plan's M2, the design's §6.2).
--
-- A count is read once per item per BAG GENERATION and cached. The generation bumps once per
-- debounce window: the first BAG_UPDATE_DELAYED arms one 0.2 s timer, every later one inside the
-- window is absorbed, and the timer bumps the generation, clears the cache and sends BAGS_CHANGED
-- with the new generation. A bag-update storm, in combat or out, so costs one recompute per window
-- (Review Focus 3). Everything keyed on a generation (NS.Craft's memo, the pips, the bar) re-reads
-- after the message. Bags only: the bank is not counted (TradeCraft#1 tracks bank and alt counts).
--
-- The bump is one `bags` perf bracket. Nothing here is protected.

NS.Counts = NS.Counts or {}
local Counts = NS.Counts
local Perf, PerfParent = NS.Perf, NS.PerfParent   -- load-time upvalues (performance-§2)

Counts.DEBOUNCE = 0.2   -- seconds: the design's "about 0.2 s"

local generation = 0
local cache = {}
local pending      -- the armed AceTimer handle, nil while no bump is due

--- How many of `itemID` the bags hold now: an integer, 0 for nil, a secret or a missing API.
--- @param itemID number
--- @return integer
function Counts:Have(itemID)
    if type(itemID) ~= "number" then return 0 end
    local n = cache[itemID]
    if n == nil then
        n = NS.Compat.ItemCount(itemID)
        cache[itemID] = n
    end
    return n
end

--- The bag generation: bumps once per debounced BAG_UPDATE_DELAYED, and once per stand-up.
--- @return integer
function Counts:Generation()
    return generation
end

local function bump()
    generation = generation + 1
    cache = {}
    NS.bus:SendMessage(NS.MSG.BAGS_CHANGED, generation)
end

-- The timer's callback: one bracketed bump (the key put back on exit and on an error, performance-§3).
local function fire()
    pending = nil
    local t0 = Perf.on and debugprofilestop()
    if not t0 then return bump() end
    local prev = PerfParent.key
    PerfParent.key = "bags"
    local ok, err = pcall(bump)
    PerfParent.key = prev
    Perf.Note("bags", debugprofilestop() - t0)
    if not ok then error(err, 0) end
end

NS.FEATURE_EVENTS = NS.FEATURE_EVENTS or {}
NS.FEATURE_EVENTS[#NS.FEATURE_EVENTS + 1] = { "BAG_UPDATE_DELAYED", "OnCountsBagUpdate" }

function NS.addon:OnCountsBagUpdate(event)
    NS.Probe.Seen(event)
    if pending then return end
    pending = NS.addon:ScheduleTimer(fire, Counts.DEBOUNCE)
end

-- The stand-down cancels every timer (core/TradeCraft.lua); forget the handle with it. The stand-up
-- starts a fresh generation: the bags may have changed while the addon was down.
NS.STAND_DOWN = NS.STAND_DOWN or {}
NS.STAND_DOWN[#NS.STAND_DOWN + 1] = function() pending = nil end
NS.STAND_UP = NS.STAND_UP or {}
NS.STAND_UP[#NS.STAND_UP + 1] = function()
    generation = generation + 1
    cache = {}
end
