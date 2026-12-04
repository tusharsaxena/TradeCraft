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
-- NS.Classify, which reads ForeverDB only once the Mats tree or the reagent badges loaded it; until
-- then the block says where to look. In combat it writes only the cheap lines (the recipe table's
-- Crafted, used-in, held): no source, vendor or spot read. A forbidden tooltip is never written and
-- a secret item id never read (TooltipBlock's Writable and ItemID). An item that is no mat and no
-- reagent of any recipe gets no block.

NS.Tooltip = NS.Tooltip or {}
local TT = NS.Tooltip
local L, C = NS.L, NS.Constants
local Compat = NS.Compat
local TB = LibStub and LibStub("LibKa0s-TooltipBlock-1.0", true)
local block = TB and TB.NewBlock({ name = "TradeCraft.Item", owner = addonName })

local MAX_SOURCES = 12   -- the Shift list's lines before "+N more"
local NAMES = 2          -- the recipe names under "Used in"

local TOKEN = { gathered = "tc.badgeGathered", vendor = "tc.badgeVendor", crafted = "tc.badgeCrafted" }

local mode = "none"      -- how the hook is attached: "processor", "script" or "none"

-- ── the lines (each { text, token[, kind] }) ─────────────────────────────────────────────────

local function add(rows, text, token, kind) rows[#rows + 1] = { text = text, token = token or "gtip.body", kind = kind } end

local function vendorCount(src)
    local n = 0
    for _, s in ipairs(src) do if s.kind == "vendor" then n = n + 1 end end
    return n
end

-- The badge's words for `kind` ("Vendor · 60c · 2 sellers"); nil for an unknown kind.
local function badgeText(kind, sub, src)
    if kind == "crafted" then return L["Crafted"] end
    if kind == "gathered" then return L["Gathered · %s"]:format(NS.Format.SubLabel(sub)) end
    if kind ~= "vendor" then return nil end
    local v = NS.Classify:BestVendor(src)
    local text = v and type(v.price) == "number" and L["Vendor · %s"]:format(NS.Format.Money(v.price)) or L["Vendor"]
    local n = vendorCount(src)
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
local function bestLine(rows, kind, itemID, src)
    if kind == "vendor" then
        local v, zone = NS.Classify:BestVendor(src)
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
local function everySource(rows, src)
    local list = {}
    for _, v in ipairs(NS.Classify:RankVendors(src)) do list[#list + 1] = sourceText(v.src, v.zone) end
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
    local crafted = #NS.RecipeFacts:MakersOf(itemID) > 0
    if opts.combat then
        if crafted then badgeRow(rows, "crafted", L["Crafted"]) end
        return
    end
    local src = NS.Classify:Sources(itemID)
    if not src then
        if crafted then badgeRow(rows, "crafted", L["Crafted"]) end
        add(rows, L["Sources: open the mats tree"], "gtip.muted")
        return
    end
    local kind, sub = NS.Classify:Primary(itemID)
    badgeRow(rows, kind, badgeText(kind, sub, src))
    if opts.shift then
        everySource(rows, src)
    else
        bestLine(rows, kind, itemID, src)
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
    opts = opts or {}
    local cat = NS.Classify:MatCategory(itemID)
    local users = NS.Recipes.ByReagent(itemID)
    if not cat and #users == 0 then return nil end
    local rows = {}
    add(rows, C.BRAND, "gtip.title")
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

local function writable(tip)
    if TB then return TB.Writable(tip) and not TB.IsComparison(tip) end
    return type(tip) == "table" and type(tip.AddLine) == "function" and not Compat.Forbidden(tip)
end

-- Without TooltipBlock (a library-absent load): plain AddLine, every line in the body color.
local function plainWrite(tip, lines)
    for _, line in ipairs(lines) do pcall(tip.AddLine, tip, line.text) end
end

local function wanted()
    return not NS.IsStoodDown() and NS.GetSetting("tooltip.enabled") == true
end

local function shiftNow()
    local _, shift = Compat.Modifiers()
    return shift and NS.GetSetting("tooltip.shiftDetail") == true
end

-- One tooltip fill for `itemID`: the lines once per fill (the block's mark), nothing in a forbidden
-- tooltip.
local function write(tip, itemID)
    if not (wanted() and itemID and writable(tip)) then return false end
    if block and block:Marked(tip, itemID) then return false end
    local lines = TT.Lines(itemID, { shift = shiftNow(), combat = Compat.InCombatLockdown() })
    if not lines then return false end
    if block then
        local rows, n = toRows(lines)
        block:AppendRows(tip, rows, nil, n)
        block:Mark(tip, itemID)
    else
        plainWrite(tip, lines)
    end
    return true
end

local function onPostCall(tip, data)
    if block then return block:Guard(write, tip, TB.ItemID(data)) end
end

-- The fallback: the item a tooltip shows, read from its own GetItem (pcall-guarded, secret-guarded).
local function onSetItem(tip)
    if not wanted() or type(tip) ~= "table" or Compat.Forbidden(tip) then return end
    local getItem = Compat.Field(tip, "GetItem")
    if type(getItem) ~= "function" then return end
    local ok, _, link = pcall(getItem, tip)
    local id = ok and Compat.ItemFromLink(link) or nil
    if block then block:Guard(write, tip, id) else write(tip, id) end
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

NS.STAND_UP = NS.STAND_UP or {}
NS.STAND_UP[#NS.STAND_UP + 1] = function() TT:Attach() end
NS.STAND_DOWN = NS.STAND_DOWN or {}
NS.STAND_DOWN[#NS.STAND_DOWN + 1] = function() if block then block:ReleaseAll() end end
