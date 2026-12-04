local _, NS = ...
-- modules/Shopping.lua — NS.Shopping, the vendor shopping list (the plan's M7, the design's §6.6):
-- the per-character list (db.char.shopping) the "+ Shopping list" buttons feed, and the match
-- against the open merchant that NS.ShoppingWindow shows.
--
-- ADD (SHOP_ADD from the reagent badges' button and the Mats tree's footer, recipeID and qty): the
-- recipe's Mats tree at qty crafts (NS.TreeModel), and its roll-up's buy list: the vendor-kind
-- leaves' shortfall against the bags, sub-recipes expanded, so a held or gathered mat is never
-- listed. An item already on the list adds to its count and names the recipe once. The click is
-- where the player asked for sources, so the add may load ForeverDB (NS.Classify:LoadSources,
-- refused in combat); without it no mat reads as a vendor mat and nothing is listed.
--
-- THE MATCH (MERCHANT_SHOW): every merchant slot whose item is on the list, { itemID, n, index,
-- price, available, maxStack, for }, n capped at the slot's stock when it is limited and the price
-- per item. With shop.autoOpen on and any match, the window opens beside the merchant; it closes
-- with MERCHANT_CLOSED. Nothing here buys: BuyMerchantItem runs only in the window's Buy click.

NS.Shopping = NS.Shopping or {}
local SH = NS.Shopping
local L = NS.L
local Compat = NS.Compat

-- The list (db.char.shopping), or an empty one before the store exists.
local function store()
    local ch = NS.db and NS.db.char
    if type(ch) ~= "table" then return {} end
    if type(ch.shopping) ~= "table" then ch.shopping = {} end
    return ch.shopping
end

local function changed() NS.bus:SendMessage(NS.MSG.SHOP_CHANGED) end

local function find(list, itemID)
    for i, e in ipairs(list) do if e.itemID == itemID then return e, i end end
    return nil
end

local function addFor(entry, recipeID)
    entry["for"] = type(entry["for"]) == "table" and entry["for"] or {}
    for _, r in ipairs(entry["for"]) do if r == recipeID then return end end
    entry["for"][#entry["for"] + 1] = recipeID
end

local function recipeName(recipeID)
    local f = NS.RecipeFacts:Get(recipeID)
    return f and f.name or L["Recipe %d"]:format(recipeID)
end

--- Add `qty` crafts of `recipeID`'s vendor mats (what the bags lack) to the list. Answers how
--- many items it added; says so in one chat line.
--- @param recipeID number
--- @param qty number
--- @return integer
function SH:Add(recipeID, qty)
    if type(recipeID) ~= "number" or NS.IsStoodDown() then return 0 end
    NS.Classify:LoadSources()
    local roll = NS.TreeModel:Rollup(NS.TreeModel:Build({ recipeID = recipeID }, qty))
    local list, added = store(), 0
    for _, e in ipairs(roll.buy) do
        local entry = find(list, e.itemID)
        if not entry then
            entry = { itemID = e.itemID, n = 0 }
            list[#list + 1] = entry
        end
        entry.n = entry.n + e.n
        addFor(entry, recipeID)
        added = added + e.n
    end
    if added > 0 then
        NS.Print(L["Shopping list: +%d for %s."]:format(added, recipeName(recipeID)))
        changed()
    else
        NS.Print(L["Nothing to buy from a vendor for %s."]:format(recipeName(recipeID)))
    end
    return added
end

--- Take `itemID` off the list.
function SH:Remove(itemID)
    local list = store()
    local _, i = find(list, itemID)
    if not i then return false end
    table.remove(list, i)
    changed()
    return true
end

--- Empty the list.
function SH:Clear()
    local list = store()
    for i = #list, 1, -1 do list[i] = nil end
    changed()
end

--- The list, { { itemID, n, for = { recipeID, ... } } } (the stored table: read only).
--- @return table
function SH:List() return store() end

--- `n` of `itemID` were bought: the entry's count goes down, and the entry goes at 0.
function SH:Bought(itemID, n)
    local list = store()
    local entry, i = find(list, itemID)
    if not entry then return end
    entry.n = entry.n - (tonumber(n) or 0)
    if entry.n <= 0 then table.remove(list, i) end
    changed()
end

--- The open merchant's slots that sell something on the list: { { itemID, n, index, price,
--- available, maxStack, for } }, n capped at a limited slot's stock, price per item. {} with an
--- empty list or no merchant.
--- @return table
function SH:OnMerchantShow()
    local list, out = store(), {}
    if #list == 0 then return out end
    for index = 1, Compat.MerchantNumItems() do
        local it = Compat.MerchantItem(index)
        local entry = it and it.purchasable and find(list, it.itemID)
        if entry and not find(out, it.itemID) then
            local n = entry.n
            if it.available >= 0 then n = math.min(n, it.available) end
            if n > 0 then
                out[#out + 1] = { itemID = it.itemID, n = n, index = index, price = it.price,
                                  available = it.available, maxStack = it.maxStack, ["for"] = entry["for"] }
            end
        end
    end
    return out
end

--- `/tc shop`: the window beside the merchant (its matches), or the list alone with no merchant.
function SH.Verb()
    NS.ShoppingWindow.Show(SH:OnMerchantShow())
end

-- ── wiring ──────────────────────────────────────────────────────────────────────────────────

NS.FEATURE_EVENTS = NS.FEATURE_EVENTS or {}
NS.FEATURE_EVENTS[#NS.FEATURE_EVENTS + 1] = { "MERCHANT_SHOW", "OnShoppingMerchantShow" }
NS.FEATURE_EVENTS[#NS.FEATURE_EVENTS + 1] = { "MERCHANT_CLOSED", "OnShoppingMerchantClosed" }

function NS.addon:OnShoppingMerchantShow()
    if NS.GetSetting("shop.autoOpen") ~= true then return end
    local matches = SH:OnMerchantShow()
    if #matches > 0 then NS.ShoppingWindow.Show(matches) end
end

function NS.addon:OnShoppingMerchantClosed()
    NS.ShoppingWindow.Hide()
end

local target = NS.NewBusTarget()
if target then
    target:RegisterMessage(NS.MSG.SHOP_ADD, function(_, recipeID, qty) SH:Add(recipeID, qty) end)
end
