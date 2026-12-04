local _, NS = ...
-- modules/ReagentBadges.lua — NS.ReagentBadges, the source badge on each reagent of the Professions
-- window's recipe details, and the "Mats tree" and "+ Shopping list" buttons under them (the plan's
-- M4, the design's §6.3).
--
-- HOW IT HANGS ON. Attach() waits for Blizzard_Professions (EventUtil.ContinueOnAddOnLoaded), then
-- post-hooks CraftingPage.SchematicForm's Init (hooksecurefunc) and registers for its
-- AllocationsModified callback under NS.ReagentBadges as owner. Both run Refresh for the form's
-- recipe: Init repaints at once; AllocationsModified only re-anchors the buttons while the recipe is
-- the one painted (badges do not depend on allocations), and a changed recipe is repainted once on
-- the next frame however many callbacks arrived. Both hook bodies run under pcall and send an error
-- to the debug console, never into Blizzard's Init path. Both stay registered by choice: while the
-- addon is stood down they return at once (the Lifecycle latch). A failed hook is retried on the next
-- stand-up and the next data-source change. Nothing hooks CraftRecipe, CraftingPage:Init or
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
-- pcall-guarded, and a forbidden form or slot is left alone (client-quirks §4).
--
-- FOREVERDB. The first recipe the player selects (an explicit action, with the window open) loads
-- the base ForeverDB addon through NS.Classify:LoadSources(), once a session. In combat the load is
-- refused and deferred to PLAYER_REGEN_ENABLED, and meanwhile the badges fall back to the recipe
-- table and the item's category. A badge's tooltip (its detail line) never loads anything. When
-- ForeverDB widens later (NS.MSG.FDB_LOADED) the recipe on screen is repainted, and a skin switch
-- recolors the badges (NS.SkinPaint).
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
-- A gathered subtype's label, and the source kind its detail line reads.
local SUB_LABEL = {
    herb = L["Herb"], mining = L["Mining"], skinning = L["Skinning"], fishing = L["Fishing"],
    drop = L["Mob drop"], container = L["Container"],
}
local SUB_SOURCE = { herb = "object", mining = "object", skinning = "skinning", drop = "drop", container = "container" }
local SUB_LINE = {
    object = L["Gathered from %s"], skinning = L["Skinned from %s"], drop = L["Drops from %s (%s)"],
    container = L["Found in %s"],
}
local SLOT_FIELDS = { "Name", "Button", "GetReagentSlotSchematic" }

local deco = setmetatable({}, { __mode = "k" })   -- [Blizzard reagent slot] = our badge
local form                -- the hooked SchematicForm, once attached
local requested = false   -- Attach() handed its hook to EventUtil and it has not failed
local treeBtn, shopBtn
local current             -- the recipe the badges show
local loadTried = false   -- the first-use ForeverDB load ran this session
local loadPending = false -- it was refused in combat and waits for PLAYER_REGEN_ENABLED
local slotNoted = false   -- the probe has a slot's fields
local repaintQueued = false -- a coalesced AllocationsModified repaint waits for the next frame

-- ── brackets and reads ──────────────────────────────────────────────────────────────────────

local function running() return not NS.IsStoodDown() end

-- `frame:method()`, pcall-guarded: its first answer, or nil.
local function call(frame, method)
    local fn = field(frame, method)
    if type(fn) ~= "function" then return nil end
    local ok, v = pcall(fn, frame)
    return ok and v or nil
end

local function shown(frame) return call(frame, "IsShown") == true end

-- The form's active reagent slots. The pool walk is pcall-guarded: a pool that is gone, or that
-- changes under the walk, yields nothing rather than an error inside Blizzard's Init path.
local function activeSlots()
    local pool = field(form, "reagentSlotPool")
    if type(pool) ~= "table" or type(field(pool, "EnumerateActive")) ~= "function" then return {} end
    local out = {}
    local ok = pcall(function()
        for slot in pool:EnumerateActive() do out[#out + 1] = slot end
    end)
    if not ok then
        NS.Debug("Badges", "reagent slot pool unreadable: no badges")
        return {}
    end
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

-- Copper as "1g 2s 3c", each part only when it is not zero ("0c" for nothing).
local function money(copper)
    copper = math.floor(copper)
    local parts = {}
    local g, s, c = math.floor(copper / 10000), math.floor(copper / 100) % 100, copper % 100
    if g > 0 then parts[#parts + 1] = L["%dg"]:format(g) end
    if s > 0 then parts[#parts + 1] = L["%ds"]:format(s) end
    if c > 0 or #parts == 0 then parts[#parts + 1] = L["%dc"]:format(c) end
    return table.concat(parts, " ")
end

-- A 0..1 chance (LibKa0s-ForeverDB-1.0's scale) as a percent, "25%", "2.5%", or "<0.1%" for a rate
-- that rounds to nothing (the database's step is 0.01%); nil for an unknown rate (the library
-- answers nil where the database says 0).
local function percent(chance)
    if type(chance) ~= "number" or chance <= 0 then return nil end
    if chance * 100 < 0.05 then return "<0.1%" end
    local p = math.floor(chance * 1000 + 0.5) / 10
    if p == math.floor(p) then return ("%d%%"):format(p) end
    return ("%.1f%%"):format(p)
end

-- The squared distance from (px, py) to the nearest of `pts` ({ x, y } on 0..1); math.huge when the
-- position or every point is unknown.
local function nearest(pts, px, py)
    local best = math.huge
    if not px then return best end
    for _, p in ipairs(pts) do
        if type(p) == "table" and type(p.x) == "number" and type(p.y) == "number" then
            local dx, dy = p.x - px, p.y - py
            best = math.min(best, dx * dx + dy * dy)
        end
    end
    return best
end

-- A vendor's spots (ForeverDB's Spots, read only while it is loaded): its maps, lowest id first, and
-- its squared distance to the player on map `here` (nil when it has no spot there).
local function vendorPlace(id, here, px, py)
    local spots = NS.ForeverDB.Spots("npc", id)
    local maps, dist = {}, nil
    if type(spots) ~= "table" then return maps, nil end
    for map, pts in pairs(spots) do
        if type(map) == "number" then maps[#maps + 1] = map end
        if map == here and type(pts) == "table" then dist = nearest(pts, px, py) end
    end
    table.sort(maps)
    return maps, dist
end

-- Whether `v` beats `best`: one on the player's map first, then the nearer, then the cheaper.
local function better(v, best)
    if not best then return true end
    if (v.dist ~= nil) ~= (best.dist ~= nil) then return v.dist ~= nil end
    if v.dist and v.dist ~= best.dist then return v.dist < best.dist end
    return (v.price or math.huge) < (best.price or math.huge)
end

-- The best vendor among the sources: unlimited ones only (any if none is), the one nearest the
-- player on the player's map first (any on that map when the position is unknown), then the
-- cheapest. Answers the source and its zone name (nil when unplaced).
local function bestVendor(src)
    local here = Compat.PlayerMap()
    local px, py = Compat.PlayerMapPosition(here)
    local best, unlimited = nil, false
    for _, s in ipairs(src) do
        if s.kind == "vendor" and not s.limited then unlimited = true end
    end
    for _, s in ipairs(src) do
        if s.kind == "vendor" and (not unlimited or not s.limited) then
            local maps, dist = vendorPlace(s.id, here, px, py)
            local v = { src = s, price = s.price, maps = maps, dist = dist }
            if better(v, best) then best = v end
        end
    end
    if not best then return nil end
    local zone = best.dist and here or best.maps[1]
    return best.src, zone and Compat.MapName(zone)
end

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
    if not src then return L["Source needs ForeverDB"] end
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
    Tip.ShowLines(self, d.text:GetText(), { line or L["No source recorded"] }, "chrome", { skin = NS.Skin })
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

-- The badge's text for a kind ("Vendor" carries the best vendor's price when ForeverDB names one).
local function badgeText(kind, sub, itemID)
    if kind == "crafted" then return L["Crafted"] end
    if kind == "gathered" then return L["Gathered · %s"]:format(SUB_LABEL[sub] or L["Other"]) end
    local src = NS.Classify:Sources(itemID)
    local v = src and bestVendor(src)
    if v and type(v.price) == "number" then return L["Vendor · %s"]:format(money(v.price)) end
    return L["Vendor"]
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

local function paintSlot(slot, itemID)
    local kind, sub = NS.Classify:Primary(itemID)
    local token = TOKEN[kind]
    local d = deco[slot]
    if not token then
        if d then d.holder:Hide() end
        return
    end
    d = d or decorate(slot)
    d.item, d.kind, d.sub = itemID, kind, sub
    d.text:SetText(badgeText(kind, sub, itemID))
    color(d)
    d.holder:SetWidth((tonumber(d.text:GetStringWidth()) or 0) + 2 * B.PAD)
    d.holder:Show()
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
    local chevron = NS.Icon and NS.Icon("chevron-right")
    local label = L["Mats tree"] .. (chevron and (" |T%s:12:12|t"):format(chevron) or "")
    treeBtn = makeButton(label, B.TREE_W, function()
        if current and running() then NS.bus:SendMessage(NS.MSG.TREE_OPEN, current) end
    end)
    shopBtn = makeButton(L["+ Shopping list"], B.SHOP_W, function()
        if current and running() then NS.bus:SendMessage(NS.MSG.SHOP_ADD, current, 1) end
    end)
    shopBtn:SetPoint("LEFT", treeBtn, "RIGHT", B.BTN_SPACING, 0)
end

local function showButtons(on)
    if not treeBtn then return end
    treeBtn:SetShown(on)
    shopBtn:SetShown(on)
end

-- ── ForeverDB, on first use ─────────────────────────────────────────────────────────────────

-- The base ForeverDB load on the first recipe the player selects: once a session, never in combat
-- (deferred to PLAYER_REGEN_ENABLED instead).
local function ensureSources()
    if loadTried then return end
    if Compat.InCombatLockdown() then
        loadPending = true
        return
    end
    loadTried, loadPending = true, false
    local ok = NS.Classify:LoadSources()
    NS.Debug("Badges", "ForeverDB sources %s", ok and "loaded" or "unavailable")
end

-- ── the refresh ─────────────────────────────────────────────────────────────────────────────

local function paint(recipeID)
    current = recipeID
    hideAll()
    if not recipeID then
        showButtons(false)
        return
    end
    ensureSources()
    for _, slot in ipairs(activeSlots()) do
        local item = basicItem(slot)
        if item then paintSlot(slot, item) end
    end
    anchorButtons()
    showButtons(true)
end

--- Draw the badges for `recipeID` on the form's active reagent slots, and the buttons under them,
--- in one `badges` bracket. A no-op until attached and while stood down.
--- @param recipeID number|nil nil clears them
function RB:Refresh(recipeID)
    if not form or not running() then return end
    bracket("badges", function() paint(recipeID) end)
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
    if not ok then NS.Debug("Badges", "%s failed: %s", where, tostring(err)) end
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

-- The recipe on screen again, once ForeverDB widened (FDB_LOADED) or the fight ended.
local function repaintVisible()
    if not (running() and form and current) or call(form, "IsVisible") ~= true then return end
    guarded("repaint", function() RB:Refresh(current) end)
end

-- ── attaching ───────────────────────────────────────────────────────────────────────────────

--- Hang on the SchematicForm: the Init post-hook, the AllocationsModified callback and the two
--- buttons. Once; true when attached.
--- @return boolean
function RB:Hook()
    if form then return true end
    local f = Compat.SchematicForm()
    if not f or not Compat.PostHook(f, "Init", onInit) then
        NS.Debug("Badges", "schematic form not found: badges not attached")
        return false
    end
    form = f
    if not Compat.OnAllocationsModified(f, onAllocations, RB) then
        NS.Debug("Badges", "AllocationsModified unavailable: badges follow Init only")
    end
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

--- Whether the first-use ForeverDB load waits for the fight to end (diagnostics).
function RB.LoadPending() return loadPending end

--- The "Mats tree" and "+ Shopping list" buttons, nil until attached.
function RB.Buttons() return treeBtn, shopBtn end

--- A slot's badge (our side table's entry), nil for a slot never badged. Read-only.
function RB.Deco(slot) return deco[slot] end

-- ── wiring ──────────────────────────────────────────────────────────────────────────────────

NS.FEATURE_EVENTS = NS.FEATURE_EVENTS or {}
NS.FEATURE_EVENTS[#NS.FEATURE_EVENTS + 1] = { "PLAYER_REGEN_ENABLED", "OnBadgesRegen" }
NS.FEATURE_EVENTS[#NS.FEATURE_EVENTS + 1] = { "TRADE_SKILL_DATA_SOURCE_CHANGED", "OnBadgesSource" }

-- The fight ended: the deferred first-use load, if the recipe details are still on screen.
function NS.addon:OnBadgesRegen()
    if loadPending then repaintVisible() end
end

-- ForeverDB widened (ForeverDB_Full loaded by the Mats tree): prices and kinds read before it are
-- recomputed for the recipe on screen (ForeverDB's docs: a host refreshes what it read).
local target = NS.NewBusTarget()
if target then
    target:RegisterMessage(NS.MSG.FDB_LOADED, repaintVisible)
end

-- A profession switch: attach if a hook failed.
function NS.addon:OnBadgesSource()
    if running() then RB:Attach() end
end

-- The stand-down hides every badge and the buttons (the hooks stay and no-op); the stand-up
-- attaches if not yet and repaints the form's recipe.
NS.STAND_DOWN = NS.STAND_DOWN or {}
NS.STAND_DOWN[#NS.STAND_DOWN + 1] = function()
    hideAll()
    showButtons(false)
end
NS.STAND_UP = NS.STAND_UP or {}
NS.STAND_UP[#NS.STAND_UP + 1] = function()
    RB:Attach()
    if form and call(form, "IsVisible") == true then RB:Refresh(recipeOf()) end
end
