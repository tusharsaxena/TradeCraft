local addonName, NS = ...
-- modules/Tooltip.lua — NS.Tooltip, the TradeCraft block on an item tooltip (the plan's M7, the
-- design's §6.6, cut down by the window redo's R3, its spec 6): at most two lines, with no brand line,
-- no "Hold Shift" line and no recipe names. Line 1 is the item's source badge and its best spot
-- ("Vendor · 60c · 2 sellers · Nearest: X", "Gathered · Herb node · Herbalism 50 · Ashenvale",
-- R8-TC1: " · AH <coins>" after a gathered line when Auctionator has a price),
-- line 2 "Used in N of your recipes" (known ones; no line for none). Shift (tooltip.shiftDetail) still
-- lists every source under the badge. Each line has its own switch, `tooltip.source` and `tooltip.usedIn`
-- (the 2026-12-30 settings review, D-6); with both off there is no block. The block is never written on TradeCraft's own surfaces.
--
-- THE HOOK is LibKa0s-TooltipBlock-1.0's: one post call for Enum.TooltipDataType.Item through
-- TooltipDataProcessor (registered once, ever; the client cannot remove it, so the body gates on
-- the stand-down and tooltip.enabled), the block's re-entry guard, its mark (one write per tooltip
-- fill) and its AppendRoles (never SetOwner, never Show). Where the client has no
-- TooltipDataProcessor, a GameTooltip OnTooltipSetItem HookScript does the same work (the plan's
-- conservative fallback; `/tc probe` reports which the client offers).
--
-- A HOVER NEVER LOADS ForeverDB (the plan's Global Constraints): sources are read through
-- NS.Classify, which reads ForeverDB only once the Recipe tree or the reagent badges loaded it; until
-- then the block says where to look. In combat it writes only the cheap lines (the recipe table's
-- Crafted and used-in): no source, vendor or spot read. A forbidden tooltip is never written and
-- a secret item id never read (TooltipBlock's Writable and ItemID). An item that is no mat and no
-- reagent of any recipe gets no block. The recipe index (LibKa0s-Recipes builds it lazily on the
-- first lookup) is warmed in LibKa0s-Stepper-1.0's idle slot (WhenIdle: a few seconds after the
-- loading screen, out of combat, never in a load's frame, once a session; performance-§13/§14,
-- PL-R-TradeCraft STEP + IDLE), never in the login frame or the one after it. The idle job starts the
-- library's STEPPED build (Recipes 3's StartIndexing, LibKa0s#158: a step a frame within the 5 ms step
-- budget, paused in combat, held by the addon's lifecycle latch) and builds nothing in its own frame;
-- the stand-down cancels a build under way and the next stand-up's warm goes on from where it was.
-- Until the index is ready (ours or another addon's build, IndexReady), a combat fill writes no used-in
-- or Crafted line rather than build it in combat, and a hover out of combat finishes it through its
-- first lookup (the library's sync fallback, from where the steps were).
--
-- THE MEMO: the client refills a hovered tooltip about five times a second (TooltipBlock's docs),
-- so the lines are kept per item, Shift, combat, ForeverDB-loaded, the Shift-detail and two line
-- settings and test mode (no line reads the bags since R3), and the whole memo is dropped on KNOWN_CHANGED, FDB_LOADED,
-- TEST_MODE_CHANGED, ZONE_CHANGED_NEW_AREA (the "Nearest" spot), the stand-down and past MEMO_MAX
-- items. In test mode a sample item (modules/TestMode.lua) shows the mockup's block instead, marked
-- as test data on its first line. One build ranks the vendors once (Classify:RankVendors) for the
-- badge, the "Nearest" spot and the Shift list alike. Each fill sits in the `tooltip` perf bucket
-- (the block's Guard brackets itself).
--
-- THE ITEM TOOLTIP OF OUR OWN SURFACES (v0.2.0's M7, owner ruling 8): a mats-bar slot and a reagent or
-- mat row of either tree show the game's own item tooltip (TT.ShowItem): GameTooltip owned and placed
-- through LibKa0s-Tooltip-1.0 (Own, then SetItemByID, then the surface's extra lines, Show, and the
-- body placement beside its window group), so other addons' lines (Auctionator's price) come with it.
-- TradeCraft's own block does NOT (the window redo's spec 6: the card already says all of it): a fill
-- inside ShowItem's own SetItemByID, or of a tooltip one of our elements owns, writes no block, so
-- the surface's extras (one need line, one hint line) follow the item's own lines. The extras wrap
-- unless a line opts out (the slot's hint line). The surface's extras are kept per owning element (a
-- weak-keyed table, set by ShowItem and dropped by HideItem; it is also what tells the post call the
-- tooltip is ours), and a refill the client runs on its own (a TOOLTIP_DATA_UPDATE refresh re-runs the
-- item fill and the post calls, never our AddLines) appends them again from the same post call, still
-- with no block, so they do not vanish under a still pointer. ShowItem's own fill appends them itself, after every post call.
-- An item the client has not cached reads "Loading item N" and is asked for once a session
-- (NS.TreeModel:Request, which also skips a load that failed); the surface refills on its arrival.
-- GameTooltip is not protected, so this works in combat; the block keeps its own combat rule.

NS.Tooltip = NS.Tooltip or {}
local TT = NS.Tooltip
local L = NS.L
local Compat = NS.Compat
local TB = LibStub and LibStub("LibKa0s-TooltipBlock-1.0", true)
local Tip = LibStub and LibStub("LibKa0s-Tooltip-1.0", true)
local block = TB and TB.NewBlock({ name = "TradeCraft.Item", owner = addonName, perf = NS.Perf,
                                   perfKey = "tooltip" })

local MAX_SOURCES = 12   -- the Shift list's lines before "+N more"
local MEMO_MAX = 64      -- memo entries kept before the memo starts over

local TOKEN = { gathered = "tc.badgeGathered", vendor = "tc.badgeVendor", crafted = "tc.badgeCrafted" }

local mode = "none"      -- how the hook is attached: "processor", "script" or "none"
local indexed = false    -- the recipe index is built (read out of combat, or the steps finished)
local indexer = nil      -- the stepped build under way (a LibKa0s-Stepper-1.0 stepper), or nil

-- Whether the recipe index answers without building: ours, or another addon's build (IndexReady).
local function ready()
    if indexed then return true end
    local R = NS.Recipes
    if type(R.IndexReady) == "function" and (R.IndexReady()) == true then indexed = true end
    return indexed
end

-- ── the lines (each { text, token[, kind[, role]] }) ────────────────────────────────────────

-- THE ROLES (LibKa0s#142, the owner's R16; TooltipBlock Roles 1): every line is written in one of the
-- library's line roles, never a token of its own. The badge and best-spot line and "Used in N" are
-- `row`s (a badge keeps its kind's color as a meaning color over the role), each source Shift lists
-- is a `subrow`, and where to look, the "+N more" overflow and test mode's mark are `note`s (a step
-- smaller, in the footer tone). `token` stays for the library-absent writer's record.
local function add(rows, text, token, kind, role)
    rows[#rows + 1] = { text = text, token = token or "gtip.body", kind = kind, role = role }
end

-- A gathered item's auction price as the badges word it, " · AH <coins>" (R8-TC1, NS.Prices.AHText),
-- appended to `text`; `text` alone while Auctionator has no scan of it.
local function withAH(text, itemID)
    local ah = NS.Prices.AHText(NS.Prices.Auction(itemID))
    return ah and L["%s · %s"]:format(text, ah) or text
end

-- The badge's words for `kind` ("Vendor · 60c · 2 sellers", "Gathered · Herb · AH 89c"); nil for an
-- unknown kind. `ranked` is RankVendors' answer, read once per build.
local function badgeText(kind, sub, itemID, ranked)
    if kind == "crafted" then return L["Crafted"] end
    if kind == "gathered" then return (NS.Prices.SourceText(kind, sub, itemID)) end
    if kind ~= "vendor" then return nil end
    local v = ranked[1] and ranked[1].src
    local text = v and type(v.price) == "number" and L["Vendor · %s"]:format(NS.Format.Coins(v.price)) or L["Vendor"]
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

-- The best source's words: the nearest vendor, the likeliest drop or node, or the maker; nil when
-- none is named.
local function bestText(kind, itemID, src, ranked)
    if kind == "vendor" then
        local v, zone = ranked[1] and ranked[1].src, ranked[1] and ranked[1].zone
        if not (v and v.name) then return nil end
        return zone and L["Nearest: %s, %s"]:format(v.name, zone) or L["Nearest: %s"]:format(v.name)
    elseif kind == "crafted" then
        local name = makerName(itemID)
        return name and L["Made by %s"]:format(name)
    end
    local s = topSource(src)
    local pct = s and NS.Format.Percent(s.chance)
    if not s then return nil end
    return pct and L["Best: %s (%s)"]:format(s.name, pct) or L["Best: %s"]:format(s.name)
end

-- Where a gathered item comes from, as the recipe card's Gathered section says it (its node kind,
-- skill and nearest zone, never the item's own name); nil when the card has no answer.
local function gatheredWhere(itemID)
    local RC = NS.RecipeCard
    return RC and type(RC.Gathered) == "function" and (RC.Gathered(itemID)) or nil
end

-- Line 1 out of the badge and the best spot: "Gathered · <where>" for a gathered item the card can
-- place, then " · AH <coins>" with an auction price (R8-TC1), else the badge, then " · " and the best
-- spot when there is one.
local function firstLine(kind, sub, itemID, src, ranked)
    local where = kind == "gathered" and gatheredWhere(itemID)
    if where then return withAH(L["Gathered · %s"]:format(where), itemID) end
    local badge, best = badgeText(kind, sub, itemID, ranked), bestText(kind, itemID, src, ranked)
    if badge and best then return L["%s · %s"]:format(badge, best) end
    return badge or best
end

local function byChance(a, b) return (a.chance or 0) > (b.chance or 0) end

-- One source as a Shift line: a vendor with its price and zone, anything else with its chance.
local function sourceText(s, zone)
    local text = s.name or L["Unknown"]
    if s.kind == "vendor" then
        if type(s.price) == "number" then text = L["%s · %s"]:format(text, NS.Format.Coins(s.price)) end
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
    for i = 1, math.min(#list, MAX_SOURCES) do add(rows, "  " .. list[i], nil, nil, "subrow") end
    if #list > MAX_SOURCES then add(rows, L["+%d more"]:format(#list - MAX_SOURCES), "gtip.muted", nil, "note") end
end

local function badgeRow(rows, kind, text)
    if text then add(rows, text, TOKEN[kind], kind) end
end

-- Line 1 (and, with Shift, every source under it). In combat, or before ForeverDB is loaded, only
-- what the recipe table knows: Crafted, else (out of combat) where to look.
local function sourceRows(rows, itemID, opts)
    local crafted = (not opts.combat or ready()) and #NS.RecipeFacts:MakersOf(itemID) > 0
    local src = not opts.combat and NS.Classify:Sources(itemID)
    if not src then
        if crafted then
            badgeRow(rows, "crafted", L["Crafted"])
        elseif not opts.combat then
            add(rows, L["Sources: open the Recipe tree"], "gtip.muted", nil, "note")
        end
        return
    end
    local kind, sub = NS.Classify:Primary(itemID)
    local ranked = (kind == "vendor" or opts.shift) and NS.Classify:RankVendors(src) or {}
    if opts.shift then
        badgeRow(rows, kind, badgeText(kind, sub, itemID, ranked))
        return everySource(rows, src, ranked)
    end
    local text = firstLine(kind, sub, itemID, src, ranked)
    if TOKEN[kind] then badgeRow(rows, kind, text) elseif text then add(rows, text) end
end

-- Line 2: "Used in N of your recipes", the known ones; no line when none is known.
local function usedInRow(rows, users)
    local known = 0
    for _, spell in ipairs(users) do if NS.Known:IsKnown(spell) then known = known + 1 end end
    if known > 0 then add(rows, L["Used in %d of your recipes"]:format(known)) end
end

-- The two lines' own switches (D-6), both on by default.
local function showsSource() return NS.GetSetting("tooltip.source") ~= false end
local function showsUsedIn() return NS.GetSetting("tooltip.usedIn") ~= false end

-- The live lines: nil for an item that is no mat and no reagent, or with nothing to say.
local function liveLines(itemID, opts, source, usedIn)
    local cat = NS.Classify:MatCategory(itemID)
    -- in combat, the recipe index only once it is built (never a first build inside combat)
    local users = (not opts.combat or ready()) and NS.Recipes.ByReagent(itemID) or {}
    if not opts.combat then indexed = true end
    if not cat and #users == 0 then return nil end
    local rows = {}
    if source then sourceRows(rows, itemID, opts) end
    if usedIn then usedInRow(rows, users) end
    return #rows > 0 and rows or nil
end

--- The block's lines for `itemID`: { { text, token, kind } }, at most two (Shift adds every source
--- under line 1); nil for an item that is no mat and no reagent, or with nothing to say. `opts.shift`
--- lists every source; `opts.combat` keeps to the cheap lines. Reads ForeverDB only while it is
--- loaded, and never in combat.
--- @param itemID number
--- @param opts table|nil
--- @return table|nil
function TT.Lines(itemID, opts)
    if type(itemID) ~= "number" then return nil end
    local source, usedIn = showsSource(), showsUsedIn()
    if not (source or usedIn) then return nil end
    -- test mode: the mockup's sample block for a sample item (modules/TestMode.lua)
    local sample = NS.IsTestMode() and NS.TestMode.TooltipLines(itemID, source, usedIn)
    if sample then return sample end
    return liveLines(itemID, opts or {}, source, usedIn)
end

-- ── writing ─────────────────────────────────────────────────────────────────────────────────

local scratch = {}   -- reused AppendRoles rows

-- A line with no role of its own: a muted one is a note, anything else a row.
local function roleOf(line)
    if line.role then return line.role end
    return line.token == "gtip.muted" and "note" or "row"
end

local function toRows(lines)
    for i, line in ipairs(lines) do
        local row = scratch[i] or {}
        scratch[i] = row
        local r, g, b
        if line.kind then r, g, b = NS.SkinColor(line.token) end
        row.role, row.left, row.lt, row.lr, row.lg, row.lb = roleOf(line), line.text, nil, r, g, b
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
    return shift and showsSource() and NS.GetSetting("tooltip.shiftDetail") == true
end

local memo, memoCount = {}, 0   -- key -> the lines (false: no block for that item)

local function forget()
    memo, memoCount = {}, 0
end

local function bit(on) return on and 1 or 0 end

-- The memo's key: the item and every state its lines depend on.
local function memoKey(itemID, shift, combat)
    return table.concat({ itemID, bit(shift), bit(combat), bit(NS.ForeverDB.IsLoaded()),
        bit(NS.GetSetting("tooltip.shiftDetail") == true), bit(NS.IsTestMode()), bit(showsSource()),
        bit(showsUsedIn()) }, ":")
end

-- TT.Lines through the memo (see the header): one build per item and state, not one per refill.
local function memoLines(itemID, shift, combat)
    local key = memoKey(itemID, shift, combat)
    local hit = memo[key]
    if hit ~= nil then return hit or nil end
    local lines = TT.Lines(itemID, { shift = shift, combat = combat })
    if memoCount >= MEMO_MAX then forget() end
    memo[key], memoCount = lines or false, memoCount + 1
    return lines
end

-- The surfaces of ours whose item tooltip is up (ShowItem sets, HideItem drops; weak-keyed): our
-- element -> { itemID, extras }.
local extrasFor = setmetatable({}, { __mode = "k" })
local filling = false   -- inside ShowItem's own SetItemByID: ShowItem appends the extras itself

-- The element that owns `tip`, read under pcall and the secret guard; nil when unreadable.
local function ownerOf(tip)
    local getOwner = Compat.Field(tip, "GetOwner")
    if type(getOwner) ~= "function" then return nil end
    local ok, owner = pcall(getOwner, tip)
    if not ok or Compat.IsSecret(owner) then return nil end
    return owner
end

-- Whether `tip` is one of our own surfaces' item tooltips (ShowItem's own fill, or a tooltip one of
-- our elements owns): those get no block (the window redo's spec 6). Nothing of ours up: no owner read.
local function ours(tip)
    if filling then return true end
    if next(extrasFor) == nil then return false end
    local owner = ownerOf(tip)
    return owner ~= nil and extrasFor[owner] ~= nil
end

-- One tooltip fill for `itemID`: the lines once per fill (the block's mark), nothing in a forbidden
-- tooltip, nothing on our own surfaces.
local function write(tip, itemID)
    if not (wanted() and itemID and writable(tip)) or ours(tip) then return false end
    if block and block:Marked(tip, itemID) then return false end
    local lines = memoLines(itemID, shiftNow(), Compat.InCombatLockdown())
    if not lines then return false end
    if block then
        local rows, n = toRows(lines)
        block:AppendRoles(tip, rows, nil, n)
        block:Mark(tip, itemID)
    else
        plainWrite(tip, lines, itemID)
    end
    return true
end

-- ── the extras of our own surfaces (owner ruling 8) ────────────────────────────────────────

--- Whether TradeCraft's block is on `tip` for `itemID` in this fill (the block's mark; without
--- TooltipBlock, the fallback's record of its last write). Never on our own surfaces since the window
--- redo's R3 (diagnostics and the suites).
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

local function appendExtras(tip, entry)
    if type(entry.extras) ~= "function" then return end
    for _, line in ipairs(entry.extras() or {}) do addExtra(tip, line) end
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
    if entry and entry.itemID == itemID then appendExtras(tip, entry) end
end

local function onPostCall(tip, data)
    if not block then return end
    local id = TB.ItemID(data)
    block:Guard(write, tip, id)
    refillExtras(tip, id)
end

-- Without TooltipBlock the fill is bracketed here. The body is built once and reads its arguments
-- from these upvalues, set just before the call (saved and put back, so a nested fill is safe): no
-- closure per fill while capture is off (performance-§2).
local fillTip, fillID
local function fillBody() write(fillTip, fillID) end

local function bracketed(tip, id)
    local bracket = NS.PerfBracket
    if not bracket then return write(tip, id) end
    local pTip, pID = fillTip, fillID
    fillTip, fillID = tip, id
    bracket("tooltip", fillBody)
    fillTip, fillID = pTip, pID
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
    NS.DebugAtEnable("Tooltip", "hook: %s", mode)   -- the login attaches it, before logging can be on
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
--- through SetItemByID (or "Loading item N" while uncached, the item asked for) with no TradeCraft
--- block, then `extras()`'s lines, then shown beside `group` (the body placement). Answers whether it
--- showed: never on a forbidden tooltip.
--- @param el table
--- @param itemID number
--- @param extras function|nil
--- @param group any
--- @return boolean
function TT.ShowItem(el, itemID, extras, group)
    local tip = GameTooltip
    if el == nil or type(tip) ~= "table" or type(itemID) ~= "number" or Compat.Forbidden(tip) then return false end
    local entry = { itemID = itemID, extras = type(extras) == "function" and extras or nil }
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
    appendExtras(tip, entry)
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

-- Build the recipe index out of combat, so a first hover in combat finds it built: the idle slot's
-- job (WhenIdle never runs it in combat; the guard is the belt). A key is spent once its job ran, so
-- a job that ran while the addon was stood down (and built nothing) is queued again under a fresh
-- key at the next stand-up; `warmQueued` keeps one job queued at a time.
local IDLE_KEY = "Ka0s TradeCraft: recipe index"
local warmQueued, warmRound = false, 0
local function warm()
    warmQueued = false
    if ready() or indexer or NS.IsStoodDown() or Compat.InCombatLockdown() then return end
    local R = NS.Recipes
    indexer = type(R.StartIndexing) == "function" and R.StartIndexing({
        name = "TradeCraft recipes", lifecycle = NS.Lifecycle,
        onDone = function() indexer, indexed = nil, true end,
        debug = function(tag, msg) NS.Debug("Tooltip", "%s %s", tag, msg) end,
    }) or nil
    if indexer or ready() then return end
    R.Count()   -- no Stepper major: the one-call build, as before LibKa0s#158
    indexed = true
end

-- The stand-up's warm: queued for the idle slot unless built or already queued.
local function queueWarm(S)
    if indexed or warmQueued then return end
    local key = warmRound == 0 and IDLE_KEY or (IDLE_KEY .. " #" .. warmRound)
    warmRound = warmRound + 1
    warmQueued = S.WhenIdle(key, warm) == true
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
    local S = LibStub and LibStub("LibKa0s-Stepper-1.0", true)
    if S and type(S.WhenIdle) == "function" then
        queueWarm(S)   -- once built, a later stand-up queues nothing
    else
        NS.addon:ScheduleTimer(warm, 0)
    end
end
NS.STAND_DOWN = NS.STAND_DOWN or {}
NS.STAND_DOWN[#NS.STAND_DOWN + 1] = function()
    forget()
    extrasFor = setmetatable({}, { __mode = "k" })
    if block then block:ReleaseAll() end
    -- a stepped build under way stops here; the next stand-up's warm goes on from where it was
    if indexer then indexer:Cancel() end
    indexer = nil
end
