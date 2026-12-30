-- LibKa0s-ForeverDB-1.0 -- ForeverDBCreatures.lua: what ForeverDB knows about a creature, and the
-- quest, vendor and trainer facts a creature view reads.
--
-- -- WHY IT IS A FILE OF ITS OWN AND NOT MORE OF ForeverDB.lua -------------------------------------
--
-- NPC Search (ItemSearch#10, Ka0sAddonsCommonTasks docs/2026-12-18-NPC_SEARCH/) asks the database
-- the item lookups' questions the other way round: not "who drops this item" but "what does this
-- creature drop", what quests it gives, ends or is killed for, what it sells, trains and skins into,
-- what a kill is worth. ForeverDB.lua's band disposition (docs/automated-tests/RESULTS.md) re-checks
-- that file at the next minor that adds a public member, so the members live here, a secondary file
-- on the same major paired on the shell's minor the way CalloutRoute.lua is on Callout's: a lookup
-- from one vendored copy never pairs with a shell from another without saying so.
--
-- WHAT CROSSES THE CUT. ForeverDB.lua (minor 7 or later) publishes `lib.__fdbKit`, its private
-- readers: the guarded table and row reads, the Full-first row read, the flat pair reader, the
-- chance order, the search matcher and the `qx` positions by name. This file reads ForeverDB only
-- through them, so the shell's six rules hold here unchanged (the first lookup loads through
-- Available(), Forever only, bare call-time globals, no pcall, fresh tables, plain-number ids) and
-- the positions of the tables the shell reads stay named in one place. The tables only this file
-- reads (`nsvc`, `gold`, `iprice`, `rarenpc`, `trainer`, `recipe`, `spell`, `qflag`, `qgone`, `qrw`,
-- `vlim`) are named here. It sets `lib.__resetCreatures`, which the shell's `__reset` calls.
--
-- -- THE REVERSE INDEXES ------------------------------------------------------------------------
--
-- ForeverDB keys its source tables by item (`drop[item] = { npc, chance, ... }`), so "what does this
-- creature drop" is a scan of the whole table. Each such question has an index, built ONCE, on the
-- first call that needs it, and kept with the identity of every table it was built from: a database
-- the client swapped in, or ForeverDB_Full loaded (whose rows the source indexes prefer, as the
-- shell's lookups do from its minor 5), builds it afresh at the next call. A build is NEVER made in
-- a combat lockdown: a call that would build one in combat answers as if ForeverDB were unavailable
-- (an empty list, its origin nil) and builds nothing, so the next call out of combat builds it. An
-- index already built answers in combat. PrepareIndexes() builds every one at a moment the host
-- chooses (never inside a tooltip's post call), and IndexStatus() answers what each build cost.
--
-- STEPPED (NS-FIX-2). Over ForeverDB_Full the `drops` build is some 1.7 million pairs, most of a
-- second in one frame. PrepareIndexesStep(budgetMs) runs the builds a budget at a time, never loads
-- ForeverDB, and the first call opts the host in: from then on no lookup builds, it answers from the
-- index last built (even one built for older tables) or as unavailable before one. `drops` and `skins`
-- keep one packed number per entry (packPair) rather than three slots, a third of the memory, with
-- every answer unchanged. The machinery (the identity check, the coroutine, the budget) is
-- LibKa0s-Stepper-1.0's `Stepper.Index` from minor 5: one object an index, sharing one slice a step.
--
-- KEPT (minor 5, SearchMaster#19). In the installed data ForeverDB_Full's `skin` and `vend` hold exactly
-- the base's rows. When Full arrives over a base index of either, the two tables are compared cell for
-- cell, stepped, and the index is kept when they are equal: never because a version text matched. A
-- kept index answers "full" for a creature that has rows, as a rebuilt one would, since each of its
-- rows is then Full's too. `drops` has no such path and none that adds only Full's new pairs: nine
-- pairs in ten are new, and checking the rest cost what a rebuild does (docs/api/ForeverDB/).
--
-- SAVED (minor 5, SearchMaster#19). With a store (ForeverDBStore.lua's UseIndexStore), an index with
-- nothing built is read from it before it is built, and PrepareIndexesStep ends by writing what it built
-- from the base's tables. A saved `drops` or `skins` keeps each creature's entries as the line they were
-- written in until that creature is asked for (entriesOf).
--
-- ITEM NAMES (minor 3, LibKa0s#156). The shell's SearchItems name index over `item` (some 45 ms in
-- one frame offline) is `itemNames` here, built by the same stepped name index as `npcNames`. Before
-- a host steps, SearchItems is exactly the shell's: it builds its own index on first use (in combat
-- too, as it always has), and reads this one only when PrepareIndexes built it for the `item` table
-- read now; a build here takes the shell's index over when it is current, so there is never a second
-- copy. Once a host steps, SearchItems answers from the stepped index alone (the digits query's id
-- row first, as SearchNPCs does), and IndexReady("itemNames") says when that index is there.
--
-- THE LOAD-TIME NOTICE (minor 4). PrepareIndexesStep is the one way any host steps these builds, so it
-- is the seam for the owner's chat notice (LibKa0s-Stepper-1.0 minor 2's Announce, resolved at call
-- time, no floor): the first step that finds work begins the shared job "creatures" (or
-- "creaturesRebuild" when some index was already built, the rebuild after ForeverDB_Full came in), and
-- the step that answers done ends it with the number of steps that did work. A step taken while no
-- Announce host is registered reads nothing more than the Active guard; when Begin found no host to
-- attribute the job to, the cycle is not retried until it is done. PrepareIndexes (one go) and a
-- lookup's own build are not announced: neither is load-time work.
--
-- Depends on the ForeverDB shell (ForeverDB.lua minor 7's `lib.__fdbKit`) and, from minor 5, on
-- LibKa0s-Stepper-1.0 with `Index`; a payload without this file, or without that one, has the shell's
-- members and none of these.

local lib = LibStub and LibStub("LibKa0s-ForeverDB-1.0", true)
if not lib or type(lib.__fdbKit) ~= "table" then return end

local Stepper = LibStub("LibKa0s-Stepper-1.0", true)
if not Stepper or type(Stepper.Index) ~= "table" then return end

local CREATURES_MINOR = 6
-- Minor 1: DropsOf, QuestsOf, SearchNPCs, SearchQuests, VendorItems, Services, Rare, Money,
-- ItemPrice, Trains, SkinsInto, QuestInfo, PrepareIndexes, PrepareIndexesStep and IndexStatus
-- (NS-LK-01 and NS-FIX-2, ItemSearch#10; unreleased between them, so one minor).
-- Minor 2 (PL-LK-R of Ka0sAddonsCommonTasks docs/2026-12-19-PERF_LOADS_WINDOWS/): a stepped build
-- sorts the name indexes' ids in runs it merges a tick an entry, and steps the shell's item ->
-- quests index, so neither holds a step of its own (some 7 ms each, over the owner's 5 ms a step).
-- Minor 3 (LibKa0s#156, IR-LK-156 of Ka0sAddonsCommonTasks docs/2026-12-21-IS_REDESIGN_LK140/): the
-- item-name index joins the stepped builds as `itemNames`, the shell's SearchItems reads it through
-- the private `lib.__itemNamesIndex` once a host has stepped, and IndexReady(name) says whether a
-- lookup over an index answers from a whole one now (a host's "Indexing...").
-- Minor 4 (LN-LK-01 of Ka0sAddonsCommonTasks docs/2026-12-23-LOAD_NOTICES/): the stepped build is
-- announced through LibKa0s-Stepper-1.0's Announce (THE LOAD-TIME NOTICE).
-- Minor 5 (LK-19C of Ka0sAddonsCommonTasks docs/2026-12-28-ISSUE_BATCH/): the builds run on Stepper.Index,
-- `skins` and `vendors` are kept when Full holds the base's rows (KEPT), IndexStatus() says `how`, and
-- (LK-19D) the indexes are read from and written to the host's store (SAVED).
-- Minor 6 (LK-01, TradeCraft#8): RecipeTaught, who and what teaches a recipe.
-- Paired on the SHELL's minor as well as this file's own, as CalloutRoute.lua is.
if lib.__creaturesMinor and lib.__creaturesMinor >= CREATURES_MINOR
  and lib.__creaturesShellMinor == lib.MINOR then return end
lib.__creaturesMinor      = CREATURES_MINOR
lib.__creaturesShellMinor = lib.MINOR

lib.MODULES = lib.MODULES or {}
lib.MODULES.ForeverDBCreatures = CREATURES_MINOR

local kit = lib.__fdbKit
local num, str, id, copper, mask = kit.num, kit.str, kit.id, kit.copper, kit.mask
local tbl, row, fullTbl, fullLoaded = kit.tbl, kit.row, kit.fullTbl, kit.fullLoaded
local sourceRow, vendorEntry, byChance = kit.sourceRow, kit.vendorEntry, kit.byChance
local QX = kit.QX

-- -- plain reads --------------------------------------------------------------------------------

--- `fn` over each id a list holds, in order, once each; a value that is not an id is skipped.
local function eachId(list, fn)
  if type(list) ~= "table" then return end
  local seen = {}
  for _, v in ipairs(list) do
    v = id(v)
    if v and not seen[v] then seen[v] = true; fn(v) end
  end
end

--- A string value of table `name` at `key`: ForeverDB_Full's when `full` and it has a string there,
--- else the base's; nil when neither is a non-empty string.
local function letters(name, key, full)
  local F = full and fullTbl(name)
  local v = F and F[key]
  if str(v) then return v end
  local t = tbl(name)
  v = t and t[key]
  return str(v)
end

--- An item's `{ name, quality }` off the base `item` table, each nil when unknown.
local function itemFacts(itemID)
  local r = row("item", itemID)
  return r and str(r[1]) or nil, r and num(r[2]) or nil
end

local function npcName(npcID)
  local r = row("npc", npcID)
  return r and str(r[1]) or nil
end

local function objectName(objectID)
  local r = row("obj", objectID)
  return r and str(r[1]) or nil
end

-- -- the reverse indexes -------------------------------------------------------------------------

local indexes = {}       -- [index name] = its Stepper.Index; `questIndexer`, private, is the shell's
local questIndexer
local origins = {}       -- [index name] = "full" when the build (or the comparison) read Full's table
local keptOverFull = {}  -- [index name] = true while a base index is kept because Full's rows equal it
local stepping = false   -- a host called PrepareIndexesStep: from then on no lookup builds
local notice = nil       -- the stepped cycle's Announce job key, false when no host took it, nil before
local noticeSteps = 0    -- the steps that did work in the announced cycle
local cycleKey = nil     -- the key a stepped cycle's notice will use; nil between cycles

function lib.__resetCreatures()
  for _, index in pairs(indexes) do index:Reset() end
  questIndexer:Reset()
  origins, keptOverFull, stepping = {}, {}, false
  notice, noticeSteps, cycleKey = nil, 0, nil
  if type(lib.__resetStore) == "function" then lib.__resetStore() end
end

local floor = math.floor
local SCALE = kit.CHANCE_SCALE
local PACK = 32768          -- an entry is item * PACK + chanceCode * 2 + fromFull (0 or 1)
local PACK_ITEM_MAX = 2 ^ 37  -- every item below it packs exactly (item * PACK < 2^53)
local TICK_PAIRS = 64       -- pairs of one list read between two ticks
local SORT_RUN = 256        -- a stepped build sorts runs this long, then merges them a tick an entry

--- The tables a source index reads: the base table `name` and, while Full is loaded, Full's.
local function sourceKeys(name)
  local full = fullLoaded() and fullTbl(name) or false
  return { tbl(name) or false, full }
end

--- One reversed pair as a number: `item * PACK + code * 2 + fromFull`, `code` the rate per
--- CHANCE_SCALE (0 unknown). Exact below 2^53 for every whole item id under PACK_ITEM_MAX and every
--- whole rate. Anything else (a fractional id or rate) is kept as a `{ item, chance|false, fromFull }`
--- table, so every answer stays exactly the shell's eachPair's.
local function packPair(itemID, c, fromFull)
  local known = c and c > 0 and c <= SCALE
  if itemID < PACK_ITEM_MAX and itemID == floor(itemID) and (not known or c == floor(c)) then
    return itemID * PACK + (known and c or 0) * 2 + (fromFull and 1 or 0)
  end
  return { itemID, known and c / SCALE or false, fromFull }
end

--- `item, chance, fromFull` of one packed entry (packPair), `chance` nil for an unknown rate.
local function unpackPair(v)
  if type(v) == "table" then return v[1], v[2] or nil, v[3] end
  local itemID = floor(v / PACK)
  local rest = v - itemID * PACK
  local code = floor(rest / 2)
  return itemID, code > 0 and code / SCALE or nil, rest - code * 2 == 1
end

--- File one item's flat pair list under each creature in `by`: how many pairs it held.
---
--- Nearly every pair is a whole id with a whole rate in 0..CHANCE_SCALE, so that one is packed in place
--- and packPair keeps the rest (LK-19C; the same number either way, a rate of 0 being unknown). The
--- longest list holds some 1,800 pairs, so the ticks come inside it, TICK_PAIRS at a time.
local function filePairs(by, itemID, list, fromFull, tick)
  local whole = itemID < PACK_ITEM_MAX and itemID % 1 == 0
  local head = itemID * PACK + (fromFull and 1 or 0)
  local rows, ticked = 0, 0
  for i = 1, #list - 1, 2 do
    local npcID = id(list[i])
    if npcID then
      local flat, c = by[npcID], list[i + 1]
      if not flat then flat = {}; by[npcID] = flat end
      if whole and type(c) == "number" and c >= 0 and c <= SCALE and c % 1 == 0 then
        flat[#flat + 1] = head + c * 2
      else
        flat[#flat + 1] = packPair(itemID, num(c), fromFull)
      end
      rows = rows + 1
      if rows - ticked == TICK_PAIRS then tick(TICK_PAIRS); ticked = rows end
    end
  end
  if rows > ticked then tick(rows - ticked) end
  return rows
end

--- `{ npc = { packed entry, ... } }` from a flat pair table (`drop`, `skin`), Full's row for an item
--- where Full has one, else the base's: the shell's ItemSources rule, the other way round, and its
--- eachPair's reading of a pair (a source that is not an id skipped; a rate of 0 or outside
--- 0..CHANCE_SCALE unknown). One number per entry (packPair), because Full's `drop` holds some 1.7
--- million pairs; `eachEntry` reads them back.
local function reversePairs(keys, tick)
  local base, full = keys[1], keys[2]
  local by, rows = {}, 0
  for itemID, list in pairs(full or {}) do
    if id(itemID) and type(list) == "table" then rows = rows + filePairs(by, itemID, list, true, tick) end
    tick()
  end
  for itemID, list in pairs(base or {}) do
    if id(itemID) and type(list) == "table" and not (full and type(full[itemID]) == "table") then
      rows = rows + filePairs(by, itemID, list, false, tick)
    end
    tick()
  end
  return by, rows
end

--- `{ npc = { [item] = fromFull } }` from `vend[item] = { npc, ... }`, Full's row first.
local function reverseVend(keys, tick)
  local base, full = keys[1], keys[2]
  local by, rows = {}, 0
  local function add(itemID, list, fromFull)
    eachId(list, function(npcID)
      local items = by[npcID] or {}
      by[npcID] = items
      if items[itemID] == nil then rows = rows + 1 end
      items[itemID] = fromFull
      tick()
    end)
  end
  for itemID, list in pairs(full or {}) do
    if id(itemID) and type(list) == "table" then add(itemID, list, true) end
    tick()
  end
  for itemID, list in pairs(base or {}) do
    if id(itemID) and type(list) == "table" and not (full and type(full[itemID]) == "table") then
      add(itemID, list, false)
    end
    tick()
  end
  return by, rows
end

--- `{ gives, ends, kill }`, each `{ [npc] = { questID, ... } }` ascending: `qg` and `qe` read through
--- the shell's actor reader, `qx` position 8 the creature objectives.
local function reverseQuests(keys, tick)
  local out, rows = { gives = {}, ends = {}, kill = {} }, 0
  local function add(rel, npcID, questID)
    local list = out[rel][npcID] or {}
    out[rel][npcID] = list
    if list[#list] ~= questID then list[#list + 1] = questID; rows = rows + 1 end
  end
  for at, rel in ipairs({ "gives", "ends" }) do
    local name = at == 1 and "qg" or "qe"
    for questID in pairs(keys[at] or {}) do
      if id(questID) then
        for _, a in ipairs(kit.actors(name, questID)) do
          if a.kind == "npc" then add(rel, a.id, questID) end
        end
      end
      tick()
    end
  end
  for questID, r in pairs(keys[3] or {}) do
    if id(questID) and type(r) == "table" then
      eachId(r[QX.CREATURES], function(npcID) add("kill", npcID, questID) end)
    end
    tick()
  end
  for _, byNpc in pairs(out) do
    for _, list in pairs(byNpc) do table.sort(list); tick() end
  end
  return out, rows
end

--- Merge `src`'s sorted runs [lo, mid) and [mid, hi) into `dst`, a tick an entry.
local function mergeRuns(src, dst, lo, mid, hi, tick)
  local i, j = lo, mid
  for k = lo, hi - 1 do
    if j >= hi or (i < mid and src[i] <= src[j]) then dst[k], i = src[i], i + 1 else dst[k], j = src[j], j + 1 end
    tick()
  end
end

--- `list` (numbers) sorted ascending in place. In one go, one table.sort; when `stepped`, runs of
--- SORT_RUN sorted then merged pairwise, so no step holds a sort of the whole list (PL-LK-R: one
--- sort of every creature id was a 7 ms step, over the owner's 5).
local function sortIds(list, tick, stepped)
  local n = #list
  if not stepped or n <= SORT_RUN then table.sort(list); return end
  local run = {}   -- one buffer for every run
  for lo = 1, n, SORT_RUN do
    local len = math.min(SORT_RUN, n - lo + 1)
    for k = 1, SORT_RUN do run[k] = k <= len and list[lo + k - 1] or nil end
    table.sort(run)
    for k = 1, len do list[lo + k - 1] = run[k] end
    tick()
  end
  local src, dst, width = list, {}, SORT_RUN
  while width < n do
    for lo = 1, n, 2 * width do
      mergeRuns(src, dst, lo, math.min(lo + width, n + 1), math.min(lo + 2 * width, n + 1), tick)
    end
    src, dst, width = dst, src, width * 2
  end
  if src ~= list then for k = 1, n do list[k] = src[k]; tick() end end
end

--- A name index in the shell's search shape: ids in id order, lower-cased names, name lengths.
local function nameIndex(t, tick, stepped)
  local order = {}
  for k, r in pairs(t or {}) do
    if id(k) and type(r) == "table" and str(r[1]) then order[#order + 1] = k end
    tick()
  end
  sortIds(order, tick, stepped)
  local names, lens = {}, {}
  for i, k in ipairs(order) do
    local name = t[k][1]
    names[i], lens[i] = name:lower(), #name
    tick()
  end
  return { ids = order, names = names, lens = lens }, #order
end

--- The shell's own SearchItems index for `items` when it is built for that table, else nil (a shell
--- before minor 9 publishes no `nameIndexNow`, and its SearchItems never reads `itemNames`).
local function shellNameIndex(items)
  local now = kit.nameIndexNow
  return now and now(items) or nil
end

--- One creature's packed entries in a pair index, or an empty list. An index read from the store holds
--- each creature's as the line they were saved in, split here on its first use and kept.
local function entriesOf(index, npcID)
  local flat = index[npcID]
  if type(flat) == "string" then
    flat = lib.__indexStore.numbersOf(flat)
    index[npcID] = flat
  end
  return flat or {}
end

--- `fn(item, chance, fromFull)` over one creature's packed entries (entriesOf), `chance` nil for
--- unknown.
local function eachEntry(flat, fn)
  for i = 1, #flat do fn(unpackPair(flat[i])) end
end

--- Whether every row of `a` is in `b`, cell for cell; with `rowsOnly`, only whether it is there.
local function rowsIn(a, b, rowsOnly, tick)
  for key, r in pairs(a) do
    local other = b[key]
    if type(r) ~= "table" or type(other) ~= "table" then return false end
    if not rowsOnly then
      local n = #r
      if n ~= #other then return false end
      for i = 1, n do
        if r[i] ~= other[i] then return false end
      end
      tick(n)
    end
    tick()
  end
  return true
end

--- A base index of `name` is right over Full when Full has come in over that same base table and holds
--- exactly its rows.
local function sameAsBase(name)
  return function(old, new, tick)
    if old[2] or not new[2] or old[1] ~= new[1] or not new[1] then return false end
    if not (rowsIn(new[1], new[2], false, tick) and rowsIn(new[2], new[1], true, tick)) then return false end
    origins[name], keptOverFull[name] = "full", true
    return true
  end
end

-- The indexes that read ForeverDB_Full's table first: the ones whose origin can be "full".
local SOURCES = { drops = true, skins = true, vendors = true }

--- The live announcer when a host is registered, else nil (LibKa0s-Stepper-1.0 minor 2's Announce).
local function announcer()
  local A = Stepper.Announce
  if type(A) == "table" and type(A.Active) == "function" and A:Active() then return A end
  return nil
end

--- A builder is about to run in a step: begin the cycle's notice, once ("creatures", or
--- "creaturesRebuild" when some index was there as the cycle began). A cycle whose indexes all came from
--- the store never gets here. `notice` keeps the key, or false when Begin recorded nothing (no host took it).
local function noticeBegin()
  if notice ~= nil then return end
  local A = announcer()
  if A then notice, noticeSteps = A:Begin(nil, cycleKey) == true and cycleKey or false, 0 end
end

--- Index `name`'s two ways to the host's store. `base()` is what a saved copy stands for: the sources
--- without ForeverDB_Full's table, and an index built over Full's is never written.
local function storeFor(name, base)
  return {
    load = function(tick)
      local S = lib.__indexStore
      if not S or (name == "itemNames" and shellNameIndex(tbl("item"))) then return nil end
      local data, rows = S.load(name, tick)
      if data == nil then return nil end
      origins[name] = "base"
      return data, rows, base()
    end,
    save = function(data, rows, keys, tick)
      if lib.__indexStore and not (SOURCES[name] and keys[2]) then lib.__indexStore.save(name, data, rows, tick) end
    end,
  }
end

--- Index `name` built from `sources()` by `build(keys, tick, stepped)`. Its sources read no table while
--- ForeverDB is not loaded (the kit's availableNow), so asking after an index never loads it.
local function define(name, sources, build, same)
  indexes[name] = Stepper.Index:New{
    name = "LibKa0s-ForeverDB " .. name, same = same,
    sources = function() return kit.availableNow() and sources() or {} end,
    store = storeFor(name, function()
      local keys = sources()
      if SOURCES[name] then keys[2] = false end
      return keys
    end),
    build = function(keys, tick, stepped)
      if stepped then noticeBegin() end
      local data, rows = build(keys, tick, stepped)
      origins[name], keptOverFull[name] = SOURCES[name] and keys[2] and "full" or "base", nil
      return data, rows
    end,
  }
end

define("drops", function() return sourceKeys("drop") end, reversePairs)
define("skins", function() return sourceKeys("skin") end, reversePairs, sameAsBase("skins"))
define("vendors", function() return sourceKeys("vend") end, reverseVend, sameAsBase("vendors"))
define("quests", function() return { tbl("qg") or false, tbl("qe") or false, tbl("qx") or false } end, reverseQuests)
define("npcNames", function() return { tbl("npc") or false } end,
  function(keys, tick, stepped) return nameIndex(keys[1], tick, stepped) end)
define("questTitles", function() return { tbl("quest") or false } end,
  function(keys, tick, stepped) return nameIndex(keys[1], tick, stepped) end)
-- The shell's own index for this `item` table when it has one (SearchItems built it before a host
-- stepped), else a stepped build of the same shape.
define("itemNames", function() return { tbl("item") or false } end, function(keys, tick, stepped)
  local have = shellNameIndex(keys[1])
  if have then return have, #have.ids end
  return nameIndex(keys[1], tick, stepped)
end)

-- The shell's item -> quests index (QuestsForItem's), stepped here with the others: it lives in the shell.
questIndexer = Stepper.Index:New{
  name = "LibKa0s-ForeverDB item to quests",
  sources = function() return { kit.availableNow() and tbl("qx") or false } end,
  store = {
    load = function(tick)
      if not lib.__indexStore or kit.questIndexFor(true) then return nil end
      local data, rows = lib.__indexStore.load("itemQuests", tick)
      if data == nil then return nil end
      kit.setQuestIndex(data)
      return kit.questIndexFor(true), rows, { tbl("qx") or false }
    end,
    save = function(data, rows, _, tick)
      if lib.__indexStore then lib.__indexStore.save("itemQuests", data, rows, tick) end
    end,
  },
  build = function(_, tick, stepped)
    if stepped then noticeBegin() end
    return kit.questIndexFor(false, tick), 0
  end,
}

-- itemNames first: the search box is what a player meets first, so it waits on no reverse index.
local INDEX_ORDER = { "itemNames", "drops", "skins", "vendors", "quests", "npcNames", "questTitles" }

--- Index `name`, or nil: ForeverDB is unavailable, none of its tables is there, or there is no index
--- to answer from. Before a host steps, an index not built for the tables it reads is built now
--- (never in a combat lockdown). Once a host has stepped (PrepareIndexesStep), a lookup never builds:
--- it answers from the index last built, even one built for older tables, or nil before one.
local function indexFor(name)
  if not lib.Available() then return nil end
  local data, current = indexes[name]:Get()
  if current or stepping then return data end
  if kit.inCombat() then return nil end
  return indexes[name]:Finish(true)
end

--- Whether the shell's item -> quests index is not built for the `qx` table read now.
local function questsStale()
  return tbl("qx") ~= nil and not kit.questIndexFor(true)
end

--- The shell's item -> quests index in one go: read from the store or built, or taken as it is when a
--- lookup built it already. The shell holds one, so one gone since questIndexer last saw it (a reset,
--- another `qx` table's lookup) is made again.
local function finishQuests()
  if questsStale() and questIndexer:Ready() then questIndexer:Reset() end
  questIndexer:Finish(true)
end

--- Build every index now, outside combat: `ok, reason` (exactly two values).
---
--- `false, <Available()'s reason>` when ForeverDB cannot be read (this call may load it, as any lookup
--- does); `false, "combat"` while InCombatLockdown() answers true (nothing is built or kept, so a
--- later call tries again); else `true, nil` once each index is built (one with none of its tables
--- there is left unbuilt) and the shell's item -> quests index with them. A host calls it where the
--- player asked for the feature or the frame after ForeverDB loaded, so no hover pays for a build.
--- It builds in one go even after a host stepped, and ends any stepped build it overtakes.
---
--- @return boolean ok, string|nil reason
function lib.PrepareIndexes()
  local ok, reason = lib.Available()
  if not ok then return false, reason end
  if kit.inCombat() then return false, "combat" end
  for _, name in ipairs(INDEX_ORDER) do indexes[name]:Finish(true) end
  finishQuests()
  return true, nil
end

-- -- the stepped build (PrepareIndexesStep) ------------------------------------------------------

--- Whether any index is not built for the tables read now.
local function anyStale()
  for _, name in ipairs(INDEX_ORDER) do
    if not select(2, indexes[name]:Get()) then return true end
  end
  return questsStale()
end

--- Advance the shell's item -> quests index one step (the kit's builder, ticking): true when built.
local function advanceQuests(slice)
  if not questsStale() then finishQuests(); return true end
  if questIndexer:Ready() then questIndexer:Reset() end
  return (questIndexer:Step(slice))
end

--- One step's work under `slice`: the indexes in order, each going on only while budget is left (the
--- first stale one always does), then the shell's item -> quests index, stepped too (PL-LK-R; it once
--- took a step of its own whole, some 7 ms). True when nothing is left.
local function runStep(slice)
  for _, name in ipairs(INDEX_ORDER) do
    if not indexes[name]:Step(slice) then return false end
  end
  return advanceQuests(slice)
end

--- Write what the steps built to the host's store, under what is left of `slice`: true when nothing is
--- left to write, and at once with no store, so what was built then waits for one.
local function saveStep(slice)
  local S = lib.__indexStore
  if not (S and S.ready()) then return true end
  for _, name in ipairs(INDEX_ORDER) do
    if not indexes[name]:SaveStep(slice) then return false end
  end
  return (questIndexer:SaveStep(slice))
end

--- Advance the index builds by one step of at most about `budgetMs` (default 4): `done, reason`
--- (exactly two values).
---
--- `true, nil` once every index (and the shell's item -> quests index) is built for the tables read
--- now; `false, "pending"` while work remains; `false, "combat"` in a combat lockdown (nothing
--- advances, the progress is kept); `false, <reason>` when ForeverDB cannot be read, where
--- `"unloaded"` means it is not loaded yet: this member NEVER loads ForeverDB, so a host steps only
--- after its own first lookup loaded it. The first call opts the host in: from then on no lookup
--- builds an index (see indexFor). An in-progress build whose tables change restarts on the new ones,
--- and a built index is replaced only when its rebuild finishes. With a store (UseIndexStore) it goes on,
--- still `false, "pending"`, until what it built is written there; the indexes answer meanwhile.
---
--- @param budgetMs number|nil
--- @return boolean done, string|nil reason
function lib.PrepareIndexesStep(budgetMs)
  stepping = true
  local ok, reason = kit.availableNow()
  if not ok then return false, reason end
  if kit.inCombat() then return false, "combat" end
  cycleKey = cycleKey or (next(origins) ~= nil and "creaturesRebuild" or "creatures")
  local slice = Stepper.Index.Slice(num(budgetMs) or 4)
  local done = runStep(slice)
  if notice then noticeSteps = noticeSteps + 1 end
  if not done then return false, "pending" end
  local A = notice and announcer()
  if A then A:End(nil, notice, { steps = noticeSteps }) end
  notice, noticeSteps, cycleKey = nil, 0, nil
  if saveStep(slice) then return true, nil end
  return false, "pending"
end

--- What each index build cost: a new `{ [name] = { built, current, pending, ms, kb, rows, origin,
--- steps, how } }` with one entry per index (`itemNames` from minor 3, `drops`, `skins`, `vendors`,
--- `quests`, `npcNames`, `questTitles`), for a host's diagnostics, and a second value, a new `{ pending, stepping }`.
--- `built` is whether it is built now; `current` whether that build read the tables read now;
--- `pending` whether a stepped rebuild of it is in progress. `ms` (when the client has
--- debugprofilestop), `kb` (the Lua heap it added), `rows`, `origin` (`"full"` when that build read
--- ForeverDB_Full's table, else `"base"`) `steps` (1 for a build in one go) and, from minor 5, `how`
--- (`"built"`; `"kept"` when Full came in with the base's rows, the comparison being what is measured; or
--- `"saved"` when it was read from the host's store) are its last build's, nil before one. The second
--- value's `pending` is whether any index (or the shell's item -> quests index) is not yet built for the tables read now, and `stepping` whether a host has
--- opted in. Never loads or builds; `current` and `pending` read false while ForeverDB is not loaded.
---
--- @return table indexes, table overall
function lib.IndexStatus()
  local out, loaded = {}, kit.availableNow()
  for _, name in ipairs(INDEX_ORDER) do
    local s = indexes[name]:Status()
    s.current = loaded and s.built and s.current
    s.origin = origins[name]
    out[name] = s
  end
  return out, { pending = loaded and anyStale() or false, stepping = stepping }
end

--- Whether a lookup over index `name` answers from a whole index now: `ready, reason` (exactly two
--- values), for a host's "Indexing..." note (minor 3, LibKa0s#156).
---
--- `true, nil` when the index is built (once a host has stepped, even one built for older tables,
--- which is what the lookups answer from), or when none of its tables is there (a lookup answers at
--- once, empty). `false, "pending"` once a host has stepped and before the steps built it: show
--- "Indexing..." and search again when this answers true, which a host checks after each
--- PrepareIndexesStep. `false, "unbuilt"` before a host steps and before a build: the next lookup
--- builds it in one go. `false, "unknown"` for a name IndexStatus does not list, and `false, <reason>`
--- when ForeverDB cannot be read without a load (`"unloaded"`, `"client"`, `"missing"`, ...). Never
--- loads or builds.
---
--- @param name string
--- @return boolean ready, string|nil reason
function lib.IndexReady(name)
  local index = type(name) == "string" and indexes[name] or nil
  if not index then return false, "unknown" end
  local ok, reason = kit.availableNow()
  if not ok then return false, reason end
  local data, current = index:Get()
  if current or (stepping and data ~= nil) then return true, nil end
  if stepping then return false, "pending" end
  if name == "itemNames" and shellNameIndex(tbl("item")) then return true, nil end
  return false, "unbuilt"
end

--- The shell's SearchItems asks this which item-name index to read (private, not a member):
--- `true, index|nil` once a host has stepped (the stepped `itemNames`, nil before its first build) or
--- when PrepareIndexes built it for the `item` table read now; `false` otherwise, and the shell
--- builds and reads its own, as before minor 3.
function lib.__itemNamesIndex()
  if stepping then return true, indexFor("itemNames") end
  local data, current = indexes.itemNames:Get()
  if data and current then return true, data end
  return false
end

-- -- drops, skins and stock ------------------------------------------------------------------------

--- `rows, origin` from a reversed pair index for one creature. `prefix` is the shell's
--- sampleReader's, nil for an index with no samples; making the reader loads ForeverDB, so it waits
--- until the id is known good.
local function reversedRows(name, npcID, prefix)
  npcID = id(npcID)
  if not npcID then return {}, nil end
  local index = indexFor(name)
  if not index then return {}, nil end
  local sampleOf = prefix and kit.sampleReader(prefix)
  local out, fromFull = {}, false
  eachEntry(entriesOf(index, npcID), function(itemID, chance, f)
    local itemName, quality = itemFacts(itemID)
    local r = { id = itemID, chance = chance, name = itemName, quality = quality }
    if sampleOf then r.seen, r.looted = sampleOf(npcID, itemID) end
    out[#out + 1] = r
    fromFull = fromFull or f or keptOverFull[name]
  end)
  table.sort(out, byChance)
  return out, fromFull and "full" or "base"
end

--- What a creature drops: a new array of new `{ id, chance, name, quality }`, most likely first (an
--- unknown rate last, then item id), and `origin` (`"full"` when any row came from ForeverDB_Full's
--- `drop`, else `"base"`). `{}, nil` when ForeverDB is unavailable, the id is bad, or the index
--- would be built in combat; `{}, "base"` when the creature drops nothing.
---
--- From the reversed `drop[item] = { npcId, chancePer10000, ... }`: `chance` on 0..1 (nil where the
--- database says 0), `name` and `quality` the item's, `seen` and `looted` ItemSources'. Full's row wins.
---
--- @param npcID number
--- @return table rows, string|nil origin
function lib.DropsOf(npcID)
  return reversedRows("drops", npcID, "c")
end

--- What a creature is skinned into: as DropsOf, from the reversed `skin` table. `{ id, chance, name,
--- quality }` rows and `origin`.
---
--- @param npcID number
--- @return table rows, string|nil origin
function lib.SkinsInto(npcID)
  return reversedRows("skins", npcID)
end

--- A stock row's price and the table it came from: VendorPriceAt's (`vendx`, then `vp`), else
--- `iprice`'s buy price.
local function stockPrice(x, npcID, itemID, full)
  local price, origin = kit.priceFrom(x, npcID, itemID, full)
  if price then return price, origin end
  local ip = sourceRow("iprice", itemID, full)
  price = ip and copper(ip[1])
  if price then return price, "iprice" end
  return nil, nil
end

--- One stock row: the item's facts, its price and its limit.
local function stockRow(npcID, itemID, full)
  local name, quality = itemFacts(itemID)
  local x = vendorEntry("vendx", npcID, itemID, full)
  local price, origin = stockPrice(x, npcID, itemID, full)
  local vp = vendorEntry("vp", npcID, itemID, full)
  local stack = (x and num(x.s)) or (vp and num(vp[2]))
  local lim = vendorEntry("vlim", npcID, itemID, full)
  local count = lim and num(lim[1])
  if not (count and count >= 1) then count = nil end
  return {
    id = itemID, name = name, quality = quality, price = price, priceOrigin = origin,
    stack = (stack and stack >= 1) and stack or nil, limited = count ~= nil, stock = count,
    restock = count and num(lim[2]) or nil,
  }
end

--- What a vendor sells: a new array of new `{ id, name, quality, price, priceOrigin, stack, limited,
--- stock, restock }` by item id, and `origin` (`"full"` when any `vend` row came from ForeverDB_Full,
--- else `"base"`). `{}, nil` as DropsOf.
---
--- The items are the reversed `vend` table's, with every item the vendor's own `vp`, `vendx` and
--- `vlim` rows name. `price` is VendorPriceAt's (`vendx`, then `vp`; `priceOrigin` names the table),
--- else `iprice`'s buy price (`"iprice"`), else nil. `stack` is `vendx`'s `s`, else `vp`'s second
--- field, when 1 or more. `stock` is `vlim[npc][item]`'s count when 1 or more, `limited` whether there
--- is one, and `restock` its seconds.
---
--- @param npcID number
--- @return table rows, string|nil origin
function lib.VendorItems(npcID)
  npcID = id(npcID)
  if not npcID then return {}, nil end
  local index = indexFor("vendors")
  if not index then return {}, nil end
  local full = fullLoaded()
  local items, fromFull = {}, false
  for itemID, f in pairs(index[npcID] or {}) do
    items[itemID] = true
    fromFull = fromFull or f or keptOverFull.vendors
  end
  for _, name in ipairs({ "vp", "vendx", "vlim" }) do
    local r = sourceRow(name, npcID, full)
    for itemID in pairs(r or {}) do
      if id(itemID) then items[itemID] = true end
    end
  end
  local order = {}
  for itemID in pairs(items) do order[#order + 1] = itemID end
  table.sort(order)
  local out = {}
  for i, itemID in ipairs(order) do out[i] = stockRow(npcID, itemID, full) end
  return out, fromFull and "full" or "base"
end

-- -- one creature's own rows -----------------------------------------------------------------------

local SERVICE = {
  v = "vendor", r = "repair", i = "innkeeper", t = "trainer", b = "banker", a = "auctioneer",
  s = "stable", f = "flight", q = "questgiver",
}

--- What a creature offers: a new `{ letters, vendor, repair, innkeeper, trainer, banker, auctioneer,
--- stable, flight, questgiver }` (each a boolean), or nil when `nsvc` names nothing for it.
---
--- From `nsvc[npc]`, a string of letters: v vendor, r repairs, i innkeeper, t trainer, b banker,
--- a auctioneer, s stable master, f flight master, q quest giver; a letter not in that list is kept in
--- `letters` and otherwise skipped. ForeverDB_Full's row while it is loaded and has one.
---
--- @param npcID number
--- @return table|nil
function lib.Services(npcID)
  npcID = id(npcID)
  if not npcID then return nil end
  local s = letters("nsvc", npcID, fullLoaded())
  if not s then return nil end
  local out = { letters = s }
  for _, key in pairs(SERVICE) do out[key] = false end
  for c in s:gmatch(".") do
    if SERVICE[c] then out[SERVICE[c]] = true end
  end
  return out
end

--- A rare creature's row: a new `{ rank, minLevel, maxLevel, zones, spawns, sightings, gap, items }`,
--- or nil when `rarenpc` has none.
---
--- From `rarenpc[npc] = { r, lv = { min, max }, z = { [uiMap] = spawns }, n, gap, i = { item, ... } }`:
--- `rank` is `r` (2 rare elite, 4 rare), `zones` a new `{ [uiMapID] = spawns }`, `spawns` their sum,
--- `sightings` is `n`, `gap` the seconds between sightings, `items` a new array of item ids.
--- ForeverDB_Full's row while it is loaded and has one.
---
--- @param npcID number
--- @return table|nil
function lib.Rare(npcID)
  npcID = id(npcID)
  if not npcID then return nil end
  local r = sourceRow("rarenpc", npcID, fullLoaded())
  if not r then return nil end
  local lv = type(r.lv) == "table" and r.lv or {}
  local zones, spawns = {}, 0
  for mapID, n in pairs(type(r.z) == "table" and r.z or {}) do
    n = num(n)
    if id(mapID) and n and n >= 0 then zones[mapID], spawns = n, spawns + n end
  end
  local items = {}
  eachId(r.i, function(itemID) items[#items + 1] = itemID end)
  return {
    rank = num(r.r), minLevel = num(lv[1]), maxLevel = num(lv[2]), zones = zones, spawns = spawns,
    sightings = num(r.n), gap = num(r.gap), items = items,
  }
end

--- What a kill is worth in money: a new `{ average, smallest, largest, kills }` (copper, and the
--- kills seen), or nil when `gold` has no row or none of its four fields reads.
---
--- From `gold[npc] = { average, smallest, largest, kills }`. A field that is not a number, or a copper
--- figure below 0, reads nil. ForeverDB_Full's row while it is loaded and has one.
---
--- @param npcID number
--- @return table|nil
function lib.Money(npcID)
  npcID = id(npcID)
  if not npcID then return nil end
  local r = sourceRow("gold", npcID, fullLoaded())
  if not r then return nil end
  local out = { average = copper(r[1]), smallest = copper(r[2]), largest = copper(r[3]), kills = copper(r[4]) }
  if not (out.average or out.smallest or out.largest or out.kills) then return nil end
  return out
end

--- What an item costs from a vendor and sells for: a new `{ buy, sell }` (copper), or nil when
--- `iprice` has no row or neither reads.
---
--- From `iprice[item] = { buy, sell }`. A figure that is not a number, or is below 0, reads nil.
--- ForeverDB_Full's row while it is loaded and has one (the base carries a slice).
---
--- @param itemID number
--- @return table|nil
function lib.ItemPrice(itemID)
  itemID = id(itemID)
  if not itemID then return nil end
  local r = sourceRow("iprice", itemID, fullLoaded())
  if not r then return nil end
  local buy, sell = copper(r[1]), copper(r[2])
  if not (buy or sell) then return nil end
  return { buy = buy, sell = sell }
end

-- -- what a trainer teaches ----------------------------------------------------------------------

local TRAINER_KIND = { [0] = "class", [1] = "mounts", [2] = "professions", [3] = "pets" }

local function spellOrder(a, b)
  if (a.level or 0) ~= (b.level or 0) then return (a.level or 0) < (b.level or 0) end
  if (a.skill or 0) ~= (b.skill or 0) then return (a.skill or 0) < (b.skill or 0) end
  if a.id and b.id then return a.id < b.id end
  return (a.name or "") < (b.name or "")
end

--- A skill line or value, nil for 0 (none) or anything that is not a positive number.
local function positive(v)
  v = num(v)
  if v and v > 0 then return v end
  return nil
end

--- One `trainer` spell row with its recipe's made item and the spell's name.
local function trainerSpell(spellID, r, full)
  local recipe = row("recipe", spellID)
  local makes = recipe and id(recipe.m) or nil
  local spell = sourceRow("spell", spellID, full)
  local name = spell and str(spell.n) or nil
  if not name and makes then name = (itemFacts(makes)) end
  return {
    id = spellID, cost = copper(r[1]), skillLine = positive(r[2]), skill = positive(r[3]),
    level = num(r[4]), makes = makes, name = name,
  }
end

--- The `trn` fallback: TrainerSpells' answer as rows.
local function trnRows(npcID)
  local spells = lib.TrainerSpells(npcID)
  if not spells then return nil end
  local out = {}
  for name, s in pairs(spells) do out[#out + 1] = { name = name, cost = s.cost, level = s.level } end
  table.sort(out, spellOrder)
  return { origin = "trn", spells = out }
end

--- What a trainer teaches: a new `{ kind, class, need, origin, spells }`, or nil when ForeverDB
--- names nothing for that creature.
---
--- From `trainer[npc] = { t, cl, need, s = { [spellId] = { cost, skillLine, skillValue, level } } }`
--- (`origin` `"trainer"`): `kind` is `"class"` (t 0), `"mounts"` (1), `"professions"` (2) or
--- `"pets"` (3), `class` the class id, `need` the spell the player must know first; `spells` a new
--- array of new `{ id, cost, skillLine, skill, level, makes, name }` by level, then skill, then id.
--- `skillLine` and `skill` are nil where the row says 0. `makes` is `recipe[spell].m`, the item the
--- recipe makes; `name` is ForeverDB_Full's `spell[id].n` while Full is loaded, else the made
--- item's name, else nil. When `trainer` has no row, `trn`'s (TrainerSpells) answers with `origin`
--- `"trn"` and spells `{ name, cost, level }` (no id), by level then name.
---
--- @param npcID number
--- @return table|nil
function lib.Trains(npcID)
  npcID = id(npcID)
  if not npcID then return nil end
  local full = fullLoaded()
  local r = sourceRow("trainer", npcID, full)
  if not r then return trnRows(npcID) end
  local spells = {}
  for spellID, s in pairs(type(r.s) == "table" and r.s or {}) do
    if id(spellID) and type(s) == "table" then spells[#spells + 1] = trainerSpell(spellID, s, full) end
  end
  table.sort(spells, spellOrder)
  local t = num(r.t)
  return {
    kind = t and TRAINER_KIND[t] or nil, class = id(r.cl), need = id(r.need), origin = "trainer",
    spells = spells,
  }
end

--- Who and what teaches a recipe: a new `{ skillLine, skill, trainers, items }`, or nil when
--- ForeverDB is unavailable, the id is bad or it has no row for that spell (minor 6).
---
--- From `recipe[spell] = { s = skillLine, l = learnAt, t = { npc, ... }, i = { item, ... } }`:
--- `skillLine` is `s` and `skill` is `l`, each nil unless above 0. `trainers` is a new array of new
--- `{ id, name, subname, faction }` through NPC, and `items` a new array of the ids of the items that
--- teach it, both in ForeverDB's order and each id once; a creature ForeverDB has no name for is left
--- out. Either list is empty when ForeverDB records none, and a `t` or `i` that is not a table reads
--- as none, as ForeverDB's own `list()` reads it. Loads ForeverDB as Trains does.
---
--- @param spellID number
--- @return table|nil
function lib.RecipeTaught(spellID)
  spellID = id(spellID)
  local r = spellID and row("recipe", spellID)
  if not r then return nil end
  local trainers, items = {}, {}
  eachId(r.t, function(npcID)
    local n = lib.NPC(npcID)
    if n and n.name then
      trainers[#trainers + 1] = { id = npcID, name = n.name, subname = n.subname, faction = n.faction }
    end
  end)
  eachId(r.i, function(itemID) items[#items + 1] = itemID end)
  return { skillLine = positive(r.s), skill = positive(r.l), trainers = trainers, items = items }
end

-- -- quests --------------------------------------------------------------------------------------

local FLAG = {
  b = "breadcrumb", x = "exclusive", u = "unobtainable", n = "noKnownStart", e = "eventOnly",
  c = "classOnly", A = "allianceOnly", H = "hordeOnly", p = "repeatable",
}

--- A quest's flags: a new `{ letters, gone, <one boolean per known letter> }`.
local function flagsOf(questID, full)
  local s = letters("qflag", questID, full) or ""
  local out = { letters = s }
  for _, key in pairs(FLAG) do out[key] = false end
  for c in s:gmatch(".") do
    if FLAG[c] then out[FLAG[c]] = true end
  end
  local gone = tbl("qgone")
  out.gone = gone ~= nil and gone[questID] ~= nil and gone[questID] ~= false
  return out
end

local RELATION = { gives = 1, ends = 2, kill = 3, drop = 4 }

--- One QuestsOf row.
local function questRow(questID, relation, items, full)
  local q, x = row("quest", questID), row("qx", questID)
  return {
    id = questID, title = q and str(q[1]) or nil, level = q and num(q[2]) or nil,
    minLevel = q and num(q[3]) or nil, races = x and mask(x[QX.RACES]) or nil,
    classes = x and mask(x[QX.CLASSES]) or nil, preQuests = x and kit.preQuests(x) or {},
    flags = flagsOf(questID, full), relation = relation, items = items or {},
  }
end

local function byQuestThenRelation(a, b)
  if a.id ~= b.id then return a.id < b.id end
  return RELATION[a.relation] < RELATION[b.relation]
end

--- The `drop` relation's quests for a creature: `{ [quest] = { { id, chance }, ... } }` and their order.
local function dropQuests(drops, items)
  local byQuest, order = {}, {}
  eachEntry(drops, function(itemID, chance)
    for _, questID in ipairs(items.byItem[itemID] or {}) do
      if not byQuest[questID] then byQuest[questID], order[#order + 1] = {}, questID end
      local list = byQuest[questID]
      list[#list + 1] = { id = itemID, chance = chance }
    end
  end)
  return byQuest, order
end

--- The quests a creature belongs to: a new array of new rows `{ id, title, level, minLevel, races,
--- classes, preQuests, flags, relation, items }`, one per quest and relation, by quest id and then
--- relation (`gives`, `ends`, `kill`, `drop`); `{}` when there are none, ForeverDB is unavailable,
--- the id is bad, or an index it reads would be built in combat.
---
--- `relation` is `"gives"` (`qg` names the creature), `"ends"` (`qe`), `"kill"` (the creature is one
--- of the quest's creature objectives, `qx` position 8) or `"drop"` (the creature drops an item that
--- is one of the quest's item objectives, `qx` position 10). `items` is, for `"drop"`, a new array of
--- `{ id, chance }` for those items, most likely first; `{}` otherwise. `title`, `level`, `minLevel`
--- are `quest`'s; `races`, `classes` (nil = any) and `preQuests` are `qx`'s as QuestsForItem reads
--- them; `flags` is `{ letters, gone, breadcrumb, exclusive, unobtainable, noKnownStart, eventOnly,
--- classOnly, allianceOnly, hordeOnly, repeatable }` from `qflag` (letters) and `qgone`. The library
--- answers the facts; whether the player can take the quest is the host's call.
---
--- @param npcID number
--- @return table
function lib.QuestsOf(npcID)
  npcID = id(npcID)
  if not npcID then return {} end
  local quests, drops = indexFor("quests"), indexFor("drops")
  if not (quests and drops) then return {} end
  local items = kit.questIndexFor(kit.inCombat() or stepping)
  if not items then return {} end
  local full, out = fullLoaded(), {}
  for _, rel in ipairs({ "gives", "ends", "kill" }) do
    for _, questID in ipairs(quests[rel][npcID] or {}) do out[#out + 1] = questRow(questID, rel, nil, full) end
  end
  local byQuest, order = dropQuests(entriesOf(drops, npcID), items)
  for _, questID in ipairs(order) do
    table.sort(byQuest[questID], byChance)
    out[#out + 1] = questRow(questID, "drop", byQuest[questID], full)
  end
  table.sort(out, byQuestThenRelation)
  return out
end

--- `{ id, name }` rows for a list of ids, named by `nameOf`; ids in order, once each.
local function named(list, nameOf)
  local out = {}
  eachId(list, function(n) out[#out + 1] = { id = n, name = nameOf(n) } end)
  return out
end

local function itemName(itemID) return (itemFacts(itemID)) end

--- `qrw`'s row as a new `{ money, xp, choice, fixed }`, or nil.
local function rewardsOf(questID, full)
  local r = sourceRow("qrw", questID, full)
  if not r then return nil end
  return {
    money = copper(r[1]), xp = copper(r[2]), choice = named(r[3], itemName), fixed = named(r[4], itemName),
  }
end

--- One quest in full: Quest()'s new `{ id, title, level, minLevel, givers, enders }` with `races`,
--- `classes`, `preQuests`, `flags`, `objectives` and `rewards`; nil when Quest() answers nil.
---
--- `races`, `classes` and `preQuests` are `qx`'s, read as QuestsForItem reads them, and `flags` as
--- QuestsOf's. `objectives` is a new `{ creatures, objects, items }`, each an array of new `{ id,
--- name }` from `qx` positions 8, 9 and 10 in order (a repeat or a bad id skipped; `name` the
--- creature's, object's or item's, nil when unknown). `rewards` is a new `{ money, xp, choice, fixed
--- }` from `qrw[quest] = { money, xp, { choice item, ... }, { fixed item, ... } }`, `choice` and
--- `fixed` arrays of new `{ id, name }`, or nil when `qrw` has no row; ForeverDB_Full's row while it
--- is loaded and has one.
---
--- @param questID number
--- @return table|nil
function lib.QuestInfo(questID)
  local q = lib.Quest(questID)
  if not q then return nil end
  local full, x = fullLoaded(), row("qx", q.id) or {}
  q.races, q.classes, q.preQuests = mask(x[QX.RACES]), mask(x[QX.CLASSES]), kit.preQuests(x)
  q.flags = flagsOf(q.id, full)
  q.objectives = {
    creatures = named(x[QX.CREATURES], npcName), objects = named(x[QX.OBJECTS], objectName),
    items = named(x[QX.ITEMS], itemName),
  }
  q.rewards = rewardsOf(q.id, full)
  return q
end

-- -- search --------------------------------------------------------------------------------------

--- The shell's SearchItems over another name index: a digits-only query's id row first (answered
--- even when the index is not built), then the index's matches up to `limit`.
local function search(query, limit, indexName, rowOf)
  local out = {}
  if type(query) ~= "string" then return out end
  query = query:match("^%s*(.-)%s*$")
  if #query < kit.SEARCH_MIN or not lib.Available() then return out end
  limit = kit.searchLimit(limit)
  local exact = query:find("^%d+$") and id(tonumber(query)) or nil
  local first = exact and rowOf(exact)
  if first then out[1] = first end
  local index = indexFor(indexName)
  if not index then return out end
  return kit.fillRows(index, query:lower(), limit, exact, out, rowOf)
end

local function npcSearchRow(npcID)
  local r = row("npc", npcID)
  if not (r and str(r[1])) then return nil end
  return {
    id = npcID, name = r[1], subname = str(r[2]), minLevel = num(r[3]), maxLevel = num(r[4]),
    rank = num(r[5]),
  }
end

local function questSearchRow(questID)
  local r = row("quest", questID)
  if not (r and str(r[1])) then return nil end
  return { id = questID, title = r[1], level = num(r[2]), minLevel = num(r[3]) }
end

--- Creatures whose name contains `query`: a new array of at most `limit` (default 50) new rows
--- `{ id, name, subname, minLevel, maxLevel, rank }`; `{}` when nothing matches, ForeverDB is
--- unavailable, or the name index would be built in combat.
---
--- SearchItems' rules over `npc` names: plain, case-insensitive, trimmed, two characters or more;
--- prefix matches first, then shorter names, then id; a query of digits alone also matches the
--- creature with that id, first, and that row is answered even before the index is built.
---
--- @param query string
--- @param limit number|nil
--- @return table
function lib.SearchNPCs(query, limit)
  return search(query, limit, "npcNames", npcSearchRow)
end

--- Quests whose title contains `query`: a new array of at most `limit` (default 50) new rows
--- `{ id, title, level, minLevel }`, by SearchNPCs' rules over `quest` titles.
---
--- @param query string
--- @param limit number|nil
--- @return table
function lib.SearchQuests(query, limit)
  return search(query, limit, "questTitles", questSearchRow)
end
