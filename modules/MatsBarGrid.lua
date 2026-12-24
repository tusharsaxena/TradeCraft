local _, NS = ...
-- modules/MatsBarGrid.lua — NS.MatsBarGrid, the mats bar's "grid" layout (the plan's M6, the
-- design's §6.5): one row per held category, in bar.order, its name on the left (bar.labels) and
-- every held item of it after the name, most held first or by name (bar.gridSort; an item whose
-- name the client has not cached yet sorts after the named ones, by id: NS.MatsBar.SortItems). A bar
-- growing up or down (bar.grow) turns the rows into columns, each name above its column. The names
-- take bar.labelText and the category accents (NS.MatsBarSlot.LabelLook); the grid does not wrap.
--
-- The labels and the slots come from the host's pools (modules/MatsBar.lua), released before every
-- lay, and the slots are painted and clicked as every slot is (modules/MatsBarSlot.lua: the same
-- macro-bar look as the bar layout's, v0.2.0's M7). Nothing here is protected.

NS.MatsBarGrid = NS.MatsBarGrid or {}
local G = NS.MatsBarGrid
local C = NS.Constants
local BAR = C.MATS_BAR

local rows = {}   -- as last laid: { { key, label, items = { itemID... }, slots = { slot... } } }

-- Row `i`'s name label: left of a horizontal row, above a vertical column.
local function placeLabel(label, key, i, look, labelW)
    local MB = NS.MatsBar
    local step = look.size + look.gap
    label:SetText(look.labels and NS.MatsBarSlot.CategoryLabel(key) or "")
    NS.MatsBarSlot.LabelLook(label, key)
    label:SetJustifyH("LEFT")
    label:SetWordWrap(false)
    if look.vertical then
        label:SetWidth(step)
        MB.Place(label, (i - 1) * step, 0)
    else
        label:SetWidth(math.max(labelW - BAR.PAD, 1))
        MB.Place(label, 0, (i - 1) * step + (look.size - look.labelLine) / 2)
    end
end

-- Row `i`: its label and its items' slots; answers the row record.
local function layRow(i, cat, look, labelW, labelH)
    local MB = NS.MatsBar
    local step = look.size + look.gap
    local label = MB.Acquire("label")
    placeLabel(label, cat.key, i, look, labelW)
    local row = { key = cat.key, label = label, items = {}, slots = {} }
    for j, it in ipairs(NS.MatsBar.SortItems(cat.items, look.sort)) do
        local s = MB.Acquire("slot")
        NS.MatsBarSlot.Paint(s, it.itemID, it.n, look, { kind = "item", itemID = it.itemID, n = it.n, cat = cat.key },
            it.total, it.away)
        if look.vertical then
            MB.Place(s, (i - 1) * step, labelH + (j - 1) * step)
        else
            MB.Place(s, labelW + (j - 1) * step, (i - 1) * step)
        end
        row.items[j], row.slots[j] = it.itemID, s
    end
    return row
end

--- Lay `model` as one row per category (MB.Look's `look`); answers the bar's width and height.
--- @return number, number
function G.Lay(model, look)
    local labelW = (look.labels and not look.vertical) and BAR.GRID_LABEL_W or 0
    local labelH = look.vertical and look.labelH or 0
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
    return w + 2 * look.pad, h + 2 * look.pad
end

--- New counts for the slots as last laid (PF-TC-01): `model` has the laid model's shape (the same
--- rows, each with the same items in the same sort), so each slot keeps its place and takes its
--- item's new stack.
function G.Recount(model, look)
    for i, cat in ipairs(model) do
        local row = rows[i]
        for j, it in ipairs(NS.MatsBar.SortItems(cat.items, look.sort)) do
            local s = row and row.slots[j]
            if s then
                NS.MatsBarSlot.Recount(s, it.n, look, { kind = "item", itemID = it.itemID, n = it.n, cat = cat.key },
                    it.total, it.away)
            end
        end
    end
end

--- The rows as last laid (the suites and diagnostics read them).
function G.Rows() return rows end
