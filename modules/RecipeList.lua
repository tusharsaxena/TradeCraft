local addonName, NS = ...
-- modules/RecipeList.lua — NS.RecipeList, the mats pip on each recipe row of the Professions window
-- and the Have mats filter (the plan's M3, the design's §6.3).
--
-- HOW IT HANGS ON. Attach() waits for Blizzard_Professions (EventUtil.ContinueOnAddOnLoaded), then
-- registers one ScrollUtil.AddInitializedFrameCallback on CraftingPage.RecipeList.ScrollBox. The
-- ScrollBox calls it for each row it lays out, so a pip is evaluated only for a row on screen, and
-- NS.Craft's memo keeps a repeat free. The callback is keyed to RL as its owner: the stand-down
-- removes it (Compat.RemoveRowInitializer, slash-commands-§7) and the stand-up registers it again on
-- the ScrollBox already found, so a stand-up never has to find the list again. A failed hook is
-- retried on the next stand-up and on the next data-source change. Nothing hooks CraftRecipe,
-- CraftingPage:Init or ShowUIPanel, and nothing is called that is protected.
--
-- BLIZZARD SOURCE (checked against Retail, wow-ui-source@7e99107; WoW Forever's own layout is smoke
-- rows ROWS-1 and ROWS-4):
--   Blizzard_SharedXML/Shared/Scroll/ScrollUtil.lua:21-30  AddInitializedFrameCallback; the live
--     wrapper calls back (owner, frame, elementData), an older one (frame, elementData): onRowInit
--     takes both.
--   Blizzard_ProfessionsTemplates/Blizzard_ProfessionsRecipeList.lua:23,41  node:GetData().recipeInfo
--   Blizzard_ProfessionsTemplates/Blizzard_ProfessionsRecipeList.xml:32  FilterDropdown, TOPRIGHT
--     (-8, -9) of the list; :53-59 SearchBox, its RIGHT on the dropdown's LEFT; :140 the row's
--     SkillUps button at the row's LEFT (its mouse off while the row is ours, TC-38); :178 Label, LEFT on SkillUps' RIGHT + 4; :184 Count.
--   Blizzard_Professions/Blizzard_ProfessionsCrafting.xml:135-148  RecipeList 274 wide, the
--     SchematicForm 2 px to its right (so nothing of ours may hang off the list's right edge).
--
-- NOTHING IS WRITTEN TO A BLIZZARD FRAME. Each decorated row's state lives in `deco`, a weak-keyed
-- side table: { holder, pip, bg, text, dim, profit, hint }, every one our own frame or region, parented to
-- the row. The one call on the client's row is the Label's color (round 5b, the owner: the whole name
-- in its difficulty color): a color call as a skin primitive makes (skinning-§7), the client's own
-- color read first and kept in the side table, and given back with no band, with the row bare and on
-- the stand-down. Our post-hooked OnLeave paints it again after the client's own. Round 5d adds the
-- alpha of the row's `Count` (the client's `[N]` after the name), 0 while our pip shows, kept and
-- given back the same way (showCount).
-- The pip sits LEFT of the row's Label, clear of the right edge another addon may draw on (the plan
-- named SkillUpForever; the owner's install shows EllesmereUI's profession restyle there); the Have
-- mats dim is our own texture from the row's left edge to the Label's right end, so the right edge
-- stays readable and the row's own alpha is never set. R9-TC3 (the owner's ruling B, step aside):
-- while EllesmereUI's restyle is on (NS.Compat.EllesmereProfessions, read on each repaint and so on
-- the list's show) it puts a 14 px recipe icon right of the client's SkillUps mark, moves the Label
-- onto that icon, and draws a difficulty dot and a chance column at the row's right
-- (EUI_BlizzardSkin_ProfessionTabs.lua:564-620); the row then draws no profit (the tooltip keeps it)
-- and the pip stands at the row's right, C.RECIPE_LIST.EUI_PIP_RIGHT in, left of that column, so it
-- covers neither the mark nor the icon. Without the restyle nothing changes. A header row (no recipeInfo) and a linked or guild view carry no pip. Round 5b
-- (the owner: "show the prefix for all recipe rows"): a recipe with reagents and none in the bags
-- shows `0/N`, a recipe not learned shows its pip too, and the Have mats dim and count still take only
-- a learned recipe in a counted state.
--
-- THE ROW'S TOOLTIP (round 4, the owner asked what the numbers mean, then: "show this tooltip when
-- hovering anywhere on the recipe name row", no commentary, the recipe's name as its header): under
-- the pointer a row with a pip shows the Ka0s line tooltip titled `<recipe> (<pip>)` (RL.PipTip),
-- then one line per reagent (RL.ReagentLines): a check (the client's ready-check mark) or a cross,
-- the reagent's name and, at the right, held/needed in the tree's Have colors (`tc.pipFull` held in
-- full, `tc.pipPartial` short), as the Recipe tree's Have column reads. It opens beside the
-- Professions window (the body placement). Nothing hooks the row (2026-12-13 TC-35, the owner: the
-- tooltip showed on some rows and not others): the client sets a reused row's scripts again on every
-- init (`/tc probe` counted 144 re-hooks in 14 list updates), so a hook on it does not last.
-- 2026-12-13 TC-37 (the owner: after TC-35 a click on a recipe row no longer selected it): TC-35's
-- `cover`, our frame over the whole row taking the pointer with its clicks turned off and the motion
-- passed on, held the mouse focus on WoW Forever, and the click went to no one. No frame of ours takes
-- the mouse over any part of the row now. The hover is found by a throttled poll instead: one OnUpdate
-- on `watcher`, our mouse-less frame on the list, armed only while the list shows and the addon stands
-- up (the list's OnShow and the stand-up arm it; the list's hide, the stand-down and a tick that finds
-- the list gone stop it, so a closed window costs nothing). Every C.RECIPE_LIST.HOVER_POLL seconds it
-- finds the decorated, shown row under the pointer (row:IsMouseOver(), and the mouse focus the row or
-- its child, NS.Compat.MouseFocusWithin, so a menu or window over the row keeps its own tooltip;
-- the TC-37 review): a new row gets the tooltip and
-- the old one its leave; while the pointer stays, the tooltip is shown again when GameTooltip's owner
-- is no longer the row (the client's own OnEnter, or its SkillUps mark, took it), and the row just left
-- has its name painted again on the next tick, after the client's own OnLeave reset its color. The
-- row's clicks, highlight and scripts are the client's alone. The tooltip shows on EVERY decorated
-- recipe row (round 5b, the owner: the name alone as its title with no pip), over the prefix too:
-- 2026-12-13 TC-38 (the owner: the X/Y prefix still showed the client's "High chance of gaining skill"
-- tooltip) turns the mouse off on the client's SkillUps button of every decorated row (skillUpsMouse:
-- a mouse flag, its own state kept in `d` and given back with the row bare and on the stand-down), so
-- the pointer falls through to the row: our tooltip there, and a click on the prefix selects. Under the reagents, the recipe card's
-- skill bar (NS.TreeCardBar) at C.RECIPE_LIST.TIP_BAR_SCALE in room TIP_BAR_LINES blank lines reserve: our frame, GameTooltip's
-- child, hidden on the row's leave and by a one-time HookScript post-hook on GameTooltip's OnHide.
-- It opens LEFT of the Professions window first (`place.prefer`, the owner's ruling: an accepted
-- deviation from standalone-windows' Tooltip placement), its group the window and, docked, the tree,
-- so the right-hand fallback stands past the tree.
--
-- THE HAVE MATS FILTER. A chip (our own Button) above the list's Filter dropdown toggles it, for the
-- session (NS.State.listFilter). While on, a row with no pip is dimmed. "Hide" is not taken yet: it
-- needs a safe path into the list's data provider, unverified on WoW Forever, so `filterMode =
-- "hide"` dims too until `/tc probe` and the owner's smoke run lift it (the plan's conservative
-- defaults). The chip's count comes from a FULL PASS over the open profession's learned recipes,
-- which is too dear for one frame (about 15 ms a profession): it runs as a queue of AceTimer slices,
-- each at most C.RECIPE_LIST.SLICE_MS (about 2 ms), only while the list is shown, and a bag,
-- known-recipe or data-source change restarts it rather than stacking a second. Each pass carries a
-- generation, so a timer left over from an older pass returns at once. The pass also warms
-- NS.Craft's memo for scrolling.
--
-- Perf: a repaint is one `rows` bracket, a slice one `filter` bracket.

NS.RecipeList = NS.RecipeList or {}
local RL = NS.RecipeList
local L, C = NS.L, NS.Constants
local LIST, LAYERS = C.RECIPE_LIST, C.LAYERS

-- The pip's text and fill tokens by Craft state; "none" draws no pip. Round 5: the text takes the
-- recipe's difficulty color instead whenever the skill and thresholds read (RL.PipToken).
local PIP = {
    full    = { fg = "tc.pipFull", bg = "tc.pipFullBg" },
    partial = { fg = "tc.pipPartial", bg = "tc.pipPartialBg" },
    sub     = { fg = "tc.pipSub", bg = "tc.pipSubBg" },
}
-- Round 5b (the owner: "show the prefix for all recipe rows"): a recipe with reagents and none in the
-- bags shows `0/N` too, in the partial colors. PIP alone still says what the Have mats filter counts.
local SHOWN = { full = PIP.full, partial = PIP.partial, sub = PIP.sub, none = PIP.partial }

-- Whether `e` draws a pip: a counted state, or "none" for a recipe with reagents.
local function pipStyle(e)
    if e.state == "none" then return (tonumber(e.total) or 0) > 0 and SHOWN.none or nil end
    return SHOWN[e.state]
end

local deco = setmetatable({}, { __mode = "k" })   -- [Blizzard row] = our decoration
local requested = false   -- Attach() handed its callback to EventUtil and it has not failed
local box, list           -- the hooked ScrollBox and its RecipeList, once attached
local rowInitHooked = false -- the row initializer is registered on `box`
local chip
local job, slice          -- the filter's running pass and its pending AceTimer handle
local gen = 0             -- the pass generation: a timer from an older one returns at once
local waits = 0           -- how often this pass has waited for the list to be ready
local count               -- the last finished pass's count, nil while none is current
local euiOn = false       -- EllesmereUI's restyle draws and TradeCraft steps aside (R9-TC3), read on each repaint
local bare = false        -- EllesmereUI styles the rows (the profile chose it, R9-TC4): TradeCraft paints none
-- The row parts with their own switch (the 2026-12-30 settings review, D-4), each needing the pips: read
-- once per repaint, never per row. Every write and every profile change repaints.
local profitOn, namesOn = true, true

local function readParts()
    local pips = NS.GetSetting("list.pips") == true
    profitOn = pips and NS.GetSetting("list.profit") ~= false
    namesOn = pips and NS.GetSetting("list.diffColors") ~= false
end

-- ── brackets and reads ──────────────────────────────────────────────────────────────────────

local bracket = NS.PerfBracket   -- one `key` perf bracket (core/PerfSetup.lua)

local function running() return not NS.IsStoodDown() end

-- Whether the hooked recipe list is on screen (IsVisible: shown, and every parent shown).
local function listShown()
    if type(list) ~= "table" or type(list.IsVisible) ~= "function" then return false end
    local ok, v = pcall(list.IsVisible, list)
    return ok and v == true
end

-- The recipe a row shows: its node's recipeInfo.recipeID, or nil for a header or an unreadable row.
local function recipeOf(row, data)
    if data == nil and type(row.GetElementData) == "function" then
        local ok, d = pcall(row.GetElementData, row)
        data = ok and d or nil
    end
    if type(data) ~= "table" then return nil end
    if type(data.GetData) == "function" then
        local ok, d = pcall(data.GetData, data)
        data = ok and d or nil
    end
    local info = type(data) == "table" and data.recipeInfo
    return type(info) == "table" and NS.Compat.PlainNumber(info.recipeID) or nil
end

-- The pip's text for an evaluation.
local function pipText(e)
    if e.state == "full" then return L["×%d"]:format(e.now) end
    if e.state == "partial" or e.state == "none" then return L["%d/%d"]:format(e.satisfied, e.total) end
    return L["+%d"]:format(e.extra)
end

-- The ready-check marks the client draws (a green check, a red cross), as inline textures.
local MARK_OK = "|TInterface\\RaidFrame\\ReadyCheck-Ready:14:14|t"
local MARK_SHORT = "|TInterface\\RaidFrame\\ReadyCheck-NotReady:14:14|t"

--- One tooltip line per reagent of `recipeID`: { left = "<mark> <name>", right = "have/need",
--- rightToken }, the check and `tc.pipFull` when the bags hold the count, else the cross and
--- `tc.pipPartial` (the tree's Have colors). None with no recipe facts.
--- @param recipeID number|nil
--- @return table
function RL.ReagentLines(recipeID)
    local facts = recipeID and NS.RecipeFacts:Get(recipeID)
    local out = {}
    for _, slot in ipairs(facts and facts.reagents or {}) do
        local have = NS.Counts:Have(slot.item)
        local ok = have >= slot.count
        local name = NS.Compat.ItemName(slot.item) or L["Loading item %d"]:format(slot.item)
        local mark = ok and MARK_OK or MARK_SHORT
        out[#out + 1] = { left = L["%s %s"]:format(mark, name), mark = mark, name = name, item = slot.item,
                          right = L["%d/%d"]:format(have, slot.count),
                          rightToken = ok and "tc.pipFull" or "tc.pipPartial" }
    end
    return out
end

--- What a recipe row's tooltip says for an evaluation of `recipeID` named `name`: its title,
--- `<name> (<pip>)` (the name alone for a recipe with no pip), and one line per reagent.
--- @return string, table
function RL.PipTip(e, recipeID, name)
    name = name or L["Unknown"]
    local title = (e and pipStyle(e)) and L["%s (%s)"]:format(name, pipText(e)) or name
    return title, RL.ReagentLines(recipeID)
end

local Tip = LibStub and LibStub("LibKa0s-Tooltip-1.0", true)

-- The recipe card's skill bar for `recipeID` at the player's skill (NS.RecipeCard.SkillBar), or nil
-- with no skill or no usable thresholds.
local function barModel(recipeID)
    local RC = NS.RecipeCard
    local th, skill = NS.Compat.RecipeSkillThresholds(recipeID), NS.Compat.ProfessionSkill(recipeID)
    if not (RC and type(skill) == "number") then return nil end
    return RC.SkillBar(th, skill)
end

--- The recipe's difficulty token at the player's skill (RC.BAND_TOKEN), or nil with no band.
--- @param recipeID number
--- @return string|nil
function RL.DiffToken(recipeID)
    local model = barModel(recipeID)
    if not model then return nil end
    return NS.RecipeCard.BAND_TOKEN[NS.RecipeCard.BandOf(model.skill, NS.Compat.RecipeSkillThresholds(recipeID))]
end

-- ── the tooltip's mini skill bar (round 5b) ──────────────────────────────────────────────────

local tipBar          -- the recipe card's bar (NS.TreeCardBar), GameTooltip's child, built on first need
local tipHooked = false

local function hideTipBar()
    if tipBar then tipBar:Hide() end
end

--- The row tooltip's skill bar, nil until a tooltip first wanted one.
--- @return table|nil
function RL.TipBar() return tipBar end

local widened = false  -- we set GameTooltip's minimum width for the shown row tooltip

-- GameTooltip's OnHide (one post-hook, made once): the bar goes, and the width we set is given back.
local function onTipHide(tip)
    hideTipBar()
    if widened and type(tip.SetMinimumWidth) == "function" then tip:SetMinimumWidth(0) end
    widened = false
end

local function hookTip(tip)
    if tipHooked or type(tip.HookScript) ~= "function" then return end
    tipHooked = true
    tip:HookScript("OnHide", onTipHide)
end

-- The tooltip's line `i`'s left FontString (GameTooltipTextLeft<i>), read only; nil when unnamed.
local function tipLine(tip, i)
    local name = type(tip.GetName) == "function" and tip:GetName() or nil
    return type(name) == "string" and _G[name .. "TextLeft" .. i] or nil
end

-- `frame:method()` when it answers a number (the mock's catch-all answers the frame itself), else nil.
local function num(frame, method)
    local f = frame and frame[method]
    if type(f) ~= "function" then return nil end
    return NS.Compat.PlainNumber(f(frame))   -- a tooltip's measures can be secret
end

-- Lay the bar on the tooltip's line `line`, the first of the TIP_BAR_LINES blank lines that reserve
-- its room (the card's own BAR_LINE_H block at TIP_BAR_SCALE), centered in that room so the gap above
-- it and below it match (round 5c, the owner: "a small gap above and below the skill bar"; the room
-- read from the line tops once laid out, TIP_BAR_GAP above it when they are not to be read), and as
-- wide as the tooltip less TIP_INSET a side, the text's own gutters ("span the width of the
-- tooltip"). A tooltip with unnamed lines takes it at its bottom instead.
local function showTipBar(tip, model, line)
    if not tipBar then
        tipBar = NS.TreeCardBar.Create(tip)
        tipBar:SetScale(LIST.TIP_BAR_SCALE)
    end
    local s = LIST.TIP_BAR_SCALE
    local drop = C.CARD.OUTER + C.CARD.TRI_H + 1
    local anchor = tipLine(tip, line)
    tipBar:ClearAllPoints()
    if anchor then
        local top, nextTop = num(anchor, "GetTop"), num(tipLine(tip, line + LIST.TIP_BAR_LINES), "GetTop")
        local gap = LIST.TIP_BAR_GAP
        if top and nextTop then gap = math.max(0, (top - nextTop - C.CARD.BAR_LINE_H * s) / 2) end
        tipBar:SetPoint("TOPLEFT", anchor, "TOPLEFT", 0, -(drop + gap / s))
        tipBar:SetWidth(((num(tip, "GetWidth") or RL.TipWidth()) - 2 * LIST.TIP_INSET) / s)
    else
        local pad = LIST.TIP_BAR_PAD / s
        local rise = pad + C.CARD.BAR_LINE_H - drop
        tipBar:SetPoint("TOPLEFT", tip, "BOTTOMLEFT", pad, rise)
        tipBar:SetPoint("TOPRIGHT", tip, "BOTTOMRIGHT", -pad, rise)
    end
    NS.TreeCardBar.Set(tipBar, model)
    tipBar.model = model
    tipBar:Show()
end

-- ── the tooltip's one width (round 5b) ───────────────────────────────────────────────────────

local measureFs   -- our own hidden FontString, measuring in a tooltip line's font

local UTF8_CHAR = "[%z\1-\127\194-\244][\128-\191]*"

-- A width function in `sample`'s font (a tooltip line's), else `fallback`'s font object.
local function measurer(sample, fallback)
    if not measureFs then
        local f = CreateFrame("Frame", nil, UIParent)
        f:Hide()
        measureFs = f:CreateFontString(nil, "OVERLAY", "GameTooltipText")
    end
    local font, size, flags
    if sample and type(sample.GetFont) == "function" then font, size, flags = sample:GetFont() end
    if font then
        measureFs:SetFont(font, size, flags)
    elseif fallback and type(measureFs.SetFontObject) == "function" and _G[fallback] then
        measureFs:SetFontObject(_G[fallback])
    end
    return function(s)
        measureFs:SetText(s)
        return NS.Compat.TextWidth(measureFs, true) or 0
    end
end

--- `text` .. `suffix` cut to `maxW` (by `measure`): the text shortened a character at a time, an
--- ellipsis after it and the suffix kept whole (the title's pip). Untouched when it fits.
--- @return string
function RL.Fit(text, suffix, maxW, measure)
    suffix = suffix or ""
    local full = text .. suffix
    if measure(full) <= maxW then return full end
    local chars = {}
    for ch in text:gmatch(UTF8_CHAR) do chars[#chars + 1] = ch end
    local lo, hi, best = 0, #chars, L["…"] .. suffix
    while lo <= hi do
        local mid = math.floor((lo + hi) / 2)
        local s = table.concat(chars, "", 1, mid):gsub("%s+$", "") .. L["…"] .. suffix
        if measure(s) <= maxW then best, lo = s, mid + 1 else hi = mid - 1 end
    end
    return best
end

--- The row tooltip's one width: TIP_SAMPLE in the tooltip's title font plus TIP_INSET a side, at
--- least TIP_MIN_W.
--- @return number
function RL.TipWidth()
    local tip = GameTooltip
    local w = measurer(tip and tipLine(tip, 1), "GameTooltipHeaderText")(LIST.TIP_SAMPLE)
    return math.max(LIST.TIP_MIN_W, math.ceil(w + 2 * LIST.TIP_INSET))
end

-- ── the bank and alt counts (TradeCraft #1, #3) ──────────────────────────────────────────────

--- The crafts of `recipeID` from everything owned and the marks for where the rest is, when that is
--- more than the bags make (sub-crafts included); else nil. NS.Holdings inactive: nil.
--- @param recipeID number
--- @return number|nil owned, string marks
function RL.Owned(recipeID)
    if not NS.Holdings:Active() then return nil end
    local e = NS.Craft:Evaluate(recipeID)
    local bags = (e.now >= 1) and e.now or (e.extra or 0)
    local owned = NS.Craft:Owned(recipeID)
    if owned <= bags then return nil end
    local items = {}
    local facts = NS.RecipeFacts:Get(recipeID)
    for _, slot in ipairs(facts and facts.reagents or {}) do items[#items + 1] = slot.item end
    return owned, NS.Holdings.Where(items)
end

-- A reagent line's prefix: what the bank and the alts hold of `itemID`, "" with nothing elsewhere.
local function elsewhereNote(itemID)
    local bank, alts = NS.Holdings:Elsewhere(itemID)
    local parts = {}
    if bank > 0 then parts[#parts + 1] = NS.Holdings.Mark("bank") .. " " .. bank end
    if alts > 0 then parts[#parts + 1] = NS.Holdings.Mark("alts") .. " " .. alts end
    if #parts == 0 then return "" end
    return NS.SkinEscape("tc.elsewhere", table.concat(parts, L[" · "]) .. L[" · "])
end

-- The profit lines under the bar: the auction house's when it prices the made item, the vendor's
-- always ("no price" without one), per craft (NS.RecipeCard.Profit), a loss in `sem.danger`.
local function profitLines(lines, recipeID)
    local p = NS.RecipeCard.Profit(recipeID)
    local function line(label, v)
        if v == nil then return { left = label, right = L["no price"], rightToken = "muted" } end
        return { left = label, right = NS.TreeCard.Coins(v), rightToken = v < 0 and "sem.danger" or nil }
    end
    if p.auction ~= nil then lines[#lines + 1] = line(L["Auction profit"], p.auction) end
    lines[#lines + 1] = line(L["Vendor profit"], p.sell)
end

-- The side-tab column on the Professions window's right edge as a frame the placer can read (round
-- 5d, the owner: the right-hand fallback overlapped the profession tabs there): ours, empty, drawing
-- nothing and taking no mouse, parented to UIParent (so the dock's own read of the window's children
-- never counts it), anchored on the window's right edge as wide as the tabs reach (RT.DockX, the
-- docked tree's read, less its gap); hidden with none.
local tabColumn
local function sideTabs(pf)
    local RT = NS.RecipeTree
    local reach = (RT and type(RT.DockX) == "function" and RT.DockX() or 0) - NS.Constants.RECIPE_TREE.GAP
    if reach <= 0 then
        if tabColumn then tabColumn:Hide() end
        return nil
    end
    if not tabColumn then
        tabColumn = CreateFrame("Frame", nil, UIParent)
        tabColumn:EnableMouse(false)
    end
    tabColumn:ClearAllPoints()
    tabColumn:SetPoint("TOPLEFT", pf, "TOPRIGHT", 0, 0)
    tabColumn:SetPoint("BOTTOMLEFT", pf, "BOTTOMRIGHT", 0, 0)
    tabColumn:SetWidth(reach)
    tabColumn:Show()
    return tabColumn
end

-- What a row's tooltip opens beside: the Professions window, and the Recipe tree with it while docked,
-- so the right-hand fallback stands past the tree; else the side-tab column. Read at placement.
local function tipGroup()
    local pf = NS.Compat.ProfessionsFrame()
    local RT = NS.RecipeTree
    if RT and RT.IsShown() and RT.Placement() == "docked" and RT.Frame() then
        return { main = pf, panels = { RT.Frame() } }
    end
    local col = pf and sideTabs(pf)
    if col then return { main = pf, panels = { col } } end
    return pf
end

-- The row and GameTooltip a hover may paint: a decorated recipe row, while standing up, the
-- tooltip not forbidden; else nil.
local function tipTarget(row)
    if NS.IsStoodDown() or not (Tip and type(Tip.ShowLines) == "function") then return nil end
    local d = deco[row]
    if not (d and d.holder:IsShown() and d.recipeID) then return nil end
    local tip = GameTooltip
    if not tip or (type(tip.IsForbidden) == "function" and tip:IsForbidden() == true) then return nil end
    return d, tip
end

-- The tooltip's title: the row's name, then its pip when one shows, fitted to `inner`.
local function tipTitle(row, d, tip, inner)
    local e = (d.pip:IsShown() or bare) and d.pip.eval or nil
    local name = (row.Label and row.Label:GetText()) or L["Unknown"]
    local suffix = (e and pipStyle(e)) and L["%s (%s)"]:format("", pipText(e)) or ""
    return RL.Fit(name, suffix, inner, measurer(tipLine(tip, 1), "GameTooltipHeaderText"))
end

-- One line per reagent onto `lines`: its mark and name fitted to what the right side (the bank and
-- alts prefix, then held/needed) leaves of `inner`.
local function reagentTipLines(lines, recipeID, inner, body)
    for _, ln in ipairs(RL.ReagentLines(recipeID)) do
        ln.right = elsewhereNote(ln.item) .. ln.right
        local room = inner - body(ln.right) - LIST.TIP_GAP - body(L["%s %s"]:format(ln.mark, ""))
        ln.left = L["%s %s"]:format(ln.mark, RL.Fit(ln.name, "", room, body))
        lines[#lines + 1] = ln
    end
end

-- The tooltip at its one width: laid out again and re-placed, where the client has the call.
local function widenTip(tip, width)
    if type(tip.SetMinimumWidth) ~= "function" then return end
    tip:SetMinimumWidth(width)
    widened = true
    tip:Show()                                         -- laid out again at the one width
    if type(Tip.Replace) == "function" then Tip.Replace(tip) end
end

-- The row's tooltip (see the header): any decorated recipe row, while standing up.
local function rowEnter(row)
    local d, tip = tipTarget(row)
    if not d then return end
    local width = RL.TipWidth()
    local inner = width - 2 * LIST.TIP_INSET
    local title = tipTitle(row, d, tip, inner)
    local lines = { " " }   -- a gap under the header (round 5c, the owner)
    reagentTipLines(lines, d.recipeID, inner, measurer(tipLine(tip, 2), "GameTooltipText"))
    local barLine = #lines + 2   -- the title, the gap and the reagents, then the bar's first blank line
    local model = barModel(d.recipeID)
    if model then
        for _ = 1, LIST.TIP_BAR_LINES do lines[#lines + 1] = " " end
    end
    profitLines(lines, d.recipeID)
    local owned, marks = RL.Owned(d.recipeID)
    if owned then
        lines[#lines + 1] = { left = L["With %s"]:format(marks), right = L["×%d"]:format(owned), rightToken = "tc.elsewhere" }
    end
    d.tipOn = true
    hookTip(tip)
    hideTipBar()
    Tip.ShowLines(row, title, lines, "body",
        { skin = addonName, group = tipGroup, place = { prefer = "left" } })
    widenTip(tip, width)
    if model then showTipBar(tip, model, barLine) end
end

-- The row's name in the recipe's difficulty color (round 5b, the owner: "make the entire recipe name
-- colored by difficulty"), a color call on the client's Label as a skin primitive's (skinning-§7: no
-- field written to the row). The client's own color is read before ours goes on and kept in `d`, the
-- side table, and given back with no band, with the row bare, and on the stand-down.
local function labelColor(label)
    if not (label and type(label.GetTextColor) == "function") then return nil end
    local r, g, b, a = label:GetTextColor()
    return r and { r, g, b, a or 1 } or nil
end

-- Two colors are the same within LIST.COLOR_EPS a channel: a client may hand GetTextColor back at its
-- own precision (8 bits a channel is 1/255 apart), and a tighter compare would take our own color,
-- read back, for one the client painted.
local function same(c1, c2)
    if not (c1 and c2) then return false end
    for i = 1, 3 do
        if math.abs((c1[i] or 0) - (c2[i] or 0)) > LIST.COLOR_EPS then return false end
    end
    return true
end

local paintName   -- defined with the row decoration

local function rowLeave(row)
    local d = deco[row]
    if not d then return end
    paintName(row, d)   -- the client's own OnLeave may have reset the name's color
    if not d.tipOn then return end
    d.tipOn = false
    hideTipBar()
    if Tip and type(Tip.HideFor) == "function" then Tip.HideFor(nil, row) end
end

-- ── the hover poll (TC-37, see the header) ──────────────────────────────────────────────────

local watcher           -- our mouse-less frame on the list, carrying the poll's OnUpdate
local hovered           -- the decorated row under the pointer as the last tick saw it, and its recipe
local hoveredID
local leftRow           -- the row the pointer just left: its name painted again on the next tick
local since = 0         -- seconds since the last tick
local sinceNames = 0    -- seconds since the last name recheck (recheckNames)

-- Whether the pointer is on `row`: shown with every parent, under the pointer (a rect read), and the
-- mouse focus the row or one of its children (TC-37 review: a rect read alone answers true under the
-- filter menu or a window laid over the list, and the poll would take GameTooltip from it every
-- tick). With no focus read (NS.Compat.MouseFocusWithin answers nil), the rect alone.
local function underPointer(row)
    if type(row.IsVisible) ~= "function" or type(row.IsMouseOver) ~= "function" then return false end
    if row:IsVisible() ~= true then return false end
    local ok, over = pcall(row.IsMouseOver, row)
    if not (ok and over == true) then return false end
    return NS.Compat.MouseFocusWithin(row) ~= false
end

-- The decorated recipe row under the pointer, or nil (a header, a bare row, or off the list).
local function hoveredRow()
    for row, d in pairs(deco) do
        if d.holder:IsShown() and d.recipeID and underPointer(row) then return row end
    end
    return nil
end

local function tipOwner()
    local tip = GameTooltip
    if not (tip and type(tip.GetOwner) == "function") then return nil end
    return tip:GetOwner()
end

-- Let go of the hovered row: its tooltip hidden and its name painted (the list hid, the stand-down).
local function dropHover()
    local prev = hovered
    hovered, hoveredID, leftRow = nil, nil, nil
    if prev then rowLeave(prev) end
end

-- One tick: the row under the pointer gets the tooltip, the one it left its leave; while it stays,
-- the tooltip is taken back from the client, and the row left last tick has its name painted again.
-- pollHover's first step: the row left last tick, if the pointer is not back on it, has its name
-- painted again (unless its tooltip is still up).
local function repaintLeft(row)
    local left = leftRow
    leftRow = nil
    if left and left ~= row then
        local d = deco[left]
        if d and not d.tipOn then paintName(left, d) end
    end
end

local function pollHover()
    local row = hoveredRow()
    repaintLeft(row)
    local d = row and deco[row]
    if row ~= hovered or (d and d.recipeID ~= hoveredID) then
        local prev = hovered
        hovered, hoveredID = row, d and d.recipeID
        if prev and prev ~= row then
            rowLeave(prev)
            leftRow = prev
        end
        if row then rowEnter(row) end
        return
    end
    if d and d.tipOn and tipOwner() ~= row then rowEnter(row) end
end

local function disarm()
    if watcher then watcher:SetScript("OnUpdate", nil) end
    dropHover()
end

-- 2026-12-14 TC-39 (the owner: Barbaric Harness, a green recipe, drew its name white until the pointer
-- crossed it, while its pip drew green): the client sets a shown row's name color again after our
-- init callback painted it, by a path that runs no init callback, and only a row's leave painted it
-- back. Every LIST.NAME_RECHECK seconds the poll reads the name color of each decorated, visible row
-- and paints it again where it is no longer ours. The hovered row is left to the client's own hover
-- color; its leave paints it (rowLeave, and the poll's next tick).
local function recheckNames()
    for row, d in pairs(deco) do
        if d.ours and row ~= hovered and d.holder:IsShown()
            and type(row.IsVisible) == "function" and row:IsVisible() == true
            and not same(labelColor(row.Label), d.ours) then
            paintName(row, d)
        end
    end
end

local function onWatch(_, elapsed)
    local dt = tonumber(elapsed) or 0
    since = since + dt
    sinceNames = sinceNames + dt
    if since < LIST.HOVER_POLL then return end
    since = 0
    if not (running() and listShown()) then return disarm() end
    pollHover()
    if sinceNames >= LIST.NAME_RECHECK then
        sinceNames = 0
        recheckNames()
    end
end

-- Start the poll: the list shows, or the addon stands up. A no-op while stood down or unattached.
local function arm()
    if not watcher or not running() then return end
    since = 0
    watcher:SetScript("OnUpdate", onWatch)
end

-- The watcher, once, on the hooked list: no mouse, so it never takes the pointer from a row. Its
-- OnHide (the list hid) stops the poll.
local function buildWatcher(l)
    watcher = CreateFrame("Frame", nil, l)
    if type(watcher.EnableMouse) == "function" then watcher:EnableMouse(false) end
    watcher:SetScript("OnHide", disarm)
end

local function tintText(fs, token)
    local r, g, b, a = NS.SkinColor(token)
    if r then fs:SetTextColor(r, g, b, a) end
end

local function tintFill(tex, token)
    local r, g, b, a = NS.SkinColor(token)
    if r then tex:SetColorTexture(r, g, b, a) end
end

-- ── the row decoration ──────────────────────────────────────────────────────────────────────

-- Our holder over the row, the dim (left edge to the Label's right end) and the pip left of the Label.
-- `sample` (the chooser's preview, R9-TC4) keeps the row out of `deco`: no poll, repaint or
-- stand-down ever reaches it.
local function decorate(row, sample)
    local label = row.Label
    local holder = CreateFrame("Frame", nil, row)
    holder:SetAllPoints(row)
    holder:SetFrameLevel((tonumber(row:GetFrameLevel()) or 0) + LAYERS.LEVEL.OVERLAY)
    local dim = holder:CreateTexture(nil, "OVERLAY")
    dim:SetPoint("TOPLEFT", row, "TOPLEFT", 0, 0)
    dim:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 0, 0)
    dim:SetPoint("RIGHT", label or row, "RIGHT", 0, 0)
    local pip = CreateFrame("Frame", nil, holder)
    pip:SetHeight(LIST.PIP_H)
    if label then
        pip:SetPoint("RIGHT", label, "LEFT", -LIST.PIP_GAP, 0)
    else
        pip:SetPoint("LEFT", row, "LEFT", LIST.PIP_GAP, 0)
    end
    local bg = pip:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(pip)
    local text = pip:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    text:SetPoint("CENTER", pip, "CENTER", 0, 0)
    -- The recipe's profit per craft at the row's right (round 5b, the owner): right-aligned.
    local profit = holder:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    profit:SetPoint("RIGHT", row, "RIGHT", -LIST.PROFIT_PAD, 0)
    profit:SetJustifyH("RIGHT")
    -- The crafts from everything owned, with where the rest is (TradeCraft #1, #3): right after the
    -- recipe's name, one space on (round 5d, the owner); showHint places it on each paint.
    local hint = holder:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    hint:SetJustifyH("LEFT")
    hint:Hide()
    local d = { holder = holder, dim = dim, pip = pip, bg = bg, text = text, profit = profit,
                hint = hint, label = label, pipEui = false }
    if not sample then deco[row] = d end
    return d
end

-- The client's `[N]` craftable count right of the name (the row's `Count`, Blizzard_ProfessionsRecipeList
-- .xml:184): hidden while our pip shows it already (round 5d, the owner: "delete this - our prefix
-- denotes this already"). An alpha call, as the name's color: the client's alpha kept in `d` and
-- given back with the row bare, pips off, and on the stand-down; the client's text is never touched.
local function showCount(row, d, show)
    local fs = rawget(row, "Count") or row.Count
    if type(fs) ~= "table" or type(fs.SetAlpha) ~= "function" then return end
    if not show then
        if not d.countHidden then d.countAlpha = tonumber(fs:GetAlpha()) or 1 end
        fs:SetAlpha(0)
        d.countHidden = true
    elseif d.countHidden then
        fs:SetAlpha(d.countAlpha or 1)
        d.countHidden, d.countAlpha = nil, nil
    end
end

-- The client's skill-up mark (the row's `SkillUps` button, Blizzard_ProfessionsRecipeList.xml:140, the
-- X/Y prefix at the row's left) takes no mouse while the row is ours (2026-12-13 TC-38, the owner: the
-- prefix showed the client's "High chance of gaining skill" tooltip, not the row's): the pointer falls
-- through to the row, so the poll shows our tooltip there and a click on the prefix selects the
-- recipe. The mark still draws. A mouse flag on an insecure client frame, no script and no field
-- (docs/taint.md): its own state is read once and kept in `d`, and given back with the row bare, on
-- RL.RestoreNames and on the stand-down. Applied again on every paint (each row init), as the client
-- may set it again on a reused row.
local function mouseState(f)
    if type(f.IsMouseMotionEnabled) == "function" and type(f.IsMouseClickEnabled) == "function" then
        return f:IsMouseMotionEnabled() ~= false, f:IsMouseClickEnabled() ~= false
    end
    if type(f.IsMouseEnabled) == "function" then
        local on = f:IsMouseEnabled() ~= false
        return on, on
    end
    return true, true
end

local function setMouse(f, motion, click)
    if type(f.SetMouseMotionEnabled) == "function" and type(f.SetMouseClickEnabled) == "function" then
        f:SetMouseMotionEnabled(motion)
        f:SetMouseClickEnabled(click)
        return true
    end
    if type(f.EnableMouse) == "function" then
        f:EnableMouse(motion or click)
        return true
    end
    return false
end

local function skillUpsMouse(row, d, on)
    local su = rawget(row, "SkillUps") or row.SkillUps
    if type(su) ~= "table" then return end
    if on then
        if d.suMouse then setMouse(su, d.suMouse[1], d.suMouse[2]) end
        d.suMouse = nil
        return
    end
    local kept = d.suMouse or { mouseState(su) }   -- the client's own, read before ours goes on
    if setMouse(su, false, false) then d.suMouse = kept end
end

local function restoreName(row, d)
    local label = row.Label
    if d.ours and d.host and label then
        local cur = labelColor(label)
        if same(cur, d.ours) then label:SetTextColor(d.host[1], d.host[2], d.host[3], d.host[4]) end
    end
    d.ours = nil
end

paintName = function(row, d)
    local label = row.Label
    showCount(row, d, not (running() and d.holder:IsShown() and d.pip:IsShown()))
    if not (label and type(label.SetTextColor) == "function") then return end
    -- R9-TC4: never with EllesmereUI styling the rows (its SetLabelFontColors hook paints the name).
    local token = namesOn and not bare and running() and d.holder:IsShown() and d.recipeID and RL.DiffToken(d.recipeID)
    if not token then return restoreName(row, d) end
    local cur = labelColor(label)
    if not same(cur, d.ours) then d.host = cur end   -- the client's color, not one we painted
    local r, g, b = NS.SkinColor(token)
    if not r then return restoreName(row, d) end
    label:SetTextColor(r, g, b, 1)
    d.ours = { r, g, b, 1 }
end

--- Give every decorated row's name its client color, and its count its alpha, back (the stand-down).
function RL.RestoreNames()
    for row, d in pairs(deco) do
        restoreName(row, d)
        showCount(row, d, true)
        skillUpsMouse(row, d, true)
    end
end

--- The pip's text token (round 5, the owner: color the number by difficulty): the recipe's band at the
--- player's skill (NS.RecipeCard.BandOf on Compat.RecipeSkillThresholds and Compat.ProfessionSkill,
--- RC.BAND_TOKEN, the card's skill-bar colors); the state's own color with no skill or no usable
--- thresholds. Its backing keeps the state's tint.
--- @param recipeID number
--- @param e table the row's eval ({ state, ... })
--- @return string|nil
function RL.PipToken(recipeID, e)
    local style = e and pipStyle(e)
    return RL.DiffToken(recipeID) or (style and style.fg)
end

-- The pip's one face and size (round 5d, the owner: `×8` and `1/3` drew at two sizes, the client's
-- font family picking its face per string; "the correct size is the x8 size"): GameFontHighlightSmall's
-- face, else the client's standard font, at LIST.PIP_FONT_SIZE, set on every paint so each state draws alike.
local function pinFont(fs)
    if type(fs.SetFont) ~= "function" then return end
    local obj = _G.GameFontHighlightSmall
    local face, _, flags
    if type(obj) == "table" and type(obj.GetFont) == "function" then face, _, flags = obj:GetFont() end
    if type(face) ~= "string" then face = _G.STANDARD_TEXT_FONT end
    if type(face) ~= "string" then return end
    fs:SetFont(face, LIST.PIP_FONT_SIZE, type(flags) == "string" and flags or "")
end

-- The pip's place (R9-TC3): left of the label as built, or, under EllesmereUI's restyle (its recipe
-- icon right of the client's SkillUps mark, the label moved onto that icon), at the row's right left
-- of its dot and chance column, so neither the mark nor the icon is covered. Re-anchored only on a
-- change.
local function placePip(d)
    if d.pipEui == euiOn or not d.label then return end
    d.pipEui = euiOn
    d.pip:ClearAllPoints()
    if euiOn then
        d.pip:SetPoint("RIGHT", d.holder, "RIGHT", -LIST.EUI_PIP_RIGHT, 0)   -- the holder is the row's size
    else
        d.pip:SetPoint("RIGHT", d.label, "LEFT", -LIST.PIP_GAP, 0)
    end
end

local function showPip(d, e)
    local tokens = pipStyle(e)
    -- R9-TC4: with EllesmereUI styling the rows the pip is not drawn, but the tooltip's title keeps it.
    d.pip.eval, d.pip.recipeID = (bare and tokens) and e or nil, d.recipeID
    if not tokens or bare or NS.GetSetting("list.pips") ~= true then
        d.pip:Hide()
        return
    end
    d.pip.eval = e
    pinFont(d.text)
    d.text:SetText(pipText(e))
    tintText(d.text, RL.PipToken(d.recipeID, e))
    tintFill(d.bg, tokens.bg)
    local w = NS.Compat.TextWidth(d.text, true) or 0
    d.pip:SetWidth(math.max(LIST.PIP_MIN_W, w + 2 * LIST.PIP_PAD))
    placePip(d)
    d.pip:Show()
end

-- The row's profit per craft (NS.RecipeCard.Profit's best: the auction house's, else the vendor's), a
-- loss in `sem.danger`; nothing without a sale price, with a reagent unpriced, or with `list.profit` or
-- the pips off.
local function showProfit(d)
    -- R9-TC3: under EllesmereUI's restyle its dot and chance column hold the row's right; the profit
    -- stays in the row's tooltip (and EllesmereUI's own Most profitable list).
    local p = profitOn and not (euiOn or bare) and NS.RecipeCard.Profit(d.recipeID) or nil
    if not (p and p.best) then
        d.profit:SetText("")   -- the hint anchors on it: no width while hidden
        d.profit:Hide()
        return
    end
    d.profit:SetText(NS.TreeCard.Coins(p.best))
    tintText(d.profit, p.best < 0 and "sem.danger" or "text.body")
    d.profit:Show()
end

-- The owned-crafts hint (RL.Owned): `<marks>×N` in tc.elsewhere, with pips on and a source.
local function showHint(d)
    local owned, marks
    if not bare and NS.GetSetting("list.pips") == true then owned, marks = RL.Owned(d.recipeID) end
    if not owned then
        d.hint:Hide()
        return
    end
    d.hint:SetText(marks .. L["×%d"]:format(owned))
    tintText(d.hint, "tc.elsewhere")
    -- One space past the name's text: its drawn width, capped at the label's own (a cut name).
    local label = d.label
    if label then
        local textW = NS.Compat.TextWidth(label, true) or 0
        local boxW = NS.Compat.PlainNumber(label:GetWidth()) or textW
        if boxW > 0 then textW = math.min(textW, boxW) end
        d.hint:ClearAllPoints()
        d.hint:SetPoint("LEFT", label, "LEFT", textW + LIST.HINT_GAP, 0)
    end
    d.hint:Show()
end

-- Whether a row can show anything at all: a pip, or the filter's dim.
local function rowsWanted()
    return NS.GetSetting("list.pips") == true or NS.State.listFilter == true
end

-- Paint one row: a header, a linked view, a stood-down addon, or pips off with the filter off leave
-- it bare (and unevaluated). A recipe the profession lists as not learned paints as "none", the
-- rule the filter's count uses, so the dim and the count agree.
local function paintRow(row, data)
    local id = running() and recipeOf(row, data)
    local d = deco[row]
    if not id or not rowsWanted() or NS.Compat.TradeSkillForeign() then
        if d then
            d.holder:Hide()
            restoreName(row, d)
            showCount(row, d, true)
            skillUpsMouse(row, d, true)
        end
        return
    end
    d = d or decorate(row)
    d.recipeID = id
    local e = NS.Craft:Evaluate(id)
    local craftable = NS.Compat.RecipeLearned(id) and PIP[e.state] ~= nil   -- what the filter counts
    showPip(d, e)
    showProfit(d)
    showHint(d)
    tintFill(d.dim, "tc.dim")
    d.dim:SetShown(NS.State.listFilter == true and not craftable)
    d.holder:Show()
    skillUpsMouse(row, d, false)
    paintName(row, d)
end

--- Paint a sample row as TradeCraft paints a recipe row (R9-TC4, the chooser's preview): `row` is a
--- Button with a `Label`, `s` = { eval (a Craft evaluation), token (the difficulty token), profit
--- (copper per craft, or nil) }. The same decoration, pip, profit and name paint as a real row, in
--- the skin's colors; the row stays out of the list's side table. Answers the decoration.
--- @return table
function RL.PaintSample(row, s)
    local d = rawget(row, "__tcSample") or decorate(row, true)
    rawset(row, "__tcSample", d)
    local tokens = pipStyle(s.eval) or SHOWN.partial
    pinFont(d.text)
    d.text:SetText(pipText(s.eval))
    tintText(d.text, s.token or tokens.fg)
    tintFill(d.bg, tokens.bg)
    d.pip:SetWidth(math.max(LIST.PIP_MIN_W, (NS.Compat.TextWidth(d.text, true) or 0) + 2 * LIST.PIP_PAD))
    d.pip:Show()
    if s.profit then
        d.profit:SetText(NS.TreeCard.Coins(s.profit))
        tintText(d.profit, s.profit < 0 and "sem.danger" or "text.body")
        d.profit:Show()
    else
        d.profit:Hide()
    end
    d.dim:Hide()
    d.hint:Hide()
    if d.label and s.token then tintText(d.label, s.token) end
    d.holder:Show()
    return d
end

-- The ScrollBox's initializer. The live ScrollUtil wrapper calls back (owner, frame, elementData),
-- an older one (frame, elementData); the owner is RL, so a leading RL is dropped. The latch: a
-- no-op while stood down.
local function onRowInit(a, b, c)
    if not running() then return end
    if a == RL then a, b = b, c end
    if type(a) ~= "table" then return end
    paintRow(a, b)
end

-- ── the Have mats chip ──────────────────────────────────────────────────────────────────────

local function chipLabel()
    if NS.State.listFilter and count then return L["Have mats (%d)"]:format(count) end
    return L["Have mats"]
end

-- The chip's label, its on/off color and whether it shows (every state change).
local function paintChip()
    if not chip then return end
    chip.Text:SetText(chipLabel())
    NS.Skin.StateButtonLabel(chip, NS.State.listFilter == true)
    chip:SetShown(running() and not NS.Compat.TradeSkillForeign())
end

-- The chip's box in the skin (once, and again after a skin switch), then its state.
local function skinChip(b)
    NS.Skin.Button(b)
    paintChip()
end

-- The chip's tooltip, attached above it (LibKa0s-Tooltip-1.0); none without the library.

local function chipTooltip(self)
    if not (Tip and type(Tip.ShowLines) == "function") then return end
    Tip.ShowLines(self, L["Have mats"],
        { L["Dim the recipes you hold no mats for. Each row's pip shows how many you can craft."] },
        "chrome", { skin = addonName })
end

local function chipTooltipHide(self)
    if Tip and type(Tip.HideFor) == "function" then Tip.HideFor(nil, self) end
end

-- The chip sits ABOVE the Filter dropdown, right edges aligned: the dropdown is 8 px in from the
-- list's right edge and the SchematicForm starts 2 px past it, and the search box runs up to the
-- dropdown's left (see the source notes at the top), so beside it there is no room on either side.
local function buildChip()
    local anchor = list.FilterDropdown or list.FilterButton
    local b = CreateFrame("Button", nil, list)
    b:SetSize(LIST.CHIP_W, LIST.CHIP_H)
    if anchor then
        b:SetPoint("BOTTOMRIGHT", anchor, "TOPRIGHT", 0, LIST.CHIP_RISE)
    else
        b:SetPoint("BOTTOMRIGHT", list, "TOPRIGHT", 0, LIST.CHIP_GAP)
    end
    b.Text = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    b.Text:SetPoint("CENTER", b, "CENTER", 0, 0)
    b:SetFontString(b.Text)
    b:SetScript("OnClick", function() RL:SetFilter(not NS.State.listFilter) end)
    b:SetScript("OnEnter", chipTooltip)
    b:SetScript("OnLeave", chipTooltipHide)
    chip = b
    NS.SkinPaint(b, skinChip)
end

-- ── the filter's full pass (time-sliced) ────────────────────────────────────────────────────

-- Drop the running pass: its pending timer canceled, and the generation bumped so a timer that
-- slipped through anyway returns at once.
local function cancelPass()
    gen = gen + 1
    if slice then NS.addon:CancelTimer(slice) end
    job, slice = nil, nil
end

local function passWanted()
    return running() and box ~= nil and NS.State.listFilter == true and listShown()
        and not NS.Compat.TradeSkillForeign()
end

local step   -- forward: a slice schedules the next

local function schedule(g, delay)
    slice = NS.addon:ScheduleTimer(step, delay, g)
end

local function finish(j)
    job, slice = nil, nil
    count = j.matched
    NS.DebugChanged("haveMats", "List", "Have mats pass: %d of %d learned recipes have a pip", j.matched, j.learned)
    paintChip()
end

-- One slice: evaluate learned recipes until the budget is spent, then hand the rest to the next frame.
local function runSlice()
    local j = job
    if not j then return end
    local t0 = debugprofilestop()
    while j.i <= #j.ids do
        local id = j.ids[j.i]
        j.i = j.i + 1
        if type(id) == "number" and NS.Compat.RecipeLearned(id) then
            j.learned = j.learned + 1
            if PIP[NS.Craft:Evaluate(id).state] then j.matched = j.matched + 1 end
        end
        if debugprofilestop() - t0 >= LIST.SLICE_MS then break end
    end
    if j.i > #j.ids then return finish(j) end
    schedule(j.gen, 0)
end

-- The pass's job, built once the list is ready to read. Not ready: try again after PASS_DELAY, up
-- to READY_TRIES times, the count left nil (the chip reads plain "Have mats") meanwhile.
local function startJob(g)
    if NS.Compat.TradeSkillReady() then
        job = { ids = NS.Compat.AllRecipeIDs(), i = 1, learned = 0, matched = 0, gen = g }
        return job
    end
    waits = waits + 1
    if waits <= LIST.READY_TRIES then
        schedule(g, LIST.PASS_DELAY)
    else
        NS.Debug("List", "Have mats: the list was never ready, no count")
    end
    return nil
end

step = function(g)
    if g ~= gen then return end
    slice = nil
    if not passWanted() then
        job = nil
        return
    end
    if not job and not startJob(g) then return end
    bracket("filter", runSlice)
end

-- Start the pass over (after PASS_DELAY, past the data core's debounces), dropping any running one.
local function restartPass()
    cancelPass()
    count, waits = nil, 0
    paintChip()
    if not passWanted() then return end
    schedule(gen, LIST.PASS_DELAY)
end

-- Stop the pass and forget its count (the filter turned off).
local function stopPass()
    cancelPass()
    count = nil
    paintChip()
end

-- ── the marks' trace (debug-logging-§9) ─────────────────────────────────────────────────────

-- Why the rows carry no mark, or nil while TradeCraft draws them.
local function plainWhy()
    if NS.Compat.TradeSkillForeign() then return "a linked or guild view" end
    if bare then return "EllesmereUI draws them" end
    if not rowsWanted() then return "the marks are turned off" end
    return nil
end

local tally   -- state -> rows on screen, noteRows' alone
local function countRow(row, data)
    local id = recipeOf(row, data)
    if not id then return end
    local state = NS.Craft:Evaluate(id).state
    tally[state], tally.rows = (tally[state] or 0) + 1, tally.rows + 1
end

-- One line for what the rows on screen show, written when it differs from the last. With logging off
-- it walks nothing.
local function noteRows()
    if not (NS.State.debug and box and running() and listShown()) then return end
    local why = plainWhy()
    if why then return NS.DebugChanged("rows", "List", "rows left plain: %s", why) end
    if not rowInitHooked then
        return NS.DebugChanged("rows", "List", "rows not counted: no row hook, marks at a repaint only")
    end
    tally = { rows = 0 }
    box:ForEachFrame(countRow)
    if tally.rows == 0 then return end
    NS.DebugChanged("rows", "List", "%s rows: %s full, %s with sub-crafts, %s partial, %s none (drawn by %s)", tally.rows,
        tally.full or 0, tally.sub or 0, tally.partial or 0, tally.none or 0,
        euiOn and "tradecraft beside EllesmereUI" or "tradecraft")
end

-- The client lays a list's rows after its show or its new data source, so the line waits for them.
local function noteRowsSoon()
    if NS.State.debug and running() then NS.addon:ScheduleTimer(noteRows, LIST.PASS_DELAY) end
end

-- ── attaching ───────────────────────────────────────────────────────────────────────────────

-- The list came on screen: rows that went stale while it was hidden, then the pass.
local function onListShow()
    RL:Repaint()
    restartPass()
    arm()
    noteRowsSoon()
    -- R9-TC4: the first open of the window on a profile that has not chosen asks who styles the rows.
    if running() and NS.ProfessionChoice then NS.ProfessionChoice.MaybeAsk() end
end

--- Hang on the open recipe list: the row initializer, the chip, the list's OnShow. Once; true when
--- attached. Called by Attach's EventUtil callback (and by Attach itself without EventUtil). That wait
--- cannot be canceled, so a window first opened after a disable lands here stood down: the frames are
--- attached and the row initializer is left to the stand-up (slash-commands-§7).
--- @return boolean
function RL:Hook()
    if box then return true end
    local l = NS.Compat.RecipeListFrame()
    local sb = l and l.ScrollBox
    local on = running()
    if type(sb) ~= "table" or (on and not NS.Compat.AddRowInitializer(sb, onRowInit, RL)) then
        NS.Debug("List", "recipe list not found: pips not attached")
        return false
    end
    box, list = sb, l
    readParts()
    rowInitHooked = on
    buildChip()
    buildWatcher(l)
    arm()
    if type(l.HookScript) == "function" then l:HookScript("OnShow", onListShow) end
    if listShown() and NS.ProfessionChoice then NS.ProfessionChoice.MaybeAsk() end   -- hooked while open
    NS.Debug("List", "recipe list attached")
    return true
end

--- Attach to the Professions window once Blizzard_Professions has loaded (at once if it already
--- has). Idempotent; run by every stand-up and every data-source change. A hook that failed (the
--- list not built yet) leaves `requested` false, so the next call tries again.
function RL:Attach()
    RL.HookMenu()
    if box or requested then return end
    requested = true
    local queued = NS.Compat.ContinueOnAddOnLoaded("Blizzard_Professions", function()
        if not RL:Hook() then requested = false end
    end)
    if not queued then
        requested = false
        RL:Hook()
    end
end

-- ── the row's right-click menu (R9-TC1) ─────────────────────────────────────────────────────

-- The recipe row's right-click is the game's own menu (TC-37: the row's clicks are the client's
-- alone). The game builds it with MenuUtil.CreateContextMenu(button, ...) and tags it
-- "MENU_PROFESSIONS_RECIPE_LIST_FAVORITE" (Gethe/wow-ui-source `forever` 28a0b34, WoW Forever
-- 1.60.1 (71427), Blizzard_ProfessionsTemplates/Blizzard_ProfessionsRecipeList.lua:62-65; the same
-- on Retail 12.1.7 ff5f9e7), so Menu.ModifyMenu adds our two entries below a divider, after its
-- Set Favorite: Add to shopping list and Add to tracker, one craft each (SHOP_ADD / TRACK_ADD, as
-- the Recipe tree's row menu sends). The game opens that menu only on a learned recipe in local
-- crafting mode (:63); an unlearned one, should a client open it, gets the two entries disabled,
-- the tree's rule. Nothing on a header, a linked or guild view, or while stood down; a pick after
-- the stand-down sends nothing. The callback cannot be taken back (ModifyMenu has no remove), so it
-- is registered once and gated. `opened` counts the menus it saw for `/tc probe` (forever-probes P15).
RL.MENU_TAG = "MENU_PROFESSIONS_RECIPE_LIST_FAVORITE"
local menuHooked = false
local menuMissing = false   -- its absence was traced: once, however often a stand-up or a switch asks again
local menuOpened = 0

--- The callback for RL.MENU_TAG: `owner` is the row the menu opened on, `root` its root description.
function RL.OnRowMenu(owner, root)
    menuOpened = menuOpened + 1
    if not running() or type(owner) ~= "table" or type(root) ~= "table" then return end
    if type(root.CreateButton) ~= "function" or NS.Compat.TradeSkillForeign() then return end
    local id = recipeOf(owner)
    if not id then return end
    local learned = NS.Compat.RecipeLearned(id) == true
    if type(root.CreateDivider) == "function" then root:CreateDivider() end
    for _, e in ipairs({ { L["Add to shopping list"], NS.MSG.SHOP_ADD }, { L["Add to tracker"], NS.MSG.TRACK_ADD } }) do
        local msg = e[2]
        local b = root:CreateButton(e[1], function()
            if learned and running() then NS.bus:SendMessage(msg, id, 1) end
        end)
        if not learned and type(b) == "table" and type(b.SetEnabled) == "function" then b:SetEnabled(false) end
    end
end

--- Register RL.OnRowMenu on the recipe row's menu, once. True once registered; false without
--- Menu.ModifyMenu (the row keeps the game's menu alone).
--- @return boolean
function RL.HookMenu()
    if menuHooked then return true end
    menuHooked = NS.Compat.ModifyMenu(RL.MENU_TAG, function(owner, root) RL.OnRowMenu(owner, root) end)
    if not menuHooked and not menuMissing then
        menuMissing = true
        NS.DebugAtEnable("List", "Menu.ModifyMenu missing: no TradeCraft entries on the recipe row's menu")
    end
    return menuHooked
end

--- `/tc probe`'s read: whether the menu is hooked, and how many recipe row menus it has seen.
--- @return boolean, number
function RL.MenuState() return menuHooked, menuOpened end

--- Whether the list was found and attached to (diagnostics); its row initializer is off while stood down.
--- @return boolean
function RL:IsAttached()
    return box ~= nil
end

-- ── the surface ─────────────────────────────────────────────────────────────────────────────

-- The `rows` bracket's body, built once: no closure per repaint while capture is off (performance-§2).
local function repaintRows() box:ForEachFrame(paintRow) end

--- Repaint the chip, and every row on screen (ScrollBox:ForEachFrame) in one `rows` bracket. The
--- rows are skipped while the list is hidden; its OnShow repaints them.
function RL:Repaint()
    if not box or not running() then return end
    local mode = NS.ProfessionChoice and NS.ProfessionChoice.RowMode() or "tradecraft"
    euiOn, bare = mode == "aside", mode == "bare"
    readParts()
    paintChip()
    if not listShown() then return end
    bracket("rows", repaintRows)
    noteRows()
end

--- Turn the Have mats filter on or off for the session. Refused while stood down, and turning it on
--- is refused on a linked or guild view.
--- @param on boolean
--- @return boolean the filter's state after the call (false when refused)
function RL:SetFilter(on)
    if not running() then return false end
    if on == true and NS.Compat.TradeSkillForeign() then
        NS.Debug("List", "Have mats refused: a linked or guild view")
        paintChip()
        return false
    end
    NS.State.listFilter = on == true
    NS.DebugForget("haveMats")   -- each turn-on says its count again
    NS.Debug("List", "Have mats filter %s", NS.State.listFilter and "on" or "off")
    RL:Repaint()
    if NS.State.listFilter then
        restartPass()
    else
        stopPass()
    end
    return NS.State.listFilter
end

--- Whether the Have mats filter is on.
--- @return boolean
function RL:IsFilterOn()
    return NS.State.listFilter == true
end

--- The last finished pass's count of learned recipes with a pip, nil while none is current.
--- @return integer|nil
function RL.Count() return count end

--- The Have mats chip, nil until attached.
function RL.Chip() return chip end

--- A row's decoration (our side table's entry), nil for a row never decorated. Read-only.
function RL.Deco(row) return deco[row] end

--- The hover poll's state (`/tc probe`, the suite): whether its OnUpdate is armed, and the recipe
--- of the row under the pointer as the last tick saw it (nil for none).
--- @return boolean, number|nil
function RL.HoverState()
    return watcher ~= nil and watcher:GetScript("OnUpdate") ~= nil, hoveredID
end

-- ── wiring ──────────────────────────────────────────────────────────────────────────────────

local target = NS.NewBusTarget()
if target then
    local function changed()
        RL:Repaint()
        if NS.State.listFilter then restartPass() end
    end
    target:RegisterMessage(NS.MSG.BAGS_CHANGED, changed)
    target:RegisterMessage(NS.MSG.KNOWN_CHANGED, changed)
    target:RegisterMessage(NS.MSG.HOLDINGS_CHANGED, changed)
end

-- A profession switch, or a switch to or from a linked or guild view: attach if a hook failed, the
-- chip shown or hidden for the new view, and the pass restarted on the new list (it starts after
-- PASS_DELAY, by when the data core's own refresh has read it).
NS.FEATURE_EVENTS = NS.FEATURE_EVENTS or {}
NS.FEATURE_EVENTS[#NS.FEATURE_EVENTS + 1] = { "TRADE_SKILL_DATA_SOURCE_CHANGED", "OnRecipeListSource" }

function NS.addon:OnRecipeListSource()
    if not running() then return end
    RL:Attach()
    paintChip()
    noteRowsSoon()
    if NS.State.listFilter then restartPass() end
end

-- The stand-down: the filter off, the pass canceled, every decoration and the chip hidden, the row
-- initializer unregistered (Compat.RemoveRowInitializer, slash-commands-§7; a registry that refuses
-- keeps it, gated), the hover poll stopped. The stand-up: attach if not yet, the initializer
-- registered again, repaint, chip back, the poll armed. The list's OnShow HookScript has no undo and
-- stays, its steps gated by running().
NS.STAND_DOWN = NS.STAND_DOWN or {}
NS.STAND_DOWN[#NS.STAND_DOWN + 1] = function()
    if box and rowInitHooked and NS.Compat.RemoveRowInitializer(box, RL) then rowInitHooked = false end
    NS.State.listFilter = false
    cancelPass()
    count = nil
    for row, d in pairs(deco) do
        d.holder:Hide()
        restoreName(row, d)
        showCount(row, d, true)
        skillUpsMouse(row, d, true)
    end
    disarm()
    hideTipBar()
    if chip then chip:Hide() end
end
NS.STAND_UP = NS.STAND_UP or {}
NS.STAND_UP[#NS.STAND_UP + 1] = function()
    RL:Attach()
    if box and not rowInitHooked then
        rowInitHooked = NS.Compat.AddRowInitializer(box, onRowInit, RL)
        if not rowInitHooked then
            NS.Debug("List", "row marks unavailable on new rows: the client took no row hook")
        end
    end
    RL:Repaint()
    arm()
end
