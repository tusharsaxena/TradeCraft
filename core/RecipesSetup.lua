local _, NS = ...
-- core/RecipesSetup.lua — NS.Recipes, the LibKa0s-Recipes-1.0 seam (library-stack-§7; the plan's M2).
--
-- WoW Forever's recipe table as data: what each recipe takes and makes, with madeMin / madeMax,
-- and the reverse indexes ByReagent and ByMade. The library builds its indexes lazily on the first
-- lookup, so nothing here costs anything at load. The open profession's live schematic beats this
-- table for that profession (modules/RecipeFacts.lua); this table answers everything else.
--
-- The library-absent stand-in answers exactly the library's own empty forms
-- (docs/api/Recipes/version-1.1.1-docs.md in LibKa0s, rule 2): Build → nil, Count → 0, Get and
-- GatherNode → nil, ByReagent and ByMade → the one shared, read-only empty list.
-- tests/test_surface_parity.lua holds it to the live surface.

local R = LibStub and LibStub("LibKa0s-Recipes-1.0", true)

local EMPTY = setmetatable({}, {
    __newindex = function() error("LibKa0s-Recipes-1.0: an empty answer is shared and read-only", 2) end,
    __metatable = false,
})

local function none() return nil end
local function empty() return EMPTY end

NS.Recipes = R or {
    Build      = none,
    Get        = none,
    ByReagent  = empty,
    ByMade     = empty,
    GatherNode = none,
    Count      = function() return 0 end,
    -- 3 (LibKa0s v1.138.0): no data file is a built index, as the library answers one.
    IndexStep     = function() return true, nil end,
    IndexReady    = function() return true, nil end,
    StartIndexing = none,
    -- 5 (LibKa0s v1.148.0, #144): what a node's name says it is gathered with.
    GatherKind = none,
}
