-- LibKa0s-ForeverDB-1.0 -- ForeverDBSpots.lua: where a creature or an object stands, and the world
-- to map conversion behind it.
--
-- -- WHY IT IS A FILE OF ITS OWN ----------------------------------------------------------------
--
-- ForeverDB.lua's band disposition (docs/automated-tests/RESULTS.md, re-ruled 2026-12-21 at 1452
-- lines) named its re-check trigger as any line added to that file, and named this seam: the world
-- to map section (`UMAA_BOUNDS` through `worldSpots`), peeled to a secondary paired on the ForeverDB
-- shell before the next change adds a line there. The next change was ForeverDB minor 11's IsToy
-- (LK-TOY-1 of Ka0sAddonsCommonTasks docs/2026-12-24-IS_TOYS/), so the section moved here first.
-- Spots and its three map-point readers (`coord`, `mapPoints`, `mapSpots`) and `PREFIX` came with
-- it: Spots is the one caller of `worldSpots`, and nothing else in the shell read any of them, so
-- leaving Spots behind would have put a private hook across the cut for no reader's benefit. The
-- code is moved, not changed: every answer WorldToMap and Spots gave at minor 10 they give here.
--
-- WHAT CROSSES THE CUT. ForeverDB.lua (minor 7 or later) publishes `lib.__fdbKit`, its private
-- readers. This file reads ForeverDB only through them (`tbl`, `row`, `fullRow`, `num`, `id`), so
-- the shell's six rules hold here unchanged, and it sets `lib.__resetSpots`, which the shell's
-- `__reset` calls (from minor 11) to forget the two kept answers below.
--
-- Depends on the ForeverDB shell and on nothing else; a payload without this file has the shell's
-- members and neither WorldToMap nor Spots.

local lib = LibStub and LibStub("LibKa0s-ForeverDB-1.0", true)
if not lib or type(lib.__fdbKit) ~= "table" or type(lib.__fdbKit.fullRow) ~= "function" then return end

local SPOTS_MINOR = 1
-- Minor 1 (LK-TOY-1 of Ka0sAddonsCommonTasks docs/2026-12-24-IS_TOYS/): WorldToMap and Spots, moved
-- from ForeverDB.lua minor 10 unchanged (the shell's minor 4 members).
-- Paired on the SHELL's minor as well as this file's own, as ForeverDBCreatures.lua is.
if lib.__spotsMinor and lib.__spotsMinor >= SPOTS_MINOR
  and lib.__spotsShellMinor == lib.MINOR then return end
lib.__spotsMinor      = SPOTS_MINOR
lib.__spotsShellMinor = lib.MINOR

lib.MODULES = lib.MODULES or {}
lib.MODULES.ForeverDBSpots = SPOTS_MINOR

local kit = lib.__fdbKit
local num, id, tbl, row, fullRow = kit.num, kit.id, kit.tbl, kit.row, kit.fullRow

local COORD_SCALE = 1000   -- map coordinates are on 0..1000

-- `geoIndex` is WorldToMap's parsed `umaa` + `zbord` ({ src, zb, byContinent }), and `spwMemo`
-- Spots' converted `spw` answers ({ src, geo, byKey }), each kept with the tables it was built from.
local geoIndex, spwMemo

--- Forget both kept answers. The shell's `__reset` calls it; for tests, a host never does.
function lib.__resetSpots()
  geoIndex, spwMemo = nil, nil
end

-- -- map points -----------------------------------------------------------------------------------

local PREFIX = { npc = "c", object = "o" }

--- A coordinate on the database's 0..1000 scale, or nil.
local function coord(v)
  v = num(v)
  if v and v >= 0 and v <= COORD_SCALE then return v end
  return nil
end

--- One map's flat `{ x, y, x, y, ... }` list as new `{ x = 0..1, y = 0..1 }` points, a pair with
--- either value off the scale skipped; nil when no pair is usable.
local function mapPoints(coords)
  local points = {}
  for i = 1, #coords - 1, 2 do
    local x, y = coord(coords[i]), coord(coords[i + 1])
    if x and y then points[#points + 1] = { x = x / COORD_SCALE, y = y / COORD_SCALE } end
  end
  if #points == 0 then return nil end
  return points
end

--- One `spm`-shaped row (`{ [uiMap] = { x, y, x, y, ... } }`) as a new `{ [uiMap] = points }`,
--- nil when no map has a usable point.
local function mapSpots(maps)
  if type(maps) ~= "table" then return nil end
  local out, any = {}, false
  for mapID, coords in pairs(maps) do
    local points = id(mapID) and type(coords) == "table" and mapPoints(coords)
    if points then out[mapID], any = points, true end
  end
  if not any then return nil end
  return out
end

-- -- minor 4: world coordinates to map positions ------------------------------------------------

-- `umaa` positions: 1 the uiMap, 2 the continent, 3 the area id, then the bounds read here by name
-- (10 and 13, the Z bounds, are not read).
local UMAA_MAP, UMAA_CONT, UMAA_AREA = 1, 2, 3
local UMAA_BOUNDS = { UMINX = 4, UMINY = 5, UMAXX = 6, UMAXY = 7, MINX = 8, MINY = 9, MAXX = 11, MAXY = 12 }

--- A continent number (0 is one), or nil.
local function continentOf(v)
  v = num(v)
  if v and v >= 0 and v == math.floor(v) then return v end
  return nil
end

--- One `zbord` polygon (a flat `{ x, y, ... }` on 0..1000, three points or more) as
--- `{ pts, minX, minY, maxX, maxY }`, or nil when it is short or holds a value that is no number.
local function polygon(flat)
  if type(flat) ~= "table" or #flat < 6 then return nil end
  local minX, minY, maxX, maxY = math.huge, math.huge, -math.huge, -math.huge
  for i = 1, #flat - 1, 2 do
    local x, y = num(flat[i]), num(flat[i + 1])
    if not (x and y) then return nil end
    if x < minX then minX = x end
    if x > maxX then maxX = x end
    if y < minY then minY = y end
    if y > maxY then maxY = y end
  end
  return { pts = flat, minX = minX, minY = minY, maxX = maxX, maxY = maxY }
end

--- The polygons of `zbord[areaID]` for `continent`, or nil when it has none usable.
local function zonePolygons(zbord, areaID, continent)
  local z = zbord and areaID and zbord[areaID]
  if type(z) ~= "table" or type(z.m) ~= "table" then return nil end
  local c = num(z.c)
  if c and c ~= continent then return nil end
  local out = {}
  for _, flat in ipairs(z.m) do out[#out + 1] = polygon(flat) end
  if #out == 0 then return nil end
  return out
end

--- A `umaa` row's eight bounds by name, or nil when any one is not a number.
local function bounds(r)
  local u = {}
  for key, at in pairs(UMAA_BOUNDS) do
    u[key] = num(r[at])
    if u[key] == nil then return nil end
  end
  return u
end

--- One `umaa` row as a region, or nil when any field the conversion needs is malformed.
local function region(r, zbord)
  if type(r) ~= "table" then return nil end
  local u, mapID, cont = bounds(r), id(r[UMAA_MAP]), continentOf(r[UMAA_CONT])
  if not (u and mapID and cont) then return nil end
  if u.MAXX <= u.MINX or u.MAXY <= u.MINY or u.UMAXX <= u.UMINX or u.UMAXY <= u.UMINY then return nil end
  local area = num(r[UMAA_AREA])
  return {
    map = mapID, cont = cont, uMinX = u.UMINX, uMinY = u.UMINY, uMaxX = u.UMAXX, uMaxY = u.UMAXY,
    minX = u.MINX, minY = u.MINY, maxX = u.MAXX, maxY = u.MAXY,
    size = (u.MAXX - u.MINX) * (u.MAXY - u.MINY), polys = zonePolygons(zbord, area, cont),
  }
end

local function bySize(a, b)
  if a.size ~= b.size then return a.size < b.size end
  return a.map < b.map
end

--- The parsed `umaa` + `zbord`, built once per pair of tables: each continent's regions, smallest
--- first. Nil when ForeverDB is unavailable or has no `umaa`.
local function geoIndexFor()
  local umaa = tbl("umaa")
  if not umaa then return nil end
  local zbord = tbl("zbord")
  if geoIndex and geoIndex.src == umaa and geoIndex.zb == zbord then return geoIndex end
  local byContinent = {}
  for _, r in pairs(umaa) do
    local reg = region(r, zbord)
    if reg then
      local list = byContinent[reg.cont] or {}
      byContinent[reg.cont] = list
      list[#list + 1] = reg
    end
  end
  for _, list in pairs(byContinent) do table.sort(list, bySize) end
  geoIndex = { src = umaa, zb = zbord, byContinent = byContinent }
  return geoIndex
end

--- Even-odd point in polygon over a flat `{ x, y, ... }`.
local function inside(pts, px, py)
  local n, hit = #pts - #pts % 2, false
  local jx, jy = pts[n - 1], pts[n]
  for i = 1, n - 1, 2 do
    local ix, iy = pts[i], pts[i + 1]
    if (iy > py) ~= (jy > py) and px < (jx - ix) * (py - iy) / (jy - iy) + ix then hit = not hit end
    jx, jy = ix, iy
  end
  return hit
end

--- Whether any of `polys` holds the point (bounding box first).
local function inAny(polys, px, py)
  for _, p in ipairs(polys) do
    if px >= p.minX and px <= p.maxX and py >= p.minY and py <= p.maxY and inside(p.pts, px, py) then
      return true
    end
  end
  return false
end

--- The point's position on `reg`'s map, x and y on the map's 0..1 (world Y runs east to west and
--- world X south to north, so both are read from the region's max edge).
local function project(reg, wx, wy)
  local u = (reg.maxY - wy) / (reg.maxY - reg.minY)
  local v = (reg.maxX - wx) / (reg.maxX - reg.minX)
  return reg.uMinX + u * (reg.uMaxX - reg.uMinX), reg.uMinY + v * (reg.uMaxY - reg.uMinY)
end

local function holds(reg, wx, wy)
  return wx >= reg.minX and wx <= reg.maxX and wy >= reg.minY and wy <= reg.maxY
end

--- Where a world position lands on a map: `uiMapID, x, y` (x and y on 0..1), or nil (minor 4).
---
--- Pure: reads ForeverDB's `umaa` (one row per map assignment: `{ uiMap, continent, areaID,
--- uiMinX, uiMinY, uiMaxX, uiMaxY, minX, minY, minZ, maxX, maxY, maxZ }`) and `zbord[areaID] =
--- { c = continent, m = { polygon, ... } }` (each polygon a flat `{ x, y, ... }` on the zone's
--- 0..1000 map scale), and no client map API. Of the `umaa` rows on `continent` whose world region
--- holds the point, the smallest whose `zbord` polygon holds the converted point (even-odd) wins;
--- else the smallest with no `zbord` entry (normally the continent's own map); else nil. A
--- malformed row or polygon is skipped.
---
--- @param continent number
--- @param worldX number
--- @param worldY number
--- @return number|nil uiMapID, number|nil x, number|nil y
function lib.WorldToMap(continent, worldX, worldY)
  continent, worldX, worldY = continentOf(continent), num(worldX), num(worldY)
  if not (continent and worldX and worldY) then return nil end
  local geo = geoIndexFor()
  local list = geo and geo.byContinent[continent]
  if not list then return nil end
  local fbMap, fbX, fbY
  for _, reg in ipairs(list) do
    if holds(reg, worldX, worldY) then
      local x, y = project(reg, worldX, worldY)
      if reg.polys then
        if inAny(reg.polys, x * COORD_SCALE, y * COORD_SCALE) then return reg.map, x, y end
      elseif not fbMap then
        fbMap, fbX, fbY = reg.map, x, y
      end
    end
  end
  return fbMap, fbX, fbY
end

--- One `spw` entry (`{ { continent, worldX, worldY, worldX, worldY, ... }, ... }`) converted point
--- by point and grouped by map, or false when no point converts.
local function convertRuns(runs)
  local out, any = {}, false
  for _, run in ipairs(runs) do
    local list = type(run) == "table" and run or {}
    for i = 2, #list - 1, 2 do
      local mapID, x, y = lib.WorldToMap(list[1], list[i], list[i + 1])
      if mapID and x >= 0 and x <= 1 and y >= 0 and y <= 1 then
        local points = out[mapID] or {}
        out[mapID], any = points, true
        points[#points + 1] = { x = x, y = y }
      end
    end
  end
  return any and out or false
end

--- A deep copy of a `{ [map] = { { x, y }, ... } }` answer.
local function copySpots(spots)
  local out = {}
  for mapID, points in pairs(spots) do
    local list = {}
    for i, p in ipairs(points) do list[i] = { x = p.x, y = p.y } end
    out[mapID] = list
  end
  return out
end

--- `spw[key]` converted, memoized per key for the session with the `spw` and geometry it was
--- built from; a fresh copy each call, or nil.
local function worldSpots(key)
  local spw = tbl("spw")
  local runs = spw and spw[key]
  if type(runs) ~= "table" then return nil end
  local geo = geoIndexFor()
  if not geo then return nil end
  if not (spwMemo and spwMemo.src == spw and spwMemo.geo == geo) then
    spwMemo = { src = spw, geo = geo, byKey = {} }
  end
  local got = spwMemo.byKey[key]
  if got == nil then
    got = convertRuns(runs)
    spwMemo.byKey[key] = got
  end
  if not got then return nil end
  return copySpots(got)
end

--- Where a creature or an object stands: a new table `{ [uiMapID] = { { x, y }, ... } }` with x and
--- y on 0..1, and the table it came from, `origin` (`"spz"`, `"spm"` or `"spw"`; minor 4); nil
--- when ForeverDB has no spot for it.
---
--- `kind` is `"npc"` or `"object"`; anything else is no answer. The key is `"c<id>"` or
--- `"o<id>"`, read in this order: ForeverDB_Full's `spz` when that addon is loaded (the shape of
--- `spm`); `spm[key] = { [uiMap] = { x, y, x, y, ... } }` on 0..1000, each pair over 1000 and a pair
--- with either value outside 0..1000 skipped; then `spw[key]`, world coordinates converted point by
--- point through WorldToMap and grouped by the map each lands on (a point on no map skipped),
--- memoized per key for the session and copied out fresh.
---
--- @param kind string
--- @param sourceID number
--- @return table|nil spots, string|nil origin
function lib.Spots(kind, sourceID)
  local prefix = type(kind) == "string" and PREFIX[kind]
  sourceID = id(sourceID)
  if not (prefix and sourceID) or not lib.Available() then return nil end
  local key = prefix .. sourceID
  local out = mapSpots(fullRow("spz", key))
  if out then return out, "spz" end
  out = mapSpots(row("spm", key))
  if out then return out, "spm" end
  out = worldSpots(key)
  if out then return out, "spw" end
  return nil
end
