-- tests/test_holdings.lua — NS.Holdings (TradeCraft #1, #3; docs/superpowers/specs/
-- 2026-12-06-bank-alt-counts-design.md): the bank and alt counts read from Ka0s Loot History's
-- public API, else Syndicator's, else none (bags only); what counts (the current character's bank,
-- every other character's bags, bank and mail, never equipped, auctions or the warband); the
-- list.elsewhere setting; the change callbacks and the generation; NS.Craft:Owned.
--
-- The fixture is tests/datacore_env.lua's over the kit's invented recipes. Every id is invented.
local T = _G.TC_TEST
local test, assertEqual, assertTrue, assertFalse = T.test, T.assertEqual, T.assertTrue, T.assertFalse
local Core = dofile("tests/datacore_env.lua")
local I = Core.IDS

-- Loot History's API v1 over `perHolder` ({ [holder] = { [container] = n } } per itemID), with "Me"
-- the current character and "§warband" the warband.
local function lootHistory(m, byItem, opts)
    opts = opts or {}
    local cbs = {}
    local api = {
        Version = function() return 1 end,
        IsAvailable = function() return opts.available ~= false end,
        Holders = function()
            local out = { "Alt", "Me" }
            out[#out + 1] = "§warband"
            return out
        end,
        HolderInfo = function(h)
            if opts.holderInfo then return opts.holderInfo(h) end
            return { name = h, isCurrent = h == "Me", isWarband = h == "§warband" }
        end,
        ItemCount = function(id)
            if opts.raise then error("boom") end
            local per = byItem[id] or {}
            local total = 0
            for _, cs in pairs(per) do for _, n in pairs(cs) do total = total + n end end
            return total, per
        end,
        RegisterCallback = function(owner, event, fn) cbs[event] = { owner = owner, fn = fn } return true end,
        -- CallbackHandler semantics: the owner's registration alone comes off
        UnregisterCallback = function(owner, event)
            if cbs[event] and cbs[event].owner == owner then cbs[event] = nil end
        end,
    }
    m.LootHistory = { API = { v1 = api } }
    return api, cbs
end

local function syndicator(m, byItem, opts)
    opts = opts or {}
    local cbs, asked = {}, {}
    m.Syndicator = {
        API = {
            IsReady = function() return opts.ready ~= false end,
            GetCurrentCharacter = function()
                if opts.current then return opts.current() end
                return "Me-Realm"
            end,
            GetInventoryInfoByItemID = function(id, sameRealm, sameFaction)
                asked[#asked + 1] = { sameRealm = sameRealm, sameFaction = sameFaction }
                return byItem[id] or { characters = {}, guilds = {}, warband = { 0 } }
            end,
        },
        CallbackRegistry = {
            RegisterCallback = function(_, event, fn, owner) cbs[event] = { fn = fn, owner = owner } end,
            -- CallbackRegistryMixin: reg:UnregisterCallback(event, owner)
            UnregisterCallback = function(_, event, owner)
                if cbs[event] and cbs[event].owner == owner then cbs[event] = nil end
            end,
        },
    }
    return asked, cbs
end

local HERB = {
    Me = { bags = 1, bank = 4, equipped = 2 },
    Alt = { bags = 3, bank = 2, mail = 1, equipped = 5, auctions = 7 },
    ["§warband"] = { tabs = 9 },
}

test("holdings: with neither Loot History nor Syndicator, no source, nothing elsewhere, owned is the bags", function()
    -- red under: a bank or alt count invented with no data addon, or the feature on with no source
    local c = Core.new(T)
    local H = c.NS.Holdings
    c.bags[I.herb] = 3
    assertTrue(H:Source() == nil, "no source")
    assertFalse(H:Active(), "inactive")
    local bank, alts = H:Elsewhere(I.herb)
    assertEqual(bank, 0)
    assertEqual(alts, 0)
    assertEqual(H:Owned(I.herb), 3, "the bags alone")
end)

test("holdings: Loot History counts this character's bank and the alts' bags, bank and mail; never equipped, auctions or the warband", function()
    -- red under: equipped gear, auction listings or the warband bank counted, this character's bags
    -- counted twice, or an alt's mail left out
    local c = Core.new(T)
    lootHistory(c.m, { [I.herb] = HERB })
    local H = c.NS.Holdings
    c.bags[I.herb] = 1
    assertEqual(H:Source(), "loothistory")
    assertTrue(H:Active(), "active")
    local bank, alts = H:Elsewhere(I.herb)
    assertEqual(bank, 4, "this character's bank")
    assertEqual(alts, 6, "Alt's bags 3 + bank 2 + mail 1")
    assertEqual(H:Owned(I.herb), 11, "bags 1 + 4 + 6")
    local b2, a2 = H:Elsewhere(I.vial)
    assertTrue(b2 == 0 and a2 == 0, "an item nobody holds")
end)

test("holdings: Loot History first; Syndicator when Loot History is missing or unavailable, asked for the connected realms", function()
    -- red under: Syndicator read while Loot History answers, an unavailable Loot History taken as a
    -- source, or Syndicator asked across every realm
    local c = Core.new(T)
    local asked = syndicator(c.m, { [I.herb] = { characters = {
        { character = "Me", realmNormalized = "Realm", bags = 1, bank = 4, mail = 0, equipped = 2 },
        { character = "Alt", realmNormalized = "Realm", bags = 3, bank = 2, mail = 1, equipped = 5, auctions = 7 },
    }, guilds = { { guild = "G", realmNormalized = "Realm", bank = 20 } }, warband = { 9 } } })
    local H = c.NS.Holdings
    lootHistory(c.m, { [I.herb] = { Me = { bank = 1 } } })
    assertEqual(H:Source(), "loothistory", "Loot History first")
    lootHistory(c.m, {}, { available = false })
    assertEqual(H:Source(), "syndicator", "Loot History unavailable: Syndicator")
    c.m.LootHistory = nil
    assertEqual(H:Source(), "syndicator")
    local bank, alts = H:Elsewhere(I.herb)
    assertEqual(bank, 4)
    assertEqual(alts, 6, "no guild bank, warband, equipped or auctions")
    assertTrue(asked[#asked].sameRealm == true, "the connected realms only")
    c.m.Syndicator.API.IsReady = function() return false end
    assertTrue(H:Source() == nil, "not ready: no source")
end)

test("holdings: the list.elsewhere setting off turns the counts off", function()
    -- red under: bank and alt counts shown with the player's switch off
    local c = Core.new(T)
    lootHistory(c.m, { [I.herb] = HERB })
    local H = c.NS.Holdings
    assertEqual(c.NS.GetSetting("list.elsewhere"), true, "on by default")
    c.NS.SetByPath("list.elsewhere", false)
    assertEqual(H:Source(), "loothistory", "the source is still there")
    assertFalse(H:Active(), "but inactive")
    local bank, alts = H:Elsewhere(I.herb)
    assertTrue(bank == 0 and alts == 0, "nothing elsewhere")
end)

test("holdings: a raising data addon reads as nothing elsewhere", function()
    -- red under: an error in Loot History's call reaching TradeCraft's paint
    local c = Core.new(T)
    lootHistory(c.m, {}, { raise = true })
    local bank, alts = c.NS.Holdings:Elsewhere(I.herb)
    assertTrue(bank == 0 and alts == 0)
end)

test("holdings: the source's change callback bumps the generation once per window and sends HOLDINGS_CHANGED", function()
    -- red under: counts cached past a bank visit or a mail on an alt, or a storm of recomputes
    local c = Core.new(T)
    local _, lhCbs = lootHistory(c.m, { [I.herb] = HERB })
    local _, synCbs = syndicator(c.m, {})
    local NS = c.NS
    local H = NS.Holdings
    H:Hook()
    assertTrue(lhCbs.HoldingsChanged ~= nil, "Loot History's HoldingsChanged")
    assertTrue(synCbs.BagCacheUpdate ~= nil and synCbs.MailCacheUpdate ~= nil, "Syndicator's bag and mail updates")
    local sent = 0
    NS.NewBusTarget():RegisterMessage(NS.MSG.HOLDINGS_CHANGED, function() sent = sent + 1 end)
    local gen = H:Generation()
    assertEqual(H:Owned(I.herb), 10, "bags 0 + 4 + 6")
    HERB.Me.bank = 8
    local fn = lhCbs.HoldingsChanged.fn
    fn("HoldingsChanged", "Me")
    fn("HoldingsChanged", "Alt")
    assertEqual(H:Owned(I.herb), 10, "cached until the window ends")
    c.m.__fireTimers()
    assertEqual(H:Generation(), gen + 1, "one bump")
    assertEqual(sent, 1, "one message")
    assertEqual(H:Owned(I.herb), 14, "read again")
    HERB.Me.bank = 4
end)

test("holdings: the stand-down unregisters both sources' callbacks, a callback fired while disabled arms nothing, the stand-up registers again", function()
    -- red under: a Holdings STAND_DOWN step that only clears `pending` (no H:Unhook), or an H:Changed
    -- with no NS.IsStoodDown() guard (a callback still held arms an AceTimer after CancelAllTimers)
    local c = Core.new(T)
    local _, lhCbs = lootHistory(c.m, { [I.herb] = HERB })
    local _, synCbs = syndicator(c.m, {})
    local NS = c.NS
    local H = NS.Holdings
    H:Hook()
    local fns = { lhCbs.HoldingsChanged.fn, synCbs.BagCacheUpdate.fn, synCbs.MailCacheUpdate.fn }
    NS.SetByPath("enabled", false)
    assertEqual(lhCbs.HoldingsChanged, nil, "Loot History's HoldingsChanged left registered")
    assertTrue(synCbs.BagCacheUpdate == nil and synCbs.MailCacheUpdate == nil, "Syndicator's updates left registered")
    local gen = H:Generation()
    for _, fn in ipairs(fns) do fn("HoldingsChanged", "Me") end
    H:Source()
    assertEqual(#c.m.__timers(), 0, "a callback fired while disabled armed a timer")
    c.m.__fireTimers()
    assertEqual(H:Generation(), gen, "a callback fired while disabled bumped the generation")
    NS.SetByPath("enabled", true)
    assertTrue(lhCbs.HoldingsChanged ~= nil and lhCbs.HoldingsChanged.owner == H, "re-registered on Loot History")
    assertTrue(synCbs.BagCacheUpdate ~= nil and synCbs.MailCacheUpdate ~= nil, "re-registered on Syndicator")
end)

test("holdings: a data addon ready only after enable is hooked on the next read, and the source change bumps once", function()
    -- red under: H:Hook run from the stand-up alone (Syndicator's updates never registered for the
    -- session), or a source change that leaves Craft:Owned's memo on the old generation
    local c = Core.new(T)
    local _, synCbs = syndicator(c.m, {}, { ready = false })
    local NS = c.NS
    local H = NS.Holdings
    assertTrue(H:Source() == nil, "not ready at enable")
    c.m.__fireTimers()
    local gen = H:Generation()
    c.m.Syndicator.API.IsReady = function() return true end
    assertEqual(H:Source(), "syndicator")
    assertTrue(synCbs.BagCacheUpdate ~= nil and synCbs.MailCacheUpdate ~= nil, "hooked on the read")
    H:Source()
    c.m.__fireTimers()
    assertEqual(H:Generation(), gen + 1, "the source change: one bump")
    H:Source()
    assertEqual(c.m.__fireTimers(), 0, "the same source again arms nothing")
    synCbs.BagCacheUpdate.fn()
    c.m.__fireTimers()
    assertEqual(H:Generation(), gen + 2, "its BagCacheUpdate bumps")
    -- while disabled a read neither hooks nor arms
    -- red under: H:Source without its NS.IsStoodDown() guard, or H:Hook() run outside it (Loot
    -- History's HoldingsChanged registered on a stood-down addon; slash-commands-§7)
    NS.SetByPath("enabled", false)
    c.m.Syndicator = nil
    local _, lhCbs = lootHistory(c.m, {})
    assertEqual(H:Source(), "loothistory")
    assertTrue(lhCbs.HoldingsChanged == nil, "a stood-down read hooked Loot History")
    assertEqual(#c.m.__timers(), 0, "a stood-down read armed a timer")
    NS.SetByPath("enabled", true)
    assertTrue(lhCbs.HoldingsChanged ~= nil, "re-enabled: Loot History hooked")
end)

test("holdings: an unreadable holder or an unknown current character counts nothing elsewhere", function()
    -- red under: a failed HolderInfo read falling back to {} (the current holder's bags counted again
    -- as an alt's), or an unknown Syndicator current character counting every character as an alt
    local c = Core.new(T)
    local H = c.NS.Holdings
    local mode = "raise"
    lootHistory(c.m, { [I.herb] = HERB, [I.vial] = HERB }, { holderInfo = function(h)
        if h == "Me" then
            if mode == "raise" then error("boom") end
            return nil
        end
        return { name = h, isCurrent = false, isWarband = h == "§warband" }
    end })
    local bank, alts = H:Elsewhere(I.herb)
    assertEqual(bank, 0, "an unreadable holder: no bank")
    assertEqual(alts, 6, "a raising HolderInfo: the holder skipped, Alt still counts")
    mode = "nil"
    bank, alts = H:Elsewhere(I.vial)
    assertTrue(bank == 0 and alts == 6, "a nil HolderInfo: the holder skipped (" .. bank .. ", " .. alts .. ")")
    c.m.LootHistory = nil
    local who = "raise"
    syndicator(c.m, { [I.herb] = { characters = {
        { character = "Me", realmNormalized = "Realm", bags = 1, bank = 4 },
        { character = "Alt", realmNormalized = "Realm", bags = 3, bank = 2, mail = 1 },
    } } }, { current = function()
        if who == "raise" then error("boom") end
        return nil
    end })
    bank, alts = H:Elsewhere(I.herb)
    assertTrue(bank == 0 and alts == 0, "a raising GetCurrentCharacter: nothing (" .. bank .. ", " .. alts .. ")")
    who = "nil"
    H:Changed()
    c.m.__fireTimers()
    bank, alts = H:Elsewhere(I.herb)
    assertTrue(bank == 0 and alts == 0, "a nil current character: nothing (" .. bank .. ", " .. alts .. ")")
end)

test("holdings: NS.Craft:Owned is the crafts from everything owned; Evaluate stays the bags", function()
    -- red under: the pip's craft-now counting the bank, or the owned count missing the bank or alts
    local c = Core.new(T)
    lootHistory(c.m, {
        [I.herb] = { Me = { bank = 4 } },
        [I.vial] = { Alt = { bags = 2 } },
    })
    local NS = c.NS
    local e = NS.Craft:Evaluate(I.potion)
    assertEqual(e.now, 0, "the bags make none")
    assertEqual(NS.Craft:Owned(I.potion), 2, "herb 4 / 2, vial 2 / 1")
    NS.SetByPath("list.elsewhere", false)
    assertEqual(NS.Craft:Owned(I.potion), NS.Craft:Possible(I.potion), "inactive: the bags' count")
end)

test("holdings: the Count the bank and alts row sits on the Recipe list page, grayed with neither data addon", function()
    -- red under: a live switch with nothing to count, or one still grayed once Loot History answers
    local c = Core.new(T)
    local row = c.NS.FindSchemaRow("list.elsewhere")
    assertTrue(row ~= nil and row.page == "list", "on the Recipe list page")
    assertTrue(row.disabledIf(row) == true, "grayed with no source")
    lootHistory(c.m, {})
    assertTrue(row.disabledIf(row) == false, "live with Loot History")
end)

test("holdings: no cached count outlives a bag generation", function()
    -- red under: the cache keyed on the source and the holdings generation alone, so a read at
    -- BAGS_CHANGED, before this module's debounced bump, answered the old bank count
    local c = Core.new(T)
    local per = { Me = { bank = 4 } }
    lootHistory(c.m, { [I.herb] = per })
    local H = c.NS.Holdings
    H:Elsewhere(I.herb)
    c.m.__fireTimers()                      -- the source change's bump, settled
    assertEqual(H:Elsewhere(I.herb), 4, "the bank's 4, cached")
    per.Me.bank = 0                         -- withdrawn, the data addon already knows
    local seen
    c.NS.NewBusTarget():RegisterMessage(c.NS.MSG.BAGS_CHANGED, function() seen = H:Elsewhere(I.herb) end)
    c.bump()
    assertEqual(seen, 0, "read again at the bag change")
end)

-- ── LibKa0s#133 (ISS-LK133): the row's tooltip names the source counting, read on every hover ──

local BASE_TIP = "Count what your bank and your other characters hold, through Ka0s Loot History (recommended) or Syndicator. Without either, TradeCraft counts your bags alone. The counts reach the recipe list's pips, the Recipe tree's Have column and the shopping list."

-- The row's tooltip as the library reads it on OnEnter (Options' function tooltips: called with the row).
local function hover(row)
    assertEqual(type(row.tooltip), "function", "list.elsewhere's tooltip is a function (LibKa0s#133)")
    return row.tooltip(row)
end

test("settings: Count the bank and alts names Ka0s Loot History while it counts", function()
    -- red under: the fixed sentence naming both addons, with nothing saying which one counts
    local c = Core.new(T)
    lootHistory(c.m, {})
    syndicator(c.m, {})
    local L = c.NS.L
    assertEqual(hover(c.NS.FindSchemaRow("list.elsewhere")), L[BASE_TIP] .. " " .. L["Counting through Ka0s Loot History."])
end)

test("settings: Count the bank and alts names Syndicator while it counts", function()
    -- red under: the fixed sentence, or Loot History named while only Syndicator answers
    local c = Core.new(T)
    syndicator(c.m, {})
    local L = c.NS.L
    assertEqual(hover(c.NS.FindSchemaRow("list.elsewhere")), L[BASE_TIP] .. " " .. L["Counting through Syndicator."])
end)

test("settings: Count the bank and alts falls back to the fixed words with neither", function()
    -- red under: a source named with no data addon, or an empty tooltip
    local c = Core.new(T)
    assertEqual(hover(c.NS.FindSchemaRow("list.elsewhere")), c.NS.L[BASE_TIP])
end)

test("settings: Count the bank and alts follows a source that becomes ready after the panel is built", function()
    -- red under: the answer computed once at build (Syndicator turns ready late)
    local c = Core.new(T)
    syndicator(c.m, {}, { ready = false })
    local L = c.NS.L
    local row = c.NS.FindSchemaRow("list.elsewhere")
    assertEqual(hover(row), L[BASE_TIP], "not ready: the fixed words")
    c.m.Syndicator.API.IsReady = function() return true end
    assertEqual(hover(row), L[BASE_TIP] .. " " .. L["Counting through Syndicator."], "ready: named on the next hover")
end)

test("settings: hovering Count the bank and alts arms no holdings bump", function()
    -- red under: H:Source() in the tooltip (a hover that hooks the source and arms a generation bump)
    local c = Core.new(T)
    local H = c.NS.Holdings
    syndicator(c.m, {}, { ready = false })
    assertTrue(H:Source() == nil, "not ready at enable")
    c.m.__fireTimers()
    local gen = H:Generation()
    c.m.Syndicator.API.IsReady = function() return true end
    hover(c.NS.FindSchemaRow("list.elsewhere"))
    assertEqual(#c.m.__timers(), 0, "a hover armed a timer")
    assertEqual(H:Generation(), gen, "a hover bumped the generation")
end)
