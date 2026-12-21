local _, NS = ...
-- modules/TreeModel.lua — NS.TreeModel, the Recipe tree's model (the plan's M5, the design's §6.4): a
-- recipe (or an item) expanded into its reagents, each crafted reagent into its own recipe's
-- reagents, and the roll-up of what is left to gather and to buy.
--
-- A NODE is { key, itemID, recipeID, name, icon, have, need, kind, sub, known, note, children,
-- cached, satisfied, depth, cycle, capped, root }. The root of a recipe asks for `qty` crafts and its
-- children are the recipe's reagents times `qty`. A crafted reagent (NS.Classify:Primary's
-- "crafted") is expanded through one maker: the first one this character knows, in
-- LibKa0s-Recipes-1.0's ByMade order, else the first one (shown "not learned": the design lists
-- unknown sub-recipes too). It is made in ceil(short / madeMin) batches, so its children are what
-- the missing part costs; a held reagent (have >= need) lists what all of `need` would cost, and the
-- view collapses it by default. Crafting maths reads madeMin only, so a count is never optimistic.
--
-- BOUNDS (Review Focus 1): reagents sit at depth 0 and a node expands only below tree.depth (1..4,
-- capped by NS.Craft.MAX_DEPTH); an item or a recipe already on the path from the root is listed but
-- never expanded again (`cycle`), so a transmute pair cannot recurse.
--
-- STOCK is handed out once (as NS.Craft does, modules/Craftability.lua): one pool per Build, seeded
-- from the bags on first sight, and each node takes min(need, what is left) in depth-first order, so
-- a reagent under two parents (or both a reagent and a sub-reagent) is not counted twice. A node's
-- `have` is its share. A held node's display-only children read a scratch copy, consuming nothing.
--
-- UNCACHED ITEMS (Review Focus 2): a name the client has not cached reads "Loading item <id>" with a
-- question-mark icon, the item's data is requested once a session, and the root's `pending` set
-- names it, so the view rebuilds on its ITEM_DATA_LOAD_RESULT (modules/TreeView.lua). An item whose
-- load failed (TM:MarkFailed) reads "Unknown item <id>" and is never asked for again.
--
-- USED IN (the plan's M6): `{ itemID =, usedIn = true }` builds the item's root and one row per
-- recipe that takes it (LibKa0s-Recipes-1.0's ByReagent, the known ones first), each showing how
-- many a craft takes against what the bags hold. A mats-bar slot's click opens it; it rolls up
-- nothing. A row whose per-craft amount neither the facts nor the library record names carries
-- `unknownNeed`, is never satisfied and reads "?".
--
-- THE MAT VIEW (round 3 R3): `{ itemID =, mat = true }` builds the item alone, one root band keyed
-- "m<id>" with no children (the recipes using it are the reagent card's Used in tab), counting its
-- users for the status line (`usedCount`, `usedKnown`). It rolls up nothing.
--
-- Nothing here loads ForeverDB: Primary and Sources read it only while it is loaded, and without it
-- a node that is not crafted reads "Source needs ForeverDB", or "Loading sources…" while a load this
-- addon asked for is on its way (Review Focus 5; NS.Classify:NoSourcesNote). A vendor's price is
-- NS.Prices.Vendor's (modules/Prices.lua, v0.2.0's M5), read at call time.

NS.TreeModel = NS.TreeModel or {}
local TM = NS.TreeModel
local L, C = NS.L, NS.Constants
local Compat = NS.Compat

TM.PLACEHOLDER_ICON = 134400   -- INV_Misc_QuestionMark, the client's own "no icon" art

local requested = {}   -- item ids asked for this session (once each)
local failed = {}      -- item ids whose load came back unsuccessful

--- An item's load failed (ITEM_DATA_LOAD_RESULT with success false): it is no longer waited on.
function TM:MarkFailed(itemID)
    if type(itemID) == "number" then failed[itemID] = true end
end

--- Whether `itemID`'s load failed this session (the shopping window and the tracker read "Unknown
--- item" for it).
--- @return boolean
function TM:IsFailed(itemID)
    return failed[itemID] == true
end

--- Ask the client for `itemID`'s data once a session (the model's own set: the recipe card's late sell
--- price shares it, so no item is asked for twice). A failed item is not asked again.
--- @param itemID number
function TM:Request(itemID)
    if type(itemID) ~= "number" or requested[itemID] or failed[itemID] then return end
    requested[itemID] = true
    Compat.RequestItem(itemID)
end

--- Forget the session's requests and failures (the stand-down).
function TM:ResetRequests()
    requested, failed = {}, {}
end

-- The sub-recipe depth: `want` when given (a caller that needs every level, such as the shopping
-- list), else the Recipe tree's display setting (tree.depth); clamped to 1..NS.Craft.MAX_DEPTH.
local function depthCap(want)
    local d = tonumber(want) or tonumber(NS.GetSetting and NS.GetSetting("tree.depth")) or NS.Craft.MAX_DEPTH
    return math.max(1, math.min(math.floor(d), NS.Craft.MAX_DEPTH))
end

local function clampQty(qty)
    return math.max(1, math.min(math.floor(tonumber(qty) or 1), C.TREE.QTY_MAX))
end

-- The yield words ("makes 2-3"), only while tree.showPredicted is on and the recipe makes more than one.
local function yieldNote(facts)
    if not (facts and NS.GetSetting("tree.showPredicted")) then return nil end
    local lo, hi = tonumber(facts.madeMin) or 1, tonumber(facts.madeMax) or 1
    if hi > lo then return L["makes %d-%d"]:format(lo, hi) end
    if lo > 1 then return L["makes %d"]:format(lo) end
    return nil
end

local function join(a, b)
    if a and b then return L["%s · %s"]:format(a, b) end
    return a or b
end

-- The note of a crafted node: its maker (not learned, when it is not), the yield, a cycle or the cap.
local function craftedNote(node, facts)
    local note = facts and facts.name and L["Made by %s"]:format(facts.name) or L["Crafted"]
    if node.recipeID and not node.known then note = join(note, L["not learned"]) end
    note = join(note, yieldNote(facts))
    if node.cycle then note = join(note, L["made from itself"]) end
    if node.capped then note = join(note, L["deeper sub-recipes not shown"]) end
    return note
end

-- The note of a node that is not crafted: its source kind, or why there is none.
local function sourceNote(node)
    local src = NS.Classify:Sources(node.itemID)
    if not src then return NS.Classify:NoSourcesNote() end
    if node.kind == "vendor" then
        local price = NS.Prices.Vendor(node.itemID, src)
        return price and L["Vendor · %s"]:format(NS.Format.Money(price)) or L["Vendor"]
    end
    if node.kind == "gathered" then return L["Gathered · %s"]:format(NS.Format.SubLabel(node.sub)) end
    return L["No source recorded"]
end

-- An item's name and icon, a placeholder for an uncached one (and its data requested).
local function describe(node, ctx)
    local id = node.itemID
    node.name = id and Compat.ItemName(id)
    node.icon = id and Compat.ItemIcon(id) or TM.PLACEHOLDER_ICON
    node.cached = node.name ~= nil
    if node.cached or not id then return end
    if failed[id] then
        node.name = L["Unknown item %d"]:format(id)
        return
    end
    node.name = L["Loading item %d"]:format(id)
    ctx.pending[id] = true
    TM:Request(id)
end

-- How much of `item` the pool has left, seeded from the bags on first sight.
local function stock(pool, item)
    local n = pool[item]
    if n == nil then
        n = NS.Counts:Have(item)
        pool[item] = n
    end
    return n
end

local function copy(t)
    local out = {}
    for k, v in pairs(t) do out[k] = v end
    return out
end

-- The maker to expand `itemID` through: the first known one in ByMade order, else the first one.
local function pickMaker(itemID)
    local makers = NS.RecipeFacts:MakersOf(itemID)
    for _, spell in ipairs(makers) do
        if NS.Known:IsKnown(spell) then return spell, true end
    end
    return makers[1], false
end

local itemNode   -- forward: itemNode and addReagents recurse into each other

-- `node`'s children: `facts`' reagents times `batches`, one level below `depth`.
local function addReagents(node, facts, batches, depth, path, ctx)
    node.children = {}
    for _, r in ipairs(facts and facts.reagents or {}) do
        local key = node.key .. "/i" .. tostring(r.item)
        node.children[#node.children + 1] = itemNode(r.item, r.count * batches, depth, path, key, ctx)
    end
end

-- Expand a crafted node through its maker, unless the path already holds it or the cap is reached.
local function expand(node, depth, path, ctx)
    local maker, known = pickMaker(node.itemID)
    node.recipeID, node.known = maker, known
    if not maker then return nil end
    local facts = NS.RecipeFacts:Get(maker)
    if path.items[node.itemID] or path.recipes[maker] then
        node.cycle = true
    elseif depth >= ctx.maxDepth then
        node.capped = true
    elseif facts then
        local short = node.need - node.have
        local batches = math.ceil((short > 0 and short or node.need) / math.max(1, tonumber(facts.madeMin) or 1))
        path.items[node.itemID], path.recipes[maker] = true, true
        local pool = ctx.pool
        if short <= 0 then ctx.pool = copy(pool) end   -- display only: a scratch pool
        addReagents(node, facts, batches, depth + 1, path, ctx)
        ctx.pool = pool
        path.items[node.itemID], path.recipes[maker] = nil, nil
    end
    return facts
end

-- One item node `need` deep at `depth`, under the path of items and recipes from the root.
itemNode = function(itemID, need, depth, path, key, ctx)
    local node = { key = key, itemID = itemID, need = need, depth = depth, children = {} }
    describe(node, ctx)
    local left = stock(ctx.pool, itemID)
    node.have = math.min(need, left)
    ctx.pool[itemID] = left - node.have
    node.satisfied = node.have >= need
    if not node.satisfied then   -- the Have cell's chip (TradeCraft #1, #3): 0, 0 with no source
        node.bank, node.alts = NS.Holdings:Elsewhere(itemID)
    end
    node.kind, node.sub = NS.Classify:Primary(itemID)
    if node.kind == "crafted" then
        node.note = craftedNote(node, expand(node, depth, path, ctx))
    else
        node.note = sourceNote(node)
    end
    return node
end

-- The root of a recipe: `qty` crafts, its reagents times `qty`.
local function recipeRoot(recipeID, qty, ctx)
    local facts = NS.RecipeFacts:Get(recipeID)
    local made = facts and facts.made
    local node = { key = "r" .. tostring(recipeID), root = true, recipeID = recipeID, itemID = made,
                   need = qty, depth = -1, kind = "crafted", known = NS.Known:IsKnown(recipeID), children = {} }
    describe(node, ctx)
    if facts and facts.name and (not made or not node.cached) then node.name = facts.name end
    if not made and not facts then node.name = L["Recipe %d"]:format(recipeID) end
    node.have = made and NS.Counts:Have(made) or 0
    node.note = facts and craftedNote(node, facts) or L["No recipe data"]
    local path = { items = {}, recipes = { [recipeID] = true } }
    if made then path.items[made] = true end
    addReagents(node, facts, qty, 0, path, ctx)
    return node
end

-- ── used in (the plan's M6: a mats-bar slot's click) ────────────────────────────────────────

-- How many of `itemID` one craft of `spell` takes: its facts' reagents (the live schematic's Basic
-- slots first), else the library record (which also lists optional and finishing reagents); 0 when
-- neither names it.
local function perCraft(facts, spell, itemID)
    for _, r in ipairs(facts and facts.reagents or {}) do
        if r.item == itemID then return r.count end
    end
    local rec = NS.Recipes.Get(spell)
    local n = type(rec) == "table" and type(rec.reagents) == "table" and tonumber(rec.reagents[itemID])
    return n or 0
end

-- The recipes using `itemID` (LibKa0s-Recipes-1.0's ByReagent, read-only, so copied): the known
-- ones first, each group in ascending spell order.
local function usersOf(itemID)
    local known, rest = {}, {}
    for _, spell in ipairs(NS.Recipes.ByReagent(itemID)) do
        local into = NS.Known:IsKnown(spell) and known or rest
        into[#into + 1] = spell
    end
    for _, spell in ipairs(rest) do known[#known + 1] = spell end
    return known
end

-- One recipe row under a used-in root: the recipe's name and what it makes (its icon), how many of
-- the item a craft takes against what the bags hold. A row never expands.
local function userNode(spell, root)
    local facts = NS.RecipeFacts:Get(spell)
    local made = facts and facts.made
    local per = perCraft(facts, spell, root.itemID)
    local node = { key = root.key .. "/r" .. tostring(spell), depth = 0, recipeID = spell, itemID = made,
                   need = per, have = math.min(root.have, per), kind = "crafted", cached = true,
                   known = NS.Known:IsKnown(spell), children = {} }
    -- an unknown per-craft amount is never "satisfied" (no green 0/0)
    node.satisfied = per > 0 and root.have >= per
    node.unknownNeed = per == 0 or nil
    node.name = facts and facts.name or L["Recipe %d"]:format(spell)
    node.icon = made and Compat.ItemIcon(made) or TM.PLACEHOLDER_ICON
    node.note = per > 0 and L["Uses %d"]:format(per) or L["Uses ?"]
    if not node.known then node.note = L["%s · not learned"]:format(node.note) end
    return node
end

-- The root of an item's "used in" view: the item, then every recipe using it (known first).
local function usedInRoot(itemID, ctx)
    local node = { key = "u" .. tostring(itemID), root = true, usedIn = true, itemID = itemID, depth = -1,
                   need = 0, children = {} }
    describe(node, ctx)
    node.have = NS.Counts:Have(itemID)
    node.kind, node.sub = NS.Classify:Primary(itemID)
    for _, spell in ipairs(usersOf(itemID)) do node.children[#node.children + 1] = userNode(spell, node) end
    local n = #node.children
    if n == 0 then
        node.note = L["Used in no recipe"]
    else
        node.note = (n == 1 and L["Used in %d recipe"] or L["Used in %d recipes"]):format(n)
    end
    return node
end

-- The root of the Recipe tree's mat view (round 3 R3: a mats-bar slot, the recipe root's Ctrl-click): the item
-- alone, one header band with no children; the recipes using it are the reagent card's Used in tab.
-- It counts them (the status line's "Used in N recipes · K known").
local function matRoot(itemID, ctx)
    local node = { key = "m" .. tostring(itemID), root = true, mat = true, itemID = itemID, depth = -1,
                   need = 0, children = {} }
    describe(node, ctx)
    node.have = NS.Counts:Have(itemID)
    node.kind, node.sub = NS.Classify:Primary(itemID)
    local users = usersOf(itemID)
    node.usedCount, node.usedKnown = #users, 0
    for _, spell in ipairs(users) do
        if NS.Known:IsKnown(spell) then node.usedKnown = node.usedKnown + 1 end
    end
    return node
end

--- The tree for `root` ({ recipeID = } or { itemID = }) at `qty` (crafts of a recipe, or items),
--- 1..C.TREE.QTY_MAX. `{ itemID =, usedIn = true }` is instead the item and the recipes using it
--- (qty unused), and `{ itemID =, mat = true }` the item alone (the mat view, round 3 R3). The root
--- carries `pending`, the uncached item ids it asked the client for. `opts.maxDepth` overrides the
--- Recipe tree's display depth (tree.depth), clamped to NS.Craft.MAX_DEPTH: a model that must not
--- depend on a display setting (the shopping list) passes NS.Craft.MAX_DEPTH.
--- @param root table
--- @param qty number
--- @param opts table|nil
--- @return table|nil node
function TM:Build(root, qty, opts)
    if type(root) ~= "table" then return nil end
    qty = clampQty(qty)
    local ctx = { maxDepth = depthCap(type(opts) == "table" and opts.maxDepth or nil), pending = {}, pool = {} }
    local node
    if type(root.recipeID) == "number" then
        node = recipeRoot(root.recipeID, qty, ctx)
    elseif type(root.itemID) == "number" and root.usedIn then
        node = usedInRoot(root.itemID, ctx)
    elseif type(root.itemID) == "number" and root.mat then
        node = matRoot(root.itemID, ctx)
    elseif type(root.itemID) == "number" then
        node = itemNode(root.itemID, qty, 0, { items = {}, recipes = {} }, "i" .. root.itemID, ctx)
        node.root = true
    else
        return nil
    end
    node.qty, node.pending = qty, ctx.pending
    return node
end

-- ── the roll-up ─────────────────────────────────────────────────────────────────────────────

local function tally(list, index, itemID, n)
    local e = index[itemID]
    if not e then
        e = { itemID = itemID, n = 0 }
        index[itemID] = e
        list[#list + 1] = e
    end
    e.n = e.n + n
end

-- Whether `node` passes its need to its children: an expanded crafted node the player can make. An
-- unlearned maker's children are drawn for reading only, as the shopping list treats them.
local function looksThrough(node)
    return #(node.children or {}) > 0 and node.known ~= false
end

-- What `node` still needs: an expanded crafted node passes it to its children; a leaf adds its
-- shortfall to buy (vendor) or gather (everything else, a capped, cyclic or unlearned crafted leaf
-- included).
local function walk(node, acc)
    if node.satisfied then return end
    if looksThrough(node) then
        for _, ch in ipairs(node.children) do walk(ch, acc) end
        return
    end
    local short = node.need - node.have
    if short <= 0 or not node.itemID then return end
    if node.kind == "vendor" then
        tally(acc.buy, acc.buyAt, node.itemID, short)
    else
        tally(acc.gather, acc.gatherAt, node.itemID, short)
    end
end

-- A recipe root's crafts: NS.Craft's now and what sub-crafts add on top (Possible - now), else 0, 0.
local function crafts(node)
    local e = node.depth == -1 and node.recipeID and NS.Craft:Evaluate(node.recipeID)
    if not e then return 0, 0 end
    local now = e.now or 0
    return now, math.max(0, (NS.Craft:Possible(node.recipeID) or 0) - now)
end

-- What the bank and the alts cover of each entry of `list` (NS.Holdings, TradeCraft #1, #3): taken off
-- its `n` into `fetch`, entries left with nothing dropped.
local function fetchFrom(list, fetch)
    for i = #list, 1, -1 do
        local e = list[i]
        local bank, alts = NS.Holdings:Elsewhere(e.itemID)
        local take = math.min(e.n, bank + alts)
        if take > 0 then
            fetch[#fetch + 1] = { itemID = e.itemID, n = take }
            e.n = e.n - take
            if e.n <= 0 then table.remove(list, i) end
        end
    end
end

--- What the tree still needs: { gather = { { itemID, n } }, buy = { { itemID, n, cost } },
--- fetch = { { itemID, n } }, craftNow, afterSub } (fetch: what the bank and the alts hold of the
--- shortfall, taken off gather and buy first; empty with no NS.Holdings source) (cost nil when no vendor price is known; the two counts NS.Craft's now and
--- the sub-crafts' gain on top of it, Possible - now, for a recipe root, else 0). A recipe root walks its reagents; an item root walks itself; a
--- used-in root rolls up nothing.
--- @param node table a Build root
--- @return table
function TM:Rollup(node)
    local acc = { gather = {}, gatherAt = {}, buy = {}, buyAt = {} }
    if type(node) ~= "table" or node.usedIn or node.mat then
        return { gather = {}, buy = {}, fetch = {}, craftNow = 0, afterSub = 0 }
    end
    local from = node.depth == -1 and node.children or { node }
    for _, ch in ipairs(from) do walk(ch, acc) end
    local fetch = {}
    fetchFrom(acc.gather, fetch)
    fetchFrom(acc.buy, fetch)
    for _, e in ipairs(acc.buy) do
        local price = NS.Prices.Vendor(e.itemID)
        e.cost = price and price * e.n or nil
    end
    local now, extra = crafts(node)
    return { gather = acc.gather, buy = acc.buy, fetch = fetch, craftNow = now, afterSub = extra }
end

-- ── the leaves (the tracker's progress, the plan's M7) ─────────────────────────────────────

-- `node`'s leaves into `acc`: a satisfied node (its children are display only), an unlearned
-- maker's node or one with no children is a leaf; anything else passes to its children. One entry
-- per item, summed.
local function leafWalk(node, acc)
    if not node.satisfied and looksThrough(node) then
        for _, ch in ipairs(node.children) do leafWalk(ch, acc) end
        return
    end
    if not node.itemID then return end
    local e = acc.at[node.itemID]
    if not e then
        e = { itemID = node.itemID, have = 0, need = 0, kind = node.kind }
        acc.at[node.itemID] = e
        acc.list[#acc.list + 1] = e
    end
    e.have, e.need = e.have + (node.have or 0), e.need + (node.need or 0)
end

--- What the tree is made of at the bottom: { { itemID, have, need, kind } }, one per item, in tree
--- order: every gathered, vendor or unknown leaf, every crafted node the bags already cover, and a
--- capped, cyclic or unlearned crafted node. A recipe root walks its reagents; a used-in root has none.
--- @param node table a Build root
--- @return table
function TM:Leaves(node)
    if type(node) ~= "table" or node.usedIn or node.mat then return {} end
    local acc = { list = {}, at = {} }
    local from = node.depth == -1 and node.children or { node }
    for _, ch in ipairs(from) do leafWalk(ch, acc) end
    return acc.list
end
