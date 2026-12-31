-- tests/recipelist_env.lua — the recipe-list suites' shared fixture (tests/test_recipe_list.lua, the
-- pips, the name, the profit, the chip and the Have mats filter; tests/test_recipe_list_tip.lua, the
-- row's tooltip): a fake Professions window over the data core's fixture, and the stubs the cases share.
--
-- The Professions window is a fake built here: the kit has no ScrollBox, so `professions(m)` seeds
-- `ProfessionsFrame.CraftingPage.RecipeList` (a ScrollBox with ForEachFrame, a FilterDropdown),
-- `ScrollUtil.AddInitializedFrameCallback` (records the callback), `EventUtil.ContinueOnAddOnLoaded`
-- (holds the callback until the case "loads" Blizzard_Professions) and the trade-skill reads. A row
-- is the shape the client hands an initializer: a frame with a `Label`, and a tree node whose
-- GetData() answers `{ recipeInfo = { recipeID } }`, or `{ categoryInfo }` for a header. The
-- initializer is called as Retail's live ScrollUtil wrapper calls it, (owner, frame, elementData)
-- (wow-ui-source@7e99107 Blizzard_SharedXML/Shared/Scroll/ScrollUtil.lua:26-28); `P.legacy` calls it
-- the older way, (frame, elementData). `opts.noList` starts with no RecipeList built yet,
-- `opts.noLoad` with Blizzard_Professions not loaded (the case calls `P.load()`).
--
-- The pointer (TC-37): every row answers IsMouseOver from `P.pointer` (the row under it, nil for
-- none), and `P.tick()` runs one tick of the row tooltip's hover poll, the OnUpdate on whichever of
-- our frames on the list carries it (none while the poll is stopped). `E.hover(c, row, "OnEnter")`
-- moves the pointer off and back onto `row`, a tick each, so every call is a fresh enter;
-- `E.hover(c, row, "OnLeave")` moves it off.
--
--   local E = dofile("tests/recipelist_env.lua")
--   local c, P = E.setup()   -- E.pip, E.dimmed, E.keys, E.difficulty, E.BANDS, E.prices, E.holdings
local T = _G.TC_TEST
local Core = dofile("tests/datacore_env.lua")
local E = {}

-- The kit's frames answer GetPoint with the frame itself; record the anchors, so a case can read
-- where the pip and the chip were put.
local function recordPoints(m)
    local create = m.CreateFrame
    m.CreateFrame = function(...)
        local f = create(...)
        local pts = {}
        rawset(f, "SetPoint", function(_, ...) pts[#pts + 1] = { ... } end)
        rawset(f, "ClearAllPoints", function() pts = {} end)
        rawset(f, "GetPoint", function(_, i) return unpack(pts[i or 1] or {}) end)
        return f
    end
end

local function professions(m, opts)
    recordPoints(m)
    local P = { inits = {}, waiting = {}, rows = {}, ids = {}, linked = false, ready = true, unlearned = {},
                ours = {} }
    local list = m.CreateFrame("Frame")
    local box = m.CreateFrame("Frame", nil, list)
    list.ScrollBox = box
    list.FilterDropdown = m.CreateFrame("Frame", nil, list)
    -- every frame made on the list from here on is the addon's: the chip, the poll's watcher
    local create = m.CreateFrame
    m.CreateFrame = function(kind, name, parent, ...)
        local f = create(kind, name, parent, ...)
        if parent == list then P.ours[#P.ours + 1] = f end
        return f
    end
    function box.ForEachFrame(_, fn)
        for _, r in ipairs(P.rows) do
            if fn(r.frame, r.data) then return end
        end
    end
    m.ProfessionsFrame = { CraftingPage = { RecipeList = not opts.noList and list or nil } }
    function P.build() m.ProfessionsFrame.CraftingPage.RecipeList = list end
    m.ScrollUtil = {
        AddInitializedFrameCallback = function(sb, cb, owner)
            P.inits[#P.inits + 1] = { box = sb, cb = cb, owner = owner }
        end,
    }
    m.EventUtil = {
        -- as EventUtil does: at once when loaded, else once on the load
        ContinueOnAddOnLoaded = function(name, fn)
            if P.loaded then return fn() end
            P.waiting[#P.waiting + 1] = { name = name, fn = fn }
        end,
    }
    m.C_TradeSkillUI = {
        IsTradeSkillReady  = function() return P.ready end,
        IsTradeSkillLinked = function() return P.linked end,
        IsTradeSkillGuild  = function() return false end,
        GetChildProfessionInfo = function() return { parentProfessionID = 164 } end,
        GetAllRecipeIDs    = function() return P.ids end,
        GetRecipeInfo      = function(id) return { recipeID = id, learned = not P.unlearned[id] } end,
    }
    P.list, P.box = list, box
    function P.load()
        P.loaded = true
        local waiting = P.waiting
        P.waiting = {}
        for _, w in ipairs(waiting) do
            if w.name == "Blizzard_Professions" then w.fn() end
        end
    end
    -- A row as the ScrollBox acquires it (not yet laid out), and the layout: every initializer
    -- handed the frame and its node.
    function P.make(recipeID)
        local frame = m.CreateFrame("Button", nil, box)
        rawset(frame, "IsMouseOver", function(self) return P.pointer == self end)
        frame.Label = frame:CreateFontString(nil, "OVERLAY")
        local payload = recipeID and { recipeInfo = { recipeID = recipeID } } or { categoryInfo = { name = "Axes" } }
        local data = { GetData = function() return payload end }
        P.rows[#P.rows + 1] = { frame = frame, data = data }
        return frame, data
    end
    function P.init(frame, data)
        for _, h in ipairs(P.inits) do
            if P.legacy then h.cb(frame, data) else h.cb(h.owner, frame, data) end
        end
        return frame
    end
    function P.row(recipeID) return P.init(P.make(recipeID)) end
    -- One tick of the hover poll (`P.elapsed` seconds since the last); false when nothing of ours polls.
    function P.tick()
        for _, f in ipairs(P.ours) do
            local fn = f:GetScript("OnUpdate")
            if fn then
                fn(f, P.elapsed or 1)   -- a second by default: past any throttle
                return true
            end
        end
        return false
    end
    return P
end

local function setup(opts)
    opts = opts or {}
    local P
    local c = Core.new(T, { mock = function(m) P = professions(m, opts) end, recipes = opts.recipes })
    c.P = P
    if not opts.noLoad then P.load() end
    return c, P
end

-- The pointer onto `row` ("OnEnter": off, a tick, on, a tick, so each call enters afresh) or off it.
local function hover(c, row, script)
    local P = c.P
    P.pointer = nil
    P.tick()
    if script == "OnEnter" then
        P.pointer = row
        P.tick()
    end
end

local function pip(c, row)
    local d = c.NS.RecipeList.Deco(row)
    return d and d.holder:IsShown() and d.pip:IsShown() and d.text:GetText() or nil
end

local function dimmed(c, row)
    local d = c.NS.RecipeList.Deco(row)
    return d ~= nil and d.holder:IsShown() and d.dim:IsShown()
end

-- The row's own keys, the kit's `__` recorder fields left out.
local function keys(f)
    local out = {}
    for k in pairs(f) do
        if not (type(k) == "string" and k:sub(1, 2) == "__") then out[#out + 1] = tostring(k) end
    end
    table.sort(out)
    return table.concat(out, ",")
end

-- Round 5b: the thresholds and skill every row reads, stubbed; `restore` puts the client's back.
local function difficulty(c, th, skill)
    local Compat = c.NS.Compat
    local realTh, realSkill = Compat.RecipeSkillThresholds, Compat.ProfessionSkill
    local cur = { th = th, skill = skill }
    Compat.RecipeSkillThresholds = function() return cur.th end
    Compat.ProfessionSkill = function() return cur.skill end
    function cur.restore() Compat.RecipeSkillThresholds, Compat.ProfessionSkill = realTh, realSkill end
    return cur
end

local BANDS = { orange = 1, yellow = 210, green = 240, gray = 270 }

-- Round 5b: prices every reagent at 10c a unit, the made item `sell` at a vendor and `auction` there.
-- A swap is a price change the game would signal: both it and the restore drop RC.Profit's memo.
local function prices(c, sell, auction)
    local P = c.NS.Prices
    local real = { P.Unit, P.Sell, P.Auction, c.NS.Compat.ItemSellPrice }
    P.Unit = function() return 10, "vendor" end
    P.Sell = function() return sell end
    P.Auction = function() return auction end
    c.NS.Compat.ItemSellPrice = function() return sell or 0 end
    c.NS.RecipeCard.ForgetProfits()
    return function()
        P.Unit, P.Sell, P.Auction, c.NS.Compat.ItemSellPrice = real[1], real[2], real[3], real[4]
        c.NS.RecipeCard.ForgetProfits()
    end
end

-- TradeCraft #1, #3: Loot History's API over `byItem` ({ [itemID] = { [holder] = { [container] = n } } }),
-- "Me" the current character.
local function holdings(c, byItem)
    c.m.LootHistory = { API = { v1 = {
        IsAvailable = function() return true end,
        HolderInfo = function(h) return { name = h, isCurrent = h == "Me" } end,
        ItemCount = function(id) return 0, byItem[id] or {} end,
    } } }
    return function() c.m.LootHistory = nil end
end

E.setup, E.pip, E.dimmed, E.keys, E.hover = setup, pip, dimmed, keys, hover
E.difficulty, E.BANDS, E.prices, E.holdings = difficulty, BANDS, prices, holdings

return E
