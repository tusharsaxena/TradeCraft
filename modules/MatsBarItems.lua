local _, NS = ...
-- modules/MatsBarItems.lua — NS.MatsBarItems, the mats bar's item resolver (the window redo's R6,
-- spec 9): which items the bar shows and under which category. The bar's model (modules/MatsBar.lua)
-- and its layouts read only CategoryOf and Visible; the slot menu (modules/MatsBarSlot.lua) and the
-- Items tab (settings/PageMatsBarItems.lua) write through the setters here, each through the one write
-- seam (NS.SetByPath).
--
-- THE LISTS (profile.bar):
--   mode     "held": every mat held, less Never show (the default); "always": only Always show
--   always   itemID = true, Always show: on the bar at count 0, grayed, when none is held
--   hidden   itemID = true, Never show (v0.2.0's hidden list): it wins over everything
--   catOf    itemID = category key, an override: a built-in key or one of the player's own
--   custom   { { key, name } }, the player's own categories, keyed "c1", "c2", ... in creation order
-- The two lists are kept apart: adding an item to one takes it off the other.
--
-- THE CATEGORY of an item (CategoryOf): its override while that names a category that exists, else
-- NS.Classify's natural one (the seed, then the trade-goods subclass), else "Other" for an item that is
-- not a mat but is on Always show or carries an override (the player asked for it), else nil (not a
-- bar item). Removing a custom category drops every override that names it and its place in
-- bar.order, so its items return to their natural category and the order list stays valid.
--
-- Nothing here is protected: every write is profile data, so the slot menu writes in combat too.
-- An item the game does not know (GetItemInfoInstant answers nothing) is refused for Always show
-- and an override, so a mistyped id never leaves a blank slot on the bar.

NS.MatsBarItems = NS.MatsBarItems or {}
local MI = NS.MatsBarItems
local L, C = NS.L, NS.Constants
local BAR = C.MATS_BAR

local BUILT_IN = {}
for _, key in ipairs(C.CATEGORIES) do BUILT_IN[key] = true end

local function list(path)
    local v = NS.GetSetting(path)
    return type(v) == "table" and v or {}
end

-- Whether the game knows `itemID` (GetItemInfoInstant, which needs no item cache).
local function known(itemID) return NS.Compat.ItemClass(itemID) ~= nil end

local function copy(t)
    local out = {}
    for k, v in pairs(t) do out[k] = v end
    return out
end

-- ── the categories ──────────────────────────────────────────────────────────────────────────

--- How many letters `s` holds (UTF-8 characters, as the name box's SetMaxLetters counts), not bytes.
--- @param s string
--- @return number
function MI.Letters(s)
    if type(s) ~= "string" then return 0 end
    return select(2, s:gsub("[^\128-\191]", ""))
end

--- Whether `key` has the shape of a custom category's key ("c" and a number).
--- @return boolean
function MI.IsCustomKey(key) return type(key) == "string" and key:match("^c%d+$") ~= nil end

--- The player's own categories, in creation order: { { key, name } } (bar.custom as stored).
--- @return table
function MI.Custom() return list("bar.custom") end

local function customEntry(key)
    for _, e in ipairs(MI.Custom()) do
        if type(e) == "table" and e.key == key then return e end
    end
end

--- Whether `key` names a category the bar has: a built-in one or one of the player's own.
--- @return boolean
function MI.IsCategory(key)
    return BUILT_IN[key] == true or (MI.IsCustomKey(key) and customEntry(key) ~= nil)
end

--- A category's name: a custom category's own, else the built-in key's locale string.
--- @param key string
--- @return string
function MI.Label(key)
    if BUILT_IN[key] then return L[key] end
    local e = customEntry(key)
    return e and e.name or tostring(key)
end

-- ── the resolver ────────────────────────────────────────────────────────────────────────────

--- Whether `itemID` is on Always show.
function MI.IsAlways(itemID) return list("bar.always")[itemID] == true end

--- Whether `itemID` is on Never show.
function MI.IsNever(itemID) return list("bar.hidden")[itemID] == true end

--- An item's natural category: NS.Classify's, or nil for an item that is not a mat.
--- @return string|nil
function MI.NaturalOf(itemID) return NS.Classify:MatCategory(itemID) end

--- The category the bar files `itemID` under (see the header), or nil when it is not a bar item.
--- @param itemID number
--- @return string|nil
function MI.CategoryOf(itemID)
    local override = list("bar.catOf")[itemID]
    if override ~= nil and MI.IsCategory(override) then return override end
    local natural = MI.NaturalOf(itemID)
    if natural then return natural end
    if override ~= nil or MI.IsAlways(itemID) then return "Other" end
    return nil
end

--- Whether the bar shows `itemID` with `held` of it in the bags, and whether grayed (an Always show
--- item none of is held). Never show hides it in either mode; under mode "always" only Always show
--- items show; under "held" every bar item held, and Always show items held or not.
--- @param itemID number
--- @param held number
--- @return boolean shown, boolean grayed
function MI.Visible(itemID, held)
    if type(itemID) ~= "number" or MI.IsNever(itemID) then return false, false end
    local n = tonumber(held) or 0
    if MI.IsAlways(itemID) then return true, n <= 0 end
    if NS.GetSetting("bar.mode") == "always" or n <= 0 then return false, false end
    return MI.CategoryOf(itemID) ~= nil, false
end

--- The ids the bar's model considers besides the bags: Always show's.
--- @return table itemID = true
function MI.AlwaysIds() return list("bar.always") end

--- The one-line hint an empty bar shows under "only my Always show list" while that list is empty
--- (Review Focus 3), else nil.
--- @return string|nil
function MI.Hint()
    if NS.GetSetting("bar.mode") ~= "always" or next(MI.AlwaysIds()) ~= nil then return nil end
    return L["Always show is empty. Add mats on the Mats bar settings' Items tab."]
end

-- ── the writes ──────────────────────────────────────────────────────────────────────────────

-- `itemID` added to (on) or taken off the set at `path`; answers whether the write landed (true when
-- there was nothing to change).
local function setIn(path, itemID, on)
    local set = copy(list(path))
    if (set[itemID] == true) == (on == true) then return true end
    set[itemID] = on and true or nil
    return (NS.SetByPath(path, set))
end

--- Put `itemID` on Always show (`on`), taking it off Never show, or off Always show. An item the game
--- does not know is refused. Answers whether it landed.
--- @return boolean
function MI.SetAlways(itemID, on)
    if type(itemID) ~= "number" or (on and not known(itemID)) then return false end
    if on and not setIn("bar.hidden", itemID, false) then return false end
    return setIn("bar.always", itemID, on)
end

--- Put `itemID` on Never show, taking it off Always show. Answers whether it landed.
--- @return boolean
function MI.SetNever(itemID, on)
    if type(itemID) ~= "number" then return false end
    if on and not setIn("bar.always", itemID, false) then return false end
    return setIn("bar.hidden", itemID, on)
end

--- File `itemID` under category `key` (bar.catOf). Its natural category, or nil, clears the override.
--- Refused for a category the bar does not have, or an item the game does not know. Answers whether
--- it landed.
--- @return boolean
function MI.SetCategory(itemID, key)
    if type(itemID) ~= "number" or (key ~= nil and not (MI.IsCategory(key) and known(itemID))) then return false end
    local map = copy(list("bar.catOf"))
    if key == MI.NaturalOf(itemID) then key = nil end
    if map[itemID] == key then return true end
    map[itemID] = key
    return (NS.SetByPath("bar.catOf", map))
end

--- How many overrides file an item under `key`.
--- @return number
function MI.CountIn(key)
    local n = 0
    for _, k in pairs(list("bar.catOf")) do if k == key then n = n + 1 end end
    return n
end

local function trim(s) return type(s) == "string" and s:match("^%s*(.-)%s*$") or "" end

-- Why `name` cannot be a new category's name, or nil when it can.
local function refusal(name)
    if name == "" then return L["Name the category first."] end
    if MI.Letters(name) > BAR.NAME_MAX then return L["A category name is at most %d letters."]:format(BAR.NAME_MAX) end
    if #MI.Custom() >= BAR.CUSTOM_MAX then return L["The bar takes at most %d categories of your own."]:format(BAR.CUSTOM_MAX) end
    local want = name:lower()
    for _, key in ipairs(C.CATEGORIES) do
        if L[key]:lower() == want then return L["There is already a category named %s."]:format(name) end
    end
    for _, e in ipairs(MI.Custom()) do
        if type(e.name) == "string" and e.name:lower() == want then
            return L["There is already a category named %s."]:format(name)
        end
    end
end

-- The next free custom key: one past the highest stored.
local function nextKey()
    local top = 0
    for _, e in ipairs(MI.Custom()) do
        top = math.max(top, tonumber(type(e) == "table" and tostring(e.key):match("^c(%d+)$")) or 0)
    end
    return "c" .. (top + 1)
end

--- Add a category of the player's own named `name` (trimmed). It joins the end of the bar's order.
--- Answers its key, or nil and why it was refused (an empty, too long or taken name, or too many).
--- @return string|nil key, string|nil why
function MI.AddCategory(name)
    name = trim(name)
    local why = refusal(name)
    if why then return nil, why end
    local out = {}
    for i, e in ipairs(MI.Custom()) do out[i] = copy(e) end
    local key = nextKey()
    out[#out + 1] = { key = key, name = name }
    if not NS.SetByPath("bar.custom", out) then return nil, nil end
    return key
end

-- bar.catOf without the overrides that name `key`.
local function dropOverrides(key)
    local map, changed = copy(list("bar.catOf")), false
    for id, k in pairs(map) do
        if k == key then map[id], changed = nil, true end
    end
    return not changed or NS.SetByPath("bar.catOf", map)
end

-- bar.order without `key`.
local function dropFromOrder(key)
    local out, changed = {}, false
    for _, k in ipairs(list("bar.order")) do
        if k == key then changed = true else out[#out + 1] = k end
    end
    return not changed or NS.SetByPath("bar.order", out)
end

--- Remove category `key` of the player's own: its items return to their natural category and it
--- leaves the order. A built-in category, or one not there, is refused. Answers whether it went.
--- @return boolean
function MI.RemoveCategory(key)
    if not (MI.IsCustomKey(key) and customEntry(key)) then return false end
    if not (dropOverrides(key) and dropFromOrder(key)) then return false end
    local out = {}
    for _, e in ipairs(MI.Custom()) do
        if e.key ~= key then out[#out + 1] = copy(e) end
    end
    return (NS.SetByPath("bar.custom", out))
end
