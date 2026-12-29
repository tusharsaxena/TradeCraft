-- LibKa0s-Recipes-1.0 -- WoW Forever's recipe table and gathering nodes, for every Ka0s addon that
-- needs to know what a recipe takes and makes without the profession window open.
--
-- -- WHY THIS EXISTS ---------------------------------------------------------------------------
--
-- The client answers a recipe's reagents only for the open profession's learned recipes
-- (C_TradeSkillUI.GetRecipeSchematic), so a chain that crosses professions, or a recipe the player
-- has not learned, has no live answer. ForeverDB has no reagent lists. Ka0s Item Search generated
-- the table from the WoW Forever client's own DB2 on wago.tools (MIT, Blizzard game data), and Ka0s
-- TradeCraft needs the same table plus the reverse index "which recipes make this item". Both now
-- read this one copy (Ka0s TradeCraft's plan, Task 0b): the generator moved to tools/seeds/recipes.py,
-- the data to RecipesForever.lua, and Item Search's hand-curated gathering nodes to GatherNodes.lua.
--
-- -- THE RULES EVERY MEMBER OBEYS --------------------------------------------------------------
--
--   1. Lazy. Nothing is built at file load. The first recipe lookup (Get, ByReagent, ByMade, Count)
--      runs the data file's builder once, indexes what it answers, and lets the builder go; the first
--      GatherNode that needs a name does the same for the nodes. Build() reads the source's build and builds nothing.
--   2. WoW Forever only, decided by the data files at load: RecipesForever.lua and GatherNodes.lua
--      register their builders only when LibKa0s-Compat-1.0's IsForever answers true, so on any
--      other client their rows are never kept and every lookup here answers its empty form (nil,
--      0, or a fresh empty list).
--      GatherNode's object id is asked of ForeverDB at call time (minor 6), through ForeverDB's own
--      API and only while LibKa0s-ForeverDB-1.0 says it is readable: nothing is loaded and no row is kept.
--   3. Shared and read-only. Get answers the table's own record and ByReagent / ByMade the index's
--      own list, never a copy: a caller MUST NOT edit them. An empty list is the exception: a fresh
--      table each call, the caller's to keep or fill (minor 2, LKA-20; minor 1 handed out one shared
--      table that raised on `t[k] = v` but let table.insert and rawset write through to every caller).
--   4. No pcall and no raise on a bad argument: an id that is not a number, or a name that is not a
--      string, is no answer.
--   5. ByReagent and ByMade lists are in ascending spell order.
--
-- STEPPED (minor 3, LibKa0s#158). The index build is some 2 ms over the shipped table and more over a
-- larger one, in whatever frame first asks (Ka0s TradeCraft warmed it in one idle frame). IndexStep(budgetMs)
-- builds it a budget at a time instead: the data file's builder runs a part at a time (the generator
-- writes it in parts of at most 250 recipes, since the whole builder measured over the 5 ms step budget
-- offline at IR-LK-158; docs/api/Recipes/), then the recipes are walked into the two indexes and each
-- list is sorted, yielding between entries once the step's budget is spent. StartIndexing(descriptor)
-- runs those steps one a frame through LibKa0s-Stepper-1.0, and IndexReady() says whether a lookup
-- answers from a whole index without building. The lookups stay the SYNC FALLBACK: one that lands
-- before the stepped build finished finishes it in the caller's frame (going on from where the steps
-- were, never starting again), so a host that needs an answer now still gets the right one, and a host
-- that does not checks IndexReady first.
--
-- THE MACHINERY IS Stepper.Index (minor 5, LK-19B of Ka0sAddonsCommonTasks docs/2026-12-28-ISSUE_BATCH/):
-- the budget, the coroutine, the dropped job and the notice are LibKa0s-Stepper-1.0's (StepperIndex.lua),
-- and this file writes only what is read (`source`) and how it is indexed (`index`). The index steps in
-- combat (`combat = "run"`): lookups always built there, and pausing is the host's stepper's.
--
-- THE DATA SEAM (internal, `__`, not host contract). A data file sets
--   lib.__data   = { build = "<wowf build>", rows = function() return recipes end,
--                    parts = n, part = function(i, recipes) end }   -- parts and part from minor 3
-- (`part(i, t)` fills `t` with part i of n; a seam with only `rows` is built in one call)
--   lib.__gather = function() return { [nodeName] = { prof =, skill = } } end
-- and clears lib.__built / lib.__gatherBuilt, so a newer data file loaded after a lookup is indexed
-- again. The kit's testkit/mock_recipes.lua installs its invented fixture through the same fields.
-- `lib.__built` is the finished index and `lib.__job` is non-nil exactly while a build is under way;
-- with both nil the next step or lookup starts over, whatever Stepper.Index still holds.
--
-- THE LOAD-TIME NOTICE (minor 4). The build is one shared job however many steppers advance it, and
-- the sync fallback finishes the same job, so two hosts' steppers, or a stepper and a lookup, announce
-- it once: the index carries the shared Announce job "recipes". A job dropped (its data swapped) or
-- raising is dropped unprinted. With no Announce host registered, only the Active guard is read.
--
-- Depends on LibStub, LibKa0s-Core-1.0 (the floor, no member called) and LibKa0s-Stepper-1.0 with
-- `Index` (from minor 5: a payload without StepperIndex.lua registers no Recipes). No frames, no events,
-- no client API read here; the data files read LibKa0s-Compat-1.0 once at load.

local core = LibStub and LibStub("LibKa0s-Core-1.0", true)
local NEEDS_CORE = 1
if not core or (core.MINOR or 0) < NEEDS_CORE then return end   -- no NewLibrary; module absent

local Stepper = LibStub("LibKa0s-Stepper-1.0", true)
if not Stepper or type(Stepper.Index) ~= "table" then return end

local MAJOR, MINOR = "LibKa0s-Recipes-1.0", 6
-- Minor 2 (LKA-20): an empty list is a fresh table each call.
-- Minor 3 (LibKa0s#158, IR-LK-158 of Ka0sAddonsCommonTasks docs/2026-12-21-IS_REDESIGN_LK140/): the
-- stepped index build, IndexStep, IndexReady and StartIndexing.
-- Minor 4 (LN-LK-01 of Ka0sAddonsCommonTasks docs/2026-12-23-LOAD_NOTICES/): the index build is
-- announced through LibKa0s-Stepper-1.0's Announce as the shared job "recipes" (THE LOAD-TIME NOTICE).
-- Minor 5 (LK-19B, SearchMaster#19): the build runs on Stepper.Index; no answer changed. And
-- GatherKind (LK-144B, LibKa0s#144), unreleased between them, so one minor.
-- Minor 6 (LK-176, LibKa0s#176): GatherNode takes an object id and asks ForeverDB for it first.
local lib = LibStub:NewLibrary(MAJOR, MINOR)
if not lib then return end

lib.MAJOR, lib.MINOR = MAJOR, MINOR

lib.MODULES = lib.MODULES or {}
lib.MODULES.Recipes = MINOR

--- A colon call (`R:Get(x)`) hands the library as the first argument: drop it.
local function unself(a, ...)
  if a == lib then return (...) end
  return a
end

local STEP_NAME = "LibKa0s-Recipes index"

local function push(index, key, spell)
  local list = index[key]
  if not list then list = {}; index[key] = list end
  list[#list + 1] = spell
end

local function sortAll(map, tick)
  for _, list in pairs(map) do
    if #list > 1 then table.sort(list) end
    tick()
  end
end

--- Whether data seam `d` can build: a builder in parts (`part`, `parts`) or in one call (`rows`).
local function canBuild(d)
  return type(d) == "table" and (type(d.rows) == "function"
    or (type(d.part) == "function" and type(d.parts) == "number"))
end

-- The data seam whose builder was run and let go: it can build no more, but its index is still under way.
local taken

--- The recipe table `d`'s builder answers: part by part when the data file is in parts (a tick
--- between parts, so a stepped build yields between them), else its one call. Lets the builder go
--- once it answered.
local function rowsOf(d, tick)
  local recipes
  if type(d.part) == "function" and type(d.parts) == "number" then
    local part = d.part
    recipes = {}
    for i = 1, d.parts do
      part(i, recipes)
      tick(true)
    end
  else
    recipes = d.rows()
    tick(true)
  end
  d.rows, d.part, taken = nil, nil, d   -- let the builder go
  return type(recipes) == "table" and recipes or {}
end

--- The indexes over the recipes `d`'s builder answers: by reagent and by made item, each list in
--- ascending spell order. Ticks between entries.
local function index(d, tick)
  local recipes = rowsOf(d, tick)
  local byReagent, byMade, count = {}, {}, 0
  for spell, rec in pairs(recipes) do
    if type(spell) == "number" and type(rec) == "table" then
      count = count + 1
      if type(rec.reagents) == "table" then
        for item in pairs(rec.reagents) do push(byReagent, item, spell) end
      end
      if rec.made ~= nil then push(byMade, rec.made, spell) end
    end
    tick()
  end
  sortAll(byReagent, tick)
  sortAll(byMade, tick)
  return { recipes = recipes, byReagent = byReagent, byMade = byMade, count = count }, count
end

--- The data seam registered now when its index can be built or is being built, else false.
local function source()
  local d = lib.__data
  return type(d) == "table" and (d == taken or canBuild(d)) and d or false
end

local indexer = Stepper.Index:New{
  name = STEP_NAME, announce = "recipes", combat = "run",
  sources = function() return { source() } end,
  build = function(src, tick) return index(src[1], tick) end,
}
lib.__job = nil   -- an older copy's job is not this index's

--- Start over when neither a finished index nor a job stands on `lib`: a data file, the kit's fake or a
--- test cleared them.
local function sync()
  if lib.__built or lib.__job then return end
  taken = nil
  indexer:Reset()
end

--- Go forward by `fn` (Step or Finish) and put what it left on `lib`. A build that raises leaves
--- neither field set.
local function run(fn, arg)
  sync()
  lib.__job = nil
  fn(indexer, arg)
  local s = indexer:Status()
  if s.pending then lib.__job = indexer; return end
  local b = s.current and indexer:Get()
  if b then b.steps, lib.__built = s.steps, b end
end

--- The built recipe indexes, building them now when they are not (or finishing a stepped build
--- in this frame, from where its steps were); nil when no data file registered.
local function built()
  if not lib.__built then run(indexer.Finish) end
  return lib.__built
end

local function nodes()
  local n = lib.__gatherBuilt
  if n then return n end
  local g = lib.__gather
  if type(g) ~= "function" then return nil end
  n = g()
  lib.__gather = nil   -- let the builder go
  n = type(n) == "table" and n or {}
  lib.__gatherBuilt = n
  return n
end

local function listFrom(field, id)
  if type(id) ~= "number" then return {} end
  local b = built()
  return b and b[field][id] or {}
end

--- The wowf build the data was generated from, or nil when no data file registered. Builds nothing.
function lib.Build()
  local d = lib.__data
  return type(d) == "table" and type(d.build) == "string" and d.build or nil
end

--- The recipe record for `spell`, or nil: `{ skillLine, skillLines?, min, yellow, gray, made?,
--- madeMin?, madeMax?, name?, taught?, taughtBy?, reagents = { [item] = count } }`. Shared: read only.
function lib.Get(...)
  local spell = unself(...)
  if type(spell) ~= "number" then return nil end
  local b = built()
  return b and b.recipes[spell] or nil
end

--- The spells that use `item` as a reagent, ascending; a fresh empty list when none.
function lib.ByReagent(...)
  return listFrom("byReagent", unself(...))
end

--- The spells whose `made` is `item`, ascending; a fresh empty list when none.
function lib.ByMade(...)
  return listFrom("byMade", unself(...))
end

--- The curated node named `name`, or nil.
local function listedNode(name)
  if type(name) ~= "string" then return nil end
  local n = nodes()
  return n and n[name] or nil
end

--- ForeverDB's own node for object `id` (`{ kind, skill, ... }`, its API's copy), or nil: a bad id, an id
--- it has no node for, a ForeverDB that is not loaded or too old to say, or any client but WoW Forever.
local function liveNode(id)
  if type(id) ~= "number" then return nil end
  local fdb = LibStub("LibKa0s-ForeverDB-1.0", true)
  if not (fdb and type(fdb.Readable) == "function" and fdb.Readable()) then return nil end
  local api = ForeverDBAPI
  if type(api) ~= "table" or type(api.GetGatherNode) ~= "function" then return nil end
  local node = api.GetGatherNode(id)
  return type(node) == "table" and node or nil
end

-- ForeverDB's kind letters. A fishing pool ("f") is no node here, as in the list.
local LIVE_PROF = { h = "herbalism", m = "mining" }
local FISHING_POOL = "f"

--- The gathering node named `name` (the object's English name), or nil: `{ prof = "herbalism" |
--- "mining", skill = n }`. Shared: read only.
---
--- With `id`, the object's id, and ForeverDB loaded, `prof` and `skill` are ForeverDB's, and what it
--- lacks is the curated list's by name, field by field (minor 6). `skill` is then nil when neither knows
--- it. The list lends its skill only to a node of its own profession. A fishing pool, or an id
--- ForeverDB has no node for, answers by name alone. Never loads ForeverDB.
--- @param name string|nil
--- @param id number|nil
--- @return table|nil
function lib.GatherNode(...)
  local name, id = ...
  if name == lib then name, id = select(2, ...) end   -- a colon call (unself keeps one argument)
  local live, listed = liveNode(id), listedNode(name)
  if not live or live.kind == FISHING_POOL then return listed end
  local prof = LIVE_PROF[live.kind] or (listed and listed.prof)
  if not prof then return nil end
  local skill = type(live.skill) == "number" and live.skill >= 1 and live.skill or nil
  if not skill and listed and listed.prof == prof then skill = listed.skill end
  return { prof = prof, skill = skill }
end

local FISHING_NAMES = { ["Floating Wreckage"] = true, ["Floating Debris"] = true, ["Oil Spill"] = true,
  ["Patch of Elemental Water"] = true }
local MINING_WORDS = { "Vein", "Deposit", "Obsidian Chunk" }
local TRADE_CLASS, HERB_SUBCLASS, QUEST_CLASS = 7, 9, 12   -- item classes (Enum.ItemClass) and a subclass

local function isFishing(name, item)
  if name:find("School", 1, true) or FISHING_NAMES[name] then return true end
  return name:find("Pool", 1, true) ~= nil and not (item and item.classID == QUEST_CLASS)
end

local function isMining(name)
  for _, word in ipairs(MINING_WORDS) do
    if name:find(word, 1, true) then return true end
  end
  return false
end

local function isHerbItem(name, item)
  return item ~= nil and item.classID == TRADE_CLASS and item.subclassID == HERB_SUBCLASS and item.name == name
end

local function professionOf(name, item, node)
  if isFishing(name, item) then return "fishing" end
  if isMining(name) then return "mining" end
  if (node and node.prof == "herbalism") or isHerbItem(name, item) then return "herbalism" end
  return nil
end

local function skillOf(node, prof)
  if not (node and prof and node.prof == prof) then return nil end
  return type(node.skill) == "number" and node.skill or nil
end

--- What gathering an object is, and the skill it needs: `prof, skill` (exactly two values). `prof` is
--- `"fishing"`, `"mining"`, `"herbalism"` or nil for a chest, a crate and anything else; `skill` the
--- curated node's minimum when the node is of that profession, else nil (LK-144B, LibKa0s#144; the rules
--- are Ka0s Search Master's).
---
--- By the object's English name: fishing for a School, a Floating Wreckage or Debris, an Oil Spill, a
--- Patch of Elemental Water, or a Pool unless the item is a quest item; mining for a Vein, a Deposit or an
--- Obsidian Chunk; herbalism for a herb GatherNode knows. `item`, the item it was found under, is
--- optional: a trade good of the herb subclass with the object's own name makes it herbalism. A curated
--- mining node with none of the three words in its name is not told apart, and answers nil.
---
--- The one lookup that answers on every client: the name rules read no table. Only the herb list and
--- `skill` need WoW Forever's.
--- @param name string|nil
--- @param item table|nil `{ name, classID, subclassID }`
--- @return string|nil prof, number|nil skill
function lib.GatherKind(...)
  local name, item = ...
  if name == lib then name, item = select(2, ...) end   -- a colon call (unself keeps one argument)
  if type(name) ~= "string" or name == "" then return nil, nil end
  if type(item) ~= "table" then item = nil end
  local node = lib.GatherNode(name)
  local prof = professionOf(name, item, node)
  return prof, skillOf(node, prof)
end

--- The number of recipes in the table; 0 when no data file registered.
function lib.Count()
  local b = built()
  return b and b.count or 0
end

-- -- the stepped build (minor 3, LibKa0s#158) -----------------------------------------------------

--- Advance the index build by one step of about `budgetMs` (default 5, the owner's step budget):
--- `done, reason` (exactly two values). `true, nil` once the indexes are built, or when no data file
--- registered (every lookup answers its empty form at once); `false, "pending"` while work remains.
--- The first step runs the data file's builder (one call, it cannot yield) and goes on while budget
--- is left. A Stepper step: `step = R.IndexStep` takes (budgetMs, stepper) and answers done first.
--- @param budgetMs number|nil
--- @return boolean done, string|nil reason
function lib.IndexStep(...)
  local budgetMs = unself(...)
  if lib.__built then return true, nil end
  run(indexer.Step, (type(budgetMs) == "number" and budgetMs > 0) and budgetMs or 5)
  if lib.__job then return false, "pending" end
  return true, nil
end

--- Whether a lookup answers from a whole index without building: `ready, reason` (exactly two
--- values). `true, nil` when built, or when no data file registered (the lookups answer empty at
--- once); `false, "pending"` while a stepped build is under way; `false, "unbuilt"` before any.
--- Never builds. A lookup on a false answer builds (or finishes) the index in the caller's frame.
--- @return boolean ready, string|nil reason
function lib.IndexReady()
  if lib.__built then return true, nil end
  sync()
  local ready, reason = indexer:Ready()
  if reason ~= "pending" then lib.__job = nil end   -- a job on other data was dropped
  return ready, reason
end

--- Build the index a step a frame through LibKa0s-Stepper-1.0: a new stepper, started, whose step is
--- IndexStep. `descriptor` (optional) passes `name`, `budget`, `combat`, `lifecycle`, `onDone` and
--- `debug` to the stepper (Stepper's own descriptor fields; `name` defaults to "LibKa0s-Recipes
--- index"). Answers the stepper (the host's standDown cancels it), or nil when the index is ready
--- already (IndexReady true: `onDone` is not called). The build is
--- one shared job: two hosts' steppers advance the same build, and each finishes once it is built.
--- @param descriptor table|nil
--- @return table|nil stepper
function lib.StartIndexing(...)
  local d = unself(...)
  d = type(d) == "table" and d or {}
  if lib.IndexReady() then return nil end
  local st = Stepper:New({
    name = type(d.name) == "string" and d.name or STEP_NAME, step = lib.IndexStep, budget = d.budget,
    combat = d.combat, lifecycle = d.lifecycle, onDone = d.onDone, debug = d.debug,
  })
  st:Start()
  return st
end
