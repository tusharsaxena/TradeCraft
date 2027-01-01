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
-- WHAT COUNTS (H:Elsewhere, the recipe list's): the current character's bank, and every other
-- character's bags, bank and mail; never equipped gear, auction listings, a guild bank or the
-- warband/account bank. The current character's bags are NS.Counts' (never counted twice). Syndicator is asked for the connected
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
-- THE ACCOUNT READ (H:AccountItems, docs/superpowers/specs/2026-12-24-matsbar-account-design.md) is
-- the mats bar's: every item any character holds, split per location (C.LOCATIONS), auctions
-- included. It walks whole holdings (Loot History's Holdings per holder; Syndicator's characters
-- when it offers GetAllCharacters and GetByCharacterFullName) instead of asking per item, since the
-- bar needs the items it does not yet know of. It ignores list.elsewhere (the recipe list's switch;
-- the bar has bar.account), takes the current character's bags live (NS.Compat.BagItems, as the bar
-- does) and never a source's stored copy of them, and is cached on the same key as the counts: the
-- walk itself on the source and holdings generation alone, so a bag change merges the new bags into
-- the walk it has and only Holdings' bump that follows walks the account again (MA-REV).
-- Mail and auctions are as of each character's last mailbox or auction house visit.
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
local account            -- H:AccountItems' answer (nil: no source could enumerate)
local accountKey         -- the key it was built under, as cacheKey
local stored             -- the source's walk alone, the live bags not in it (nil: it cannot enumerate)
local storedKey          -- the source and holdings generation it was walked under

local function num(v)
    v = tonumber(v)
    return v and v > 0 and math.floor(v) or 0
end

-- `fn(...)` under pcall, answering as pcall does; an error is traced once per different text, so a
-- data addon that raises on every read writes one line per function.
local function try(source, name, fn, ...)
    local ok, a, b = pcall(fn, ...)
    if not ok and NS.State.debug then
        NS.DebugOnce(source .. name .. NS.SafeToString(a), "Holdings", "%s %s failed: %s", source, name, a)
    end
    return ok, a, b
end

-- Which addon counts the bank and the alts: at the stand-up (held until logging is on) and on a change.
local function noteSource(source)
    if source then return NS.DebugAtEnable("Holdings", "counting with %s", source) end
    NS.DebugAtEnable("Holdings", "no source: the bags alone count")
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
            noteSource(source)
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
    local ok, _, per = try("loothistory", "ItemCount", api.ItemCount, itemID)
    if not ok or type(per) ~= "table" then return 0, 0 end
    local bank, alts = 0, 0
    for holder, cs in pairs(per) do
        local okInfo, info = try("loothistory", "HolderInfo", api.HolderInfo, holder)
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
    local ok, info = try("syndicator", "GetInventoryInfoByItemID", api.GetInventoryInfoByItemID, itemID, true, false)
    if not ok or type(info) ~= "table" or type(info.characters) ~= "table" then return 0, 0 end
    local okMe, me = try("syndicator", "GetCurrentCharacter", api.GetCurrentCharacter)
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

-- ── the account read (MA-01) ──────────────────────────────────────────────────────────────────

-- `n` of `itemID` into `out`'s row at location `key`; a row is made only for a count above 0, every
-- location of it starting at 0.
local function addTo(out, itemID, key, n)
    n = num(n)
    if n == 0 or type(itemID) ~= "number" then return end
    local row = out[itemID]
    if not row then
        row = {}
        for _, k in ipairs(NS.Constants.LOCATIONS) do row[k] = 0 end
        out[itemID] = row
    end
    row[key] = row[key] + n
end

-- A location's key: the current character's own name for it, or the alts' ("altBags", ...). The
-- current character's bags are nil: they come live.
local CURRENT = { bank = "bank", mail = "mail", auctions = "auctions" }
local ALT = { bags = "altBags", bank = "altBank", mail = "altMail", auctions = "altAuctions" }

-- One Loot History holder's items into `out`; the warband and an unreadable holder (it may be the
-- current character) add nothing.
local function addLootHistoryHolder(out, api, holder)
    local okInfo, info = try("loothistory", "HolderInfo", api.HolderInfo, holder)
    if not okInfo or type(info) ~= "table" or info.isWarband then return end
    local okH, h = try("loothistory", "Holdings", api.Holdings, holder)
    if not okH or type(h) ~= "table" or type(h.items) ~= "table" then return end
    local keys = info.isCurrent and CURRENT or ALT
    for id, row in pairs(h.items) do
        if type(row) == "table" then
            for container, key in pairs(keys) do addTo(out, id, key, row[container]) end
        end
    end
end

-- Whether a source's API has the functions that list the account (an older Syndicator has none).
local function lists(api, holders, holdings)
    return type(api) == "table" and type(api[holders]) == "function" and type(api[holdings]) == "function"
end
local function lootHistoryLists(api) return lists(api, "Holders", "Holdings") end
local function syndicatorLists(api) return lists(api, "GetAllCharacters", "GetByCharacterFullName") end

--- Whether the source can list the whole account, walking nothing: the functions H:AccountItems needs
--- are there. H:Source is asked, so a source that became ready late is hooked here too.
--- @return boolean
function H:CanEnumerate()
    local source = H:Source()
    if source == "loothistory" then return lootHistoryLists(NS.Compat.LootHistoryAPI()) end
    return source == "syndicator" and syndicatorLists((NS.Compat.SyndicatorAPI()))
end

-- Loot History: Holders, HolderInfo and Holdings per holder (the stored ledger, its containers
-- bags / bank / mail / auctions counted, equipped and tabs never). nil when it cannot enumerate.
local function accountFromLootHistory(api)
    if not lootHistoryLists(api) then return nil end
    local ok, holders = try("loothistory", "Holders", api.Holders)
    if not ok or type(holders) ~= "table" then return nil end
    local out = {}
    for _, holder in ipairs(holders) do addLootHistoryHolder(out, api, holder) end
    return out
end

-- Every item table in a Syndicator container into `out` at `key`: bags and bank are lists of bags
-- of slots, mail and auctions flat lists, so one level of nesting is walked; an empty slot is {}.
local function addSyndicatorItems(out, list, key, depth)
    if type(list) ~= "table" then return end
    for _, v in pairs(list) do
        if type(v) == "table" then
            if type(v.itemID) == "number" then
                addTo(out, v.itemID, key, v.itemCount)
            elseif depth < 1 then
                addSyndicatorItems(out, v, key, depth + 1)
            end
        end
    end
end

-- A Syndicator character's data, or nil for one that raises, answers no table or was hidden by the
-- player in Syndicator.
local function syndicatorCharacter(api, name)
    local ok, ch = try("syndicator", "GetByCharacterFullName", api.GetByCharacterFullName, name)
    if not ok or type(ch) ~= "table" then return nil end
    if type(ch.details) == "table" and ch.details.hidden then return nil end
    return ch
end

-- Syndicator: only with GetAllCharacters and GetByCharacterFullName (presence-guarded, absent from
-- older builds) and a known current character (unknown: every character would be an alt, its bags
-- counted twice). A character the player hid in Syndicator is skipped. nil when it cannot enumerate.
local function accountFromSyndicator(api)
    if not syndicatorLists(api) then return nil end
    local okMe, me = try("syndicator", "GetCurrentCharacter", api.GetCurrentCharacter)
    local ok, names = try("syndicator", "GetAllCharacters", api.GetAllCharacters)
    if not okMe or type(me) ~= "string" or not ok or type(names) ~= "table" then return nil end
    local out = {}
    for _, name in ipairs(names) do
        local ch = syndicatorCharacter(api, name)
        if ch then
            local keys = name == me and CURRENT or ALT
            for container, key in pairs(keys) do addSyndicatorItems(out, ch[container], key, 0) end
        end
    end
    return out
end

-- The source's walk, cached per source and holdings generation alone: a bag change (a new bag
-- generation, Holdings' own bump still pending) merges the new bags into the walk it already has
-- instead of walking every character again, so one bag change walks the account once, at its bump.
local function walk(source)
    local key = source .. ":" .. generation
    if key == storedKey then return stored end
    if source == "loothistory" then
        stored = accountFromLootHistory(NS.Compat.LootHistoryAPI())
    else
        stored = accountFromSyndicator(NS.Compat.SyndicatorAPI())
    end
    storedKey = key
    return stored
end

--- Every item the account holds, per location: itemID -> { bags, bank, mail, auctions, altBags,
--- altBank, altMail, altAuctions } (integers, 0 where none; bags is this character's, live). nil
--- with no source, or one that cannot enumerate. Independent of list.elsewhere; cached per source,
--- holdings generation and bag generation (the answer is shared: read it, never write it).
--- @return table|nil
function H:AccountItems()
    local source = H:Source()
    if not source then return nil end
    local key = source .. ":" .. generation .. ":" .. NS.Counts:Generation()
    if key == accountKey then return account end
    local base, out = walk(source), nil
    if base then
        out = {}
        for id, row in pairs(base) do
            local copy = {}
            for k, n in pairs(row) do copy[k] = n end
            out[id] = copy
        end
        for id, n in pairs(NS.Compat.BagItems()) do addTo(out, id, "bags", n) end
    end
    account, accountKey = out, key
    return out
end

--- The inline icon for "bank" or "alts" (C.HOLDINGS), `size` px square (C.HOLDINGS.ICON when nil),
--- cropped as all game icon art is (NS.IconText: 8..92 of 100, skinning-§11).
--- @param kind string
--- @param size number|nil
--- @return string
function H.Mark(kind, size)
    local HC = NS.Constants.HOLDINGS
    return NS.IconText(kind == "bank" and HC.BANK_ICON or HC.ALT_ICON, size or HC.ICON)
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
    noteSource(lastSource)
    generation = generation + 1
    cache, cacheKey = {}, nil
end
