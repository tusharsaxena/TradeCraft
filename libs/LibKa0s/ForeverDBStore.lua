-- LibKa0s-ForeverDB-1.0 -- ForeverDBStore.lua: the creature indexes kept in a table the host saves, so a
-- session that starts with the ForeverDB it ended with reads them back instead of building them
-- (SearchMaster#19, item LK-19D of Ka0sAddonsCommonTasks docs/2026-12-28-ISSUE_BATCH/).
--
-- -- WHO OWNS WHAT -------------------------------------------------------------------------------
--
-- The host owns the table: it makes one in its SavedVariables, hands it to UseIndexStore and never reads
-- inside it. This file fills it in memory, and the game writes it to disk at logout or /reload, so a
-- crash loses the copy and nothing else. No row of ForeverDB is in this repo (it is GPL-3.0): the copy is
-- made on the player's machine from the addon the player installed.
--
-- -- THE SHAPE -----------------------------------------------------------------------------------
--
--   store = { format = 1, key = { version, hash, builder }, parts = { [index name] = part } }
--   part  = { rows = n, keys = n, bytes = n, "<chunk>", "<chunk>", ... }
--   quests and itemQuests = { rows = n, <map name> = part, ... }
--
-- A chunk is records joined by newlines, at most CHUNK_BYTES of them (a longer record is a chunk of its
-- own); `keys` counts a part's records and `bytes` its chunks' length.
--   drops, skins        npc:entry,entry   the packed numbers of ForeverDBCreatures.lua's packPair
--   vendors             npc:item,item
--   quests, itemQuests  id:quest,quest    one part per map
--   the three names     id:name           lower-cased, in index order
--
-- WHY STRINGS. A SavedVariables file is parsed in one unbroken block at login. Over ForeverDB
-- 2026.12.27.348 (Lua 5.1, best of five) nested tables took 143 ms and 161,672 constants, where Lua
-- refuses a file past 262,143; these strings take 15 ms. A creature's `drops` and `skins` line stays a
-- string until that creature is asked for (ForeverDBCreatures.lua's entriesOf): splitting every line at
-- login took 177 ms of steps where keeping them took 67. The whole copy is read back in some 75 ms of
-- steps, where building the indexes takes some 200.
--
-- -- WHEN A COPY IS RIGHT ------------------------------------------------------------------------
--
-- KEY. `version` is ForeverDB's TOC Version, `hash` its `meta.hash` and `builder` the minors of the three
-- files that make an index (shell.Creatures.Store). Any difference, or another `format`, empties the
-- table and starts it over. It is looked at once ForeverDB is loaded, before a part is read, once for a
-- store and a database. A database with no hash is neither read into nor out of a store.
-- PART BY PART. Each part is checked whole before it is used, and a bad one is thrown away alone: its
-- index is built, and saved again. A SavedVariables file is a player's to edit, so nothing here raises
-- on what it holds.
-- BASE ONLY. A part is written from an index built of the base's tables alone. ForeverDB_Full's `drops`
-- is ten times the size and has no hash to be checked by.
-- WHOLE PARTS. A part replaces the old one only when it is complete, so a logout half way through leaves
-- whole ones.
--
-- Depends on the ForeverDB shell (minor 12: `__fdbKit.setQuestIndex`) and is read by
-- ForeverDBCreatures.lua through `lib.__indexStore`; a payload without this file saves nothing.

local lib = LibStub and LibStub("LibKa0s-ForeverDB-1.0", true)
if not lib or type(lib.__fdbKit) ~= "table" or type(lib.__fdbKit.setQuestIndex) ~= "function" then return end

local STORE_MINOR = 1
-- Minor 1 (LK-19D): UseIndexStore.
-- Paired on the SHELL's minor as well as this file's own, as ForeverDBCreatures.lua is.
if lib.__storeMinor and lib.__storeMinor >= STORE_MINOR
  and lib.__storeShellMinor == lib.MINOR then return end
lib.__storeMinor      = STORE_MINOR
lib.__storeShellMinor = lib.MINOR

lib.MODULES = lib.MODULES or {}
lib.MODULES.ForeverDBStore = STORE_MINOR

local kit = lib.__fdbKit

local FORMAT = 1
local CHUNK_BYTES = 32000
local RECORD_BYTES = 64          -- a record this long is one unit of a step's work, a longer one more
local EXACT = 2 ^ 53             -- whole numbers below it are written and read back exactly
local NUMBERS = "(%d+):([%d,]+)\n?"   -- a record of numbers
local NAMED = "(%d+):([^\n]+)\n?"    -- a record of a name

local store     -- the host's table; nil for none
local checked   -- ForeverDB's `meta` table the store was last checked against
local usable    -- whether that check left a store to read and write

--- Forget the store, without emptying it. ForeverDBCreatures.lua's reset calls it; for tests.
function lib.__resetStore()
  store, checked, usable = nil, nil, nil
end

--- Keep the creature indexes in `t`, a table of the host's SavedVariables, or in none when it is nil (or
--- not a table). Answers nothing, reads nothing yet and never loads ForeverDB. One store at a time: the
--- last call wins, so a host calls it once, at login, before its first PrepareIndexesStep.
---
--- The next build of an index with nothing built reads its part of the store first. PrepareIndexesStep
--- goes on after the last build and writes what it built; it answers `false, "pending"` meanwhile, and
--- every lookup answers from the finished indexes. PrepareIndexes reads but does not write.
---
--- @param t table|nil
function lib.UseIndexStore(t)
  store, checked, usable = type(t) == "table" and t or nil, nil, nil
end

-- -- the key --------------------------------------------------------------------------------------

--- `{ version, hash, builder }` for the ForeverDB loaded now, or nil when it has no version or no hash.
local function keyNow()
  local s = lib.Status()
  if not (s.version and s.hash) then return nil end
  return { version = s.version, hash = s.hash,
    builder = ("%d.%d.%d"):format(lib.MINOR, lib.__creaturesMinor or 0, STORE_MINOR) }
end

local function sameKey(a, b)
  return type(a) == "table" and a.version == b.version and a.hash == b.hash and a.builder == b.builder
end

--- Check the store against the database loaded now: whether it can be used. Another key empties it.
local function check()
  local key = keyNow()
  if not key then return false end
  if store.format ~= FORMAT or not sameKey(store.key, key) then
    for k in pairs(store) do store[k] = nil end
    store.format, store.key = FORMAT, key
  end
  if type(store.parts) ~= "table" then store.parts = {} end
  return true
end

--- The store's parts, checked, or nil: no store, ForeverDB not loaded, or a database with no hash.
local function parts()
  local meta = store and kit.availableNow() and kit.tbl("meta")
  if not meta then return nil end
  if checked ~= meta then checked, usable = meta, check() end
  return usable and store.parts or nil
end

-- -- reading --------------------------------------------------------------------------------------

local function count(v)
  return type(v) == "number" and v >= 0 and v % 1 == 0
end

--- `fn(id, text)` over a part's records, read by `pattern`, a tick each: true when the part is what its
--- own counts say, the records are all that its chunks hold, and `fn` took every one (it answers false
--- for one it cannot use). One pass over each chunk, since that is most of what reading a copy costs.
local function eachRecord(part, pattern, fn, tick)
  if type(part) ~= "table" or not (count(part.rows) and count(part.keys) and count(part.bytes)) then return false end
  local bytes, keys = 0, 0
  for i = 1, #part do
    local chunk = part[i]
    if type(chunk) ~= "string" then return false end
    local seen = -1   -- the record separators are one fewer than the records
    for key, text in chunk:gmatch(pattern) do
      if fn(tonumber(key), text) == false then return false end
      local size = #key + #text + 2
      seen, keys = seen + size, keys + 1
      tick(1 + math.floor(size / RECORD_BYTES))
    end
    if seen ~= #chunk then return false end
    bytes = bytes + #chunk
  end
  return bytes == part.bytes and keys == part.keys
end

--- The numbers of a line, in order.
local function numbersOf(line, tick)
  local out, n = {}, 0
  for v in line:gmatch("%d+") do n = n + 1; out[n] = tonumber(v); if tick then tick() end end
  return out
end

--- A map part read back, `value(line, tick)` making each record's value: `map, rows`, or nil.
local function readMap(part, value, tick)
  local out = {}
  local ok = eachRecord(part, NUMBERS, function(key, line)
    if out[key] ~= nil then return false end
    out[key] = value(line, tick)
  end, tick)
  if ok then return out, part.rows end
  return nil
end

local function asLine(line) return line end

--- A vendor's items as reverseVend keeps them: `{ [item] = false }`, none of them Full's.
local function asStock(line, tick)
  local out = {}
  for v in line:gmatch("%d+") do out[tonumber(v)] = false; tick() end
  return out
end

--- A name index in the shell's search shape, its ids still ascending; or nil.
local function readNames(part, tick)
  local ids, names, lens, n = {}, {}, {}, 0
  local ok = eachRecord(part, NAMED, function(key, name)
    if n > 0 and key <= ids[n] then return false end
    n = n + 1
    ids[n], names[n], lens[n] = key, name, #name
  end, tick)
  if ok then return { ids = ids, names = names, lens = lens }, part.rows end
  return nil
end

-- -- writing --------------------------------------------------------------------------------------

-- FORMATS[n] writes n numbers with commas between them: sixteen in one call makes one string where a
-- call a number made sixteen, a third of what a save allocated.
local BLOCK = 16
local FORMATS = {}
for n = 1, BLOCK do FORMATS[n] = ("%.0f,"):rep(n - 1) .. "%.0f" end

--- `list`'s numbers as text, commas between them, or nil when one cannot be written exactly.
local function lineOf(list, tick)
  local out, n = {}, #list
  for i = 1, n do
    local v = list[i]
    if type(v) ~= "number" or v < 0 or v >= EXACT or v % 1 ~= 0 then return nil end
  end
  for at = 1, n, BLOCK do
    local last = math.min(at + BLOCK - 1, n)
    out[#out + 1] = FORMATS[last - at + 1]:format(unpack(list, at, last))
    tick(last - at + 1)
  end
  return table.concat(out, ",")
end

local function stockLine(items, tick)
  local list = {}
  for itemID in pairs(items) do list[#list + 1] = itemID end
  return lineOf(list, tick)
end

--- A part being written: `add(id, text)` answers false for an id that is not a whole number or a text
--- that is nil, empty or holds a newline; `finish(rows)` answers the part.
local function writer()
  local part, held, size = { keys = 0, bytes = 0 }, {}, 0
  local function flush()
    if size == 0 then return end
    local chunk = table.concat(held, "\n")
    part[#part + 1], part.bytes = chunk, part.bytes + #chunk
    held, size = {}, 0
  end
  local function add(key, text)
    if key >= EXACT or key % 1 ~= 0 or not text or text == "" or text:find("\n", 1, true) then return false end
    local record = ("%.0f:%s"):format(key, text)
    if size > 0 and size + #record + 1 > CHUNK_BYTES then flush() end
    held[#held + 1], size, part.keys = record, size + #record + 1, part.keys + 1
    return true
  end
  local function finish(rows)
    flush()
    part.rows = rows
    return part
  end
  return add, finish
end

--- A map as a part, `text(value, tick)` making each record's line; or nil when it cannot be exact.
local function writeMap(map, rows, text, tick)
  local add, finish = writer()
  for key, value in pairs(map) do
    if not add(key, text(value, tick)) then return nil end
    tick()
  end
  return finish(rows)
end

local function writeNames(index, rows, tick)
  local add, finish = writer()
  for i, key in ipairs(index.ids) do
    if not add(key, index.names[i]) then return nil end
    tick()
  end
  return finish(rows)
end

-- -- one codec an index ----------------------------------------------------------------------------

local function mapCodec(value, text)
  return {
    read = function(part, tick) return readMap(part, value, tick) end,
    write = function(data, rows, tick) return writeMap(data, rows, text, tick) end,
  }
end

--- An index of several maps, `names`, each a part of its own.
local function mapsCodec(names)
  return {
    read = function(part, tick)
      if type(part) ~= "table" or not count(part.rows) then return nil end
      local out = {}
      for _, name in ipairs(names) do
        out[name] = readMap(part[name], numbersOf, tick)
        if not out[name] then return nil end
      end
      return out, part.rows
    end,
    write = function(data, rows, tick)
      local part = { rows = rows }
      for _, name in ipairs(names) do
        part[name] = writeMap(data[name], 0, lineOf, tick)
        if not part[name] then return nil end
      end
      return part
    end,
  }
end

local NAMES = { read = readNames, write = writeNames }
local CODECS = {
  drops = mapCodec(asLine, lineOf), skins = mapCodec(asLine, lineOf), vendors = mapCodec(asStock, stockLine),
  quests = mapsCodec({ "gives", "ends", "kill" }), itemQuests = mapsCodec({ "byItem", "bySource" }),
  itemNames = NAMES, npcNames = NAMES, questTitles = NAMES,
}

-- ForeverDBCreatures.lua's way in, private: its indexes' `store` closures call these three at call time.
lib.__indexStore = {
  numbersOf = numbersOf,
  --- Index `name`'s saved data and row count, or nil. A part that cannot be used is thrown away.
  load = function(name, tick)
    local all = parts()
    if not all or all[name] == nil then return nil end
    local data, rows = CODECS[name].read(all[name], tick)
    if data == nil then all[name] = nil end
    return data, rows
  end,
  --- Keep `data` as index `name`'s part, unless a part of this key is there already.
  save = function(name, data, rows, tick)
    local all = parts()
    if not all or all[name] ~= nil then return end
    local part = CODECS[name].write(data, rows, tick)
    all = parts()   -- the host may have handed over another table meanwhile
    if part and all then all[name] = part end
  end,
  --- Whether a save now would have somewhere to go.
  ready = function() return parts() ~= nil end,
}
