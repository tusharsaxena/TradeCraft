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
--      GatherNode does the same for the nodes. Build() reads the source's build and builds nothing.
--   2. WoW Forever only, decided by the data files at load: RecipesForever.lua and GatherNodes.lua
--      register their builders only when LibKa0s-Compat-1.0's IsForever answers true, so on any
--      other client their rows are never kept and every lookup here answers its empty form (nil,
--      0, or a fresh empty list).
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
-- list is sorted, yielding between entries once the step's budget is spent. StartIndexing(descriptor) runs those steps one a frame through LibKa0s-Stepper-1.0, and
-- IndexReady() says whether a lookup answers from a whole index without building. The lookups stay
-- the SYNC FALLBACK: one that lands before the stepped build finished finishes it in the caller's
-- frame (going on from where the steps were, never starting again), so a host that needs an answer
-- now still gets the right one, and a host that does not checks IndexReady first.
--
-- THE DATA SEAM (internal, `__`, not host contract). A data file sets
--   lib.__data   = { build = "<wowf build>", rows = function() return recipes end,
--                    parts = n, part = function(i, recipes) end }   -- parts and part from minor 3
-- (`part(i, t)` fills `t` with part i of n; a seam with only `rows` is built in one call)
--   lib.__gather = function() return { [nodeName] = { prof =, skill = } } end
-- and clears lib.__built / lib.__gatherBuilt, so a newer data file loaded after a lookup is indexed
-- again. The kit's testkit/mock_recipes.lua installs its invented fixture through the same fields.
--
-- THE LOAD-TIME NOTICE (minor 4). The build is one shared job however many steppers advance it, and
-- the sync fallback finishes the same job, so the job itself is the seam for the owner's chat notice:
-- its creation begins the shared Announce job "recipes" (LibKa0s-Stepper-1.0 minor 2, resolved at
-- call time, no floor) and its finish (lib.__built set) ends it with the steps it took; a job dropped
-- (its data swapped) or raising is dropped unprinted. Two hosts' steppers, or a stepper and a lookup,
-- therefore announce it once. With no Announce host registered, only the Active guard is read.
--
-- Depends on LibStub and LibKa0s-Core-1.0 (the floor, no member called). No frames, no events, no
-- client API read here; the data files read LibKa0s-Compat-1.0 once at load. `debugprofilestop` is
-- read bare at call time, to bound a step, and LibKa0s-Stepper-1.0 resolved (no floor) by
-- StartIndexing alone.

local core = LibStub and LibStub("LibKa0s-Core-1.0", true)
local NEEDS_CORE = 1
if not core or (core.MINOR or 0) < NEEDS_CORE then return end   -- no NewLibrary; module absent

local MAJOR, MINOR = "LibKa0s-Recipes-1.0", 4
-- Minor 2 (LKA-20): an empty list is a fresh table each call.
-- Minor 3 (LibKa0s#158, IR-LK-158 of Ka0sAddonsCommonTasks docs/2026-12-21-IS_REDESIGN_LK140/): the
-- stepped index build, IndexStep, IndexReady and StartIndexing.
-- Minor 4 (LN-LK-01 of Ka0sAddonsCommonTasks docs/2026-12-23-LOAD_NOTICES/): the index build is
-- announced through LibKa0s-Stepper-1.0's Announce as the shared job "recipes" (THE LOAD-TIME NOTICE).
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

local CHECK_EVERY = 64      -- entries between clock reads while a step runs
local ENTRIES_PER_MS = 200  -- with no debugprofilestop, a step of `budgetMs` handles this many per ms
local STEP_NAME = "LibKa0s-Recipes index"

-- The step running now, or nil for a build in one go (the sync fallback), which never yields.
local slice

--- One unit of the build's work. A stepped build yields here once its step's budget is spent; a
--- build in one go never does. Called only from Lua loop bodies, never inside table.sort. `heavy`
--- (a builder part, some hundreds of entries' work) reads the clock at once rather than at the
--- next CHECK_EVERY.
local function tick(heavy)
  local s = slice
  if not s then return end
  local n = s.n + 1
  s.n = n
  if n < s.at and not (heavy and s.clock) then return end
  if s.clock then
    s.at = n + CHECK_EVERY
    if s.clock() < s.deadline then return end
  end
  coroutine.yield()
end

local function push(index, key, spell)
  local list = index[key]
  if not list then list = {}; index[key] = list end
  list[#list + 1] = spell
end

local function sortAll(index)
  for _, list in pairs(index) do
    if #list > 1 then table.sort(list) end
    tick()
  end
end

--- Whether data seam `d` can build: a builder in parts (`part`, `parts`) or in one call (`rows`).
local function canBuild(d)
  return type(d) == "table" and (type(d.rows) == "function"
    or (type(d.part) == "function" and type(d.parts) == "number"))
end

--- The recipe table `d`'s builder answers: part by part when the data file is in parts (a tick
--- between parts, so a stepped build yields between them), else its one call. Lets the builder go
--- once it answered.
local function rowsOf(d)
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
  d.rows, d.part = nil, nil   -- let the builder go
  return type(recipes) == "table" and recipes or {}
end

--- The indexes over the recipes `d`'s builder answers: by reagent and by made item, each list in
--- ascending spell order. Ticks between entries.
local function index(d)
  local recipes = rowsOf(d)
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
  sortAll(byReagent)
  sortAll(byMade)
  return { recipes = recipes, byReagent = byReagent, byMade = byMade, count = count }
end

--- The live announcer when a host is registered, else nil (LibKa0s-Stepper-1.0 minor 2's Announce).
local function announcer()
  local S = LibStub("LibKa0s-Stepper-1.0", true)
  local A = S and S.Announce
  if type(A) == "table" and type(A.Active) == "function" and A:Active() then return A end
  return nil
end

local NOTICE = "recipes"

--- Drop `job`'s notice unprinted, when it began one.
local function noticeDrop(job)
  if not job.announced then return end
  job.announced = false
  local A = announcer()
  if A then A:Drop(nil, NOTICE) end
end

--- The build under way for the data registered now, or nil. A job for a data table no longer
--- registered (a newer data file, or the kit's fake swapped in or out) is dropped.
local function currentJob()
  local job = lib.__job
  if not job then return nil end
  if job.data ~= lib.__data then lib.__job = nil; noticeDrop(job); return nil end
  return job
end

--- The job for the data registered now, started when none runs; nil when nothing can build.
local function jobFor()
  local job = currentJob()
  if job then return job end
  local d = lib.__data
  if not canBuild(d) then return nil end
  job = { data = d, steps = 0 }
  job.co = coroutine.create(function() return index(d) end)
  lib.__job = job
  local A = announcer()
  job.announced = A ~= nil and A:Begin(nil, NOTICE) == true
  return job
end

--- Run the job until it finishes or yields (under `slice`): true when it finished and is kept.
local function advance(job)
  local ok, b = coroutine.resume(job.co)
  job.steps = job.steps + 1
  if not ok then lib.__job, slice = nil, nil; noticeDrop(job); error(b, 0) end
  if coroutine.status(job.co) ~= "dead" then return false end
  lib.__job = nil
  b.steps = job.steps
  lib.__built = b
  if job.announced then
    job.announced = false
    local A = announcer()
    if A then A:End(nil, NOTICE, { steps = job.steps }) end
  end
  return true
end

--- The built recipe indexes, building them now when they are not (or finishing a stepped build
--- in this frame, from where its steps were); nil when no data file registered.
local function built()
  local b = lib.__built
  if b then return b end
  local job = jobFor()
  if not job then return nil end
  local saved = slice
  slice = nil
  advance(job)
  slice = saved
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

--- The gathering node named `name` (the object's English name), or nil: `{ prof = "herbalism" |
--- "mining", skill = n }`. Shared: read only.
function lib.GatherNode(...)
  local name = unself(...)
  if type(name) ~= "string" then return nil end
  local n = nodes()
  return n and n[name] or nil
end

--- The number of recipes in the table; 0 when no data file registered.
function lib.Count()
  local b = built()
  return b and b.count or 0
end

-- -- the stepped build (minor 3, LibKa0s#158) -----------------------------------------------------

--- A step's budget: `budgetMs` of debugprofilestop time, or without the clock that many times
--- ENTRIES_PER_MS entries (at least one).
local function newSlice(budgetMs)
  local clock = debugprofilestop
  clock = type(clock) == "function" and clock or nil
  local quota = math.max(1, math.floor(budgetMs * ENTRIES_PER_MS))
  return { clock = clock, deadline = clock and clock() + budgetMs, n = 0, quota = quota,
    at = clock and CHECK_EVERY or quota }
end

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
  local job = jobFor()
  if not job then return true, nil end
  budgetMs = (type(budgetMs) == "number" and budgetMs > 0) and budgetMs or 5
  slice = newSlice(budgetMs)
  local done = advance(job)
  slice = nil
  if done then return true, nil end
  return false, "pending"
end

--- Whether a lookup answers from a whole index without building: `ready, reason` (exactly two
--- values). `true, nil` when built, or when no data file registered (the lookups answer empty at
--- once); `false, "pending"` while a stepped build is under way; `false, "unbuilt"` before any.
--- Never builds. A lookup on a false answer builds (or finishes) the index in the caller's frame.
--- @return boolean ready, string|nil reason
function lib.IndexReady()
  if lib.__built then return true, nil end
  if currentJob() then return false, "pending" end
  if not canBuild(lib.__data) then return true, nil end
  return false, "unbuilt"
end

--- Build the index a step a frame through LibKa0s-Stepper-1.0: a new stepper, started, whose step is
--- IndexStep. `descriptor` (optional) passes `name`, `budget`, `combat`, `lifecycle`, `onDone` and
--- `debug` to the stepper (Stepper's own descriptor fields; `name` defaults to "LibKa0s-Recipes
--- index"). Answers the stepper (the host's standDown cancels it), or nil when the index is ready
--- already (IndexReady true: `onDone` is not called) or the Stepper major is not loaded. The build is
--- one shared job: two hosts' steppers advance the same build, and each finishes once it is built.
--- @param descriptor table|nil
--- @return table|nil stepper
function lib.StartIndexing(...)
  local d = unself(...)
  d = type(d) == "table" and d or {}
  if lib.IndexReady() then return nil end
  local Stepper = LibStub("LibKa0s-Stepper-1.0", true)
  if not (Stepper and type(Stepper.New) == "function") then return nil end
  local st = Stepper:New({
    name = type(d.name) == "string" and d.name or STEP_NAME, step = lib.IndexStep, budget = d.budget,
    combat = d.combat, lifecycle = d.lifecycle, onDone = d.onDone, debug = d.debug,
  })
  st:Start()
  return st
end
