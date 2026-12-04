local _, NS = ...
-- core/Format.lua — NS.Format, the two figures more than one surface prints: money and a drop
-- chance, and a gathered subtype's label. The reagent badges' detail line (modules/ReagentBadges.lua) and the Recipe tree's source
-- list (modules/TreeView.lua) both read them, so they live once here (the plan's M5 carry-over: no
-- third copy).
--
-- Conventional: read inside functions only. Every word goes through NS.L.

NS.Format = NS.Format or {}
local Format = NS.Format
local L = NS.L

-- A gathered subtype's label (NS.Classify:Primary's `sub`).
local SUB_LABEL = {
    herb = L["Herb"], mining = L["Mining"], skinning = L["Skinning"], fishing = L["Fishing"],
    drop = L["Mob drop"], container = L["Container"],
}

--- A gathered subtype's label ("Herb", "Mob drop", ...), "Other" for none.
--- @param sub string|nil
--- @return string
function Format.SubLabel(sub) return SUB_LABEL[sub] or L["Other"] end

--- Copper as "1g 2s 3c", each part only when it is not zero ("0c" for nothing).
--- @param copper number
--- @return string
function Format.Money(copper)
    copper = math.floor(tonumber(copper) or 0)
    local parts = {}
    local g, s, c = math.floor(copper / 10000), math.floor(copper / 100) % 100, copper % 100
    if g > 0 then parts[#parts + 1] = L["%dg"]:format(g) end
    if s > 0 then parts[#parts + 1] = L["%ds"]:format(s) end
    if c > 0 or #parts == 0 then parts[#parts + 1] = L["%dc"]:format(c) end
    return table.concat(parts, " ")
end

--- A 0..1 chance (LibKa0s-ForeverDB-1.0's scale) as a percent, "25%", "2.5%", or "<0.1%" for a
--- rate that rounds to nothing (the database's step is 0.01%); nil for an unknown rate (the library
--- answers nil where the database says 0).
--- @param chance number|nil
--- @return string|nil
function Format.Percent(chance)
    if type(chance) ~= "number" or chance <= 0 then return nil end
    if chance * 100 < 0.05 then return "<0.1%" end
    local p = math.floor(chance * 1000 + 0.5) / 10
    if p == math.floor(p) then return ("%d%%"):format(p) end
    return ("%.1f%%"):format(p)
end
