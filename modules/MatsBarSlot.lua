local _, NS = ...
-- modules/MatsBarSlot.lua — NS.MatsBarSlot, one mats-bar slot in ConsumableMaster's macro-bar look
-- (v0.2.0's M7, its spec 8), out of modules/MatsBar.lua: the slot button both layouts and the flyout
-- draw (the bar layout's category buttons too), its paint, its scripts, its tooltip, and the bar's
-- backdrop, which the bar and its flyout share.
--
-- THE LOOK comes from the skin's HUD tokens, as ConsumableMaster's macro bar does (copied as a look;
-- none of its secure flyout machinery comes across): a square icon with a black edge
-- (S.IconBorder(icon, { hud = true }): icon.border, black under Ka0s Default, recorded by the library
-- so a skin switch repaints it), the count at the bottom right and the label under the slot in the HUD
-- face (S.HudFont, at C.MATS_BAR.COUNT_SIZE and LABEL_SIZE scaled by the skin's HUD size) in hud.text
-- and hud.label. S.HudFont is not recorded, so the faces and colors are painted through NS.SkinPaint,
-- which repaints them after a skin switch. The backdrop is bar.bg with a one-pixel bar.border edge.
--
-- THE TOOLTIP (owner ruling 8): an item slot shows the game's item tooltip (NS.Tooltip.ShowItem),
-- beside the whole bar, or beside the bar and its open flyout for a flyout slot, with the lines the
-- TradeCraft block lacks after it (SL.TooltipExtras). A category button shows no tooltip: hovering it
-- opens its flyout, out of combat only. An uncached item refills its tooltip on GET_ITEM_INFO_RECEIVED
-- while its slot is still hovered, and a repaint of the bar refills the hovered slot's.
--
-- What a slot shows sits in a weak-keyed side table, never on the button. Nothing here is protected:
-- the slots are plain buttons, never a secure template.

NS.MatsBarSlot = NS.MatsBarSlot or {}
local SL = NS.MatsBarSlot
local L, C = NS.L, NS.Constants
local BAR = C.MATS_BAR
local Compat = NS.Compat

local WHITE = "Interface\\Buttons\\WHITE8X8"
local info = setmetatable({}, { __mode = "k" })   -- button -> { kind, itemID, n, cat }
local hovered                                      -- the item slot whose tooltip is up, nil when none

-- ── the look ────────────────────────────────────────────────────────────────────────────────

local function hudFont(fs, size, color)
    local S = NS.Skin
    S.HudFont(fs, { size = S.HudFontSize(size, true), flags = S.FROM_SKIN, shadowFromSkin = true })
    local r, g, b, a = color()
    if r then fs:SetTextColor(r, g, b, a) end
end

local function hudText() return NS.Skin.HudTextColor() end
local function hudLabel() return NS.Skin.HudLabelColor() end

-- The slot's two strings in the HUD face (re-run after a skin switch: NS.SkinPaint).
local function paintFonts(b)
    hudFont(b.count, BAR.COUNT_SIZE, hudText)
    hudFont(b.label, BAR.LABEL_SIZE, hudLabel)
end

--- A label in the slot label's look (the grid's row names).
--- @param fs table
function SL.LabelLook(fs)
    NS.SkinPaint(fs, function(s) hudFont(s, BAR.LABEL_SIZE, hudLabel) end)
end

local function paintBackdrop(f)
    local r, g, b, a = NS.Skin.Color("bar.bg")
    local er, eg, eb, ea = NS.Skin.Color("bar.border")
    if r == nil and er == nil then return f:SetBackdrop(nil) end   -- no skin: no backdrop of ours
    f:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
    if r then f:SetBackdropColor(r, g, b, a) end
    if er then f:SetBackdropBorderColor(er, eg, eb, ea) end
end

--- The bar's backdrop on `f` (the bar and its flyout): bar.bg with a bar.border edge, repainted after
--- a skin switch. `f` is a BackdropTemplate frame of ours.
--- @param f table
function SL.Backdrop(f)
    if type(f) == "table" and type(f.SetBackdrop) == "function" then NS.SkinPaint(f, paintBackdrop) end
end

-- ── the tooltip ─────────────────────────────────────────────────────────────────────────────

-- How many more of `itemID` the shopping list still needs, or nil.
local function shoppingNeed(itemID)
    for _, e in ipairs(NS.Shopping:List()) do
        if e.itemID == itemID and (tonumber(e.n) or 0) > 0 then return e.n end
    end
end

-- "Used in N recipes, K known", or "Used in no recipe"; nothing in combat before the recipe index is
-- built (the item tooltip's rule: no first build inside combat).
local function usedInLine(itemID)
    if Compat.InCombatLockdown() and not NS.Tooltip.Indexed() then return nil end
    local users = NS.Recipes.ByReagent(itemID)
    if #users == 0 then return L["Used in no recipe"] end
    local known = 0
    for _, spell in ipairs(users) do if NS.Known:IsKnown(spell) then known = known + 1 end end
    return (#users == 1 and L["Used in %d recipe, %d known"] or L["Used in %d recipes, %d known"]):format(#users, known)
end

local HINTS = { "Click: Mats tree", "Shift-click: link", "Alt-click: hide" }

--- The lines an item slot adds after the game's item tooltip (owner ruling 8): the shopping list's
--- unmet need, then, only while the TradeCraft block is not on it (`blockWrote` false), the recipes it
--- is used in and what is held, then the click hints last, in the hint token.
--- @param slot table { itemID, n }
--- @param blockWrote boolean
--- @return table lines
function SL.TooltipExtras(slot, blockWrote)
    local lines = {}
    local need = shoppingNeed(slot.itemID)
    if need then lines[#lines + 1] = L["Shopping list: need %d more"]:format(need) end
    if not blockWrote then
        lines[#lines + 1] = usedInLine(slot.itemID)
        lines[#lines + 1] = L["Held: %d"]:format(slot.n or 0)
    end
    for _, key in ipairs(HINTS) do lines[#lines + 1] = { left = L[key], token = "gtip.muted" } end
    return lines
end

-- What a slot's tooltip opens beside: the whole bar, or the bar and its open flyout (main first)
-- for a slot inside the flyout, so it covers no neighboring slot.
local function tipGroup(b)
    local frame = NS.MatsBar.Frame()
    local fly = NS.MatsBarBar.Flyout()
    if fly and fly:IsShown() and b:GetParent() == fly then return { frame, fly } end
    return frame
end

local function showTip(b)
    local i = info[b]
    if not (i and i.kind == "item") then return end
    hovered = b
    NS.Tooltip.ShowItem(b, i.itemID, function(wrote) return SL.TooltipExtras(i, wrote) end, tipGroup(b))
end

--- Refill the hovered slot's tooltip (after a repaint, or its item's data arrived), or drop it when
--- the slot left the screen or holds no item now.
function SL.Refill()
    local b = hovered
    if not b then return end
    local i = info[b]
    if b:IsShown() and i and i.kind == "item" then return showTip(b) end
    hovered = nil
    NS.Tooltip.HideItem(b)
end

-- ── the scripts ─────────────────────────────────────────────────────────────────────────────

local function onEnter(self)
    local i = info[self]
    if not i or NS.IsStoodDown() then return end
    if i.kind == "cat" then
        if NS.GetSetting("bar.flyout") ~= "click" and not Compat.InCombatLockdown() then
            NS.MatsBarBar.Open(self, i.cat)
        end
    else
        showTip(self)
    end
    NS.MatsBarBar.Hover(self, true)
end

local function onLeave(self)
    if hovered == self then hovered = nil end
    NS.Tooltip.HideItem(self)
    NS.MatsBarBar.Hover(self, false)
end

-- Left clicks only: the plan defines plain, Shift and Alt left clicks; any other button does nothing.
local function onClick(self, button)
    local i = info[self]
    if button ~= "LeftButton" or not i or NS.IsStoodDown() then return end
    local alt, shift = Compat.Modifiers()
    if i.kind == "cat" and not (alt or shift) and NS.GetSetting("bar.flyout") == "click" then
        return NS.MatsBarBar.Toggle(self, i.cat)
    end
    NS.MatsBar.ClickItem(i.itemID, alt, shift)
end

-- ── the slot ────────────────────────────────────────────────────────────────────────────────

--- A slot button on `parent`: the icon with its black edge, the count at its bottom right and a label
--- under it in the HUD face, and the three scripts. Plain, never a secure template.
--- @param parent table
--- @return table button
function SL.New(parent)
    local b = CreateFrame("Button", nil, parent)
    b:RegisterForClicks("LeftButtonUp")
    b.icon = b:CreateTexture(nil, "ARTWORK")
    b.icon:SetAllPoints(b)
    NS.Skin.IconBorder(b.icon, { hud = true })
    b.count = b:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
    b.count:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -2, 2)
    b.count:SetJustifyH("RIGHT")
    b.label = b:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    b.label:SetPoint("TOP", b, "BOTTOM", 0, -1)
    NS.SkinPaint(b, paintFonts)
    b:SetScript("OnEnter", onEnter)
    b:SetScript("OnLeave", onLeave)
    b:SetScript("OnClick", onClick)
    return b
end

--- Paint one slot: `itemID`'s icon, square at look.size, `n` when look.counts, no label (the bar
--- layout writes a category's), and what a click on it acts on (`slot`: kind "cat" or "item", itemID,
--- n, cat).
function SL.Paint(b, itemID, n, look, slot)
    b:SetSize(look.size, look.size)
    b.icon:SetTexture((NS.MatsBar.ItemLook(itemID)))
    b.count:SetText(look.counts and tostring(n) or "")
    b.label:SetText("")
    info[b] = slot
end

--- What a slot shows and acts on ({ kind, itemID, n, cat }), nil for a button never painted.
--- @return table|nil
function SL.Info(b) return info[b] end

-- ── wiring ──────────────────────────────────────────────────────────────────────────────────

-- An item's data arrived: refill the hovered slot's tooltip when it shows that item.
NS.FEATURE_EVENTS = NS.FEATURE_EVENTS or {}
NS.FEATURE_EVENTS[#NS.FEATURE_EVENTS + 1] = { "GET_ITEM_INFO_RECEIVED", "OnMatsBarSlotItemInfo" }

function NS.addon:OnMatsBarSlotItemInfo(_, itemID, success)
    local i = hovered and info[hovered]
    if success == false or not i or i.itemID ~= itemID or NS.IsStoodDown() then return end
    SL.Refill()
end

NS.STAND_DOWN = NS.STAND_DOWN or {}
NS.STAND_DOWN[#NS.STAND_DOWN + 1] = function() hovered = nil end
