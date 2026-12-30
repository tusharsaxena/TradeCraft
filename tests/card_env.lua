-- tests/card_env.lua — the recipe card suites' shared fixture (tests/test_recipe_card.lua, the card
-- model and its late data; tests/test_recipe_card_layout.lua, the window redo's R2 layout): the
-- invented recipes, the setup over tests/tree_env.lua, the skill and price stubs and the readers of
-- the card's entries and painted lines. Every id is invented (990000+).
--
--   local K = dofile("tests/card_env.lua")
--   local c, P = K.setup(opts)   -- K.PRICED, K.stubSkill(NS, t, skill), K.entries(NS), ...
-- The invented recipes are learned (`opts.unlearned` leaves them out), so their cards carry no Taught by
-- section: tests/test_recipe_card_taught.lua holds that.
local T = _G.TC_TEST
local Core = dofile("tests/datacore_env.lua")
local Env = dofile("tests/tree_env.lua")
local MR = dofile("tests/_kit/mock_recipes.lua")
local FDBK = dofile("tests/_kit/mock_foreverdb.lua")
local I, F = Core.IDS, FDBK.IDS
local rowFor, texts = Env.rowFor, Env.texts

-- Two invented recipes beside the kit's: a priced one (two ore at 12c, one vial at 50c, makes two)
-- and the same with one unpriced herb; a Tailoring one; one with no thresholds; one whose record
-- carries a green; one taking a gathered, a vendor and a crafted reagent.
local PRICED, PARTIAL, TAILOR, BARE, GREEN, MIXED = 990950, 990951, 990952, 990953, 990954, 990955
local DEGEN, INVERT = 990956, 990957   -- yellow = gray = 0, and min past yellow (shapes the real data has)
local MADE = 990960

local function recipes()
    local r = MR.fixture()
    r[PRICED] = { skillLine = 186, min = 1, yellow = 100, gray = 150, made = MADE, madeMin = 2, madeMax = 2,
        name = "Fixture Priced", reagents = { [I.ore] = 2, [I.vial] = 1 } }
    r[PARTIAL] = { skillLine = 186, min = 1, yellow = 100, gray = 150, made = MADE, madeMin = 2, madeMax = 2,
        name = "Fixture Partial", reagents = { [I.ore] = 2, [I.vial] = 1, [I.herb] = 1 } }
    r[TAILOR] = { skillLine = 197, min = 1, yellow = 50, gray = 90, made = MADE, madeMin = 1, madeMax = 1,
        name = "Fixture Cloth", reagents = { [I.herb] = 1 } }
    r[BARE] = { skillLine = 164, name = "Fixture Bare", made = MADE, madeMin = 1, madeMax = 1,
        reagents = { [I.herb] = 1 } }
    r[GREEN] = { skillLine = 164, min = 1, yellow = 45, gray = 75, green = 70, name = "Fixture Green",
        made = MADE, madeMin = 1, madeMax = 1, reagents = { [I.herb] = 1 } }
    r[MIXED] = { skillLine = 164, min = 1, yellow = 45, gray = 75, name = "Fixture Mixed", made = MADE,
        madeMin = 1, madeMax = 1, reagents = { [F.leather] = 1, [F.blade] = 1, [I.bar] = 1 } }
    r[DEGEN] = { skillLine = 164, min = 1, yellow = 0, gray = 0, name = "Fixture Degenerate", made = MADE,
        madeMin = 1, madeMax = 1, reagents = { [I.herb] = 1 } }
    r[INVERT] = { skillLine = 164, min = 75, yellow = 40, gray = 55, name = "Fixture Inverted", made = MADE,
        madeMin = 1, madeMax = 1, reagents = { [I.herb] = 1 } }
    return r
end

local function setup(opts)
    opts = opts or {}
    opts.recipes = opts.recipes or recipes()
    local c, P = Env.setup(T, opts)
    -- ForeverDB loaded up front, as the scheduler's idle load leaves it (the tree's first open only
    -- asks for it since PL-R-TradeCraft SCHED); `opts.noFdb` leaves it unloaded.
    if not opts.noFdb then c.NS.ForeverDB.Available() end
    if not opts.unlearned then c.learn(PRICED, PARTIAL, TAILOR, BARE, GREEN, MIXED, DEGEN, INVERT) end
    c.m.C_TradeSkillUI = c.m.C_TradeSkillUI or {}
    local name = c.m.C_Item.GetItemNameByID
    c.m.C_Item.GetItemNameByID = function(id)
        if id == MADE then return "Fixture made" end
        return name(id)
    end
    return c, P
end

-- The thresholds and the skill a case wants, and a price for each reagent (nil: unpriced).
local function stubSkill(NS, t, skill)
    NS.Compat.RecipeSkillThresholds = function() return t end
    NS.Compat.ProfessionSkill = function() return skill end
end

local function stubPrices(NS, units, sell, auction)
    NS.Prices.Unit = function(id)
        local u = units[id]
        if not u then return nil end
        return u[1], u[2]
    end
    NS.Prices.Sell = function() return sell end
    NS.Prices.Auction = function() return auction end
    NS.Compat.ItemSellPrice = function() return sell or 0 end
    NS.RecipeCard.ForgetProfits()   -- a swap is a price change the game would signal
end

local UNITS = { [I.ore] = { 12, "vendor" }, [I.vial] = { 50, "auction" } }
local T100 = { orange = 1, yellow = 100, green = 125, gray = 150, source = "recipes" }

local function lines(NS) return texts(NS.TreeCard.Lines(NS.RecipeTree.View())) end
local function has(text, s) return text:find(s, 1, true) ~= nil end
-- A format's fixed part (the text before its first %): enough to find a line it made.
local function stem(fmt) return (fmt:match("^(.-)%%") or fmt) end

local function barShown(NS)
    local bar = NS.TreeCard.Bar(NS.RecipeTree.View())
    return bar ~= nil and bar:IsShown() == true
end

-- The card's entries (the window redo's R2: each line's text, role, font, gap, right and note).
local function entries(NS) return NS.TreeCard.Entries(NS.RecipeTree.View()) end
local function entryOf(es, text)
    for i, e in ipairs(es) do if e.text == text then return e, i end end
    return nil
end
local function headTexts(es)
    local out = {}
    for _, e in ipairs(es) do if e.head then out[#out + 1] = e.text end end
    return out
end
local function hasHead(NS, text)
    for _, h in ipairs(headTexts(entries(NS))) do if h == text then return true end end
    return false
end
-- `text` in `token`'s color as an inline escape (the card's own tint).
local function hexOf(NS, token)
    local r, g, b = NS.SkinColor(token)
    local function x(v) return math.floor(v * 255 + 0.5) end
    return ("|cff%02x%02x%02x"):format(x(r), x(g), x(b))
end


-- A Use text for the made item, so the card has every section.
local function stubUse(m, text)
    m.C_Item.GetItemSpell = function(id) if id == MADE then return "Fixture Spell", 990704 end end
    m.C_Spell = m.C_Spell or {}
    m.C_Spell.GetSpellDescription = function() return text end
end

-- The painted line button showing entry `e`, and the one above it.
local function buttonOf(view, e)
    local prev
    for _, b in ipairs(view:LineButtons()) do
        if b.entry == e then return b, prev end
        prev = b
    end
    return nil
end

local function topOf(b) return select(5, b:GetPoint(1)) end

return {
    rowFor = rowFor,
    texts = texts,
    PRICED = PRICED,
    PARTIAL = PARTIAL,
    TAILOR = TAILOR,
    BARE = BARE,
    GREEN = GREEN,
    MIXED = MIXED,
    DEGEN = DEGEN,
    INVERT = INVERT,
    MADE = MADE,
    recipes = recipes,
    setup = setup,
    stubSkill = stubSkill,
    stubPrices = stubPrices,
    UNITS = UNITS,
    T100 = T100,
    lines = lines,
    has = has,
    stem = stem,
    barShown = barShown,
    entries = entries,
    entryOf = entryOf,
    headTexts = headTexts,
    hasHead = hasHead,
    hexOf = hexOf,
    stubUse = stubUse,
    buttonOf = buttonOf,
    topOf = topOf,
    Core = Core,
    MR = MR,
    FDBK = FDBK,
    I = I,
    F = F,
    Env = Env,
}
