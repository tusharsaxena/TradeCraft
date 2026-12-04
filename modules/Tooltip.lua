local addonName, NS = ...
-- modules/Tooltip.lua — NS.Tooltip, the TradeCraft block on an item tooltip (the plan's M7, the
-- design's §6.6): the brand, the item's source badge and its best source, how many of this
-- character's recipes use it (and the first two by name), and how many the bags hold with its mats-bar
-- category. Short by default; Shift (tooltip.shiftDetail) lists every source.
--
-- THE HOOK is LibKa0s-TooltipBlock-1.0's: one post call for Enum.TooltipDataType.Item through
-- TooltipDataProcessor (registered once, ever; the client cannot remove it, so the body gates on
-- the stand-down and tooltip.enabled), the block's re-entry guard, its mark (one write per tooltip
-- fill) and its AppendRows (never SetOwner, never Show). Where the client has no
-- TooltipDataProcessor, a GameTooltip OnTooltipSetItem HookScript does the same work (the plan's
-- conservative fallback; `/tc probe` reports which the client offers).
--
-- A HOVER NEVER LOADS ForeverDB (the plan's Global Constraints): sources are read through
-- NS.Classify, which reads ForeverDB only once the Recipe tree or the reagent badges loaded it; until
-- then the block says where to look. In combat it writes only the cheap lines (the recipe table's
-- Crafted, used-in, held): no source, vendor or spot read. A forbidden tooltip is never written and
-- a secret item id never read (TooltipBlock's Writable and ItemID). An item that is no mat and no
-- reagent of any recipe gets no block. The recipe index (LibKa0s-Recipes builds it lazily on the
-- first lookup) is warmed out of combat on the stand-up's next frame; until it is built, a combat
-- fill writes no used-in or Crafted line rather than build it in combat.
--
-- THE MEMO: the client refills a hovered tooltip about five times a second (TooltipBlock's docs),
-- so the lines are kept per item, Shift, combat, ForeverDB-loaded, Shift-detail setting and bag
-- generation and test mode, and the whole memo is dropped on KNOWN_CHANGED, FDB_LOADED,
-- TEST_MODE_CHANGED, ZONE_CHANGED_NEW_AREA (the "Nearest" line), the stand-down and past MEMO_MAX
-- items. In test mode a sample item (modules/TestMode.lua) shows the mockup's block instead, marked
-- as test data under the brand. One build ranks the vendors once (Classify:RankVendors) for the
-- badge, the "Nearest" line and the Shift list alike. Each fill sits in the `tooltip` perf bucket
-- (the block's Guard brackets itself).
--
-- THE ITEM TOOLTIP OF OUR OWN SURFACES (v0.2.0's M7, owner ruling 8): a mats-bar slot and a reagent or
-- mat row of either tree show the game's own item tooltip (TT.ShowItem): GameTooltip owned and placed
-- through LibKa0s-Tooltip-1.0 (Own, then SetItemByID, then the surface's extra lines, Show, and the
-- body placement beside its window group), so the block above and other addons' lines (Auctionator's
-- price) come with it. The extras are told whether the block wrote this fill (TT.WroteBlock, the
-- block's mark; without TooltipBlock, the fallback's own record of its last write), so nothing is said
-- twice. The extras wrap unless a line opts out (the slot's short click hints). The surface's extras
-- are kept per owning element (a weak-keyed table, set by ShowItem and dropped by HideItem), and a
-- refill the client runs on its own (a TOOLTIP_DATA_UPDATE refresh re-runs the item fill and the post
-- calls, never our AddLines) appends them again from the same post call, after the block, so they do
-- not vanish under a still pointer. ShowItem's own fill appends them itself, after every post call.
-- An item the client has not cached reads "Loading item N" and is asked for once a session
-- (NS.TreeModel:Request, which also skips a load that failed); the surface refills on its arrival.
-- GameTooltip is not protected, so this works in combat; the block keeps its own combat rule.

NS.Tooltip = NS.Tooltip or {}
local TT = NS.Tooltip
local L, C = NS.L, NS.Constants
local Compat = NS.Compat
local TB = LibStub and LibStub("LibKa0s-TooltipBlock-1.0", true)
local Tip = LibStub and LibStub("LibKa0s-Tooltip-1.0", true)
local block = TB and TB.NewBlock({ name = "TradeCraft.Item", owner = addonName, perf = NS.Perf,
                                   perfKey = "tooltip" })

local MAX_SOURCES = 12   -- the Shift list's lines before "+N more"
local NAMES = 2          -- the recipe names under "Used in"
local MEMO_MAX = 64      -- memo entries kept before the memo starts over

local TOKEN = { gathered = "tc.badgeGathered", vendor = "tc.badgeVendor", crafted = "tc.badgeCrafted" }

local mode = "none"      -- how the hook is attached: "processor", "script" or "none"
local indexed = false    -- the recipe index was read out of combat (so it is built)

-- ── the lines (each { text, token[, kind] }) ─────────────────────────────────────────────────

local function add(rows, text, token, kind) rows[#rows + 1] = { text = text, token = token or "gtip.body", kind = kind } end

-- The badge's words for `kind` ("Vendor · 60c · 2 sellers"); nil for an unknown kind. `ranked` is
-- RankVendors' answer, read once per build.
local function badgeText(kind, sub, ranked)
    if kind == "crafted" then return L["Crafted"] end
    if kind == "gathered" then return L["Gathered · %s"]:format(NS.Format.SubLabel(sub)) end
    if kind ~= "vendor" then return nil end
    local v = ranked[1] and ranked[1].src
    local text = v and type(v.price) == "number" and L["Vendor · %s"]:format(NS.Format.Money(v.price)) or L["Vendor"]
    local n = #ranked
    return (n == 1 and L["%s · %d seller"] or L["%s · %d sellers"]):format(text, n)
end

-- The non-vendor source with the highest chance (a named one), or nil.
local function topSource(src)
    local best
    for _, s in ipairs(src) do
        if s.kind ~= "vendor" and s.name and (not best or (s.chance or 0) > (best.chance or 0)) then best = s end
    end
    return best
end

local function makerName(itemID)
    for _, spell in ipairs(NS.RecipeFacts:MakersOf(itemID)) do
        local r = NS.RecipeFacts:Get(spell)
        if r and r.name then return r.name end
    end
    return nil
end

-- The best source's line: the nearest vendor, the likeliest drop or node, or the maker.
local function bestLine(rows, kind, itemID, src, ranked)
    if kind == "vendor" then
        local v, zone = ranked[1] and ranked[1].src, ranked[1] and ranked[1].zone
        if v and v.name then add(rows, zone and L["Nearest: %s, %s"]:format(v.name, zone) or L["Nearest: %s"]:format(v.name)) end
    elseif kind == "crafted" then
        local name = makerName(itemID)
        if name then add(rows, L["Made by %s"]:format(name)) end
    else
        local s = topSource(src)
        local pct = s and NS.Format.Percent(s.chance)
        if s then add(rows, pct and L["Best: %s (%s)"]:format(s.name, pct) or L["Best: %s"]:format(s.name)) end
    end
end

local function byChance(a, b) return (a.chance or 0) > (b.chance or 0) end

-- One source as a Shift line: a vendor with its price and zone, anything else with its chance.
local function sourceText(s, zone)
    local text = s.name or L["Unknown"]
    if s.kind == "vendor" then
        if type(s.price) == "number" then text = L["%s · %s"]:format(text, NS.Format.Money(s.price)) end
        return zone and L["%s (%s)"]:format(text, zone) or text
    end
    local pct = NS.Format.Percent(s.chance)
    return pct and L["%s %s"]:format(text, pct) or text
end

-- Shift: every source, vendors best first, then the rest by chance, MAX_SOURCES at most.
local function everySource(rows, src, ranked)
    local list = {}
    for _, v in ipairs(ranked) do list[#list + 1] = sourceText(v.src, v.zone) end
    local rest = {}
    for _, s in ipairs(src) do if s.kind ~= "vendor" then rest[#rest + 1] = s end end
    table.sort(rest, byChance)
    for _, s in ipairs(rest) do list[#list + 1] = sourceText(s) end
    for i = 1, math.min(#list, MAX_SOURCES) do add(rows, "  " .. list[i]) end
    if #list > MAX_SOURCES then add(rows, L["+%d more"]:format(#list - MAX_SOURCES), "gtip.muted") end
end

local function badgeRow(rows, kind, text)
    if text then add(rows, L["• %s"]:format(text), TOKEN[kind], kind) end
end

-- The source lines. In combat, or before ForeverDB is loaded, only what the recipe table knows.
local function sourceRows(rows, itemID, opts)
    local crafted = (not opts.combat or indexed) and #NS.RecipeFacts:MakersOf(itemID) > 0
    if opts.combat then
        if crafted then badgeRow(rows, "crafted", L["Crafted"]) end
        return
    end
    local src = NS.Classify:Sources(itemID)
    if not src then
        if crafted then badgeRow(rows, "crafted", L["Crafted"]) end
        add(rows, L["Sources: open the Recipe tree"], "gtip.muted")
        return
    end
    local kind, sub = NS.Classify:Primary(itemID)
    local ranked = (kind == "vendor" or opts.shift) and NS.Classify:RankVendors(src) or {}
    badgeRow(rows, kind, badgeText(kind, sub, ranked))
    if opts.shift then
        everySource(rows, src, ranked)
    else
        bestLine(rows, kind, itemID, src, ranked)
        if #src > 0 and NS.GetSetting("tooltip.shiftDetail") == true then
            add(rows, L["Hold Shift for every source"], "gtip.muted")
        end
    end
end

local function recipeName(spell)
    local r = NS.RecipeFacts:Get(spell)
    return r and r.name or L["Recipe %d"]:format(spell)
end

-- "Used in N of your recipes", then the first NAMES of them and "+K".
local function usedInRows(rows, users)
    if #users == 0 then return end
    local known = {}
    for _, spell in ipairs(users) do if NS.Known:IsKnown(spell) then known[#known + 1] = spell end end
    table.sort(known)
    add(rows, L["Used in %d of your recipes"]:format(#known))
    if #known == 0 then return end
    local names = recipeName(known[1])
    if known[2] then names = L["%s, %s"]:format(names, recipeName(known[2])) end
    if #known > NAMES then names = L["%s +%d"]:format(names, #known - NAMES) end
    add(rows, names, "gtip.muted")
end

local function heldRow(rows, itemID, cat)
    local n = NS.Counts:Have(itemID)
    add(rows, cat and L["Held: %d · Bar category: %s"]:format(n, L[cat]) or L["Held: %d"]:format(n))
end

--- The block's lines for `itemID`: { { text, token, kind } }, the brand first; nil for an item that
--- is no mat and no reagent. `opts.shift` lists every source; `opts.combat` keeps to the cheap lines.
--- Reads ForeverDB only while it is loaded, and never in combat.
--- @param itemID number
--- @param opts table|nil
--- @return table|nil
function TT.Lines(itemID, opts)
    if type(itemID) ~= "number" then return nil end
    -- test mode: the mockup's sample block for a sample item (modules/TestMode.lua)
    local sample = NS.IsTestMode() and NS.TestMode.TooltipLines(itemID)
    if sample then return sample end
    opts = opts or {}
    local cat = NS.Classify:MatCategory(itemID)
    -- in combat, the recipe index only once it is built (never a first build inside combat)
    local users = (not opts.combat or indexed) and NS.Recipes.ByReagent(itemID) or {}
    if not opts.combat then indexed = true end
    if not cat and #users == 0 then return nil end
    local rows = {}
    add(rows, C.BRAND_SHORT, "gtip.title")   -- in-game HUD text: the short brand (owner ruling 6)
    sourceRows(rows, itemID, opts)
    usedInRows(rows, users)
    heldRow(rows, itemID, cat)
    return rows
end

-- ── writing ─────────────────────────────────────────────────────────────────────────────────

local scratch = {}   -- reused AppendRows rows

local function toRows(lines)
    for i, line in ipairs(lines) do
        local row = scratch[i] or {}
        scratch[i] = row
        local r, g, b
        if line.kind then r, g, b = NS.SkinColor(line.token) end
        row.left, row.lt, row.lr, row.lg, row.lb = line.text, line.token, r, g, b
    end
    return scratch, #lines
end

-- A comparison tooltip (ShoppingTooltip1/2, ItemRefShoppingTooltip1/2) without TooltipBlock: its
-- name, pcall-guarded and secret-guarded.
local function comparison(tip)
    local getName = Compat.Field(tip, "GetName")
    if type(getName) ~= "function" then return false end
    local ok, name = pcall(getName, tip)
    if not ok or Compat.IsSecret(name) or type(name) ~= "string" then return false end
    return name:find("ShoppingTooltip%d$") ~= nil
end

local function writable(tip)
    if TB then return TB.Writable(tip) and not TB.IsComparison(tip) end
    return type(tip) == "table" and type(tip.AddLine) == "function" and not Compat.Forbidden(tip)
        and not comparison(tip)
end

-- Without TooltipBlock (a library-absent load): plain AddLine, every line in the body color. What it
-- last wrote on a tooltip (the item) stands in for the block's mark; the fallback hook drops it at
-- the start of every fill.
local plainWrote = setmetatable({}, { __mode = "k" })   -- tooltip -> the item the fallback wrote

local function plainWrite(tip, lines, itemID)
    for _, line in ipairs(lines) do pcall(tip.AddLine, tip, line.text) end
    plainWrote[tip] = itemID
end

local function wanted()
    return not NS.IsStoodDown() and NS.GetSetting("tooltip.enabled") == true
end

local function shiftNow()
    local _, shift = Compat.Modifiers()
    return shift and NS.GetSetting("tooltip.shiftDetail") == true
end

local memo, memoCount = {}, 0   -- key -> the lines (false: no block for that item)

local function forget()
    memo, memoCount = {}, 0
end

-- TT.Lines through the memo (see the header): one build per item and state, not one per refill.
local function memoLines(itemID, shift, combat)
    local key = table.concat({ itemID, shift and 1 or 0, combat and 1 or 0,
        NS.ForeverDB.IsLoaded() and 1 or 0, NS.GetSetting("tooltip.shiftDetail") == true and 1 or 0,
        NS.Counts:Generation(), NS.IsTestMode() and 1 or 0 }, ":")
    local hit = memo[key]
    if hit ~= nil then return hit or nil end
    local lines = TT.Lines(itemID, { shift = shift, combat = combat })
    if memoCount >= MEMO_MAX then forget() end
    memo[key], memoCount = lines or false, memoCount + 1
    return lines
end

-- One tooltip fill for `itemID`: the lines once per fill (the block's mark), nothing in a forbidden
-- tooltip.
local function write(tip, itemID)
    if not (wanted() and itemID and writable(tip)) then return false end
    if block and block:Marked(tip, itemID) then return false end
    local lines = memoLines(itemID, shiftNow(), Compat.InCombatLockdown())
    if not lines then return false end
    if block then
        local rows, n = toRows(lines)
        block:AppendRows(tip, rows, nil, n)
        block:Mark(tip, itemID)
    else
        plainWrite(tip, lines, itemID)
    end
    return true
end

-- ── the extras of our own surfaces (owner ruling 8) ────────────────────────────────────────

local extrasFor = setmetatable({}, { __mode = "k" })   -- our element -> { itemID, extras }
local filling = false   -- inside ShowItem's own SetItemByID: ShowItem appends the extras itself

--- Whether TradeCraft's block is on `tip` for `itemID` in this fill (the block's mark; without
--- TooltipBlock, the fallback's record of its last write).
--- @return boolean
function TT.WroteBlock(tip, itemID)
    if type(itemID) ~= "number" then return false end
    if block then return block:Marked(tip, itemID) == true end
    return plainWrote[tip] == itemID
end

-- One extra line: a string (body color), or { left, right, token, rightToken, wrap } (a pair when
-- `right`). A single line wraps unless `wrap` is false.
local function addExtra(tip, line)
    if type(line) == "string" then line = { left = line } end
    local r, g, b = NS.SkinColor(line.token or "gtip.body")
    if line.right ~= nil then
        local rr, rg, rb = NS.SkinColor(line.rightToken or "gtip.value")
        pcall(tip.AddDoubleLine, tip, line.left, line.right, r, g, b, rr, rg, rb)
    else
        pcall(tip.AddLine, tip, line.left, r, g, b, line.wrap ~= false)
    end
end

local function appendExtras(tip, entry, wrote)
    for _, line in ipairs(entry.extras(wrote) or {}) do addExtra(tip, line) end
end

-- The element that owns `tip`, read under pcall and the secret guard; nil when unreadable.
local function ownerOf(tip)
    local getOwner = Compat.Field(tip, "GetOwner")
    if type(getOwner) ~= "function" then return nil end
    local ok, owner = pcall(getOwner, tip)
    if not ok or Compat.IsSecret(owner) then return nil end
    return owner
end

-- A fill of `itemID` the client ran on its own (a refresh), on a tooltip one of our elements owns for
-- that item: its extras again, after the block. Nothing during ShowItem's own fill, nothing on a
-- forbidden tooltip. The hooks cannot be removed, so this runs on every game item tooltip: the
-- cheapest exits come first (stood down, then nothing of ours pending; `next` allocates nothing),
-- and only then the forbidden check and the owner read (F-003).
local function refillExtras(tip, itemID)
    if filling or NS.IsStoodDown() or next(extrasFor) == nil then return end
    if type(itemID) ~= "number" or Compat.Forbidden(tip) then return end
    local owner = ownerOf(tip)
    local entry = owner ~= nil and extrasFor[owner]
    if entry and entry.itemID == itemID then appendExtras(tip, entry, TT.WroteBlock(tip, itemID)) end
end

local function onPostCall(tip, data)
    if not block then return end
    local id = TB.ItemID(data)
    block:Guard(write, tip, id)
    refillExtras(tip, id)
end

-- Without TooltipBlock the fill is bracketed here.
local function bracketed(tip, id)
    local bracket = NS.PerfBracket
    if bracket then bracket("tooltip", function() write(tip, id) end) else write(tip, id) end
end

-- The fallback: the item a tooltip shows, read from its own GetItem (pcall-guarded, secret-guarded).
local function onSetItem(tip)
    if type(tip) ~= "table" or Compat.Forbidden(tip) then return end
    plainWrote[tip] = nil   -- a new fill: the last one's write no longer stands
    local getItem = Compat.Field(tip, "GetItem")
    if type(getItem) ~= "function" then return end
    local ok, _, link = pcall(getItem, tip)
    local id = ok and Compat.ItemFromLink(link) or nil
    if wanted() then
        if block then block:Guard(write, tip, id) else bracketed(tip, id) end
    end
    refillExtras(tip, id)
end

local function hookScript()
    local gt = GameTooltip
    if type(gt) ~= "table" or type(gt.HookScript) ~= "function" or Compat.Forbidden(gt) then return false end
    local okHas, has = pcall(gt.HasScript, gt, "OnTooltipSetItem")
    if not (okHas and has) then return false end
    return (pcall(gt.HookScript, gt, "OnTooltipSetItem", onSetItem))
end

--- Attach the hook, once a session: TooltipBlock's Item post call through TooltipDataProcessor
--- when the client has it, else GameTooltip's OnTooltipSetItem. Neither can be removed, so a
--- stand-up after a stand-down attaches nothing more.
function TT:Attach()
    if mode ~= "none" then return mode end
    if TB and TB.HookType("Item", onPostCall) then
        mode = "processor"
    elseif hookScript() then
        mode = "script"
    end
    NS.Debug("Tooltip", "hook: %s", mode)
    return mode
end

--- How the hook is attached: "processor", "script" or "none" (diagnostics).
function TT.Mode() return mode end

--- Drop every memoized block (diagnostics and tests; the events below do it on their own).
function TT.Forget() forget() end

--- How many blocks the memo holds (diagnostics).
function TT.MemoSize() return memoCount end

--- Whether the recipe index has been read out of combat, so it is built (diagnostics: the report
--- counts the recipes only then, and never builds the index itself).
function TT.Indexed() return indexed end

-- ── the item tooltip of our own surfaces (owner ruling 8) ──────────────────────────────────

local function own(tip, el)
    if Tip and type(Tip.Own) == "function" then return Tip.Own(tip, el) end
    pcall(tip.SetOwner, tip, el, "ANCHOR_RIGHT")   -- no library: the client's own anchor
end

-- An uncached item asked for once a session (the tree model's set, which also skips a failed load).
local function request(itemID)
    if NS.TreeModel and type(NS.TreeModel.Request) == "function" then return NS.TreeModel:Request(itemID) end
    Compat.RequestItem(itemID)
end

local function place(tip, el, group)
    if not Tip then return end
    if type(Tip.PlaceOr) == "function" then return Tip.PlaceOr(tip, el, "body", group) end
    if type(Tip.PlaceBeside) == "function" then return Tip.PlaceBeside(tip, el, group) end
end

--- The game's item tooltip for `itemID` on our element `el` (see the header): owned by `el`, the item
--- through SetItemByID (or "Loading item N" while uncached, the item asked for), then `extras(wrote)`'s
--- lines, `wrote` telling whether the TradeCraft block is on it, then shown beside `group` (the body
--- placement). Answers whether it showed: never on a forbidden tooltip.
--- @param el table
--- @param itemID number
--- @param extras function|nil
--- @param group any
--- @return boolean
function TT.ShowItem(el, itemID, extras, group)
    local tip = GameTooltip
    if type(tip) ~= "table" or type(itemID) ~= "number" or Compat.Forbidden(tip) then return false end
    local entry = type(extras) == "function" and { itemID = itemID, extras = extras } or nil
    extrasFor[el] = entry
    own(tip, el)
    local cached = Compat.ItemName(itemID) ~= nil
    if cached then
        plainWrote[tip] = nil
        filling = true
        pcall(tip.SetItemByID, tip, itemID)
        filling = false
    else
        pcall(tip.SetText, tip, L["Loading item %d"]:format(itemID))
        request(itemID)
    end
    if entry then appendExtras(tip, entry, cached and TT.WroteBlock(tip, itemID)) end
    pcall(tip.Show, tip)
    place(tip, el, group)
    return true
end

--- Hide the item tooltip only while `el` still owns it, and forget `el`'s extras.
function TT.HideItem(el)
    if el ~= nil then extrasFor[el] = nil end
    if Tip and type(Tip.HideFor) == "function" then return Tip.HideFor(nil, el) end
    local tip = GameTooltip
    if type(tip) ~= "table" or Compat.Forbidden(tip) then return false end
    local ok, owned = pcall(tip.IsOwned, tip, el)
    if ok and owned == true then pcall(tip.Hide, tip) end
    return ok and owned == true
end

-- Build the recipe index out of combat, so a first hover in combat finds it built.
local function warm()
    if indexed or NS.IsStoodDown() or Compat.InCombatLockdown() then return end
    NS.Recipes.Count()
    indexed = true
end

local target = NS.NewBusTarget()
if target then
    target:RegisterMessage(NS.MSG.KNOWN_CHANGED, forget)
    target:RegisterMessage(NS.MSG.FDB_LOADED, forget)
    target:RegisterMessage(NS.MSG.TEST_MODE_CHANGED, forget)
end

NS.FEATURE_EVENTS = NS.FEATURE_EVENTS or {}
NS.FEATURE_EVENTS[#NS.FEATURE_EVENTS + 1] = { "ZONE_CHANGED_NEW_AREA", "OnTooltipZoneChanged" }

function NS.addon:OnTooltipZoneChanged() forget() end

NS.STAND_UP = NS.STAND_UP or {}
NS.STAND_UP[#NS.STAND_UP + 1] = function()
    TT:Attach()
    NS.addon:ScheduleTimer(warm, 0)
end
NS.STAND_DOWN = NS.STAND_DOWN or {}
NS.STAND_DOWN[#NS.STAND_DOWN + 1] = function()
    forget()
    extrasFor = setmetatable({}, { __mode = "k" })
    if block then block:ReleaseAll() end
end
