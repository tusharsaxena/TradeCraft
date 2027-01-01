local _, NS = ...
-- modules/Shopping.lua — NS.Shopping, the vendor shopping list (the plan's M7, the design's §6.6):
-- the per-character list (db.char.shopping) the "Add to shopping list" buttons feed, and the match
-- against the open merchant that NS.ShoppingWindow shows.
--
-- ADD (SHOP_ADD from the reagent badges' button, the Recipe tree's footer and its row menu, recipeID
-- and qty, each then opening the window): the
-- recipe's Recipe tree at qty crafts (NS.TreeModel) and the GROSS need of its vendor-kind leaves,
-- sub-recipes expanded, a held crafted reagent not looked through, and an unlearned sub-recipe not
-- expanded (its mats are no use to a player who cannot make it). An entry keeps the summed need of
-- every add (`need`); what is left to buy (`n`) is that need less what the bags hold, read again
-- on every read, so one held stack counts once across every add that needs it. A gathered mat is
-- never listed. The click is where the player asked for sources, so an add made before the base
-- ForeverDB is loaded ASKS for it (NS.Classify:RequestSources; performance-§14) and is queued with a
-- chat line: LibKa0s-ForeverDB-1.0's scheduler loads it on a later frame, out of combat (in combat
-- after the fight ends), and the queued adds land on the FDB_LOADED that follows, a frame after the
-- load, never in the click's frame. Without ForeverDB nothing is a vendor mat, and the add says so.
--
-- RECONCILE (every read, BAGS_CHANGED and HOLDINGS_CHANGED): `n` = max(0, need - held), held being
-- the bags plus, while NS.Holdings counts (TradeCraft #1, #3), the bank and the alts; that is what
-- the list shows. ONLY THE BAGS REMOVE an entry: `bagsN` = max(0, need - bags) is kept beside `n`,
-- and an entry whose `bagsN` falls to 0 from above (a purchase arrived, or the mats came another
-- way) leaves the list. The bank and the alts only HIDE one: at `n` 0 with `bagsN` above 0 it stays
-- stored and out of sight, and shows again when the setting goes off or that stock is used (owner,
-- 2026-12-07 review C01: a bank withdraw, read while the data addon's bank count is still the old
-- one, or the switch, must never delete an entry still short in the bags). An entry stored before
-- `bagsN` existed reads its stored `n` instead, so none needs migrating. One the bags covered from
-- its first add stays, at 0 and out of sight, so a later add sharing that stack still counts it. A
-- buy the server refuses (no gold, bags full) leaves the list as it was. A recipe crafted from held
-- mats is not taken off: Remove or Clear does that.
--
-- THE MATCH (MERCHANT_SHOW, and MERCHANT_UPDATE while the merchant is open): every merchant slot
-- whose item is still to buy, { itemID, n, index, price, stack, available, maxStack, for }, n
-- capped at the slot's stock (in items) when it is limited and the price per item. With
-- shop.autoOpen on and any match, the window opens beside the merchant, once a visit (a slot the
-- client had not cached at MERCHANT_SHOW matches on the next MERCHANT_UPDATE); it closes with
-- MERCHANT_CLOSED. Nothing here buys: BuyMerchantItem runs only in the window's Buy click.
--
-- PERF: each BAGS_CHANGED reconcile, each MERCHANT_SHOW auto-open and each coalesced MERCHANT_UPDATE
-- pass is one `shop` bracket (core/PerfSetup.lua).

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
local bracket = NS.PerfBracket   -- one `shop` perf bracket per reconcile or merchant pass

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

local function needOf(entry) return tonumber(entry.need) or tonumber(entry.n) or 0 end

-- What is left to buy of `entry` (what the list shows): its summed need less what the bags (and,
-- while NS.Holdings counts, the bank and the alts) hold.
local function outstanding(entry)
    return math.max(0, needOf(entry) - NS.Holdings:Owned(entry.itemID))
end

-- What the bags alone leave of `entry`: the count that decides whether it leaves the list.
local function bagsLeft(entry)
    return math.max(0, needOf(entry) - NS.Counts:Have(entry.itemID))
end

-- What one reconcile moved, for its one trace line; nil while logging is off.
local function newMoves()
    return NS.State.debug and { gone = {}, hidden = {}, back = {} } or nil
end

-- `was` is the entry's shown count before the read, `n` after it.
local function noteMove(moves, e, was, n)
    if was > 0 and n == 0 then
        moves.hidden[#moves.hidden + 1] = e.itemID
    elseif was == 0 and n > 0 then
        moves.back[#moves.back + 1] = e.itemID
    end
end

local function noteMoves(moves)
    if #moves.gone > 0 then NS.Debug("Shop", "bags cover %s: off the list", NS.DebugList(moves.gone)) end
    if #moves.hidden > 0 then NS.Debug("Shop", "hidden, held in bank or alts: %s", NS.DebugList(moves.hidden)) end
    if #moves.back > 0 then NS.Debug("Shop", "to buy again: %s", NS.DebugList(moves.back)) end
end

-- Every entry's `n` and `bagsN` read again; an entry the bags cover from above leaves, one the bank
-- and alts cover stays at `n` 0 (hidden). Answers whether anything shown changed.
local function reconcile(list)
    local moved, moves = false, newMoves()
    for i = #list, 1, -1 do
        local e = list[i]
        local left = bagsLeft(e)
        if left == 0 and (tonumber(e.bagsN) or tonumber(e.n) or 0) > 0 then
            table.remove(list, i)
            moved = true
            if moves then moves.gone[#moves.gone + 1] = e.itemID end
        else
            e.bagsN = left
            local n = outstanding(e)
            if n ~= e.n then
                if moves then noteMove(moves, e, tonumber(e.n) or 0, n) end
                e.n, moved = n, true
            end
        end
    end
    if moves then noteMoves(moves) end
    return moved
end

-- The vendor leaves' gross need under `node` into `acc` (itemID -> n): a held or unlearned crafted
-- reagent is not looked through; a vendor leaf counts its whole need, held or not.
local function vendorNeeds(node, acc)
    if node.kind == "crafted" and (node.satisfied or node.known == false) then return end
    local children = node.children or {}
    if #children > 0 then
        for _, ch in ipairs(children) do vendorNeeds(ch, acc) end
        return
    end
    if node.kind == "vendor" and node.itemID and (node.need or 0) > 0 then
        if not acc[node.itemID] then acc.order[#acc.order + 1] = node.itemID end
        acc[node.itemID] = (acc[node.itemID] or 0) + node.need
    end
end

local deferred = {}   -- adds made before ForeverDB was readable, { recipeID, qty }, replayed on FDB_LOADED

-- An add made before the base ForeverDB is readable: queued while the scheduler loads it (one chat
-- line: combat's wait or the load's), or refused when ForeverDB cannot be had (no vendor is known).
local function notReady(recipeID, qty)
    if NS.Classify:SourcesLoading() then
        deferred[#deferred + 1] = { recipeID = recipeID, qty = qty }
        local fighting = Compat.InCombatLockdown()
        NS.Debug("Shop", "add recipe %s x%s: queued, %s", recipeID, qty,
            fighting and "ForeverDB waits for combat to end" or "ForeverDB is loading")
        if fighting then
            NS.Print(L["Adding to the shopping list waits until combat ends."])
        else
            NS.Print(L["Loading ForeverDB: the shopping list adds it next."])
        end
    else
        NS.Debug("Shop", "add recipe %s x%s: refused, no ForeverDB", recipeID, qty)
        NS.Print(L["The shopping list needs ForeverDB."])
    end
    return 0
end

-- Merge `need` of `itemID` for `recipeID`; answers how many more are now to buy.
local function merge(list, itemID, need, recipeID)
    local entry = find(list, itemID)
    if not entry then
        entry = { itemID = itemID, need = 0, n = 0 }
        list[#list + 1] = entry
    end
    local before = outstanding(entry)
    entry.need = (tonumber(entry.need) or 0) + need
    entry.n, entry.bagsN = outstanding(entry), bagsLeft(entry)
    addFor(entry, recipeID)
    return entry.n - before
end

-- One line for what an add did: each vendor mat's need and what is left of it to buy, or that the
-- recipe has none.
local function noteAdd(recipeID, qty, mats, needs, list, added)
    if not NS.State.debug then return end
    if #needs.order == 0 then
        return NS.Debug("Shop", "add recipe %s x%s: nothing to add, 0 of %s mats are vendor mats", recipeID, qty, mats)
    end
    local parts = {}
    for i, itemID in ipairs(needs.order) do
        parts[i] = ("%d need %d (%d to buy)"):format(itemID, needs[itemID], find(list, itemID).n)
    end
    NS.Debug("Shop", "add recipe %s x%s: %s%s", recipeID, qty, added > 0 and "" or "all held, ", NS.DebugList(parts))
end

--- Add `qty` crafts of `recipeID`'s vendor mats to the list. Answers how many more items are to buy
--- (what the bags lack, over every add); says so in one chat line.
--- @param recipeID number
--- @param qty number
--- @return integer
function SH:Add(recipeID, qty)
    if type(recipeID) ~= "number" or NS.IsStoodDown() then return 0 end
    if not NS.Classify:RequestSources() then return notReady(recipeID, qty) end
    -- every sub-recipe level, whatever the Recipe tree's display depth (tree.depth): a crafted
    -- reagent capped there would drop its vendor mats from the list
    local root = NS.TreeModel:Build({ recipeID = recipeID }, qty, { maxDepth = NS.Craft.MAX_DEPTH })
    local needs = { order = {} }
    local children = root and root.children or {}
    for _, ch in ipairs(children) do vendorNeeds(ch, needs) end
    local list, added = store(), 0
    reconcile(list)
    for _, itemID in ipairs(needs.order) do added = added + merge(list, itemID, needs[itemID], recipeID) end
    noteAdd(recipeID, qty, #children, needs, list, added)
    if #needs.order > 0 then changed() end
    if added > 0 then
        NS.Print(L["Shopping list: +%d for %s."]:format(added, recipeName(recipeID)))
    elseif #needs.order > 0 then
        NS.Print(L["Your bags already hold the vendor mats for %s."]:format(recipeName(recipeID)))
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
    NS.Debug("Shop", "removed %s", itemID)
    changed()
    return true
end

--- Set what the list needs of `itemID` in all (the shopping window's − and +, round 5): what is left
--- to buy is that less what the bags (and, counted, the bank and alts) hold. A need of 0 or less, or
--- one the bags alone cover, takes the item off; one only the bank and alts cover keeps it stored at
--- `n` 0, hidden, as a reconcile does. False when the item is not listed.
--- @param itemID number
--- @param need number
--- @return boolean
function SH:SetNeed(itemID, need)
    local list = store()
    local entry, i = find(list, itemID)
    if not entry then return false end
    need = math.floor(tonumber(need) or 0)
    entry.need = need
    entry.n = need > 0 and outstanding(entry) or 0
    entry.bagsN = need > 0 and bagsLeft(entry) or 0
    local off = need <= 0 or entry.bagsN == 0
    if off then table.remove(list, i) end
    NS.Debug("Shop", "need of %s set to %s: %s", itemID, need, off and "off the list" or "kept")
    changed()
    return true
end

--- How many entries are stored, the bank-and-alts-covered hidden ones included, with no reconcile
--- (the diagnostics report's side-effect-free read).
--- @return number
function SH:StoredCount()
    return #store()
end

--- Empty the list.
function SH:Clear()
    local list = store()
    NS.Debug("Shop", "cleared %s entries", #list)
    for i = #list, 1, -1 do list[i] = nil end
    changed()
end

--- What is left to buy, { { itemID, n, need, bagsN, for = { recipeID, ... } } }, n > 0 each (the
--- stored entries, reconciled with the bags first: read only). An entry the bank and alts cover (n 0,
--- bagsN above 0) is stored but not listed.
--- @return table
function SH:List()
    local list, out = store(), {}
    reconcile(list)
    for _, e in ipairs(list) do if e.n > 0 then out[#out + 1] = e end end
    return out
end

--- The open merchant's slots that sell something still to buy: { { itemID, n, index, price, stack,
--- available, maxStack, for } }, n capped at a limited slot's stock (in items), price per item. {}
--- with nothing to buy or no merchant.
--- @return table
function SH:OnMerchantShow()
    local list, out = SH:List(), {}
    if #list == 0 then return out end
    for index = 1, Compat.MerchantNumItems() do
        local offer = Compat.MerchantItem(index)
        local entry = offer and offer.purchasable and find(list, offer.itemID)
        if entry and not find(out, offer.itemID) then
            local n = entry.n
            if offer.available >= 0 then n = math.min(n, offer.available) end
            if n > 0 then
                out[#out + 1] = { itemID = offer.itemID, n = n, index = index, price = offer.price, stack = offer.stack,
                                  available = offer.available, maxStack = offer.maxStack, ["for"] = entry["for"] }
            end
        end
    end
    return out
end

--- `/tc shop`: the window beside the merchant (its matches), or the list alone with no merchant.
function SH.Verb()
    NS.ShoppingWindow:Show(SH:OnMerchantShow())
end

-- ── wiring ──────────────────────────────────────────────────────────────────────────────────

NS.FEATURE_EVENTS = NS.FEATURE_EVENTS or {}
NS.FEATURE_EVENTS[#NS.FEATURE_EVENTS + 1] = { "MERCHANT_SHOW", "OnShoppingMerchantShow" }
NS.FEATURE_EVENTS[#NS.FEATURE_EVENTS + 1] = { "MERCHANT_UPDATE", "OnShoppingMerchantUpdate" }
NS.FEATURE_EVENTS[#NS.FEATURE_EVENTS + 1] = { "MERCHANT_CLOSED", "OnShoppingMerchantClosed" }

-- The base ForeverDB loaded (FDB_LOADED, a frame after the load): the queued adds land now, each
-- once (taken off the queue first, so one that cannot land says why afresh). A failed load drops
-- them with the one line that says ForeverDB is needed.
local function onSourcesLoaded(_, ok, _, which)
    if which == "full" or #deferred == 0 then return end
    local waiting = deferred
    deferred = {}
    if NS.IsStoodDown() then return end
    if ok ~= true then
        NS.Debug("Shop", "%s queued adds dropped: ForeverDB did not load", #waiting)
        NS.Print(L["The shopping list needs ForeverDB."])
        return
    end
    local added = 0
    NS.Debug("Shop", "%s queued adds replayed", #waiting)
    for _, add in ipairs(waiting) do added = added + SH:Add(add.recipeID, add.qty) end
    if added > 0 then SH.Verb() end   -- the clicks' open, now they landed
end

local autoOpened = false    -- the window auto-opened (or was dismissed) this merchant visit
local updateQueued = false  -- a MERCHANT_UPDATE pass waits for the next frame

-- A visit's trace: a line when the answer changes, the key let go at each visit's two ends, so 100
-- merchant updates that change nothing add none.
local function noteVendor(fmt, ...)
    if NS.State.debug then NS.DebugChanged("vendor", "Shop", "vendor: " .. fmt, ...) end
end
local function noteNoMatch()
    if not NS.State.debug then return end
    local n = #SH:List()
    if n == 0 then return noteVendor("the list is empty") end
    noteVendor("none of %s entries sold here (%s items read)", n, Compat.MerchantNumItems())
end

-- Auto-open once a visit, when the setting is on and the merchant sells something still to buy.
local function autoOpen()
    if autoOpened then return end
    if NS.GetSetting("shop.autoOpen") ~= true then return noteVendor("opening is turned off") end
    local matches = SH:OnMerchantShow()
    if #matches == 0 then return noteNoMatch() end
    autoOpened = true
    if NS.State.debug then noteVendor("%s of %s entries sold here, window opened", #matches, #SH:List()) end
    NS.ShoppingWindow:Show(matches)
end

function NS.addon:OnShoppingMerchantShow()
    autoOpened = false
    NS.DebugForget("vendor")
    bracket("shop", autoOpen)
end

-- One MERCHANT_UPDATE pass: a repaint while the window shows, else the late auto-open.
local function merchantPass()
    if NS.ShoppingWindow.IsShown() then NS.ShoppingWindow.Refresh() else autoOpen() end
end

-- The merchant's slots or stock changed (a first visit's slots arriving, a purchase): one pass next
-- frame, a repaint while the window shows, else the auto-open the first pass could not make.
function NS.addon:OnShoppingMerchantUpdate()
    if updateQueued then return end
    updateQueued = true
    NS.addon:ScheduleTimer(function()
        updateQueued = false
        if NS.IsStoodDown() or not Compat.MerchantOpen() then return end
        bracket("shop", merchantPass)
    end, 0)
end

function NS.addon:OnShoppingMerchantClosed()
    autoOpened = false
    NS.ShoppingWindow.Hide()
end

local target = NS.NewBusTarget()
if target then
    -- Every `Add to shopping list` (the reagent badges, the Recipe tree's action bar, its row menu) adds and
    -- opens the list (round 5): beside the merchant at a vendor, else where it was last dropped. An add
    -- that put nothing new on it (the bags hold it all, nothing is a vendor mat) only prints; one that
    -- waits on the ForeverDB load opens the list when it lands (FDB_LOADED, below).
    target:RegisterMessage(NS.MSG.SHOP_ADD, function(_, recipeID, qty)
        if SH:Add(recipeID, qty) > 0 and not NS.IsStoodDown() then SH.Verb() end
    end)
    -- What arrived in the bags lowers the list (a purchase seen, never one assumed); a holdings change
    -- only hides or shows an entry.
    local function reconcileBags()
        if reconcile(store()) then changed() end
    end
    target:RegisterMessage(NS.MSG.BAGS_CHANGED, function() bracket("shop", reconcileBags) end)
    target:RegisterMessage(NS.MSG.HOLDINGS_CHANGED, function() bracket("shop", reconcileBags) end)
    target:RegisterMessage(NS.MSG.FDB_LOADED, onSourcesLoaded)
end

NS.STAND_DOWN = NS.STAND_DOWN or {}
NS.STAND_DOWN[#NS.STAND_DOWN + 1] = function()
    autoOpened, updateQueued = false, false
    deferred = {}
end
