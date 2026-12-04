local _, NS = ...
-- modules/RecipeList.lua — NS.RecipeList, the mats pip on each recipe row of the Professions window
-- and the Have mats filter (the plan's M3, the design's §6.3).
--
-- HOW IT HANGS ON. Attach() waits for Blizzard_Professions (EventUtil.ContinueOnAddOnLoaded), then
-- registers one ScrollUtil.AddInitializedFrameCallback on CraftingPage.RecipeList.ScrollBox. The
-- ScrollBox calls it for each row it lays out, so a pip is evaluated only for a row on screen, and
-- NS.Craft's memo keeps a repeat free. The callback cannot be unregistered: while the addon is stood
-- down it returns at once (the Lifecycle latch). Nothing hooks CraftRecipe, CraftingPage:Init or
-- ShowUIPanel, and nothing is called that is protected.
--
-- NOTHING IS WRITTEN TO A BLIZZARD FRAME. Each decorated row's state lives in `deco`, a weak-keyed
-- side table: { holder, pip, bg, text, dim }, every one our own frame or region, parented to the row.
-- The pip sits LEFT of the row's Label, clear of the right edge where SkillUpForever draws its text;
-- the Have mats dim is our own texture from the row's left edge to the Label's right end, so the
-- right edge (SkillUpForever's numbers, Blizzard's skill-up mark) stays readable and the row's own
-- alpha is never set. A header row (no recipeInfo) and a linked or guild view are left alone.
--
-- THE HAVE MATS FILTER. A chip (our own Button) beside the list's Filter dropdown toggles it, for the
-- session (NS.State.listFilter). While on, a row with no pip is dimmed. "Hide" is not taken yet: it
-- needs a safe path into the list's data provider, unverified on WoW Forever, so `filterMode =
-- "hide"` dims too until `/tc probe` and the owner's smoke run lift it (the plan's conservative
-- defaults). The chip's count comes from a FULL PASS over the open profession's learned recipes,
-- which is too dear for one frame (about 15 ms a profession): it runs as a queue of AceTimer slices,
-- each at most C.RECIPE_LIST.SLICE_MS (about 2 ms), and a bag, known-recipe or data-source change
-- restarts it rather than stacking a second. The pass also warms NS.Craft's memo for scrolling.
--
-- Perf: a repaint is one `rows` bracket, a slice one `filter` bracket.

NS.RecipeList = NS.RecipeList or {}
local RL = NS.RecipeList
local L, C = NS.L, NS.Constants
local LIST, LAYERS = C.RECIPE_LIST, C.LAYERS
local Perf, PerfParent = NS.Perf, NS.PerfParent   -- load-time upvalues (performance-§2)

-- The pip's text and fill tokens by Craft state; "none" draws no pip.
local PIP = {
    full    = { fg = "tc.pipFull", bg = "tc.pipFullBg" },
    partial = { fg = "tc.pipPartial", bg = "tc.pipPartialBg" },
    sub     = { fg = "tc.pipSub", bg = "tc.pipSubBg" },
}

local deco = setmetatable({}, { __mode = "k" })   -- [Blizzard row] = our decoration
local requested = false   -- Attach() handed its callback to EventUtil
local box, list           -- the hooked ScrollBox and its RecipeList, once attached
local chip
local job, slice          -- the filter's running pass and its pending AceTimer handle
local count               -- the last finished pass's count, nil while none is current

-- ── brackets and reads ──────────────────────────────────────────────────────────────────────

-- `fn` inside one `key` perf bracket (the key put back on exit and on an error, performance-§3).
local function bracket(key, fn)
    local t0 = Perf.on and debugprofilestop()
    if not t0 then return fn() end
    local prev = PerfParent.key
    PerfParent.key = key
    local ok, err = pcall(fn)
    PerfParent.key = prev
    Perf.Note(key, debugprofilestop() - t0)
    if not ok then error(err, 0) end
end

local function running() return not NS.IsStoodDown() end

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
    if e.state == "partial" then return L["%d/%d"]:format(e.satisfied, e.total) end
    return L["+%d"]:format(e.extra)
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
local function decorate(row)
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
    local d = { holder = holder, dim = dim, pip = pip, bg = bg, text = text }
    deco[row] = d
    return d
end

local function showPip(d, e)
    local tokens = PIP[e.state]
    if not tokens or NS.GetSetting("list.pips") ~= true then
        d.pip:Hide()
        return
    end
    d.text:SetText(pipText(e))
    tintText(d.text, tokens.fg)
    tintFill(d.bg, tokens.bg)
    local w = tonumber(d.text:GetStringWidth()) or 0
    d.pip:SetWidth(math.max(LIST.PIP_MIN_W, w + 2 * LIST.PIP_PAD))
    d.pip:Show()
end

-- Paint one row: a header, a linked view or a stood-down addon leaves it bare.
local function paintRow(row, data)
    local id = running() and recipeOf(row, data)
    local d = deco[row]
    if not id or NS.Compat.TradeSkillForeign() then
        if d then d.holder:Hide() end
        return
    end
    d = d or decorate(row)
    local e = NS.Craft:Evaluate(id)
    showPip(d, e)
    tintFill(d.dim, "tc.dim")
    d.dim:SetShown(NS.State.listFilter == true and PIP[e.state] == nil)
    d.holder:Show()
end

-- The ScrollBox's initializer (frame, elementData). The latch: a no-op while stood down.
local function onRowInit(row, data)
    if not running() then return end
    paintRow(row, data)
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
local Tip = LibStub and LibStub("LibKa0s-Tooltip-1.0", true)

local function chipTooltip(self)
    if not (Tip and type(Tip.ShowLines) == "function") then return end
    Tip.ShowLines(self, L["Have mats"],
        { L["Dim the recipes you hold no mats for. Each row's pip shows how many you can craft."] },
        "chrome", { skin = NS.Skin })
end

local function chipTooltipHide(self)
    if Tip and type(Tip.HideFor) == "function" then Tip.HideFor(nil, self) end
end

local function buildChip()
    local anchor = list.FilterDropdown or list.FilterButton or list.SearchBox
    local b = CreateFrame("Button", nil, list)
    b:SetSize(LIST.CHIP_W, LIST.CHIP_H)
    if anchor then
        b:SetPoint("LEFT", anchor, "RIGHT", LIST.CHIP_GAP, 0)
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

local function cancelPass()
    if slice then NS.addon:CancelTimer(slice) end
    job, slice = nil, nil
end

local function passWanted()
    return running() and box ~= nil and NS.State.listFilter == true and not NS.Compat.TradeSkillForeign()
end

local step   -- forward: a slice schedules the next

local function finish(j)
    job, slice = nil, nil
    count = j.matched
    NS.Debug("List", "Have mats pass: %d of %d learned recipes have a pip", j.matched, j.learned)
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
    slice = NS.addon:ScheduleTimer(step, 0)
end

step = function()
    slice = nil
    if not passWanted() then
        job = nil
        return
    end
    if not job then job = { ids = NS.Compat.AllRecipeIDs(), i = 1, learned = 0, matched = 0 } end
    bracket("filter", runSlice)
end

-- Start the pass over (after PASS_DELAY, past the data core's debounces), dropping any running one.
local function restartPass()
    cancelPass()
    count = nil
    paintChip()
    if not passWanted() then return end
    slice = NS.addon:ScheduleTimer(step, LIST.PASS_DELAY)
end

-- ── attaching ───────────────────────────────────────────────────────────────────────────────

--- Hang on the open recipe list: the row initializer, the chip, the list's OnShow. Once; true when
--- attached. Called by Attach's EventUtil callback (and by Attach itself without EventUtil).
--- @return boolean
function RL:Hook()
    if box then return true end
    local l = NS.Compat.RecipeListFrame()
    local sb = l and l.ScrollBox
    if type(sb) ~= "table" or not NS.Compat.AddRowInitializer(sb, onRowInit, RL) then
        NS.Debug("List", "recipe list not found: pips not attached")
        return false
    end
    box, list = sb, l
    buildChip()
    if type(l.HookScript) == "function" then l:HookScript("OnShow", function() restartPass() end) end
    NS.Debug("List", "recipe list attached")
    return true
end

--- Attach to the Professions window once Blizzard_Professions has loaded (at once if it already
--- has). Idempotent; run by every stand-up.
function RL:Attach()
    if box or requested then return end
    requested = NS.Compat.ContinueOnAddOnLoaded("Blizzard_Professions", function() RL:Hook() end)
    if not requested then RL:Hook() end
end

--- Whether the row initializer is registered (diagnostics).
--- @return boolean
function RL:IsAttached()
    return box ~= nil
end

-- ── the surface ─────────────────────────────────────────────────────────────────────────────

--- Repaint every row on screen (ScrollBox:ForEachFrame), in one `rows` bracket.
function RL:Repaint()
    if not box or not running() then return end
    bracket("rows", function() box:ForEachFrame(paintRow) end)
    paintChip()
end

--- Turn the Have mats filter on or off for the session. Refused (stays off) while stood down.
--- @param on boolean
--- @return boolean the filter's state after the call
function RL:SetFilter(on)
    if not running() then return false end
    NS.State.listFilter = on == true
    NS.Debug("List", "Have mats filter %s", NS.State.listFilter and "on" or "off")
    RL:Repaint()
    if NS.State.listFilter then restartPass() else cancelPass() count = nil paintChip() end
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

-- ── wiring ──────────────────────────────────────────────────────────────────────────────────

local target = NS.NewBusTarget()
if target then
    local function changed()
        RL:Repaint()
        if NS.State.listFilter then restartPass() end
    end
    target:RegisterMessage(NS.MSG.BAGS_CHANGED, changed)
    target:RegisterMessage(NS.MSG.KNOWN_CHANGED, changed)
end

-- A profession switch: the pass restarts on the new list (it starts after PASS_DELAY, by when the
-- data core's own refresh has read it).
NS.FEATURE_EVENTS = NS.FEATURE_EVENTS or {}
NS.FEATURE_EVENTS[#NS.FEATURE_EVENTS + 1] = { "TRADE_SKILL_DATA_SOURCE_CHANGED", "OnRecipeListSource" }

function NS.addon:OnRecipeListSource()
    if NS.State.listFilter then restartPass() end
end

-- The stand-down: the filter off, the pass dropped, every decoration and the chip hidden (the row
-- initializer stays registered and no-ops). The stand-up: attach if not yet, repaint, chip back.
NS.STAND_DOWN = NS.STAND_DOWN or {}
NS.STAND_DOWN[#NS.STAND_DOWN + 1] = function()
    NS.State.listFilter = false
    job, slice, count = nil, nil, nil
    for _, d in pairs(deco) do d.holder:Hide() end
    if chip then chip:Hide() end
end
NS.STAND_UP = NS.STAND_UP or {}
NS.STAND_UP[#NS.STAND_UP + 1] = function()
    RL:Attach()
    RL:Repaint()
end

