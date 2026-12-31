local _, NS = ...
-- modules/Known.lua — NS.Known, the recipes this character has learned (the plan's M2, the design's
-- §6.2): only a known sub-recipe counts toward a "+N" pip.
--
-- The cache is per character, `db.char.known[parentSkillLineID][spellID] = true`, keyed by the
-- PARENT skill line (WoW Forever gives each profession a parent and a child line). It is refreshed
-- whenever a profession window's list is ready (TRADE_SKILL_LIST_UPDATE, TRADE_SKILL_DATA_SOURCE_CHANGED),
-- and each refresh replaces that profession's set whole, so an unlearned recipe drops out. A linked
-- or guild view is someone else's list: it is never written (Review Focus 4). A refresh that changed
-- the set sends KNOWN_CHANGED with the parent line. Known:Version() bumps on every change, so a memo
-- keyed on it (NS.Craft) re-evaluates.
--
-- DEBOUNCED as the bag count is: TRADE_SKILL_LIST_UPDATE fires after every craft, filter change and
-- search keystroke, so the first trade-skill event arms one 0.2 s timer, later ones inside the window
-- are absorbed, and the timer runs one refresh inside a `known` perf bracket. The refresh also tells
-- NS.RecipeFacts when a profession became readable (the list turned ready since the last refresh, or
-- the data source changed), so a library answer cached while no profession was open gives way to the
-- live schematic even when the learned set is unchanged.

NS.Known = NS.Known or {}
local Known = NS.Known

local bracket = NS.PerfBracket   -- one `key` perf bracket (core/PerfSetup.lua)

Known.DEBOUNCE = 0.2   -- seconds, as NS.Counts

local version = 0
local pending        -- the armed AceTimer handle, nil while no refresh is due
local wasReady = false
local sourceChanged = false

local function store()
    local char = NS.db and NS.db.char
    if type(char) ~= "table" then return nil end
    if type(char.known) ~= "table" then char.known = {} end
    return char.known
end

local function sameSet(a, b)
    for k in pairs(a) do if not b[k] then return false end end
    for k in pairs(b) do if not a[k] then return false end end
    return true
end

-- The open profession's learned recipes as a set.
local function learnedSet()
    local set = {}
    for _, id in ipairs(NS.Compat.AllRecipeIDs()) do
        if type(id) == "number" and NS.Compat.RecipeLearned(id) then set[id] = true end
    end
    return set
end

-- One line when the answer differs from the last (the list updates after every craft and keystroke).
local function skipped(why) NS.DebugChanged("known", "Known", "not recorded: %s", why) end

local function size(set)
    local n = 0
    for _ in pairs(set or {}) do n = n + 1 end
    return n
end

local function noteSet(parent, was, set)
    if not NS.State.debug then return end
    NS.DebugChanged("known", "Known", "profession %s: %s learned (was %s)", parent, size(set), was and size(was) or "none")
end

--- Record the open profession's learned recipes. Skips a list that is not ready, a linked or guild
--- view, and a profession whose parent line cannot be read.
function Known:Refresh()
    local s = store()
    if not s then return end
    if not NS.Compat.TradeSkillReady() then return skipped("the list is not ready") end
    if NS.Compat.TradeSkillForeign() then return skipped("a linked or guild view") end
    local parent = NS.Compat.OpenProfessionParent()
    if not parent then return skipped("the profession cannot be read") end
    local set, was = learnedSet(), s[parent]
    if was and sameSet(was, set) then return end
    s[parent] = set
    Known:Touch()
    noteSet(parent, was, set)
    NS.bus:SendMessage(NS.MSG.KNOWN_CHANGED, parent)
end

--- Whether any of this character's professions has learned `spellID`.
--- @param spellID number
--- @return boolean
function Known:IsKnown(spellID)
    local s = store()
    if not s or type(spellID) ~= "number" then return false end
    for _, set in pairs(s) do
        if type(set) == "table" and set[spellID] then return true end
    end
    return false
end

--- The parent skill lines this character has a cached list for, ascending.
--- @return table
function Known:Professions()
    local out = {}
    for parent, set in pairs(store() or {}) do
        if type(parent) == "number" and type(set) == "table" then out[#out + 1] = parent end
    end
    table.sort(out)
    return out
end

--- The cache's version: bumps whenever a learned set changes.
--- @return integer
function Known:Version()
    return version
end

--- Mark the cache changed (a refresh, or a direct write such as a test's).
function Known:Touch()
    version = version + 1
end

-- One debounced pass: tell RecipeFacts when a profession became readable, then refresh the set.
local function pass()
    local ready = NS.Compat.TradeSkillReady()
    if ready and (sourceChanged or not wasReady) then NS.RecipeFacts:Invalidate() end
    wasReady, sourceChanged = ready, false
    Known:Refresh()
end

-- The timer's callback: one bracketed pass (the key put back on exit and on an error, performance-§3).
local function fire()
    pending = nil
    bracket("known", pass)
end

NS.FEATURE_EVENTS = NS.FEATURE_EVENTS or {}
NS.FEATURE_EVENTS[#NS.FEATURE_EVENTS + 1] = { "TRADE_SKILL_LIST_UPDATE", "OnKnownRefresh" }
NS.FEATURE_EVENTS[#NS.FEATURE_EVENTS + 1] = { "TRADE_SKILL_DATA_SOURCE_CHANGED", "OnKnownRefresh" }

function NS.addon:OnKnownRefresh(event)
    if event == "TRADE_SKILL_DATA_SOURCE_CHANGED" then sourceChanged = true end
    if pending then return end
    pending = NS.addon:ScheduleTimer(fire, Known.DEBOUNCE)
end

-- The stand-down cancels every timer (core/TradeCraft.lua); forget the handle with it.
NS.STAND_DOWN = NS.STAND_DOWN or {}
NS.STAND_DOWN[#NS.STAND_DOWN + 1] = function() pending = nil end
