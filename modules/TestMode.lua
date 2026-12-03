local _, NS = ...
-- modules/TestMode.lua — what test mode shows (preview-mode; the plan's M8): sample mats for the
-- mats bar and a sample recipe for the Mats tree window, so both surfaces can be seen and skinned on
-- a character with no profession, no mats and no ForeverDB.
--
-- The items are real item ids, so the client draws their icons and links; every count is INVENTED
-- here, never a ForeverDB row (ForeverDB's data is GPL-3.0). Nothing is stored, and nothing here is
-- read while test mode is off. The plan's M5 and M6 draw these through the real tree and bar; the
-- scaffold lists them as placeholder lines.

NS.TestMode = NS.TestMode or {}
local TMODE = NS.TestMode

-- The mats bar's sample, in MatsBar:Model()'s shape (the plan's M6): held categories in the default
-- order, each with its total, its most-held item and every item.
local BAR = {
    { key = "Herb",    items = { { itemID = 2447, n = 34 }, { itemID = 765, n = 12 } } },
    { key = "Ore",     items = { { itemID = 2770, n = 20 } } },
    { key = "Bar",     items = { { itemID = 2840, n = 8 } } },
    { key = "Cloth",   items = { { itemID = 2589, n = 61 }, { itemID = 2592, n = 9 } } },
    { key = "Leather", items = { { itemID = 2318, n = 15 } } },
    { key = "Spice",   items = { { itemID = 2678, n = 5 } } },
}

-- A deep copy: a caller may sort or trim what it is handed.
local function copy(t)
    if type(t) ~= "table" then return t end
    local out = {}
    for k, v in pairs(t) do out[k] = copy(v) end
    return out
end

--- The mats bar's sample model: each category's total and top item worked out from its items.
--- @return table
function TMODE.BarModel()
    local out = {}
    for i, cat in ipairs(BAR) do
        local total, top = 0, nil
        for _, it in ipairs(cat.items) do
            total = total + it.n
            if not top or it.n > top.n then top = it end
        end
        out[i] = { key = cat.key, total = total, top = copy(top), items = copy(cat.items) }
    end
    return out
end

-- The Mats tree's sample: Heavy Linen Bandage (recipe 3276) for 5, one reagent short, in the
-- TreeModel node shape the plan's M5 builds (the fields the placeholder reads).
local TREE = {
    key = "r3276", recipeID = 3276, itemID = 2581, name = "Heavy Linen Bandage", have = 0, need = 5,
    kind = "crafted", known = true,
    children = {
        { key = "i2589", itemID = 2589, name = "Linen Cloth", have = 61, need = 10, kind = "gathered", sub = "drop" },
    },
}

--- The Mats tree's sample root.
--- @return table
function TMODE.TreeRoot()
    return copy(TREE)
end
