-- LibKa0s-ForeverDB-1.0 -- ForeverDBSources.lua: an item's drop sources as rows a host can draw, and the
-- rules that decide which ones and in what order.
--
-- -- WHY IT EXISTS ------------------------------------------------------------------------------
--
-- ItemSources answers ids and chances. What turns them into a list worth reading (the creature's name,
-- level and rank, no object without a name, one row for the objects that share one, no test data, the
-- order, and the text of a chance) was Ka0s Search Master's own code (modules/ItemSearchModel.lua), and
-- Ka0s TradeCraft had a second, thinner version that differed. The rules live here once (LibKa0s#144,
-- LK-144A of Ka0sAddonsCommonTasks docs/2026-12-28-ISSUE_BATCH/). The words stay the host's: a creature or
-- a container with no name comes back with `named` false and no `name`.
--
-- WHAT IT READS. The library's own members, or a host's `opts.reader` in their place, so a test mode's
-- canned rows go through the same rules; and the shell's private readers (`lib.__fdbKit`) for `num` and
-- `availableNow`. It never reads ForeverDB itself and keeps nothing between calls.
--
-- Depends on the ForeverDB shell and on nothing else; a payload without this file has the shell's members
-- and none of these.

local lib = LibStub and LibStub("LibKa0s-ForeverDB-1.0", true)
if not lib or type(lib.__fdbKit) ~= "table" or type(lib.__fdbKit.availableNow) ~= "function" then return end

local SOURCES_MINOR = 2
-- Minor 1 (LK-144A, LibKa0s#144): Readable, DescribeSources, MergeNamedObjects, IsTestSource, ChanceText.
-- Minor 2 (LK-177, LibKa0s#177): MergeNamedObjects pools the samples of same-named objects.
-- Paired on the SHELL's minor as well as this file's own, as ForeverDBSpots.lua is.
if lib.__sourcesMinor and lib.__sourcesMinor >= SOURCES_MINOR
  and lib.__sourcesShellMinor == lib.MINOR then return end
lib.__sourcesMinor      = SOURCES_MINOR
lib.__sourcesShellMinor = lib.MINOR

lib.MODULES = lib.MODULES or {}
lib.MODULES.ForeverDBSources = SOURCES_MINOR

local kit = lib.__fdbKit
local num, str = kit.num, kit.str

-- The kinds in the order equal chances sort by, each with its ItemSources array.
local KINDS = {
  { kind = "npc",    field = "creatures" },
  { kind = "object", field = "objects" },
  { kind = "item",   field = "items" },
}
local KIND_ORDER = { npc = 1, object = 2, item = 3 }
local DROP_KINDS = { kinds = { "creatures", "objects", "items" } }   -- a number needs no vendor row

--- Whether ForeverDB is loaded and readable now: true or false. Never loads it.
---
--- Available() is the lookup that loads; this is the question a hover or a settings row asks first.
---
--- @return boolean
function lib.Readable()
  return (kit.availableNow()) == true
end

--- Whether a source's name reads like the database's test or dev data: the whole word "test" in any
--- case ("Contest", "Testament" and "Attest" are not), "(DND)", "UNUSED" in capitals, or "[PH]".
---
--- @param name string|nil
--- @return boolean
function lib.IsTestSource(name)
  if type(name) ~= "string" then return false end
  if name:find("%f[%a][Tt][Ee][Ss][Tt]%f[%A]") then return true end
  return name:find("(DND)", 1, true) ~= nil or name:find("UNUSED", 1, true) ~= nil
    or name:find("[PH]", 1, true) ~= nil
end

--- A chance (0..1) as text: at most one decimal from 1% up and at most two below it, no trailing zeros,
--- `<0.01%` under 0.005%: `100%`, `12.6%`, `1%`, `0.5%`, `0.02%`. Nil for an unknown rate: nil, 0, a
--- negative figure, or no number.
---
--- @param chance number|nil
--- @return string|nil
function lib.ChanceText(chance)
  chance = num(chance)
  if not chance or chance <= 0 then return nil end
  local p = chance * 100
  if p < 0.005 then return "<0.01%" end
  local text = (p < 1 and "%.2f" or "%.1f"):format(p)
  return (text:gsub("0+$", ""):gsub("%.$", "")) .. "%"
end

--- Most likely first, an unknown rate last; then creatures, objects, containers; then the id.
local function before(a, b)
  if a.chance ~= b.chance then
    if a.chance == nil then return false end
    if b.chance == nil then return true end
    return a.chance > b.chance
  end
  if a.kind ~= b.kind then return (KIND_ORDER[a.kind] or 4) < (KIND_ORDER[b.kind] or 4) end
  return a.id < b.id
end

--- A new row with `row`'s fields, its `ids` a new list.
local function copyRow(row)
  local out = {}
  for k, v in pairs(row) do out[k] = v end
  if type(row.ids) == "table" then
    out.ids = {}
    for i, id in ipairs(row.ids) do out.ids[i] = id end
  end
  return out
end

--- Whether a row's chance rests on a sample: a known chance, over a known number of opens.
local function isSampled(s)
  local chance, seen, looted = num(s.chance), num(s.seen), num(s.looted)
  return chance ~= nil and chance > 0 and seen ~= nil and looted ~= nil and looted > 0
end

--- `parts`' samples as one: `chance, seen, looted`, or nothing when no part has a sample. The chance is
--- the parts' chances weighted by `looted`, kept as a running mean, so it never leaves their range.
local function pool(parts)
  local chance, seen, looted
  for _, s in ipairs(parts) do
    if isSampled(s) then
      if not looted then
        chance, seen, looted = s.chance, s.seen, s.looted
      else
        seen, looted = seen + s.seen, looted + s.looted
        chance = chance + (s.chance - chance) * (s.looted / looted)
      end
    end
  end
  return chance, seen, looted
end

--- The part with the highest chance, the first of equals; the first part when every rate is unknown.
local function likeliest(parts)
  local best = parts[1]
  for i = 2, #parts do
    local s = parts[i]
    if s.chance and (not best.chance or s.chance > best.chance) then best = s end
  end
  return best
end

--- Fill `row`, the copy that stands for a name, from `parts`, its two or more objects: every id, and
--- the pooled sample; with no sample in any part, the highest chance.
local function fold(row, parts)
  local ids = {}
  for _, s in ipairs(parts) do
    for _, id in ipairs(type(s.ids) == "table" and s.ids or { s.id }) do ids[#ids + 1] = id end
  end
  row.ids = ids
  local chance, seen, looted = pool(parts)
  if not looted then
    local best = likeliest(parts)
    chance, seen, looted = best.chance, best.seen, best.looted
  end
  row.chance, row.seen, row.looted = chance, seen, looted
end

--- Same-named objects of a list of source rows as one row each: a new list of new rows, sorted as
--- DescribeSources sorts; the input is not changed.
---
--- The first of a name in the list's order stands for it, with `ids`, every object id in list order. The
--- parts that have a sample are pooled (minor 2): `seen` and `looted` are their sums and `chance` their
--- chances weighted by `looted`, so a chest seen a few times does not speak for one recorded often. A
--- part without a sample counts only when no part has one: then the highest chance stands, unknown only
--- when every part's is. An object no other shares a name with has no `ids`; creatures, containers and
--- an object with no name pass as they are.
---
--- @param rows table rows as DescribeSources makes them
--- @return table
function lib.MergeNamedObjects(rows)
  local out, byName = {}, {}   -- byName[name] = { row = the copy, its parts in list order }
  for _, s in ipairs(type(rows) == "table" and rows or {}) do
    local name = s.kind == "object" and str(s.name) or nil
    local group = name and byName[name]
    if group then
      group[#group + 1] = s
    else
      local r = copyRow(s)
      if name then byName[name] = { row = r, s } end
      out[#out + 1] = r
    end
  end
  for _, group in pairs(byName) do
    if #group > 1 then fold(group.row, group) end
  end
  table.sort(out, before)
  return out
end

--- `reader`'s answer for one id from its member `name` ("NPC", "Item", "Object"), or nil when it has no
--- such member or answers no table.
local function ask(reader, name, id)
  local fn = reader[name]
  local r = type(fn) == "function" and fn(id) or nil
  return type(r) == "table" and r or nil
end

local MEMBER = { npc = "NPC", object = "Object", item = "Item" }

--- Put the source's name (and a creature's level and rank) on row `s`.
local function describe(reader, s)
  local r = ask(reader, MEMBER[s.kind], s.id)
  s.name = r and str(r.name) or nil
  s.named = s.name ~= nil
  if s.named and s.kind == "npc" then
    s.minLevel, s.maxLevel, s.rank = num(r.minLevel), num(r.maxLevel), num(r.rank)
  end
end

--- Every drop source an item has, as rows ready to draw: `rows, dropped` (exactly two values), a new
--- array of new rows `{ kind = "npc" | "object" | "item", id, ids, name, named, chance, minLevel,
--- maxLevel, rank, seen, looted }` and a new `{ unnamed = n, test = n }`, the rows left out.
---
--- Most likely first, an unknown rate last, then creatures, objects and containers, then the id. `named`
--- is whether the database has a name: a creature or a container without one stays, with no `name`, and
--- the host writes its own words; an object without one is left out (`unnamed`), having nothing else to
--- show. `minLevel`, `maxLevel` and `rank` are a named creature's. `chance`, `seen` and `looted` are
--- ItemSources'. `ids` is on a merged row alone.
---
--- Options: `reader`, a table with `NPC`, `Item`, `Object` and, for an item id, `ItemSources`, called
--- with a dot (default this library), so a test mode's canned rows go through the same rules;
--- `mergeObjects` true for MergeNamedObjects over the answer; `dropTest` true to leave out creatures and
--- objects whose name is test data (IsTestSource; counted in `test`), never a container.
---
--- `{}, { unnamed = 0, test = 0 }` for nil, a bad id, an item with no source, or no readable ForeverDB. An
--- item id asks ItemSources, which loads ForeverDB as every lookup does.
---
--- @param itemOrSources number|table|nil an item id, or an ItemSources answer
--- @param opts table|nil
--- @return table rows, table dropped
function lib.DescribeSources(itemOrSources, opts)
  opts = opts or {}
  local reader, src = opts.reader or lib, itemOrSources
  if type(src) == "number" then
    src = type(reader.ItemSources) == "function" and reader.ItemSources(src, DROP_KINDS) or nil
  end
  local rows, dropped = {}, { unnamed = 0, test = 0 }
  if type(src) ~= "table" then return rows, dropped end

  local function take(kind, s)
    local r = { kind = kind, id = s.id, chance = num(s.chance), seen = s.seen, looted = s.looted }
    describe(reader, r)
    if kind == "object" and not r.named then
      dropped.unnamed = dropped.unnamed + 1
    elseif opts.dropTest and kind ~= "item" and lib.IsTestSource(r.name) then
      dropped.test = dropped.test + 1
    else
      rows[#rows + 1] = r
    end
  end
  for _, k in ipairs(KINDS) do
    local list = src[k.field]
    for _, s in ipairs(type(list) == "table" and list or {}) do
      if type(s) == "table" and num(s.id) then take(k.kind, s) end
    end
  end
  table.sort(rows, before)
  if opts.mergeObjects then rows = lib.MergeNamedObjects(rows) end
  return rows, dropped
end
