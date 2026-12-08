local _, NS = ...
-- modules/Holdings.lua — NS.Holdings, what the bank and the player's other characters hold
-- (TradeCraft #1, #3; docs/superpowers/specs/2026-12-06-bank-alt-counts-design.md).
--
-- TradeCraft captures nothing itself: the counts come from one data addon, the first that answers,
-- in the owner's order: Ka0s Loot History's public API v1 (NS.Compat.LootHistoryAPI), then
-- Syndicator's (NS.Compat.SyndicatorAPI). Neither (or neither ready): no source, nothing elsewhere,
-- and every surface reads the bags alone as before. BagSync was dropped by the owner: it publishes
-- no API, and its SavedVariables are library-stack-§6's to keep out of.
--
-- WHAT COUNTS: the current character's bank, and every other character's bags, bank and mail; never
-- equipped gear, auction listings, a guild bank or the warband/account bank. The current
-- character's bags are NS.Counts' (never counted twice). Syndicator is asked for the connected
-- realms; Loot History splits no realm on WoW Forever (a holder is a bare name), so every Loot
-- History holder counts.
--
-- ACTIVE while a source answers and the list.elsewhere setting is on. Counts are cached per
-- generation, keyed on the bag generation too (NS.Counts:Generation) so no answer outlives a bag
-- change waiting on this module's own debounced bump. The generation bumps once per debounce
-- window (Holdings.DEBOUNCE): a change callback of the source (Loot History's HoldingsChanged;
-- Syndicator's BagCacheUpdate and MailCacheUpdate, hooked at stand-up, or on the first read that
-- finds a source that became ready later, Hook), a change of source, a bag bump (BAGS_CHANGED) or the switch; each bump sends HOLDINGS_CHANGED with
-- the new generation. The stand-down unregisters those callbacks (Unhook), and a change arriving
-- while stood down arms nothing (slash-commands-§7).
--
-- Every read is pcall'd: a raising data addon reads as nothing elsewhere. A Loot History holder
-- whose HolderInfo raises or answers no table is skipped (it might be the current character, whose
-- bags NS.Counts already has); with Syndicator's current character unknown nothing counts
-- elsewhere, for the same reason.

NS.Holdings = NS.Holdings or {}
local H = NS.Holdings

H.DEBOUNCE = 0.2   -- seconds, as NS.Counts'

local generation = 0
local cache = {}         -- itemID -> { bank, alts }
local cacheKey           -- the source, generation and bag generation the cache was filled under
local pending            -- the armed AceTimer handle
local hooked = {}        -- source -> true once its callbacks were registered (tried) this stand-up
local hookedLH           -- the Loot History API table HoldingsChanged was registered on
local hookedReg          -- the Syndicator registry BagCacheUpdate / MailCacheUpdate were registered on
local lastSource         -- the source last seen (seeded at stand-up); a change bumps the generation

local function num(v)
    v = tonumber(v)
    return v and v > 0 and math.floor(v) or 0
end

-- The source as it stands, with no side effect.
local function current()
    if NS.Compat.LootHistoryAPI() then return "loothistory" end
    if NS.Compat.SyndicatorAPI() then return "syndicator" end
    return nil
end

--- The data addon the counts come from: "loothistory", "syndicator", or nil with neither ready.
--- While standing up, a source that became ready after the stand-up is hooked here, and a change
--- of source arms one debounced bump (the owned-crafts memo keys on the generation).
--- @return string|nil
function H:Source()
    local source = current()
    if (source ~= lastSource or (source and not hooked[source])) and not NS.IsStoodDown() then
        if source and not hooked[source] then H:Hook() end
        if source ~= lastSource then
            lastSource = source
            H:Changed()
        end
    end
    return source
end

--- The data addon the counts would come from, with no side effect: no hook, no generation bump
--- (the diagnostics report's read; H:Source is the one that acts).
--- @return string|nil
function H:CurrentSource()
    return current()
end

--- Whether the bank and alts count: a source answers and the list.elsewhere setting is on.
--- @return boolean
function H:Active()
    return NS.GetSetting("list.elsewhere") ~= false and H:Source() ~= nil
end

-- Loot History: this character's bank, the others' bags + bank + mail; the warband never.
local function fromLootHistory(api, itemID)
    local ok, _, per = pcall(api.ItemCount, itemID)
    if not ok or type(per) ~= "table" then return 0, 0 end
    local bank, alts = 0, 0
    for holder, cs in pairs(per) do
        local okInfo, info = pcall(api.HolderInfo, holder)
        -- an unreadable holder is skipped: it may be the current character, already in the bags
        if okInfo and type(info) == "table" and type(cs) == "table" and not info.isWarband then
            if info.isCurrent then
                bank = bank + num(cs.bank)
            else
                alts = alts + num(cs.bags) + num(cs.bank) + num(cs.mail)
            end
        end
    end
    return bank, alts
end

-- Syndicator: the same split over its characters list (the connected realms), its guilds and
-- warband ignored.
local function fromSyndicator(api, itemID)
    local ok, info = pcall(api.GetInventoryInfoByItemID, itemID, true, false)
    if not ok or type(info) ~= "table" or type(info.characters) ~= "table" then return 0, 0 end
    local okMe, me = pcall(api.GetCurrentCharacter)
    -- no current character, no split: every character would count as an alt, the bags twice
    if not okMe or type(me) ~= "string" then return 0, 0 end
    local bank, alts = 0, 0
    for _, ch in ipairs(info.characters) do
        if type(ch) == "table" then
            local full = tostring(ch.character) .. "-" .. tostring(ch.realmNormalized)
            if full == me then
                bank = bank + num(ch.bank)
            else
                alts = alts + num(ch.bags) + num(ch.bank) + num(ch.mail)
            end
        end
    end
    return bank, alts
end

--- What the bank and the other characters hold of `itemID`: bank, alts (integers; 0, 0 inactive).
--- @param itemID number
--- @return integer bank, integer alts
function H:Elsewhere(itemID)
    if type(itemID) ~= "number" or not H:Active() then return 0, 0 end
    local source = H:Source()
    local key = source .. ":" .. generation .. ":" .. NS.Counts:Generation()
    if key ~= cacheKey then cache, cacheKey = {}, key end
    local hit = cache[itemID]
    if not hit then
        local bank, alts
        if source == "loothistory" then
            bank, alts = fromLootHistory(NS.Compat.LootHistoryAPI(), itemID)
        else
            bank, alts = fromSyndicator(NS.Compat.SyndicatorAPI(), itemID)
        end
        hit = { bank, alts }
        cache[itemID] = hit
    end
    return hit[1], hit[2]
end

--- Everything owned of `itemID`: the bags (NS.Counts) plus the bank and the alts.
--- @param itemID number
--- @return integer
function H:Owned(itemID)
    local bank, alts = H:Elsewhere(itemID)
    return NS.Counts:Have(itemID) + bank + alts
end

--- The inline icon for "bank" or "alts" (C.HOLDINGS), `size` px square (C.HOLDINGS.ICON when nil),
--- trimmed as Loot History draws its own.
--- @param kind string
--- @param size number|nil
--- @return string
function H.Mark(kind, size)
    local HC = NS.Constants.HOLDINGS
    local s = size or HC.ICON
    local path = kind == "bank" and HC.BANK_ICON or HC.ALT_ICON
    return ("|T%s:%d:%d:0:0:64:64:%d:%d:%d:%d|t"):format(path, s, s, HC.TRIM, 64 - HC.TRIM, HC.TRIM, 64 - HC.TRIM)
end

--- The marks for where `items`' (a list of itemIDs) holdings elsewhere are: the bank's, the alts',
--- both, or "" with none.
--- @param items table
--- @return string
function H.Where(items)
    local bank, alts = false, false
    for _, id in ipairs(items) do
        local b, a = H:Elsewhere(id)
        bank, alts = bank or b > 0, alts or a > 0
    end
    return (bank and H.Mark("bank") or "") .. (alts and H.Mark("alts") or "")
end

--- The holdings generation: bumps once per debounced change.
--- @return integer
function H:Generation()
    return generation
end

local function bump()
    pending = nil
    generation = generation + 1
    cache, cacheKey = {}, nil
    NS.bus:SendMessage(NS.MSG.HOLDINGS_CHANGED, generation)
end

--- Arm one debounced bump (the window's later calls are absorbed); nothing while stood down.
function H:Changed()
    if pending or NS.IsStoodDown() then return end
    pending = NS.addon:ScheduleTimer(bump, H.DEBOUNCE)
end

local function onChange() H:Changed() end

--- Register the ready sources' change callbacks, tried once each per stand-up (from the stand-up,
--- and from H:Source for a source that became ready later). The tables registered on are kept for
--- Unhook: Compat's accessors answer nil once a source stops answering, which would strand them.
function H:Hook()
    local lh = NS.Compat.LootHistoryAPI()
    if lh and not hooked.loothistory then
        hooked.loothistory = true
        if type(lh.RegisterCallback) == "function" and pcall(lh.RegisterCallback, H, "HoldingsChanged", onChange) then
            hookedLH = lh
        end
    end
    local _, reg = NS.Compat.SyndicatorAPI()
    if reg and not hooked.syndicator then
        hooked.syndicator = true
        if type(reg.RegisterCallback) == "function" then
            local ok1 = pcall(reg.RegisterCallback, reg, "BagCacheUpdate", onChange, H)
            local ok2 = pcall(reg.RegisterCallback, reg, "MailCacheUpdate", onChange, H)
            if ok1 or ok2 then hookedReg = reg end
        end
    end
end

--- Unregister every callback Hook registered (Loot History v1's UnregisterCallback(owner, event),
--- CallbackHandler; Syndicator's reg:UnregisterCallback(event, owner), CallbackRegistryMixin), each
--- pcall'd, and forget them all so the next stand-up registers again.
function H:Unhook()
    if hookedLH then pcall(hookedLH.UnregisterCallback, H, "HoldingsChanged") end
    if hookedReg then
        pcall(hookedReg.UnregisterCallback, hookedReg, "BagCacheUpdate", H)
        pcall(hookedReg.UnregisterCallback, hookedReg, "MailCacheUpdate", H)
    end
    hookedLH, hookedReg, hooked = nil, nil, {}
end

local target = NS.NewBusTarget()
if target then target:RegisterMessage(NS.MSG.BAGS_CHANGED, onChange) end

NS.STAND_DOWN = NS.STAND_DOWN or {}
NS.STAND_DOWN[#NS.STAND_DOWN + 1] = function()
    pending = nil
    H:Unhook()
end
NS.STAND_UP = NS.STAND_UP or {}
NS.STAND_UP[#NS.STAND_UP + 1] = function()
    H:Hook()
    lastSource = current()   -- this bump covers it: the first read arms no second one
    generation = generation + 1
    cache, cacheKey = {}, nil
end
