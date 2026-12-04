-- tests/test_matcats.lua — the generated mat-category seed (defaults/MatCategories_Forever.lua, from
-- tools/seeds/matcats.py): its rulings land, every value is one of the fourteen category keys, and the
-- file names its build (the plan's M2). tools/seeds/test_matcats.py is the generator's own drift gate.
local T = _G.TC_TEST
local NS = T.NS
local test, assertEqual, assertTrue = T.test, T.assertEqual, T.assertTrue

-- Blizzard's own item ids (the client's DB2 data on wago.tools, product wowf).
local SMALL_EGG, RAW_SMALLFISH, MILD_SPICES, PEACEBLOOM, COPPER_ORE, COPPER_BAR = 6889, 6291, 2678, 2447, 2770, 2840

test("matcats: Small Egg → Egg", function()
    assertEqual(NS.Classify:Category(SMALL_EGG), "Egg")
end)

test("matcats: fish → Fish", function()
    assertEqual(NS.Classify:Category(RAW_SMALLFISH), "Fish")
end)

test("matcats: Mild Spices → Spice", function()
    assertEqual(NS.Classify:Category(MILD_SPICES), "Spice")
end)

test("matcats: unknown → Other", function()
    assertEqual(NS.Classify:Category(990999), "Other")
    assertEqual(NS.Classify:Category(nil), "Other")
end)

test("matcats: the subclass and name rules split Metal & Stone, and Herb stays Herb", function()
    assertEqual(NS.Classify:Category(PEACEBLOOM), "Herb")
    assertEqual(NS.Classify:Category(COPPER_ORE), "Ore")
    assertEqual(NS.Classify:Category(COPPER_BAR), "Bar")
end)

test("matcats: every seed value and subclass fallback is one of the fourteen category keys", function()
    -- red under: a ruling naming a category the bar has no slot for
    local keys = {}
    for _, k in ipairs(NS.Constants.CATEGORIES) do keys[k] = true end
    local bad, n = {}, 0
    for id, cat in pairs(NS.MAT_CATEGORIES) do
        n = n + 1
        if not keys[cat] then bad[#bad + 1] = tostring(id) .. "=" .. tostring(cat) end
    end
    for sub, cat in pairs(NS.MAT_SUBCLASS) do
        if not keys[cat] then bad[#bad + 1] = "subclass " .. tostring(sub) .. "=" .. tostring(cat) end
    end
    assertTrue(n > 300, "the seed holds the trade goods (" .. n .. ")")
    assertTrue(#bad == 0, table.concat(bad, ", "))
end)

test("matcats: the generated file names its build and bundle in its header", function()
    local f = assert(io.open("defaults/MatCategories_Forever.lua", "rb"))
    local head = f:read(2048)
    f:close()
    assertTrue(head:find("GENERATED", 1, true) ~= nil, "marked generated")
    assertTrue(head:match("Build: %d+%.%d+%.%d+%.%d+") ~= nil, "names the wowf build")
    assertTrue(head:find("docs/seed-research/", 1, true) ~= nil, "names its bundle")
end)
