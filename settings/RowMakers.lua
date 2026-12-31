local _, NS = ...
-- settings/RowMakers.lua — NS.Settings: the row makers, the checks and the dimming predicates every
-- page file of this addon declares its schema rows with (Ka0s Search Master's settings/RowMakers.lua,
-- which came from Ka0s Drop Watcher's settings/SchemaRows.lua), so a row on any page is shaped like
-- every other: `{ path, type, default, label, tooltip, validate, ... }`, its `default` read from
-- defaults/Profile.lua (savedvariables-§2) by the caller.
--
--   M.bool / M.pick / M.slider / M.map   a row of that kind, added to the list M.Collect is filling
--   M.color(path, default, ...)          a color swatch storing { r, g, b, a } (its skin companion is a bool row)
--                                        bool, pick, slider and color stamp the row's default line themselves
--   M.add(row)                           a row built by hand
--   M.with(base, fields)                 a copy of `base` with `fields` over it (shared group fields)
--   M.told(base, words, tail, ...)       `base` for a row whose tooltip is `words`, its default, then the tails
--   M.unless(path, want)                 the library's `disabledIf` predicate: dimmed while `path` is not `want`
--   M.choices{ v1, label1, ... }         a dropdown's ordered { value, text } list
--   M.wholeIn(lo, hi), M.isColor         checks
--   M.Collect(fn)                        run fn with every maker adding to a fresh list; answer it
--
-- LOAD-BEARING: after settings/Schema.lua (NS.GetSetting at call time) and before every page file.

NS.Settings = NS.Settings or {}
local Settings = NS.Settings

-- ── the checks ──────────────────────────────────────────────────────────────────────────────

local function isBool(v) return type(v) == "boolean" end

local function inRange(lo, hi)
    return function(v) return type(v) == "number" and v == v and v >= lo and v <= hi end
end

-- A value list in the ordered-array shape the Options dropdown and the Slash parser read.
local function choices(pairs_)
    local out = {}
    for i = 1, #pairs_, 2 do out[#out + 1] = { value = pairs_[i], text = pairs_[i + 1] } end
    return out
end

local function oneOf(list)
    local ok = {}
    for _, e in ipairs(list) do ok[e.value] = true end
    return function(v) return v ~= nil and ok[v] == true end
end

-- A whole number from lo to hi: a count, where the slider's step alone would let the CLI store 2.5.
local function wholeIn(lo, hi)
    local within = inRange(lo, hi)
    return function(v) return within(v) and v == math.floor(v) end
end

local function nonEmptyString(v) return type(v) == "string" and v:match("%S") ~= nil end

local function unit(n) return type(n) == "number" and n == n and n >= 0 and n <= 1 end

-- A color in the {r=,g=,b=,a=} shape, or the positional { r, g, b, a } the panel's swatch writes
-- (settings/OptionsSetup.lua's colorEncode), each channel 0 to 1 (alpha optional).
local function isColor(v)
    if type(v) ~= "table" then return false end
    if v.r == nil and v[1] ~= nil then
        return unit(v[1]) and unit(v[2]) and unit(v[3]) and (v[4] == nil or unit(v[4]))
    end
    return unit(v.r) and unit(v.g) and unit(v.b) and (v.a == nil or unit(v.a))
end

Settings.Checks = { isBool = isBool, inRange = inRange, oneOf = oneOf, wholeIn = wholeIn,
    nonEmptyString = nonEmptyString, isColor = isColor }

-- ── the dimming predicate ───────────────────────────────────────────────────────────────────

-- A row drawn disabled while it has nothing to do (the library's `disabledIf` predicate form): the
-- value is kept and the CLI still reaches it.
local function unless(path, want)
    return function() return NS.GetSetting(path) ~= want end
end

local function with(base, fields)
    local out = {}
    for k, v in pairs(base) do out[k] = v end
    for k, v in pairs(fields) do out[k] = v end
    return out
end

-- The tooltip of a row with tails (options-ui-§21, §32): its words, the library's default sentence
-- right after them (`defaultAfter`, LibKa0s#168), then each tail ("Needs ..."). With a tail it is a function
-- (LibKa0s#133), so the words stay an enUS key.
local function told(base, words, ...)
    local tails = { ... }
    if #tails == 0 then return with(base, { defaultAfter = words, tooltip = words }) end
    return with(base, { defaultAfter = words, tooltip = function()
        local text = words
        for _, tail in ipairs(tails) do text = NS.L["%s %s"]:format(text, tail) end
        return text
    end })
end

-- ── the row makers ──────────────────────────────────────────────────────────────────────────

-- The list a maker adds to: the one M.Collect is filling.
local into

local function add(row)
    if into then into[#into + 1] = row end
    return row
end

-- Every row says its default (options-ui-§32): the library puts "Default: <value>." right after the words
-- stamped here, worked out from the row at each hover, so no value is typed into a tooltip.
local function extend(row, extra)
    for k, v in pairs(extra or {}) do row[k] = v end
    if row.defaultAfter == nil and type(row.tooltip) == "string" then row.defaultAfter = row.tooltip end
    return add(row)
end

local function bool(path, default, label, tip, extra)
    return extend({ path = path, type = "bool", default = default, label = label, tooltip = tip,
        validate = isBool }, extra)
end

local function pick(path, default, list, label, tip, extra)
    return extend({ path = path, type = type(default) == "number" and "number" or "string",
        default = default, values = list, label = label, tooltip = tip, validate = oneOf(list) }, extra)
end

local function slider(path, default, lo, hi, step, label, tip, extra)
    return extend({ path = path, type = "number", default = default, min = lo, max = hi, step = step,
        label = label, tooltip = tip, validate = inRange(lo, hi) }, extra)
end

-- A color swatch (stores { r, g, b, a }, with a real default). A color that follows the skin does
-- so through a `<path>FromSkin` bool row beside it (skinning-§6, options-ui-§16), never through a
-- sentinel in the color value; the swatch stays live while that companion is on (options-ui-§17).
local function color(path, default, label, tip, extra)
    return extend({ path = path, type = "color", default = default, label = label, tooltip = tip,
        validate = isColor, hasAlpha = true }, extra)
end

local function map(path, default, validate, label, tip, extra)
    return extend({ path = path, type = "map", default = default, label = label, tooltip = tip,
        validate = validate, skipRender = true }, extra)
end

Settings.RowMakers = {
    add = add, bool = bool, pick = pick, slider = slider, map = map, color = color,
    with = with, told = told, unless = unless, choices = choices, wholeIn = wholeIn, isColor = isColor,
    Collect = function(fn)
        local out, saved = {}, into
        into = out
        local ok, err = pcall(fn)
        into = saved
        if not ok then error(err, 2) end
        return out
    end,
}
