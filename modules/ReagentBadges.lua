local addonName, NS = ...
-- modules/ReagentBadges.lua — NS.ReagentBadges, the source badge on each reagent of the Professions
-- window's recipe details, and the "Recipe tree ›" and "Add to shopping list" buttons under them (the plan's
-- M4, the design's §6.3).
--
-- HOW IT HANGS ON. Attach() waits for Blizzard_Professions (EventUtil.ContinueOnAddOnLoaded), then
-- post-hooks CraftingPage.SchematicForm's Init (hooksecurefunc) and registers for its
-- AllocationsModified callback under NS.ReagentBadges as owner. Both run Refresh for the form's
-- recipe: Init repaints at once; AllocationsModified only re-anchors the buttons while the recipe is
-- the one painted (badges do not depend on allocations), and a changed recipe is repainted once on
-- the next frame however many callbacks arrived. Both hook bodies run under pcall and send an error
-- to the debug console, never into Blizzard's Init path. The stand-down unregisters the
-- AllocationsModified callback (Compat.OffAllocationsModified) and the stand-up registers it again
-- (slash-commands-§7); the Init post-hook has no undo (hooksecurefunc), so it stays and returns at once
-- while the addon is stood down (the Lifecycle latch). A failed hook is retried on the next stand-up
-- and the next data-source change. Nothing hooks CraftRecipe, CraftingPage:Init or
-- ShowUIPanel, and nothing protected is called. The AllocationsModified callback sits in the form's
-- own CallbackRegistry; whether WoW Forever's registry isolates callbacks (Retail's runs them through
-- secureexecuterange) is `/tc probe`'s secureexecuterange fact and smoke row BADGES-4.
--
-- BLIZZARD SOURCE (checked against Retail, wow-ui-source@7e99107; WoW Forever's own layout is smoke
-- rows BADGES-1 and BADGES-3):
--   Blizzard_ProfessionsTemplates/Blizzard_ProfessionsRecipeSchematicForm.lua:72-76  the
--     AllocationsModified callback event; :97 reagentSlotPool (a frame pool); :361 Init(recipeInfo);
--     :872-882 each slot acquired from the pool and Init with its reagentSlotSchematic; :1530
--     GetRecipeInfo; :1540 EnumerateActive over the pool.
--   Blizzard_ProfessionsTemplates/Blizzard_ProfessionsRecipeSchematicForm.xml:66  Reagents, :75
--     OptionalReagents (TOPLEFT on Reagents' BOTTOMLEFT, y -20).
--   Blizzard_ProfessionsTemplates/Blizzard_ProfessionsRecipeReagentSlotBase.xml  a slot is 180 x 50,
--     its `Name` FontString 108 x 36 at LEFT + 46, its `Button` (the icon) at LEFT;
--     Blizzard_ProfessionsRecipeReagentSlot.lua:402 GetReagentSlotSchematic.
--   Auctionator (Source_Mainline/CraftingInfo/Professions.lua:11, Mixins/Professions.lua:67-78)
--     parents AuctionatorCraftingInfoProfessionsFrame to the SchematicForm, under Reagents.
--
-- WHERE THINGS SIT. A badge is our own frame, parented to its slot, anchored at the bottom-left of
-- the slot's Name and dropped 6 px: it spans the slot's bottom 1..13 px, overlapping the bottom 6 px
-- of Name's 36 px box (a three-line name can touch it: smoke row BADGES-1). It stays inside the slot,
-- so it never reaches Auctionator's frame under the Reagents block or ItemTree's "View in ItemTree"
-- button on the window's header. The two buttons hang under the lowest block of the reagent area: Auctionator's
-- frame while it shows, else the optional reagents while they show, else the Reagents block. They
-- are re-anchored on every refresh and once more on the next frame, because Auctionator builds its
-- frame in its own Init hook, which may run after ours.
--
-- NOTHING IS WRITTEN TO A BLIZZARD FRAME. Each slot's badge lives in `deco`, a weak-keyed side table.
-- Only Basic slots (Enum.CraftingReagentType.Basic) carry one; an item no source places carries
-- none. The pool walk, every slot method and every field read off a Blizzard frame are
-- pcall-guarded, and a forbidden form or slot is left alone (client-quirks-§4).
--
-- FOREVERDB. A recipe shown while the base ForeverDB is unloaded ASKS for it
-- (NS.Classify:RequestSources; performance-§14): LibKa0s-ForeverDB-1.0's scheduler loads it on a
-- later frame, out of combat, never in the schematic's Init frame (in combat it waits for the
-- fight's end). Meanwhile the badges fall back to the recipe table and the item's category, and a
-- detail line reads "Loading sources…". A badge's tooltip (its detail line) never asks. When
-- ForeverDB widens (NS.MSG.FDB_LOADED, a frame after the load) the recipe on screen is repainted,
-- and a skin switch recolors the badges (NS.SkinPaint).
--
-- TEST MODE (the 2026-12-14 test-sim re-look's TS-2): every badge leads with `TEST · ` and a gathered
-- or vendor badge carries NS.TestMode.BadgePrice's invented coins in place of the live price; the
-- badges repaint as test mode starts and ends (TEST_MODE_CHANGED). The detail tooltip stays live.
--
-- SHOW SOURCE BADGES (`list.badges`, on; the 2026-12-30 settings review, D-5): off draws no badge, so no
-- badge tooltip and no ask for ForeverDB either; the two buttons stay. A change repaints at once.
--
-- Perf: a refresh is one `badges` bracket.

NS.ReagentBadges = NS.ReagentBadges or {}
local RB = NS.ReagentBadges
local L, C = NS.L, NS.Constants
local B, LAYERS = C.BADGES, C.LAYERS
local bracket = NS.PerfBracket   -- one `key` perf bracket (core/PerfSetup.lua)
local Compat = NS.Compat
local field = Compat.Field         -- a pcall-guarded field read off a Blizzard frame

-- A badge's color token by kind; "unknown" draws no badge.
local TOKEN = { gathered = "tc.badgeGathered", vendor = "tc.badgeVendor", crafted = "tc.badgeCrafted" }
-- The source kind a gathered subtype's detail line reads, and its wording.
local SUB_SOURCE = { herb = "object", mining = "object", skinning = "skinning", drop = "drop", container = "container" }
local SUB_LINE = {
    object = L["Gathered from %s"], skinning = L["Skinned from %s"], drop = L["Drops from %s (%s)"],
    container = L["Found in %s"],
}
local SLOT_FIELDS = { "Name", "Button", "GetReagentSlotSchematic" }

local deco = setmetatable({}, { __mode = "k" })   -- [Blizzard reagent slot] = our badge
local form                -- the hooked SchematicForm, once attached
local requested = false   -- Attach() handed its hook to EventUtil and it has not failed
local allocHooked = false -- the AllocationsModified callback is registered on `form`
local treeBtn, shopBtn
local current             -- the recipe the badges show
local slotNoted = false   -- the probe has a slot's fields
local repaintQueued = false -- a coalesced AllocationsModified repaint waits for the next frame

-- ── brackets and reads ──────────────────────────────────────────────────────────────────────

local function running() return not NS.IsStoodDown() end

local call, shown = Compat.Call, Compat.Shown   -- pcall-guarded method calls on a Blizzard frame
local percent = NS.Format.Percent
local function bestVendor(src) return NS.Classify:BestVendor(src) end

-- The form's active reagent slots. The pool walk is pcall-guarded: a pool that is gone, or that
-- changes under the walk, yields nothing rather than an error inside Blizzard's Init path. A repaint
-- repeats, so the failure is said once until a walk works again (debug-logging-§9).
local function activeSlots()
    local pool = field(form, "reagentSlotPool")
    if type(pool) ~= "table" or type(field(pool, "EnumerateActive")) ~= "function" then return {} end
    local out = {}
    local ok = pcall(function()
        for slot in pool:EnumerateActive() do out[#out + 1] = slot end
    end)
    if not ok then
        NS.DebugOnce("slotPool", "Badges", "reagent slot pool unreadable: no badges")
        return {}
    end
    NS.DebugForget("slotPool")
    return out
end

-- The probe's record of what a slot offers (once a session).
local function noteSlot(slot)
    if slotNoted then return end
    slotNoted = true
    local names = {}
    for _, k in ipairs(SLOT_FIELDS) do names[#names + 1] = ("%s=%s"):format(k, type(field(slot, k))) end
    NS.Probe.NoteSlot(names)
end

-- The item a Basic slot holds, or nil (another reagent type, or an unreadable or forbidden slot).
local function basicItem(slot)
    if type(slot) ~= "table" or Compat.Forbidden(slot) then return nil end
    noteSlot(slot)
    local s = call(slot, "GetReagentSlotSchematic")
    if type(s) ~= "table" then return nil end
    if Compat.PlainNumber(s.reagentType) ~= Compat.BasicReagentType() then return nil end
    local first = type(s.reagents) == "table" and s.reagents[1]
    return type(first) == "table" and Compat.PlainNumber(first.itemID) or nil
end

-- The recipe a hook call names: Init hands (form, recipeInfo); anything else reads the form.
local function recipeOf(a, b)
    local info = (a == form) and b or nil
    if type(info) ~= "table" then info = call(form, "GetRecipeInfo") end
    return type(info) == "table" and Compat.PlainNumber(info.recipeID) or nil
end

-- ── the detail line ─────────────────────────────────────────────────────────────────────────

-- The source of `kind` with the highest chance, or nil.
local function topSource(src, kind)
    local best
    for _, s in ipairs(src) do
        if s.kind == kind and s.name and (not best or (s.chance or 0) > (best.chance or 0)) then best = s end
    end
    return best
end

local function vendorLine(src)
    local v, zone = bestVendor(src)
    if not (v and v.name) then return nil end
    if zone then return L["Sold by %s (%s)"]:format(v.name, zone) end
    return L["Sold by %s"]:format(v.name)
end

local function gatheredLine(src, sub)
    if sub == "fishing" then return L["Caught by fishing"] end
    local kind = SUB_SOURCE[sub]
    local s = kind and topSource(src, kind)
    if not s then return nil end
    local pct = percent(s.chance)
    if kind == "drop" then
        if pct then return SUB_LINE.drop:format(s.name, pct) end
        return L["Drops from %s"]:format(s.name)
    end
    return SUB_LINE[kind]:format(s.name)
end

-- The first recipe that makes the item (LibKa0s-Recipes-1.0's ByMade order), by name.
local function craftedLine(itemID)
    for _, spell in ipairs(NS.RecipeFacts:MakersOf(itemID)) do
        local r = NS.Recipes.Get(spell)
        if type(r) == "table" and r.name then return L["Made by %s"]:format(r.name) end
    end
    return nil
end

-- The badge's detail line: the best source for its kind. Reads ForeverDB only while it is loaded
-- (Classify:Sources), so a hover never loads it.
local function detailLine(d)
    if d.kind == "crafted" then return craftedLine(d.item) end
    local src = NS.Classify:Sources(d.item)
    if not src then return NS.Classify:NoSourcesNote() end
    if d.kind == "vendor" then return vendorLine(src) end
    return gatheredLine(src, d.sub)
end

-- ── the badge ───────────────────────────────────────────────────────────────────────────────

local Tip = LibStub and LibStub("LibKa0s-Tooltip-1.0", true)

local function badgeTooltip(self)
    local d
    for _, v in pairs(deco) do if v.holder == self then d = v end end
    if not (d and Tip and type(Tip.ShowLines) == "function") then return end
    local line = detailLine(d)
    Tip.ShowLines(self, d.text:GetText(), { line or L["No source recorded"] }, "chrome", { skin = addonName })
end

local function badgeTooltipHide(self)
    if Tip and type(Tip.HideFor) == "function" then Tip.HideFor(nil, self) end
end

-- Our badge on a slot: a holder at the slot's level + OVERLAY, under the slot's Name, and its text.
local function decorate(slot)
    local holder = CreateFrame("Frame", nil, slot)
    holder:SetHeight(B.H)
    holder:SetFrameLevel((tonumber(call(slot, "GetFrameLevel")) or 0) + LAYERS.LEVEL.OVERLAY)
    local name = field(slot, "Name")
    if type(name) == "table" then
        holder:SetPoint("BOTTOMLEFT", name, "BOTTOMLEFT", 0, B.DROP)
    else
        holder:SetPoint("BOTTOMLEFT", slot, "BOTTOMLEFT", B.X, B.Y)
    end
    local text = holder:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    text:SetPoint("LEFT", holder, "LEFT", 0, 0)
    holder:EnableMouse(true)
    holder:SetScript("OnEnter", badgeTooltip)
    holder:SetScript("OnLeave", badgeTooltipHide)
    local d = { holder = holder, text = text }
    deco[slot] = d
    return d
end

-- The badge's live text for a kind, money in the client's coin icons (TC-5), worded once for every
-- surface by NS.Prices.SourceText (R8-TC1): "Vendor" carries the best vendor's price when ForeverDB
-- names one; "Gathered · <sub>" carries the item's auction value as "AH <coins>" when Auctionator has
-- scanned it (NS.Prices.Auction), and no placeholder when it has not.
local function liveText(kind, sub, itemID)
    return (NS.Prices.SourceText(kind, sub, itemID))
end

-- The badge's text in test mode (the 2026-12-14 test-sim re-look's TS-2): the real kind and subtype
-- with NS.TestMode's invented price (SourceText's sample), read from neither Auctionator nor
-- ForeverDB, so the priced states show without a scan.
local function sampleText(kind, sub)
    return (NS.Prices.SourceText(kind, sub, nil, { sample = true }))
end

-- The badge's text; in test mode the sample's, led by the mode word (preview-mode's marker for a
-- panel inside another frame: `TEST · Gathered · Mining · AH <coins>`).
local function badgeText(kind, sub, itemID)
    if not NS.IsTestMode() then return liveText(kind, sub, itemID) end
    return L["%s · %s"]:format(L["TEST"], sampleText(kind, sub))
end

-- The badge's text in its kind's skin token (again after every skin switch, through recolor).
local function color(d)
    local token = TOKEN[d.kind]
    local r, g, b, a
    if token then r, g, b, a = NS.SkinColor(token) end
    if r then d.text:SetTextColor(r, g, b, a) end
end

local function recolor()
    for _, d in pairs(deco) do color(d) end
end

-- Paint one slot's badge; answers whether it has one.
local function paintSlot(slot, itemID)
    local kind, sub = NS.Classify:Primary(itemID)
    local token = TOKEN[kind]
    local d = deco[slot]
    if not token then
        if d then d.holder:Hide() end
        return false
    end
    d = d or decorate(slot)
    d.item, d.kind, d.sub = itemID, kind, sub
    d.text:SetText(badgeText(kind, sub, itemID))
    color(d)
    d.holder:SetWidth((Compat.TextWidth(d.text, true) or 0) + 2 * B.PAD)
    d.holder:Show()
    return true
end

local function hideAll()
    for _, d in pairs(deco) do d.holder:Hide() end
end

-- ── the buttons ─────────────────────────────────────────────────────────────────────────────

-- The block the buttons hang under: Auctionator's frame while it shows, else the optional reagents
-- while they show, else the Reagents block (else the form itself).
local function anchorBlock()
    local au = Compat.AuctionatorCraftFrame()
    if au and shown(au) then return au end
    local optional, reagents = field(form, "OptionalReagents"), field(form, "Reagents")
    if shown(optional) then return optional end
    return type(reagents) == "table" and reagents or form
end

local function anchorButtons()
    if not treeBtn then return end
    treeBtn:ClearAllPoints()
    treeBtn:SetPoint("TOPLEFT", anchorBlock(), "BOTTOMLEFT", 0, -B.BTN_GAP)
end

local function makeButton(label, width, onClick)
    local b = CreateFrame("Button", nil, form)
    b:SetSize(width, B.BTN_H)
    b.Text = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    b.Text:SetPoint("CENTER", b, "CENTER", 0, 0)
    b.Text:SetText(label)
    b:SetFontString(b.Text)
    b:SetScript("OnClick", onClick)
    b:Hide()
    NS.SkinPaint(b, NS.Skin.Button)
    return b
end

local function buildButtons()
    treeBtn = makeButton(L["Recipe tree ›"], B.TREE_W, function()
        if current and running() then NS.bus:SendMessage(NS.MSG.TREE_TOGGLE, current) end
    end)
    shopBtn = makeButton(L["Add to shopping list"], B.SHOP_W, function()
        if current and running() then NS.bus:SendMessage(NS.MSG.SHOP_ADD, current, 1) end
    end)
    shopBtn:SetPoint("LEFT", treeBtn, "RIGHT", B.BTN_SPACING, 0)
end

local function showButtons(on)
    if not treeBtn then return end
    treeBtn:SetShown(on)
    shopBtn:SetShown(on)
end

-- ── ForeverDB, asked for on first use ───────────────────────────────────────────────────────

-- The base ForeverDB, asked for while a recipe is shown (a no-op once loaded or asked): the
-- scheduler loads it on a later frame, and FDB_LOADED repaints.
local function ensureSources()
    NS.Classify:RequestSources()
end

-- ── the refresh ─────────────────────────────────────────────────────────────────────────────

-- One line for a recipe's tags, written when it differs from the last: `missing` holds the items with
-- no source. Called only while logging is on.
local function notePaint(recipeID, reagents, tagged, missing)
    local tail = ""
    if #missing > 0 then
        local load = ""
        if NS.Classify:SourcesLoading() then
            load = " (ForeverDB loading)"
        elseif not NS.ForeverDB.IsLoaded() then
            load = " (ForeverDB not loaded)"
        end
        tail = "; no source for " .. NS.DebugList(missing) .. load
    end
    NS.DebugChanged("badges", "Badges", "recipe %s: %s reagents, %s tagged%s", recipeID, reagents, tagged, tail)
end

local function paintSlots(recipeID)
    local missing = NS.State.debug and {} or nil
    local n, tagged = 0, 0
    for _, slot in ipairs(activeSlots()) do
        local item = basicItem(slot)
        if item then
            n = n + 1
            if paintSlot(slot, item) then
                tagged = tagged + 1
            elseif missing then
                missing[#missing + 1] = item
            end
        end
    end
    if missing then notePaint(recipeID, n, tagged, missing) end
end

local function paint(recipeID)
    current = recipeID
    hideAll()
    if not recipeID then
        showButtons(false)
        return
    end
    if NS.GetSetting("list.badges") ~= false then
        ensureSources()
        paintSlots(recipeID)
    else
        NS.DebugChanged("badges", "Badges", "recipe %s: the source tags are turned off", recipeID)
    end
    anchorButtons()
    showButtons(true)
end

local paintID   -- the `badges` bracket's argument, set just before the call
local function paintBody() paint(paintID) end   -- built once: no closure per refresh (performance-§2)

--- Draw the badges for `recipeID` on the form's active reagent slots, and the buttons under them,
--- in one `badges` bracket. A no-op until attached and while stood down.
--- @param recipeID number|nil nil clears them
function RB:Refresh(recipeID)
    if not form or not running() then return end
    local prev = paintID
    paintID = recipeID
    bracket("badges", paintBody)
    paintID = prev
end

-- Auctionator builds its frame in its own Init hook, which may run after ours: once more next frame.
local function reanchorSoon()
    NS.addon:ScheduleTimer(function()
        if form and running() and current then anchorButtons() end
    end, 0)
end

-- `fn(...)` under pcall: an error goes to the debug console, never into Blizzard's Init path or the
-- form's TriggerEvent (and never stops a hook added after ours).
local function guarded(where, fn, ...)
    local ok, err = pcall(fn, ...)
    if not ok then NS.Debug("Badges", "%s failed: %s", where, err) end
end

-- The Init post-hook: (form, recipeInfo). The latch: a no-op while stood down.
local function onInit(a, b)
    if not running() then return end
    guarded("Init", function()
        repaintQueued = false
        RB:Refresh(recipeOf(a, b))
        reanchorSoon()
    end)
end

-- One repaint on the next frame for a burst of AllocationsModified callbacks.
local function queueRepaint()
    if repaintQueued then return end
    repaintQueued = true
    NS.addon:ScheduleTimer(function()
        if not repaintQueued then return end
        repaintQueued = false
        if form and running() then guarded("AllocationsModified", function() RB:Refresh(recipeOf()) end) end
    end, 0)
end

-- The AllocationsModified callback, (owner, ...) or (...). The badges depend on the recipe, not the
-- allocations: the recipe painted only re-anchors the buttons; another one repaints, coalesced.
local function onAllocations()
    if not running() then return end
    guarded("AllocationsModified", function()
        local id = recipeOf()
        if id ~= nil and id == current then
            anchorButtons()
        else
            queueRepaint()
        end
    end)
end

-- The recipe on screen again, once ForeverDB widened (FDB_LOADED) or test mode moved.
local function repaintVisible()
    if not (running() and form and current) or call(form, "IsVisible") ~= true then return end
    guarded("repaint", function() RB:Refresh(current) end)
end

--- The recipe's badges again after `list.badges` or the profile changed, on screen or not.
function RB.ApplySettings()
    if form and running() and current then guarded("settings", function() RB:Refresh(current) end) end
end

-- ── attaching ───────────────────────────────────────────────────────────────────────────────

-- Register the AllocationsModified callback on the form; a client that refuses it is traced.
local function hookAllocations()
    allocHooked = Compat.OnAllocationsModified(form, onAllocations, RB)
    if not allocHooked then
        NS.Debug("Badges", "AllocationsModified unavailable: badges follow Init only")
    end
end

--- Hang on the SchematicForm: the Init post-hook, the AllocationsModified callback and the two
--- buttons. Once; true when attached. A window first opened after a disable lands here stood down: the
--- callback is then left to the stand-up (slash-commands-§7).
--- @return boolean
function RB:Hook()
    if form then return true end
    local f = Compat.SchematicForm()
    if not f or not Compat.PostHook(f, "Init", onInit) then
        NS.Debug("Badges", "schematic form not found: badges not attached")
        return false
    end
    form = f
    if running() then hookAllocations() end
    buildButtons()
    NS.SkinPaint(RB, recolor)
    NS.Debug("Badges", "schematic form attached")
    return true
end

--- Attach once Blizzard_Professions has loaded (at once if it already has). Idempotent; run by every
--- stand-up and every data-source change. A hook that failed leaves `requested` false.
function RB:Attach()
    if form or requested then return end
    requested = true
    local queued = Compat.ContinueOnAddOnLoaded("Blizzard_Professions", function()
        if not RB:Hook() then requested = false end
    end)
    if not queued then
        requested = false
        RB:Hook()
    end
end

--- Whether the form is hooked (diagnostics).
--- @return boolean
function RB:IsAttached() return form ~= nil end

--- The recipe the badges show, nil for none (diagnostics).
function RB.Current() return current end

--- Whether a ForeverDB load is on its way (diagnostics).
function RB.LoadPending() return NS.Classify:SourcesLoading() end

--- The "Recipe tree ›" and "Add to shopping list" buttons, nil until attached.
function RB.Buttons() return treeBtn, shopBtn end

--- A slot's badge (our side table's entry), nil for a slot never badged. Read-only.
function RB.Deco(slot) return deco[slot] end

-- ── wiring ──────────────────────────────────────────────────────────────────────────────────

NS.FEATURE_EVENTS = NS.FEATURE_EVENTS or {}
NS.FEATURE_EVENTS[#NS.FEATURE_EVENTS + 1] = { "TRADE_SKILL_DATA_SOURCE_CHANGED", "OnBadgesSource" }

-- ForeverDB widened (the base or ForeverDB_Full loaded, a frame after the load): prices and kinds read before it are
-- recomputed for the recipe on screen (ForeverDB's docs: a host refreshes what it read).
local target = NS.NewBusTarget()
if target then
    target:RegisterMessage(NS.MSG.FDB_LOADED, repaintVisible)
    -- Test mode started or ended: the badges change to the sample's and back (TS-2).
    target:RegisterMessage(NS.MSG.TEST_MODE_CHANGED, repaintVisible)
end

-- A profession switch: attach if a hook failed.
function NS.addon:OnBadgesSource()
    if running() then RB:Attach() end
end

-- The stand-down hides every badge and the buttons and unregisters the AllocationsModified callback
-- (the Init post-hook has no undo: it stays and no-ops); the stand-up attaches if not yet, registers
-- the callback again and repaints the form's recipe. A registry that refuses the unregister keeps the
-- callback, gated, and is not registered twice.
NS.STAND_DOWN = NS.STAND_DOWN or {}
NS.STAND_DOWN[#NS.STAND_DOWN + 1] = function()
    hideAll()
    showButtons(false)
    if form and allocHooked and Compat.OffAllocationsModified(form, RB) then allocHooked = false end
end
NS.STAND_UP = NS.STAND_UP or {}
NS.STAND_UP[#NS.STAND_UP + 1] = function()
    RB:Attach()
    if form and not allocHooked then hookAllocations() end
    if form and call(form, "IsVisible") == true then RB:Refresh(recipeOf()) end
end
