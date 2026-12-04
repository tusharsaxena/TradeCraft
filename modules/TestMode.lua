local _, NS = ...
-- modules/TestMode.lua — what test mode shows (preview-mode; the plan's M8): sample mats for the
-- mats bar and a sample recipe for the Mats tree window, so both surfaces can be seen and skinned on
-- a character with no profession, no mats and no ForeverDB.
--
-- The items are real item ids, so the client draws their icons and links; every count is INVENTED
-- here, never a ForeverDB row (ForeverDB's data is GPL-3.0). Nothing is stored, and nothing here is
-- read while test mode is off. The tree window draws its sample through NS.TreeView (the plan's M5);
-- the bar draws its own through the real bar (M6).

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

-- The Mats tree's sample: Heavy Linen Bandage (recipe 3276) for 5, its one reagent held, in
-- NS.TreeModel:Build's node shape (modules/TreeModel.lua). Icons and notes are filled at call time.
local TREE = {
    key = "r3276", root = true, depth = -1, recipeID = 3276, itemID = 2581, name = "Heavy Linen Bandage",
    have = 0, need = 5, kind = "crafted", known = true, cached = true,
    children = {
        { key = "r3276/i2589", depth = 0, itemID = 2589, name = "Linen Cloth", have = 61, need = 10,
          satisfied = true, kind = "gathered", sub = "drop", cached = true, children = {} },
    },
}

-- Fill each node's icon (the client's, by id) and note (its kind's words).
local function dress(node)
    node.icon = NS.Compat.ItemIcon(node.itemID) or NS.TreeModel.PLACEHOLDER_ICON
    if node.kind == "gathered" then node.note = NS.L["Gathered · %s"]:format(NS.Format.SubLabel(node.sub)) end
    if node.kind == "crafted" then node.note = NS.L["Crafted"] end
    for _, ch in ipairs(node.children or {}) do dress(ch) end
    return node
end

--- The Mats tree's sample root.
--- @return table
function TMODE.TreeRoot()
    return dress(copy(TREE))
end
