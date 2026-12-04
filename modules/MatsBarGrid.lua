local _, NS = ...
-- modules/MatsBarGrid.lua — NS.MatsBarGrid, the mats bar's "grid" layout (the plan's M6, the
-- design's §6.5): one row per held category, in bar.order, its name on the left (bar.labels) and
-- every held item of it after the name, most held first or by name (bar.gridSort; an item whose
-- name the client has not cached yet sorts after the named ones, by id). A vertical bar
-- (bar.orientation) turns the rows into columns, each name above its column.
--
-- The labels and the slots come from the host's pools (modules/MatsBar.lua), released before every
-- lay, and the slots are painted and clicked as every slot is (modules/MatsBarSlot.lua: the same
-- macro-bar look as the bar layout's, v0.2.0's M7). Nothing here is protected.

NS.MatsBarGrid = NS.MatsBarGrid or {}
local G = NS.MatsBarGrid
local L, C = NS.L, NS.Constants
local BAR = C.MATS_BAR

local rows = {}   -- as last laid: { { key, label, items = { itemID... } } }

-- `items` in the grid's order: by count (the model's own order), or by name.
local function sorted(items, how)
    if how ~= "name" then return items end
    local names, out = {}, {}
    for i, it in ipairs(items) do
        out[i] = it
        names[it.itemID] = NS.MatsBar.ItemName(it.itemID)
    end
    table.sort(out, function(a, b)
        local na, nb = names[a.itemID], names[b.itemID]
        if (na ~= nil) ~= (nb ~= nil) then return na ~= nil end
        if na and na ~= nb then return na < nb end
        return a.itemID < b.itemID
    end)
    return out
end

-- Row `i`'s name label: left of a horizontal row, above a vertical column.
local function placeLabel(label, key, i, look, labelW)
    local MB = NS.MatsBar
    local step = look.size + look.gap
    label:SetText(look.labels and L[key] or "")
    label:SetJustifyH("LEFT")
    label:SetWordWrap(false)
    if look.vertical then
        label:SetWidth(step)
        MB.Place(label, (i - 1) * step, 0)
    else
        label:SetWidth(math.max(labelW - BAR.PAD, 1))
        MB.Place(label, 0, (i - 1) * step + (look.size - BAR.LABEL_H) / 2)
    end
end

-- Row `i`: its label and its items' slots; answers the row record.
local function layRow(i, cat, look, labelW, labelH)
    local MB = NS.MatsBar
    local step = look.size + look.gap
    local label = MB.Acquire("label")
    placeLabel(label, cat.key, i, look, labelW)
    local row = { key = cat.key, label = label, items = {} }
    for j, it in ipairs(sorted(cat.items, look.sort)) do
        local s = MB.Acquire("slot")
        NS.MatsBarSlot.Paint(s, it.itemID, it.n, look, { kind = "item", itemID = it.itemID, n = it.n, cat = cat.key })
        if look.vertical then
            MB.Place(s, (i - 1) * step, labelH + (j - 1) * step)
        else
            MB.Place(s, labelW + (j - 1) * step, (i - 1) * step)
        end
        row.items[j] = it.itemID
    end
    return row
end

--- Lay `model` as one row per category (MB.Look's `look`); answers the bar's width and height.
--- @return number, number
function G.Lay(model, look)
    local labelW = (look.labels and not look.vertical) and BAR.GRID_LABEL_W or 0
    local labelH = (look.labels and look.vertical) and BAR.LABEL_H or 0
    local step = look.size + look.gap
    local most = 1
    rows = {}
    for i, cat in ipairs(model) do
        rows[i] = layRow(i, cat, look, labelW, labelH)
        most = math.max(most, #cat.items)
    end
    local along = most * step - look.gap
    local across = math.max(#model, 1) * step - look.gap
    local w, h = labelW + along, across
    if look.vertical then w, h = across, labelH + along end
    return w + 2 * BAR.PAD, h + 2 * BAR.PAD
end

--- The rows as last laid (the suites and diagnostics read them).
function G.Rows() return rows end
