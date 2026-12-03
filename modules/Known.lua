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

NS.Known = NS.Known or {}
local Known = NS.Known

local version = 0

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

--- Record the open profession's learned recipes. Skips a list that is not ready, a linked or guild
--- view, and a profession whose parent line cannot be read.
function Known:Refresh()
    local s = store()
    if not s or not NS.Compat.TradeSkillReady() or NS.Compat.TradeSkillForeign() then return end
    local parent = NS.Compat.OpenProfessionParent()
    if not parent then return end
    local set = learnedSet()
    if s[parent] and sameSet(s[parent], set) then return end
    s[parent] = set
    Known:Touch()
    NS.Debug("Known", "profession %d: learned set replaced", parent)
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

NS.FEATURE_EVENTS = NS.FEATURE_EVENTS or {}
NS.FEATURE_EVENTS[#NS.FEATURE_EVENTS + 1] = { "TRADE_SKILL_LIST_UPDATE", "OnKnownRefresh" }
NS.FEATURE_EVENTS[#NS.FEATURE_EVENTS + 1] = { "TRADE_SKILL_DATA_SOURCE_CHANGED", "OnKnownRefresh" }

function NS.addon:OnKnownRefresh(event)
    NS.Probe.Seen(event)
    Known:Refresh()
end
