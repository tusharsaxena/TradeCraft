local _, NS = ...
-- core/ForeverDBSetup.lua — NS.ForeverDB, the LibKa0s-ForeverDB-1.0 seam (library-stack-§7,
-- clients-§11; SF-DW-01, LibKa0s#105).
--
-- ForeverDB is an OPTIONAL WoW Forever data addon (`## OptionalDeps`, never `## Dependencies`): it
-- knows what the client's own data cannot, which creature drops an item and how often, and who
-- sells it. The library is the one reader of it; this addon never touches the `ForeverDB` global or
-- loads it itself. The library's scheduler loads it (some 12 MB), once a session and out of combat: a
-- few seconds after the loading screen (Classify.Schedule, modules/Classify.lua), or sooner when the
-- Recipe tree, a reagent badge or a shopping list add asks (Classify:RequestSources) (clients-§11).
--
-- The library-absent stand-in answers the all-absent values of the library's own *Degradation*
-- section (docs/api/ForeverDB/version-12.6.3.1.1.2-docs.md), member for member (minor 2's list members answer
-- `{}`, as the live ones do when ForeverDB is unavailable), so the card simply shows no
-- sources: tests/test_surface_parity.lua holds it to the live surface, and its answers to the documented
-- ones (the kit's assertDegradation).

local FDB = LibStub and LibStub("LibKa0s-ForeverDB-1.0", true)

local function none() return nil end

NS.ForeverDB = FDB or {
    Available     = function() return false, "missing" end,
    IsLoaded      = function() return false end,
    Status        = function() return { present = false, loaded = false } end,
    Meta          = none,
    NPC           = none,
    Item          = none,
    Quest         = none,
    ItemSources   = none,
    VendorPrice   = function() return nil, nil end,
    Spots         = none,
    TrainerSpells = none,
    -- minor 2 (LibKa0s v1.115.0, Item Search): the live members' answers when ForeverDB is
    -- unavailable, `{}` for a list and nil for StartsQuest.
    SearchItems   = function() return {} end,
    QuestsForItem = function() return {} end,
    RewardFrom    = function() return {} end,
    StartsQuest   = none,
    SkinnedFrom   = function() return {} end,
    -- minor 3 (LibKa0s v1.116.0, Item Search feedback): an object's name, nil when unavailable.
    Object        = none,
    -- minor 4 (LibKa0s v1.117.0, Item Search round 3): a price at one vendor, world coordinates to a
    -- map position, and ForeverDB_Full on demand, as the library's Degradation section answers them.
    VendorPriceAt = function() return nil, nil end,
    WorldToMap    = none,
    FullStatus    = function() return "missing" end,
    LoadFull      = function() return false, "missing" end,
    FullCost      = none,
    -- 7 / 7.1 (LibKa0s v1.136.0, NPC Search): the creature lookups, as the Degradation section of
    -- docs/api/ForeverDB/version-8.2.1-docs.md answers them library-absent.
    QuestsSourcingItem = function() return {} end,
    ItemVendors   = none,
    DropsOf       = function() return {}, nil end,
    SkinsInto     = function() return {}, nil end,
    VendorItems   = function() return {}, nil end,
    QuestsOf      = function() return {} end,
    SearchNPCs    = function() return {} end,
    SearchQuests  = function() return {} end,
    PrepareIndexes     = function() return false, "missing" end,
    PrepareIndexesStep = function() return false, "missing" end,
    IndexStatus   = function() return {}, { pending = false, stepping = false } end,
    -- 9.3.2 / 10 (LibKa0s v1.138.0): as the Degradation section of
    -- docs/api/ForeverDB/version-10.3.2-docs.md answers them library-absent.
    IndexReady    = function() return false, "missing" end,
    ItemSourceCounts = none,
    Services      = none,
    Rare          = none,
    Money         = none,
    ItemPrice     = none,
    Trains        = none,
    QuestInfo     = none,
    -- 8.2.1 (LibKa0s v1.137.0): the load scheduler; with no library there is nothing to load.
    LOAD_DELAY    = 5,
    ScheduleLoad  = function() return false, "missing" end,
    RequestLoad   = function() return false, "missing" end,
    LoadMoment    = function(full) return full and "never" or "use" end,
    LoadStats     = function()
        return { requests = {}, fullRequests = {}, loaded = false, fullLoaded = false }
    end,
    LoadLine      = function() return "ForeverDB load: nothing asked, nothing loaded" end,
    -- 9.2.2 (LibKa0s v1.138.0): with no library there is no waiter to withdraw.
    WithdrawLoad  = none,
    -- 11.4.3.1 (LibKa0s v1.141.0): IsToy is false library-absent, as the Degradation section of
    -- docs/api/ForeverDB/version-11.4.3.1-docs.md answers it.
    IsToy         = function() return false end,
    -- 12.5.3.1.1.1 (LibKa0s v1.148.0, #144 and #165): the shared source rules and the shared index
    -- store, as docs/api/ForeverDB/version-12.5.3.1.1.1-docs.md answers them library-absent.
    Readable          = function() return false end,
    DescribeSources   = function() return {}, { unnamed = 0, test = 0 } end,
    MergeNamedObjects = function() return {} end,
    IsTestSource      = function() return false end,
    ChanceText        = none,
    UseIndexStore     = none,
    -- 12.6.3.1.1.2 (LibKa0s v1.150.0, TradeCraft#8): who and what teaches a recipe.
    RecipeTaught      = none,
}
