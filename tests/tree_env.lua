-- tests/tree_env.lua — the Recipe tree suites' shared fixture (tests/test_tree_view.lua and
-- tests/test_recipe_tree.lua): one enabled data-core instance (tests/datacore_env.lua) with a fake
-- Professions window, the ForeverDB fixture, a bus recorder, and the frame fidelity the Recipe tree's
-- two placements need beyond the kit's base frame.
--
-- THE FAKE PROFESSIONS WINDOW: ProfessionsFrame is a kit frame (so its children are recorded) with
-- real edges (940 px wide from x 100, so its right edge is at 1040), `EventUtil.ContinueOnAddOnLoaded`
-- waits for `P.load()`, and the client's `EventRegistry` is the kit's. The kit's `hooksecurefunc` is a
-- no-op, so the mock gets a wrapping one that takes both forms (a table and a method, or a global
-- function's name). Every id is invented (990000+).
--
-- THE FRAME FIDELITY (installed on M.CreateFrame before any source loads, so every frame the addon
-- builds carries it; tests/_kit/ is never edited, this is the suite's own mock):
--   Show / Hide / SetShown fire OnShow / OnHide when the frame's visibility changes, on the frame and
--     on every shown descendant, as the client does; IsVisible walks the parents.
--   SetPoint / ClearAllPoints / GetPoint / GetNumPoints record the anchors.
--   SetScale / GetScale record the scale (1 until set), only under `opts.scale`: the Footer's pixel
--     watch is told by a frame that gains a SetScale of its own (tests/test_tree_chrome.lua).
--   SetMovable / IsMovable record the flag (false until set); StartMoving counts into `__moves`;
--   SetUserPlaced records `__userPlaced`.
--
--   local Env = dofile("tests/tree_env.lua")
--   local c, P = Env.setup(T, opts)   -- opts: recipes, preset, full, inCombat, noLoad
--   P.pf, P.load(), P.tab(w), P.select(recipeID), P.alt / P.shift / P.ctrl
--   c.NS, c.m, c.got[msg], c.done()

local Core = dofile("tests/datacore_env.lua")
local FDBK = dofile("tests/_kit/mock_foreverdb.lua")

local Env = { SELECTED = "ProfessionsRecipeListMixin.Event.OnRecipeSelected" }

local function parentOf(f) return rawget(f, "__parent") end

local function visible(f)
    local seen = 0
    while f and seen < 64 do
        if rawget(f, "__shown") == false then return false end
        f, seen = parentOf(f), seen + 1
    end
    return true
end

-- Fire `name` on `f` and on every descendant whose own shown flag is set.
local function fireTree(f, name)
    f:__fire(name)
    local getChildren = rawget(f, "GetChildren")
    if type(getChildren) ~= "function" then return end
    for _, kid in ipairs({ getChildren(f) }) do
        if rawget(kid, "__shown") ~= false then fireTree(kid, name) end
    end
end

local function decorate(f)
    rawset(f, "Show", function(self)
        local was = visible(self)
        self.__shown = true
        if not was and visible(self) then fireTree(self, "OnShow") end
        return self
    end)
    rawset(f, "Hide", function(self)
        local was = visible(self)
        self.__shown = false
        if was then fireTree(self, "OnHide") end
        return self
    end)
    rawset(f, "SetShown", function(self, v)
        if v then return self:Show() end
        return self:Hide()
    end)
    rawset(f, "IsVisible", function(self) return visible(self) end)
    rawset(f, "__points", {})
    rawset(f, "SetPoint", function(self, ...)
        local pts = rawget(self, "__points")
        pts[#pts + 1] = { ... }
        return self
    end)
    rawset(f, "ClearAllPoints", function(self) rawset(self, "__points", {}) return self end)
    rawset(f, "GetNumPoints", function(self) return #rawget(self, "__points") end)
    rawset(f, "GetPoint", function(self, i)
        local p = rawget(self, "__points")[i or 1]
        if p then return unpack(p) end
        return nil
    end)
    rawset(f, "SetMovable", function(self, v) rawset(self, "__movable", v and true or false) return self end)
    rawset(f, "IsMovable", function(self) return rawget(self, "__movable") == true end)
    rawset(f, "StartMoving", function(self) rawset(self, "__moves", (rawget(self, "__moves") or 0) + 1) return self end)
    rawset(f, "StopMovingOrSizing", function(self) return self end)
    rawset(f, "SetUserPlaced", function(self, v) rawset(self, "__userPlaced", v and true or false) return self end)
    return f
end

--- The same fidelity on one frame built before it was installed (the mock's UIParent, for a case
--- that hides the whole UI).
Env.decorate = decorate

-- The client's LargeSideTabButtonTemplate as far as the side button reads it (round 5): an `Icon`
-- texture with no size, SetFillToInterior, and the CheckButton's checked state. `opts.noSideTemplate`
-- makes the template unknown, and CreateFrame then raises, as the client's does.
local function sideTab(f)
    rawset(f, "Icon", f:CreateTexture(nil, "ARTWORK"))
    rawset(f, "SetFillToInterior", function(self, v) rawset(self, "__fill", v) return self end)
    rawset(f, "SetChecked", function(self, v) rawset(self, "__checked", v and true or false) return self end)
    rawset(f, "GetChecked", function(self) return rawget(self, "__checked") == true end)
    return f
end

--- Install the frame fidelity on `m` (before any source loads).
function Env.frames(m, opts)
    local create = m.CreateFrame
    if opts and opts.scale then
        local plain = create
        create = function(...)
            local f = plain(...)
            rawset(f, "SetScale", function(self, s) rawset(self, "__scale", s) return self end)
            rawset(f, "GetScale", function(self) return rawget(self, "__scale") or 1 end)
            return f
        end
    end
    m.CreateFrame = function(frameType, name, parent, template, ...)
        if template == "LargeSideTabButtonTemplate" then
            if opts and opts.noSideTemplate then error("unknown template LargeSideTabButtonTemplate") end
            return sideTab(decorate(create(frameType, name, parent, template, ...)))
        end
        return decorate(create(frameType, name, parent, template, ...))
    end
end

local function professions(m)
    local P = { waiting = {}, keys = {} }
    local pf = m.CreateFrame("Frame", "ProfessionsFrame", m.UIParent)
    rawset(pf, "GetLeft", function() return 100 end)
    rawset(pf, "GetRight", function() return 1040 end)
    rawset(pf, "GetTop", function() return 700 end)
    rawset(pf, "GetBottom", function() return 100 end)
    pf:Hide()
    m.ProfessionsFrame = pf
    m.EventUtil = {
        ContinueOnAddOnLoaded = function(name, fn)
            if P.loaded then return fn() end
            P.waiting[#P.waiting + 1] = { name = name, fn = fn }
        end,
    }
    m.hooksecurefunc = function(a, b, c)
        local t, name, fn = a, b, c
        if type(a) == "string" then t, name, fn = m, a, b end
        local orig = t[name]
        t[name] = function(...)
            local r = orig and orig(...)
            fn(...)
            return r
        end
    end
    m.HandleModifiedItemClick = function() return false end
    P.alt, P.shift, P.ctrl = false, false, false
    m.IsAltKeyDown = function() return P.alt end
    m.IsShiftKeyDown = function() return P.shift end
    m.IsControlKeyDown = function() return P.ctrl end
    function P.load()
        P.loaded = true
        local waiting = P.waiting
        P.waiting = {}
        for _, w in ipairs(waiting) do
            if w.name == "Blizzard_Professions" then w.fn() end
        end
    end
    -- Another addon's side tab on the window's right edge (ForeverCore / WhatsTraining), `w` wide;
    -- with `y` (px down from the window's top, 700) and `h`, a square-ish tab in the side-tab column
    -- (round 4's side button finds its slot among them), on `parent` (the window by default).
    function P.tab(w, y, h, parent)
        local tab = m.CreateFrame("Button", nil, parent or pf)
        rawset(tab, "GetLeft", function() return 1040 end)
        rawset(tab, "GetRight", function() return 1040 + w end)
        if y then
            rawset(tab, "GetTop", function() return 700 - y end)
            rawset(tab, "GetBottom", function() return 700 - y - (h or w) end)
        end
        return tab
    end
    -- The player selects a recipe in the list: the registry calls back (owner, recipeInfo, list).
    function P.select(recipeID)
        m.EventRegistry:TriggerEvent(Env.SELECTED, { recipeID = recipeID }, {})
    end
    P.pf = pf
    return P
end

--- A fresh instance with the fake Professions window (loaded unless `opts.noLoad`).
function Env.setup(T, opts)
    opts = opts or {}
    local P
    local I, F = Core.IDS, FDBK.IDS
    local names = {}
    for k, v in pairs(I) do names[v] = "Fixture " .. k end
    for k, v in pairs(F) do names[v] = names[v] or ("Fixture " .. k) end
    local c = Core.new(T, { recipes = opts.recipes, inCombat = opts.inCombat, mock = function(m)
        Env.frames(m, opts)
        m.C_Item = m.C_Item or {}
        m.C_Item.GetItemNameByID = function(id) return names[id] end
        m.C_Item.RequestLoadItemDataByID = function() end
        P = professions(m)
    end })
    c.fdb = FDBK.install(c.m, { preset = opts.preset or "present", client = "forever", full = opts.full })
    c.NS.MAT_CATEGORIES[I.herb] = "Herb"
    c.P = P
    c.got = {}
    local target = c.NS.NewBusTarget()
    for _, msg in ipairs({ "RECIPE_SELECTED", "TRACK_ADD", "SHOP_ADD", "FDB_LOADED" }) do
        target:RegisterMessage(c.NS.MSG[msg], function(_, ...)
            c.got[msg] = c.got[msg] or {}
            table.insert(c.got[msg], { ... })
        end)
    end
    function c.done()
        c.fdb.restore()
        c.fake.restore()
    end
    if not opts.noLoad then P.load() end
    return c, P
end

--- The view's row for `itemID`.
function Env.rowFor(view, itemID)
    for _, row in ipairs(view:Rows()) do
        if row.node and row.node.itemID == itemID then return row end
    end
    return nil
end

function Env.texts(lines) return table.concat(lines, "\n") end

--- The object's own keys, the kit's `__` recorder fields left out.
function Env.keys(f)
    local out = {}
    for k in pairs(f) do
        if not (type(k) == "string" and k:sub(1, 2) == "__") then out[#out + 1] = tostring(k) end
    end
    table.sort(out)
    return table.concat(out, ",")
end

return Env
