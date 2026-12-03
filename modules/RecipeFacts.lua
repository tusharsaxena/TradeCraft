local _, NS = ...
-- modules/RecipeFacts.lua — NS.RecipeFacts, one recipe's reagents and yield (the plan's M2, the
-- design's §6.2).
--
-- The open profession's live schematic wins (C_TradeSkillUI.GetRecipeSchematic(recipeID, false),
-- its Basic slots only), because the client knows that profession's recipes exactly. Everything
-- else, a sub-recipe of another profession or one not learned, comes from LibKa0s-Recipes-1.0
-- (NS.Recipes). A live answer with a secret count, or with no Basic slot, is not used. A live yield
-- below 1 is clamped to 1 (the library's guarantee, which NS.Craft's batch maths rests on).
--
-- Answers are cached until Invalidate. KNOWN_CHANGED drives it (the open profession's list changed),
-- and so does NS.Known's trade-skill refresh when a profession becomes readable (its list turned
-- ready, or the data source changed): an answer the library gave while no profession was open must
-- give way to the live schematic even when the learned set is unchanged. RF:Version() bumps on every
-- Invalidate, and NS.Craft's memo is keyed on it.
--
-- The record: { reagents = { { item =, count = }, ... }, made =, madeMin =, madeMax =, skillLine =,
-- name = }. Library reagents come in ascending item order; live ones in slot order. Shared: a
-- caller never edits it.

NS.RecipeFacts = NS.RecipeFacts or {}
local RF = NS.RecipeFacts

local cache = {}
local version = 0
local noted = false   -- the schematic's field names go to the probe once per session

-- One Basic slot as { item, count }, or nil when its reads are not plain numbers.
local function liveSlot(slot)
    local first = type(slot.reagents) == "table" and slot.reagents[1]
    local item = type(first) == "table" and NS.Compat.PlainNumber(first.itemID)
    local count = NS.Compat.PlainNumber(slot.quantityRequired)
    if not item or not count or count < 1 then return nil end
    return { item = item, count = count }
end

-- The live schematic's Basic slots, or nil when any is unreadable or there is none.
local function liveReagents(schematic)
    local basic, out = NS.Compat.BasicReagentType(), {}
    for _, slot in ipairs(type(schematic.reagentSlotSchematics) == "table" and schematic.reagentSlotSchematics or {}) do
        if type(slot) == "table" and NS.Compat.PlainNumber(slot.reagentType) == basic then
            local r = liveSlot(slot)
            if not r then return nil end
            out[#out + 1] = r
        end
    end
    if #out == 0 then return nil end
    return out
end

-- The schematic's field names, for `/tc probe` (what WoW Forever's schematic actually carries).
local function noteFields(s)
    if noted then return end
    noted = true
    local names = {}
    for k in pairs(s) do names[#names + 1] = tostring(k) end
    table.sort(names)
    NS.Probe.Note(names)
end

local function fromLive(recipeID, lib)
    if not NS.Compat.TradeSkillReady() then return nil end
    local s = NS.Compat.RecipeSchematic(recipeID)
    if s then noteFields(s) end
    local reagents = s and liveReagents(s)
    if not reagents then return nil end
    local made = NS.Compat.PlainNumber(s.outputItemID)
    local madeMin = math.max(1, NS.Compat.PlainNumber(s.quantityMin) or 1)
    local madeMax = math.max(madeMin, NS.Compat.PlainNumber(s.quantityMax) or madeMin)
    return {
        reagents = reagents, made = made,
        madeMin = made and madeMin,
        madeMax = made and madeMax,
        skillLine = lib and lib.skillLine,
        name = type(s.name) == "string" and s.name or (lib and lib.name),
    }
end

local function fromLibrary(rec)
    if type(rec) ~= "table" or type(rec.reagents) ~= "table" then return nil end
    local out = {}
    for item, count in pairs(rec.reagents) do out[#out + 1] = { item = item, count = count } end
    table.sort(out, function(a, b) return a.item < b.item end)
    return {
        reagents = out, made = rec.made, madeMin = rec.madeMin, madeMax = rec.madeMax,
        skillLine = rec.skillLine, name = rec.name,
    }
end

--- One recipe's facts, live first and the library after; nil when neither knows the recipe.
--- @param recipeID number
--- @return table|nil
function RF:Get(recipeID)
    if type(recipeID) ~= "number" then return nil end
    local f = cache[recipeID]
    if f == nil then
        local lib = NS.Recipes.Get(recipeID)
        f = fromLive(recipeID, lib) or fromLibrary(lib) or false
        cache[recipeID] = f
    end
    return f or nil
end

--- The recipes that make `itemID` (LibKa0s-Recipes-1.0's ByMade: shared, read-only).
--- @param itemID number
--- @return table
function RF:MakersOf(itemID)
    return NS.Recipes.ByMade(itemID)
end

--- Forget every cached answer (the open profession's list changed, or a profession became readable).
function RF:Invalidate()
    cache = {}
    version = version + 1
end

--- The cache's version: bumps on every Invalidate, so a memo keyed on it (NS.Craft) re-evaluates.
--- @return integer
function RF:Version()
    return version
end

local target = NS.NewBusTarget()
if target then
    target:RegisterMessage(NS.MSG.KNOWN_CHANGED, function() RF:Invalidate() end)
end
