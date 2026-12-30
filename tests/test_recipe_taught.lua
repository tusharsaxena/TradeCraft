-- tests/test_recipe_taught.lua — NS.RecipeTaught (modules/RecipeTaught.lua, TB-01, TradeCraft#8): who
-- teaches a recipe the character has not learned, over LibKa0s-ForeverDB-1.0's RecipeTaught and
-- LibKa0s-Recipes-1.0's records; and NS.Waypoint:Rank, which orders the answers.
--
-- The maps are tests/test_waypoint.lua's shape: map A on instance 1, map B on instance 2, a point at
-- world (x * 1000, y * 1000), the player at (0.1, 0.1) on map A. Every id and name is invented
-- (990000+); ForeverDB's rows are written into the kit's fixture before it loads.
local T = _G.TC_TEST
local test, assertEqual, assertTrue = T.test, T.assertEqual, T.assertTrue
local Core = dofile("tests/datacore_env.lua")
local FDBK = dofile("tests/_kit/mock_foreverdb.lua")
local F = FDBK.IDS

local TRAINED, PATTERN, BOTH, BARE = 990970, 990971, 990972, 990973   -- recipes
local NEAR, FARTHER, AWAY, NOWHERE, HORDE, UNKNOWN = 990801, 990802, 990803, 990804, 990805, 990806
local ITEM, ITEM2 = 990871, 990872
local INSTANCE = { [F.mapA] = 1, [F.mapB] = 2 }

local function recipes()
    local r = {}
    for id, name in pairs({ [TRAINED] = "Fixture Trained", [PATTERN] = "Fixture Patterned",
                            [BOTH] = "Fixture Both", [BARE] = "Fixture Bare" }) do
        r[id] = { skillLine = 990, name = name, reagents = { [F.ore] = 1 } }
    end
    r[PATTERN].taught, r[BOTH].taught = ITEM, ITEM
    return r
end

-- The invented rows: six trainers (their places in their names) and two pattern items.
local function rows(D)
    D.npc[NEAR], D.npc[FARTHER], D.npc[AWAY] = { "Near" }, { "Farther" }, { "Away" }
    D.npc[NOWHERE], D.npc[HORDE], D.npc[UNKNOWN] = { "Nowhere" }, { "Horde Only" }, { "Unknown Side" }
    D.nfac[NEAR], D.nfac[FARTHER], D.nfac[AWAY], D.nfac[NOWHERE], D.nfac[HORDE] = "A", "AH", "A", "A", "H"
    D.spm["c" .. NEAR]    = { [F.mapA] = { 900, 900, 120, 100 } }
    D.spm["c" .. FARTHER] = { [F.mapA] = { 500, 500 } }
    D.spm["c" .. AWAY]    = { [F.mapB] = { 100, 100 } }
    D.spm["c" .. HORDE]   = { [F.mapA] = { 100, 100 } }
    D.spm["c" .. UNKNOWN] = { [F.mapA] = { 800, 800 } }
    D.recipe[TRAINED] = { s = 990, l = 105, t = { NOWHERE, AWAY, UNKNOWN, FARTHER, HORDE, NEAR } }
    D.recipe[BOTH] = { s = 990, l = 50, t = { NEAR }, i = { ITEM, ITEM2 } }
end

local function setup(opts)
    opts = opts or {}
    local P = { map = F.mapA, x = 0.1, y = 0.1 }
    local c = Core.new(T, { recipes = recipes(), mock = function(m)
        m.UnitFactionGroup = function() return opts.faction or "Alliance" end
        m.CreateVector2D = function(x, y) return { x = x, y = y } end
        m.C_Map = {
            GetBestMapForUnit = function() return P.map end,
            GetPlayerMapPosition = function() return { GetXY = function() return P.x, P.y end } end,
            GetWorldPosFromMapPos = function(map, v)
                if not INSTANCE[map] then return nil end
                return INSTANCE[map], { x = v.x * 1000, y = v.y * 1000 }
            end,
            GetMapInfo = function(map) return { name = "Zone " .. tostring(map) } end,
        }
    end })
    local D = FDBK.fixture()
    rows(D)
    if opts.data then opts.data(D) end
    c.P = P
    c.fdb = FDBK.install(c.m, { preset = "present", client = "forever", data = D })
    if opts.load ~= false then c.NS.ForeverDB.Available() end
    c.NS.Compat.ProfessionName = function(_, line) return line == 990 and "Fixturing" or nil end
    c.get = c.NS.RecipeTaught.Get
    function c.done()
        c.fdb.restore()
        c.fake.restore()
    end
    return c
end

local function names(list)
    local out = {}
    for _, r in ipairs(list) do out[#out + 1] = r.name end
    return table.concat(out, ",")
end

test("recipe taught: a recipe the character knows has no answer, nor has one nothing records", function()
    -- red under: the section on a learned recipe, or a claim about a recipe no table has
    local c = setup()
    assertTrue(c.get(TRAINED) ~= nil, "not learned: an answer")
    c.learn(TRAINED)
    assertEqual(c.get(TRAINED), nil, "learned: none, with no message sent")
    assertEqual(c.get(990999), nil, "no record anywhere")
    assertEqual(c.get(nil), nil)
    c.done()
end)

test("recipe taught: a trainer recipe lists its trainers nearest first, the other faction's left out, both sides' and unknown ones kept", function()
    -- red under: ForeverDB's own order, a Horde trainer named to an Alliance character, or one with no
    -- recorded faction dropped
    local c = setup()
    local t = c.get(TRAINED)
    assertEqual(t.kind, "trainer")
    assertEqual(t.profession, "Fixturing")
    assertEqual(t.skill, 105)
    assertEqual(t.status, nil)
    assertEqual(t.others, nil, "no item teaches it")
    assertEqual(names(t.rows), "Near,Farther,Unknown Side,Away,Nowhere",
        "by distance, then the other continent, then no position")
    assertEqual(t.rows[1].zone, "Zone " .. F.mapA)
    assertEqual(t.rows[4].zone, "Zone " .. F.mapB, "a far one says where it is")
    assertEqual(t.rows[5].zone, nil)
    assertTrue(t.rows[4].placed and not t.rows[5].placed, "placed: a waypoint can be set")
    assertEqual(t.rows[1].src.kind, "trainer")
    local spot = c.NS.Waypoint:Pick(t.rows[1].src)
    assertTrue(spot and math.abs(spot.x - 0.12) < 1e-9, "a waypoint goes to its nearest spot")
    c.done()
    c = setup({ faction = "Horde" })
    assertEqual(names(c.get(TRAINED).rows), "Horde Only,Farther,Unknown Side", "a Horde character's")
    c.done()
    c = setup({ faction = "Neutral" })
    assertEqual(#c.get(TRAINED).rows, 6, "no faction: everyone")
    c.done()
end)

test("recipe taught: every trainer the other faction's reads none recorded", function()
    local c = setup({ data = function(D) D.recipe[TRAINED].t = { HORDE } end })
    local t = c.get(TRAINED)
    assertEqual(t.kind, "trainer")
    assertEqual(t.status, "none")
    assertEqual(#t.rows, 0)
    c.done()
end)

test("recipe taught: a pattern sold and dropped lists its vendors first, then the drops", function()
    -- red under: a nearer drop over the vendor
    local c = setup({ data = function(D)
        D.item[ITEM] = { "Pattern: Fixture", 2, 0, 35, 9, 0, 0, 9990014 }
        D.vend = D.vend or {}
        D.vend[ITEM] = { AWAY, FARTHER }
        D.drop[ITEM] = { UNKNOWN, 90, NEAR, 10 }
    end })
    local t = c.get(PATTERN)
    assertEqual(t.kind, "item")
    assertEqual(t.itemID, ITEM)
    assertEqual(names(t.rows), "Farther,Away,Near,Unknown Side")
    assertEqual(t.rows[1].how, "vendor")
    assertEqual(t.rows[3].how, "drop")
    assertEqual(t.rows[1].src.kind, "vendor")
    assertEqual(t.profession, "Fixturing", "from LibKa0s-Recipes-1.0 with no ForeverDB row")
    assertEqual(t.skill, nil)
    c.done()
end)

test("recipe taught: a pattern nothing sells or drops keeps its item and reads none", function()
    local c = setup()
    local t = c.get(PATTERN)
    assertEqual(t.kind, "item")
    assertEqual(t.itemID, ITEM)
    assertEqual(t.status, "none")
    c.done()
end)

test("recipe taught: of several patterns the item is the one with the best source", function()
    local c = setup({ data = function(D)
        D.recipe[PATTERN] = { s = 990, l = 50, i = { ITEM, ITEM2 } }
        D.vend[ITEM2] = { NEAR }
    end })
    local t = c.get(PATTERN)
    assertEqual(t.itemID, ITEM2)
    assertEqual(t.rows[1].itemID, ITEM2)
    c.done()
end)

test("recipe taught: a recipe a trainer and a pattern both teach is the trainer's, the pattern beside it", function()
    local c = setup()
    local t = c.get(BOTH)
    assertEqual(t.kind, "trainer")
    assertEqual(names(t.rows), "Near")
    assertEqual(table.concat(t.others, ","), ITEM .. "," .. ITEM2, "each once")
    c.done()
    c = setup({ faction = "Horde" })
    assertEqual(c.get(BOTH).kind, "item", "a trainer this character cannot use leaves the pattern")
    c.done()
end)

test("recipe taught: no item and no ForeverDB row is a trainer's, none recorded", function()
    local c = setup()
    local t = c.get(BARE)
    assertEqual(t.kind, "trainer")
    assertEqual(t.status, "none")
    c.done()
end)

test("recipe taught: before ForeverDB loads it reads loading and loads nothing, and the answer comes once it did", function()
    -- red under: RecipeTaught asked first (its lookup loads 12 MB), or "loading" kept past the load
    local c = setup({ load = false })
    assertEqual(c.get(TRAINED).status, "loading")
    assertEqual(c.get(TRAINED).kind, "trainer")
    assertEqual(c.get(PATTERN).kind, "item")
    assertEqual(c.get(PATTERN).itemID, ITEM)
    assertEqual(c.fdb.loads, 0, "nothing loaded")
    c.NS.ForeverDB.Available()
    assertEqual(c.get(TRAINED).status, nil, "with no message sent")
    c.done()
end)

-- How many Spots reads `fn` makes.
local function spotReads(NS, fn)
    local real, n = NS.ForeverDB.Spots, 0
    NS.ForeverDB.Spots = function(...) n = n + 1 return real(...) end
    fn()
    NS.ForeverDB.Spots = real
    return n
end

test("recipe taught: an answer is kept until the zone, the recipes known, ForeverDB or the stand-down move it", function()
    -- red under: 25 trainers ranked again on every repaint (Review Focus 4), or an order kept from the
    -- zone before
    local c = setup()
    local NS = c.NS
    local function reads() return spotReads(NS, function() c.get(TRAINED) end) end
    assertEqual(reads(), 5, "one a trainer")
    assertEqual(reads(), 0, "kept")
    c.P.x, c.P.y = 0.5, 0.5
    for name, move in pairs({
        zone = function() c.m.__fireEvent("ZONE_CHANGED_NEW_AREA") end,
        known = function() NS.bus:SendMessage(NS.MSG.KNOWN_CHANGED, 990) end,
        loaded = function() NS.bus:SendMessage(NS.MSG.FDB_LOADED, true, nil, "full") end,
        forget = NS.RecipeTaught.Forget,
    }) do
        c.get(TRAINED)
        move()
        assertEqual(reads(), 5, name .. ": read again")
    end
    assertEqual(names(c.get(TRAINED).rows):match("^[^,]+"), "Farther", "nearest from where the player is now")
    NS.StandDown()
    NS.StandUp()
    assertEqual(reads(), 5, "the stand-down dropped it")
    c.done()
end)

test("recipe taught: only a world drop's likeliest sources are ranked, and every one is counted", function()
    -- red under: hundreds of creatures placed for one line of a card
    local max
    local c = setup({ data = function(D)
        local list = {}
        for i = 1, 90 do
            local id = 991000 + i
            D.npc[id] = { "Drop " .. i }
            D.spm["c" .. id] = { [F.mapA] = { 1000 - i, 1000 - i } }
            list[#list + 1], list[#list + 2] = id, i
        end
        D.drop[ITEM] = list
    end })
    max = c.NS.Constants.TAUGHT.RANK_MAX
    local n = spotReads(c.NS, function() c.get(PATTERN) end)
    assertEqual(n, max)
    local t = c.get(PATTERN)
    assertEqual(#t.rows, 90)
    assertEqual(t.rows[1].name, "Drop 90", "the nearest of the likeliest")
    assertEqual(t.rows[max + 1].placed, false)
    c.done()
end)

test("waypoint: Rank orders by distance, then far, then unplaced, ties as given, on one read of the player", function()
    local c = setup()
    local W, reads = c.NS.Waypoint, 0
    local real = c.m.C_Map.GetPlayerMapPosition
    c.m.C_Map.GetPlayerMapPosition = function(...) reads = reads + 1 return real(...) end
    local function src(id) return { kind = "trainer", id = id, name = tostring(id) } end
    local a, b = src(NOWHERE), src(NOWHERE)
    local out = W:Rank({ a, src(AWAY), src(FARTHER), b, src(NEAR) })
    assertEqual(reads, 1)
    local got = {}
    for i, r in ipairs(out) do got[i] = r.src.id end
    assertEqual(table.concat(got, ","), table.concat({ NEAR, FARTHER, AWAY, NOWHERE, NOWHERE }, ","))
    assertTrue(out[4].src == a and out[5].src == b, "a tie keeps the given order")
    assertTrue(out[3].spot.far and out[1].spot.far == false, "each spot is Pick's answer")
    assertEqual(out[4].spot, nil)
    assertEqual(#W:Rank(nil), 0)
    c.done()
end)

test("recipe taught: a vendor ForeverDB also lists as a drop is one source, the vendor (REV-FIX)", function()
    -- red under: one row a kind, so the seller is also named as dropping it, at chance 0
    local c = setup({ data = function(D)
        D.vend[ITEM] = { NEAR, FARTHER }
        D.drop[ITEM] = { NEAR, 0, FARTHER, 0, UNKNOWN, 50 }
    end })
    local t = c.get(PATTERN)
    assertEqual(names(t.rows), "Near,Farther,Unknown Side")
    assertEqual(t.rows[1].how .. "," .. t.rows[2].how .. "," .. t.rows[3].how, "vendor,vendor,drop")
    c.done()
end)

test("recipe taught: a vendor of the other faction alone is left out, its drop row with it (REV-FIX)", function()
    -- red under: the nearest vendor named and waypointed whoever may buy there
    local function data(D)
        D.vend[ITEM] = { HORDE, FARTHER, UNKNOWN }
        D.drop[ITEM] = { HORDE, 0 }
    end
    local c = setup({ data = data })
    assertEqual(names(c.get(PATTERN).rows), "Farther,Unknown Side", "both sides' and unknown ones stay")
    c.done()
    c = setup({ data = data, faction = "Horde" })
    assertEqual(names(c.get(PATTERN).rows), "Horde Only,Farther,Unknown Side")
    c.done()
    c = setup({ data = function(D) D.vend[ITEM] = { HORDE } end })
    local t = c.get(PATTERN)
    assertEqual(#t.rows, 0)
    assertEqual(t.status, "none")
    assertEqual(t.itemID, ITEM)
    c.done()
end)

test("recipe taught: a pattern with no other source names the quests that reward it (REV-FIX)", function()
    -- red under: "none recorded" for a pattern ForeverDB has a quest for, or the other side's quest named
    local MINE, THEIRS, GONE, NAMELESS, NEVER = 990891, 990892, 990893, 990894, 990895
    local function data(D)
        D.quest[MINE], D.quest[THEIRS], D.quest[GONE] = { "Fixture Stone", 40 }, { "Their Stone", 40 }, { "Lost Stone", 40 }
        D.quest[NEVER] = { "Unused Stone", 40 }
        D.qflag[MINE], D.qflag[THEIRS], D.qflag[NEVER] = "A", "H", "u"
        D.qgone[GONE] = 1
        D.rew[ITEM] = { THEIRS, GONE, NEVER, NAMELESS, MINE }
    end
    local c = setup({ data = data })
    local t = c.get(PATTERN)
    assertEqual(names(t.rows), "Fixture Stone")
    assertEqual(t.status, nil)
    assertEqual(t.itemID, ITEM)
    assertEqual(t.rows[1].how, "quest")
    assertEqual(t.rows[1].placed, false, "no waypoint")
    assertEqual(t.rows[1].zone, nil)
    c.done()
    c = setup({ data = data, faction = "Horde" })
    assertEqual(names(c.get(PATTERN).rows), "Their Stone")
    c.done()
    c = setup({ data = function(D)
        data(D)
        D.vend[ITEM] = { NEAR }
    end })
    assertEqual(names(c.get(PATTERN).rows), "Near", "a source to go to stands alone")
    c.done()
end)
