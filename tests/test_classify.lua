-- tests/test_classify.lua — NS.Classify (modules/Classify.lua): an item's primary source badge, its
-- source list and its mat category, with ForeverDB present, missing, failing to load or reshaped
-- (the plan's M2; Review Focus 5's data half).
local T = _G.TC_TEST
local test, assertEqual, assertTrue, assertFalse, assertNil = T.test, T.assertEqual, T.assertTrue, T.assertFalse, T.assertNil
local Core = dofile("tests/datacore_env.lua")
local FDBK = dofile("tests/_kit/mock_foreverdb.lua")
local MR = dofile("tests/_kit/mock_recipes.lua")
local F, I = FDBK.IDS, MR.IDS

-- Blizzard's own ids (client DB2 data, never a ForeverDB row): two trade goods in the category seed.
local RAW_SMALLFISH, SMALL_EGG = 6291, 6889
local PEACEBLOOM, COPPER_ORE = 2447, 2770

-- A fresh instance with the ForeverDB fake installed under `preset`; `edit(data)` changes the
-- database before the install, `classes` answers GetItemInfoInstant's class and subclass.
local function setup(preset, edit, recipes)
    local c = Core.new(T, { recipes = recipes })
    local data = FDBK.fixture()
    if edit then edit(data) end
    c.fdb = FDBK.install(c.m, { preset = preset, client = "forever", data = data })
    c.classes = {}
    c.m.C_Item.GetItemInfoInstant = function(id)
        local cls = c.classes[id]
        if not cls then return nil end
        return id, "Trade Goods", "", "", 134400, cls[1], cls[2]
    end
    function c.done()
        c.fdb.restore()
        c.fake.restore()
    end
    return c
end

local function primary(c, item)
    local kind, sub = c.NS.Classify:Primary(item)
    return tostring(kind) .. "/" .. tostring(sub)
end

test("classify: crafted beats an unlimited vendor", function()
    -- red under: the vendor checked before the recipe table
    local recipes = MR.fixture()
    recipes[990801] = { skillLine = 186, min = 1, yellow = 1, gray = 2, made = F.ore, madeMin = 1, madeMax = 1,
                        reagents = { [I.herb] = 1 } }
    local c = setup("present", nil, recipes)
    assertTrue(c.NS.ForeverDB.Available(), "ForeverDB loads on the explicit call")
    assertEqual(primary(c, F.ore), "crafted/nil", "the owner's order: crafted outranks any vendor")
    c.done()
end)

test("classify: limited vendor does not win", function()
    -- red under: any vendor counted, limited stock or not
    local c = setup("present", function(d) d.vend[F.blade] = { F.vendor } end)
    c.NS.ForeverDB.Available()
    assertEqual(primary(c, F.blade), "gathered/drop", "the vendor's `vlim` stock is 2: the drop wins")
    c.done()
end)

test("classify: crafted", function()
    -- red under: ByMade not read
    local c = setup("present")
    c.NS.ForeverDB.Available()
    assertEqual(primary(c, I.bar), "crafted/nil")
    c.done()
end)

test("classify: herb node via GatherNode, and a mining node", function()
    -- red under: an object source read as gathered without the node list
    local c = setup("present", function(d)
        d.obj[F.crate] = { "Fixture Bloom" }
        d.obj[F.boxA] = { "Fixture Vein" }
        d.odrop[F.pebble] = { F.crate, 5000 }
        d.odrop[F.letter] = { F.boxA, 5000 }
    end)
    c.NS.ForeverDB.Available()
    assertEqual(primary(c, F.pebble), "gathered/herb")
    assertEqual(primary(c, F.letter), "gathered/mining")
    c.done()
end)

test("classify: skinning", function()
    local c = setup("present")
    c.NS.ForeverDB.Available()
    assertEqual(primary(c, F.leather), "gathered/skinning")
    c.done()
end)

test("classify: mob drop, and a container", function()
    local c = setup("present", function(d)
        d.drop[F.pebble] = { F.kobold, 100 }
        d.idrop[F.letter] = { F.coffer, 500 }
    end)
    c.NS.ForeverDB.Available()
    assertEqual(primary(c, F.pebble), "gathered/drop")
    assertEqual(primary(c, F.letter), "gathered/container")
    c.done()
end)

test("classify: fishing via category seed", function()
    -- red under: fishing read from anything but the category seed
    local c = setup("present")
    c.NS.ForeverDB.Available()
    assertEqual(primary(c, RAW_SMALLFISH), "gathered/fishing")
    assertEqual(primary(c, F.pebble), "unknown/nil", "no source at all is unknown")
    c.done()
end)

test("classify: Sources lists every source with its name, chance, price and stock", function()
    -- red under: a kind left out, a name not resolved, or vendorInfo not read
    local c = setup("present")
    c.NS.ForeverDB.Available()
    local list = c.NS.Classify:Sources(F.blade)
    local by = {}
    for _, s in ipairs(list) do
        by[s.kind] = by[s.kind] or {}
        by[s.kind][#by[s.kind] + 1] = s
    end
    assertEqual(#by.drop, 2, "two creatures")
    assertEqual(by.drop[1].name, "Fixture Gnoll", "most likely first, named")
    assertEqual(by.drop[1].chance, 0.25)
    assertEqual(by.object[1].name, "Fixture Crate")
    assertEqual(by.container[1].id, F.coffer)
    assertEqual(by.container[1].name, "Fixture Coffer")
    assertEqual(#by.vendor, 2)
    assertEqual(by.vendor[1].id, F.vendor)
    assertEqual(by.vendor[1].limited, true)
    -- ForeverDB 8 (LibKa0s#146): the limit is `vlim`'s count (the kit fixture's 2), never `vendx`'s
    -- purchase stack (5)
    assertEqual(by.vendor[1].stock, 2)
    assertEqual(by.vendor[1].price, 1400)
    assertEqual(by.vendor[2].limited, false)
    local skins = c.NS.Classify:Sources(F.leather)
    assertEqual(skins[1].kind, "skinning")
    assertEqual(#c.NS.Classify:Sources(F.pebble), 0, "available with nothing is an empty list")
    c.done()
end)

-- The rows of `kind` among an item's sources.
local function ofKind(c, item, kind)
    local out = {}
    for _, s in ipairs(c.NS.Classify:Sources(item)) do if s.kind == kind then out[#out + 1] = s end end
    return out
end

test("classify: same-named nodes are one row that carries every id (LibKa0s#144)", function()
    -- red under: one row per spawn type, or a merged row that keeps only its first id
    local c = setup("present", function(d)
        d.obj[990701], d.obj[990702], d.obj[990703] = { "Invented Vein" }, { "Invented Vein" }, { "Invented Crate" }
        d.odrop[F.ore] = { 990701, 8000, 990702, 6000, 990703, 5000 }
    end)
    c.NS.ForeverDB.Available()
    local rows = ofKind(c, F.ore, "object")
    assertEqual(#rows, 2)
    assertEqual(rows[1].name, "Invented Vein")
    assertEqual(table.concat(rows[1].ids, ","), "990701,990702")
    assertEqual(rows[1].chance, 0.8, "the best of its parts")
    assertEqual(rows[2].name, "Invented Crate")
    assertNil(rows[2].ids, "a lone object has no list")
    c.done()
end)

test("classify: the kinds keep their order, and a creature with no name keeps its row", function()
    -- red under: the library's one chance order over every kind, or its unnamed creature dropped
    local c = setup("present", function(d)
        d.drop[F.blade] = { F.gnoll, 100, 990799, 50 }
        d.odrop[F.blade] = { F.crate, 9000 }
        d.idrop[F.blade] = { F.coffer, 9900 }
    end)
    c.NS.ForeverDB.Available()
    local kinds = {}
    for i, s in ipairs(c.NS.Classify:Sources(F.blade)) do kinds[i] = s.kind end
    assertEqual(table.concat(kinds, ","), "drop,drop,object,container,vendor,vendor")
    local drops = ofKind(c, F.blade, "drop")
    assertEqual(drops[1].name, "Fixture Gnoll")
    assertEqual(drops[2].id, 990799)
    assertNil(drops[2].name)
    c.done()
end)

test("classify: a vein the curated table lacks is a mining node; a fishing pool is not a node (LibKa0s#144)", function()
    -- red under: GatherNode alone, or GatherKind's fishing answer read as a node
    local c = setup("present", function(d)
        d.obj[990701], d.obj[990702], d.obj[990703] = { "Invented Vein" }, { "Invented School" }, { "Fixture Bloom" }
        d.odrop[F.letter] = { 990701, 5000 }
        d.odrop[F.pebble] = { 990702, 5000 }
        d.odrop[F.leather] = { 990703, 5000 }
    end)
    c.NS.ForeverDB.Available()
    assertEqual(primary(c, F.letter), "gathered/mining")
    assertEqual(primary(c, F.pebble), "unknown/nil", "as before: no badge from a pool's name")
    assertEqual(primary(c, F.leather), "gathered/herb", "an herb from the curated table")
    c.done()
end)

-- ForeverDB's public API as LibKa0s-Recipes-1.0 reads it, answering the invented nodes of `live` by object id.
local function liveNodes(c, live)
    c.m.ForeverDBAPI = { GetGatherNode = function(id) return live[id] end }
end

test("classify: an object ForeverDB files as a node is one by its id, whatever its name (LibKa0s#176)", function()
    -- red under: GatherNode asked with the name alone
    local c = setup("present", function(d)
        d.obj[990701], d.obj[990702], d.obj[990703] = { "Invented Sprout" }, { "Invented Lump" }, { "Invented School" }
        d.odrop[F.pebble] = { 990701, 5000 }
        d.odrop[F.letter] = { 990702, 5000 }
        d.odrop[F.leather] = { 990703, 5000 }
    end)
    c.NS.ForeverDB.Available()
    assertEqual(primary(c, F.pebble), "unknown/nil", "no such name in the curated list")
    liveNodes(c, { [990701] = { kind = "h", skill = 45 }, [990702] = { kind = "m" }, [990703] = { kind = "f" } })
    assertEqual(primary(c, F.pebble), "gathered/herb")
    assertEqual(primary(c, F.letter), "gathered/mining", "a node whose skill nobody knows is still a node")
    assertTrue(primary(c, F.leather) ~= "gathered/herb" and primary(c, F.leather) ~= "gathered/mining", "a fishing pool is no node")
    c.done()
end)

test("classify: a source with a test name is left out (LibKa0s#144)", function()
    -- red under: DescribeSources without `dropTest`
    local c = setup("present", function(d)
        d.npc[990798] = { "Invented Test Dummy", 1, 1 }
        d.drop[F.pebble] = { 990798, 5000, F.gnoll, 1000 }
    end)
    c.NS.ForeverDB.Available()
    local drops = ofKind(c, F.pebble, "drop")
    assertEqual(#drops, 1)
    assertEqual(drops[1].name, "Fixture Gnoll")
    c.done()
end)

test("classify: nothing loads ForeverDB but the scheduler (a hover never loads)", function()
    -- red under: Primary, Sources or Category making the first ForeverDB lookup
    local c = setup("present")
    c.classes[F.leather] = { 7, 6 }
    assertEqual(primary(c, F.leather), "gathered/skinning", "the item-class fallback answers")
    assertNil(c.NS.Classify:Sources(F.leather), "no sources before the load")
    c.NS.Classify:Category(F.leather)
    c.m.__fireTimers()
    assertEqual(c.fdb.loads, 0, "nothing loaded ForeverDB")
    c.done()
end)

-- PL-R-TradeCraft SCHED (performance-§14): an ask never loads in the caller's frame; the scheduler
-- loads on a later frame, out of combat, and FDB_LOADED follows a frame after the load, once.
test("classify: RequestSources asks, never loads in its own frame, and FDB_LOADED follows once", function()
    -- red under: the old LoadSources (a load in the asking frame), a second ask arming a second
    -- message, or no FDB_LOADED after the load
    local c = setup("present")
    local got = {}
    c.NS.NewBusTarget():RegisterMessage(c.NS.MSG.FDB_LOADED, function(_, ...) got[#got + 1] = { ... } end)
    assertEqual(c.NS.Classify:RequestSources(), false, "not readable yet")
    assertEqual(c.NS.Classify:RequestSources(), false, "a second ask shares the first")
    assertEqual(c.fdb.loads, 0, "nothing loaded in the asking frame")
    assertTrue(c.NS.Classify:SourcesLoading(), "a load is on its way")
    assertEqual(c.NS.Classify:NoSourcesNote(), c.NS.L["Loading sources…"], "the note says so")
    c.m.__fireTimers()
    assertEqual(c.fdb.loads, 1, "the next frame loads the base")
    c.m.__fireTimers()
    assertEqual(#got, 1, "one FDB_LOADED for the two asks")
    assertTrue(got[1][1] == true and got[1][3] == "base", "FDB_LOADED(true, nil, base)")
    assertEqual(c.NS.Classify:RequestSources(), true, "readable now")
    assertEqual(c.NS.Classify:NoSourcesNote(), c.NS.L["Source needs ForeverDB"])
    c.done()
end)

test("classify: RequestSources in combat waits for the fight's end and loads on a later frame", function()
    -- red under: a load in combat, or one in the PLAYER_REGEN_ENABLED handler's own frame
    local c = setup("present")
    c.m.inCombat = true
    assertEqual(c.NS.Classify:RequestSources(), false)
    c.m.__fireTimers()
    assertEqual(c.fdb.loads, 0, "nothing in combat")
    c.m.inCombat = false
    c.m.__fireEvent("PLAYER_REGEN_ENABLED")
    assertEqual(c.fdb.loads, 0, "nothing in the event's own frame")
    c.m.__fireTimers()
    assertEqual(c.fdb.loads, 1, "a frame after it")
    c.done()
end)

test("classify: RequestSources(true) asks for ForeverDB_Full in a frame of its own", function()
    -- red under: the base and Full loaded in one frame (the audit's stacked first open)
    local c = Core.new(T)
    c.fdb = FDBK.install(c.m, { preset = "present", client = "forever", full = "present" })
    assertEqual(c.NS.Classify:RequestSources(true), false)
    c.m.__fireTimers()
    assertEqual(c.fdb.loads + c.fdb.fullLoads, 1, "one load a frame")
    for _ = 1, 3 do c.m.__now = c.m.__now + 0.05; c.m.__fireTimers() end
    assertEqual(c.fdb.loads, 1, "the base")
    assertEqual(c.fdb.fullLoads, 1, "then Full, on a later frame")
    assertEqual(c.NS.Classify:RequestSources(true), true)
    c.fdb.restore()
    c.fake.restore()
end)

-- PL-R-TradeCraft review: a failed Full load must not be asked for again, or every FDB_LOADED(false)
-- redraws the tree, which asks again. Since LibKa0s#155 (ForeverDB 9) FullStatus() answers "failed"
-- after it, and Classify reads that rather than a latch of its own.
for _, preset in ipairs({ "loadfails", "reshaped" }) do
    test("classify: a failed ForeverDB_Full load (" .. preset .. ") is asked for once a session", function()
        -- red under: RequestSources(true) asking again after FDB_LOADED(false, ..., "full")
        local c = Core.new(T)
        c.fdb = FDBK.install(c.m, { preset = "present", client = "forever", full = preset })
        local got = {}
        c.NS.NewBusTarget():RegisterMessage(c.NS.MSG.FDB_LOADED, function(_, ok, _, which)
            if which == "full" then got[#got + 1] = ok end
        end)
        assertEqual(c.NS.Classify:RequestSources(true), false)
        for _ = 1, 4 do c.m.__now = c.m.__now + 0.05; c.m.__fireTimers() end
        assertEqual(#got, 1, "one FDB_LOADED for Full")
        assertEqual(got[1], false, "it failed")
        assertEqual(c.NS.ForeverDB.FullStatus(), "failed", "the library says failed (LibKa0s#155)")
        assertEqual(c.NS.Classify:RequestSources(true), false, "still nothing to read")
        assertFalse(c.NS.Classify:FullLoading(), "and nothing on its way")
        local failed, reason = c.NS.Classify:FullFailed()
        assertTrue(failed, "Classify reads the failure")
        assertTrue(type(reason) == "string" and reason ~= "", "with its reason: " .. tostring(reason))
        for _ = 1, 4 do c.m.__now = c.m.__now + 0.05; c.m.__fireTimers() end
        assertEqual(#got, 1, "no second ask, no second FDB_LOADED")
        c.fdb.restore()
        c.fake.restore()
    end)
end

test("classify: FullLoading covers a Full load waiting for the fight's end", function()
    -- red under: the tree's loadPending reading only the base request (a Full load queued for
    -- combat's end reported as nothing pending)
    local c = Core.new(T)
    c.fdb = FDBK.install(c.m, { preset = "present", client = "forever", full = "present" })
    c.NS.ForeverDB.Available()
    c.m.inCombat = true
    assertEqual(c.NS.Classify:RequestSources(true), false)
    assertFalse(c.NS.Classify:SourcesLoading(), "the base is loaded")
    assertTrue(c.NS.Classify:FullLoading(), "Full waits for the fight's end")
    c.m.inCombat = false
    c.m.__fireEvent("PLAYER_REGEN_ENABLED")
    for _ = 1, 3 do c.m.__now = c.m.__now + 0.05; c.m.__fireTimers() end
    assertFalse(c.NS.Classify:FullLoading(), "loaded")
    c.fdb.restore()
    c.fake.restore()
end)

test("classify: FullFailed reads the library's \"failed\" even for a load another addon asked for (LibKa0s#155)", function()
    -- red under: a latch of Classify's own (only its own onDone set it), so a Full load another host's
    -- ask made fail left the tree offering it again
    local c = Core.new(T)
    c.fdb = FDBK.install(c.m, { preset = "present", client = "forever", full = "loadfails" })
    c.NS.ForeverDB.Available()
    assertFalse((c.NS.Classify:FullFailed()), "nothing tried yet")
    c.NS.ForeverDB.LoadFull()   -- another addon's load
    assertEqual(c.NS.ForeverDB.FullStatus(), "failed")
    assertTrue((c.NS.Classify:FullFailed()), "failed, whoever asked")
    assertEqual(c.NS.Classify:RequestSources(true), false, "never asked again")
    assertEqual(c.fdb.fullLoads, 1, "no second load")
    c.fdb.restore()
    c.fake.restore()
end)

test("classify: the stand-down withdraws a pending load request; the stand-up asks afresh (LibKa0s#155)", function()
    -- red under: a stood-down TradeCraft keeping its RequestLoad waiter, so the armed load still runs
    -- (12 MB) and its FDB_LOADED lands on a stood-down addon
    local c = setup("present")
    local got = {}
    c.NS.NewBusTarget():RegisterMessage(c.NS.MSG.FDB_LOADED, function(_, ...) got[#got + 1] = { ... } end)
    local lib = c.NS.ForeverDB
    local withdrew = {}
    local real = lib.WithdrawLoad
    lib.WithdrawLoad = function(host) withdrew[#withdrew + 1] = host return real(host) end
    assertEqual(c.NS.Classify:RequestSources(), false, "asked")
    assertTrue(c.NS.Classify:SourcesLoading(), "on its way")
    c.NS.SetByPath("enabled", false)
    assertEqual(#withdrew, 1, "withdrawn once at the stand-down")
    assertEqual(withdrew[1], c.NS.Constants.BRAND, "under the host name it asked with")
    assertFalse(c.NS.Classify:SourcesLoading(), "nothing on its way any more")
    c.m.__fireTimers()
    c.m.__fireTimers()
    assertEqual(c.fdb.loads, 0, "the armed load was canceled")
    assertEqual(#got, 0, "no FDB_LOADED")
    c.NS.SetByPath("enabled", true)
    assertEqual(c.NS.Classify:RequestSources(), false, "the stand-up asks afresh")
    c.m.__fireTimers()
    assertEqual(c.fdb.loads, 1, "and the load comes")
    lib.WithdrawLoad = real
    c.done()
end)

test("classify: the wish is idle at the stand-up and withdrawn at the stand-down", function()
    -- red under: no ScheduleLoad (the first open pays for the load), or a stood-down addon keeping
    -- its idle wish
    local c = setup("present")
    local lib = c.NS.ForeverDB
    c.NS.Classify.Schedule(true)
    assertEqual(lib.LoadMoment(), "idle")
    c.NS.Classify.Schedule(false)
    assertEqual(lib.LoadMoment(), "never")
    c.done()
end)

for _, preset in ipairs({ "missing", "loadfails", "reshaped" }) do
    test("classify: ForeverDB " .. preset .. " → item-class fallback, Sources nil", function()
        -- red under: an error, a Sources table, or a badge that needs ForeverDB (Review Focus 5)
        local c = setup(preset)
        assertEqual(c.NS.ForeverDB.Available(), false, "the load reports failure")
        assertEqual(c.NS.Classify:RequestSources(), false, "an ask answers nothing to read")
        assertEqual(c.NS.Classify:NoSourcesNote(), c.NS.L["Source needs ForeverDB"], "and nothing is loading")
        c.classes[F.leather] = { 7, 6 }
        c.classes[F.pebble] = { 7, 9 }
        c.classes[F.ore] = { 7, 7 }
        assertEqual(primary(c, F.leather), "gathered/skinning", "Leather counts as gathered")
        assertEqual(primary(c, F.pebble), "gathered/herb", "Herb counts as gathered")
        assertEqual(primary(c, F.ore), "gathered/mining", "Metal & Stone counts as gathered")
        assertEqual(primary(c, I.bar), "crafted/nil", "crafted still works from the recipe table")
        assertEqual(primary(c, F.blade), "unknown/nil", "no class, no source: unknown")
        assertNil(c.NS.Classify:Sources(F.blade))
        c.done()
    end)
end

test("classify: Category reads the seed first, then the item class, then Other", function()
    -- red under: the class read before the seed, or a nil category
    local c = setup("missing")
    c.classes[SMALL_EGG] = { 7, 8 }
    c.classes[F.leather] = { 7, 6 }
    c.classes[F.blade] = { 2, 7 }
    assertEqual(c.NS.Classify:Category(SMALL_EGG), "Egg", "the seed's ruling beats subclass 8 (Meat)")
    assertEqual(c.NS.Classify:Category(F.leather), "Leather", "the subclass fallback")
    assertEqual(c.NS.Classify:Category(F.blade), "Other", "not a trade good")
    assertEqual(c.NS.Classify:Category(990999), "Other", "no class answer")
    c.done()
end)

test("classify: a loaded ForeverDB that does not place a seeded herb or ore still answers by category", function()
    -- red under: the category fallback applied only while ForeverDB is unloaded, so loading it turns
    -- a herb badge into "unknown"
    local c = setup("present")
    assertTrue(c.NS.ForeverDB.Available(), "ForeverDB is readable")
    assertEqual(primary(c, PEACEBLOOM), "gathered/herb", "no rows at all: the Herb category")
    assertEqual(primary(c, COPPER_ORE), "gathered/mining", "no rows at all: the Ore category")
    c.done()
end)

-- ── precedence: crafted > gathered (a profession) > unlimited vendor > drop / container > limited ──
-- Nearly every gathered mat is also sold somewhere in limited supply (Earthroot, Peacebloom,
-- Silverleaf), and some by a vendor whose stock ForeverDB does not record as limited: neither may
-- turn a herb's badge into "Vendor".

test("classify: a herb node plus a limited vendor is gathered", function()
    -- red under: a limited vendor counted as a vendor source
    local c = setup("present", function(d)
        d.obj[F.crate] = { "Fixture Bloom" }
        d.odrop[F.pebble] = { F.crate, 5000 }
        d.vend[F.pebble] = { F.vendor }
        d.vlim[F.vendor][F.pebble] = { 4, 600 }   -- ForeverDB 8: only `vlim` limits a vendor
    end)
    c.NS.ForeverDB.Available()
    assertEqual(primary(c, F.pebble), "gathered/herb")
    c.done()
end)

test("classify: a herb node plus an unlimited vendor is still gathered", function()
    -- red under: an unlimited vendor checked before the gathering professions
    local c = setup("present", function(d)
        d.obj[F.crate] = { "Fixture Bloom" }
        d.odrop[F.pebble] = { F.crate, 5000 }
        d.vend[F.pebble] = { F.vendor }
    end)
    c.NS.ForeverDB.Available()
    assertEqual(primary(c, F.pebble), "gathered/herb")
    c.done()
end)

test("classify: a seeded herb with no node row and a vendor answers by its category", function()
    -- red under: the vendor checked before the Herb category (the in-game Peacebloom report)
    local c = setup("present", function(d) d.vend[PEACEBLOOM] = { F.vendor } end)
    c.NS.ForeverDB.Available()
    assertEqual(primary(c, PEACEBLOOM), "gathered/herb")
    c.done()
end)

test("classify: only an unlimited vendor is vendor", function()
    local c = setup("present", function(d) d.vend[F.pebble] = { F.vendor } end)
    c.NS.ForeverDB.Available()
    assertEqual(primary(c, F.pebble), "vendor/nil")
    c.done()
end)

test("classify: only a limited vendor is still vendor (it is the one source)", function()
    -- red under: a limited-only item falling through to "unknown"
    local c = setup("present", function(d)
        d.vend[F.pebble] = { F.vendor }
        d.vlim[F.vendor][F.pebble] = { 4, 600 }   -- ForeverDB 8: only `vlim` limits a vendor
    end)
    c.NS.ForeverDB.Available()
    assertEqual(primary(c, F.pebble), "vendor/nil")
    c.done()
end)

test("classify: an unlimited vendor beats a mob drop", function()
    -- red under: a stray drop row turning a vendor good (Empty Vial, Weak Flux) into "gathered"
    local c = setup("present")
    c.NS.ForeverDB.Available()
    assertEqual(primary(c, F.blade), "vendor/nil", "dropped, and the trainer sells it without a stock")
    c.done()
end)

-- ── PL-TC-146 (LibKa0s#146): ForeverDB minor 8's corrected vendorInfo ─────────────────────────────
-- Minors 5 to 7 read `vendx`'s `s`, the purchase stack (200 arrows, 5 water a purchase), as a stock
-- limit, so every vendor selling in stacks counted as limited. Minor 8 takes the limit from `vlim`
-- alone and exposes the stack as `stack`; TradeCraft's unlimitedVendor reads `limited`, so the fix
-- lands through the library, and these cases hold it.

test("classify: PL-TC-146 a vendor with a purchase stack and no vlim row is unlimited", function()
    -- red under: the stack read as a limit (ForeverDB minors 5 to 7), so a stack vendor loses to a drop
    local c = setup("present", function(d)
        d.vend[F.blade] = { F.vendor }
        d.vlim[F.vendor][F.blade] = nil          -- the vendor's `vendx` stack (5) stays
        d.vendx[F.vendor][F.blade].s = 200       -- an arrows-sized stack
    end)
    c.NS.ForeverDB.Available()
    assertEqual(primary(c, F.blade), "vendor/nil", "a stack is no limit: the vendor beats the drop")
    local v = c.NS.Classify:Sources(F.blade)
    local vendor
    for _, s in ipairs(v) do if s.kind == "vendor" then vendor = s end end
    assertEqual(vendor.limited, false)
    assertNil(vendor.stock, "no stock count without a vlim row")
    assertEqual(vendor.stack, 200, "the purchase stack is exposed")
    c.done()
end)

test("classify: PL-TC-146 a vlim row limits a vendor whatever its stack, and its restock is kept", function()
    -- red under: the limit, the stack or the restock read from the wrong field, or not carried by Sources
    local c = setup("present", function(d) d.vend[F.blade] = { F.vendor } end)
    c.NS.ForeverDB.Available()
    assertEqual(primary(c, F.blade), "gathered/drop", "a limited vendor does not outrank the drop")
    local list = c.NS.Classify:Sources(F.blade)
    local vendor
    for _, s in ipairs(list) do if s.kind == "vendor" then vendor = s end end
    assertEqual(vendor.limited, true)
    assertEqual(vendor.stock, 2, "the vlim count")
    assertEqual(vendor.restock, 3600, "the vlim restock seconds")
    assertEqual(vendor.stack, 5, "vendx's s is the stack, not the stock")
    c.done()
end)

test("classify: PL-TC-146 a vp-only vendor's stack comes from vp's second field", function()
    -- red under: vp's stack read as a limit, or not exposed
    local c = setup("present")
    c.NS.ForeverDB.Available()
    local list = c.NS.Classify:Sources(F.blade)
    local trainer
    for _, s in ipairs(list) do if s.kind == "vendor" and s.id == F.trainer then trainer = s end end
    assertEqual(trainer.limited, false, "the trainer has no vlim row")
    assertEqual(trainer.stack, 1, "vp[trainer][blade] = { 1200, 1 }")
    assertNil(trainer.restock)
    local ranked = c.NS.Classify:RankVendors(list)
    assertEqual(ranked[1].src.id, F.trainer, "the unlimited trainer ranks before the limited vendor")
    c.done()
end)

-- PL-R-TradeCraft MEASURE (performance-§14, S-6): no addon code makes a ForeverDB load itself. The
-- kit's test_foreverdb_loads catches LoadAddOn; this holds the library's own load calls: no
-- LoadSources (retired), no LoadFull, and Available() only behind IsLoaded() in Classify's reader.
test("classify: no open path calls a ForeverDB load directly (only the scheduler loads)", function()
    -- red under: a LoadFull, a LoadSources, or a bare Available() call in the addon's code
    local files = {}
    for _, f in ipairs(T.loadedAddonFiles) do
        local path = f:gsub("\\", "/")
        if not path:find("^libs/") and path:find("%.lua$") then files[#files + 1] = path end
    end
    assertTrue(#files > 30, "the TOC's own files were read")
    local bad = {}
    for _, path in ipairs(files) do
        local fh = assert(io.open(path, "rb"))
        local n = 0
        for line in fh:lines() do
            n = n + 1
            local code = line:gsub("%-%-.*$", "")
            if code:find("LoadSources%s*%(") or code:find("[%.:]LoadFull%s*%(") then
                bad[#bad + 1] = path .. ":" .. n .. ": " .. line
            elseif code:find("[%.:]Available%s*%(") and not code:find("EllesmereProfessionsAvailable", 1, true) then
                local behindIsLoaded = path == "modules/Classify.lua" and code:find("return %(F%.Available%(%)%) == true")
                if not behindIsLoaded then bad[#bad + 1] = path .. ":" .. n .. ": " .. line end
            end
        end
        fh:close()
    end
    assertEqual(#bad, 0, "direct ForeverDB loads:\n" .. table.concat(bad, "\n"))
end)
