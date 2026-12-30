local addonName, NS = ...
-- modules/MatsBarHeader.lua — NS.MatsBarHeader, the mats bar's header (TradeCraft#7, MH-01,
-- docs/superpowers/specs/2026-12-30-matsbar-header-trainers-design.md, mockup A): a thin title bar
-- inside the bar, over both layouts, "Mats" at its left and a Character | Account switch at its right.
--
-- WHERE IT SITS. C.MATS_BAR.HEADER_H px at the top of the bar's frame, inside the bar's edge, whichever
-- way the bar grows; NS.MatsBar lays the slots and the hint line under it and sizes the frame for it
-- (MH.Height, MH.MinWidth). It is a child of the bar, so it takes the bar's scale, opacity and fade. The
-- strip takes no mouse: a drag that starts on it moves an unlocked bar, and only the two sides are
-- buttons. A flyout gets no header. bar.header off (Show header): height 0 and nothing drawn.
--
-- THE SWITCH writes bar.account, the setting behind Count the whole account, through the one write
-- seam, so the panel's checkbox follows it. The LIT side is what the bar does now, not what is stored:
-- Account only while bar.account is on and a data addon answers. With none, Account is disabled, its
-- tooltip says which addons it needs, and the stored setting stays as it is, so the account mode comes
-- back with the addon. Whether one is there, and can list the account, is NS.Holdings:CanEnumerate(),
-- never a walk of the account; only
-- a bar already counting the account asks NS.MatsBar.AccountActive, whose answer its model just used.
-- Test mode's sample needs no data addon, so there the switch follows bar.account alone.
--
-- THE FIT. The title goes first when the bar is narrow; when the two words do not fit either, the sides
-- show the person and people icons, centered, and the bar is never narrower than those (MH.MinWidth).
--
-- THE LOOK is the skin's: S.TitleBar's fill with a S.Divider under it, the sides through S.Button (the
-- lit one its primary), the strings in the HUD face (S.HudFont, so Ignore fonts covers them) and the
-- title in title.text. S.HudFont is not recorded, so everything is painted again after a skin switch
-- (NS.SkinPaint), and otherwise only when a side's state moved: a repaint of the bar sets no font.
--
-- Nothing here is protected, so the switch works in combat.

NS.MatsBarHeader = NS.MatsBarHeader or {}
local MH = NS.MatsBarHeader
local L, C = NS.L, NS.Constants
local BAR, LAYERS = C.MATS_BAR, C.LAYERS
local Compat = NS.Compat

local TITLE_SIZE, WORD_SIZE = 12, 11
local TITLE_X, TITLE_GAP = 7, 8        -- the title's left inset, and its least gap to the switch
local WORD_PAD, EDGE_GAP = 7, 2        -- a word's side padding; the switch's gap to the strip's edges
local ICON_W, ICON_ART = 20, 12        -- a side showing its icon, and the icon in it
local V_MARGIN = 5                     -- what a side leaves of the strip's height

local strip                            -- the header frame, nil until the bar first needs it
local sides = {}                       -- "character" / "account" -> its button
local shown = {}                       -- the state painted: lit, available, mode ("title", "words", "icons")
local laidW                            -- the bar width last laid out for
local hovered                          -- the side whose tooltip is up

local Tip = LibStub and LibStub("LibKa0s-Tooltip-1.0", true)

-- ── the size ────────────────────────────────────────────────────────────────────────────────

--- The header's height: C.MATS_BAR.HEADER_H, or 0 while Show header (bar.header) is off.
--- @return number
function MH.Height()
    return NS.GetSetting("bar.header") ~= false and BAR.HEADER_H or 0
end

--- The narrowest bar the header fits: both sides as icons, inside the bar's edge.
--- @return number
function MH.MinWidth()
    return 2 * (ICON_W + EDGE_GAP + NS.MatsBarSlot.EdgeInset())
end

-- ── the state ───────────────────────────────────────────────────────────────────────────────

--- What the bar counts now, "character" or "account", and whether the Account side can be picked
--- (THE SWITCH).
--- @return string, boolean
function MH.State()
    local on = NS.GetSetting("bar.account") ~= false
    if NS.IsTestMode() then return on and "account" or "character", true end
    if not on then return "character", NS.Holdings:CanEnumerate() end
    -- false with no data addon, and with one that cannot list the account (an older Syndicator)
    local active = NS.MatsBar.AccountActive()
    return active and "account" or "character", active
end

--- Pick a side of the switch: bar.account on ("account") or off ("character"). The lit side, Account
--- with no data addon, and any pick while stood down write nothing. Answers whether it wrote.
--- @param side string
--- @return boolean
function MH.Pick(side)
    if not sides[side] or NS.IsStoodDown() then return false end
    local lit, available = MH.State()
    if side == lit or (side == "account" and not available) then return false end
    local ok = NS.SetByPath("bar.account", side == "account") == true
    -- the rebuild re-opened an open flyout and dropped its close timer: start it again, since the
    -- pointer is on the switch and nothing else would (a no-op with no flyout, or one opened by click)
    NS.MatsBarBar.Hover(sides[side], false)
    return ok
end

--- Whether an empty bar stays up for its header: it counts this character alone and Account can be
--- picked. Without this, picking Character with no mats in the bags would take the switch away with the bar.
--- @return boolean
function MH.Holds()
    if MH.Height() == 0 or NS.IsTestMode() then return false end
    local lit, available = MH.State()
    return lit == "character" and available
end

-- ── the tooltip ─────────────────────────────────────────────────────────────────────────────

local function tipBody(side)
    if side == "character" then return L["Count what is in this character's bags."] end
    if shown.available then return L["Count your bank, mail, auctions and alts too."] end
    return L["Needs Ka0s Loot History or Syndicator to count your bank and alts."]
end

local function showTip(b)
    hovered = b
    if not (Tip and type(Tip.ShowLines) == "function") then return end
    Tip.ShowLines(b, b.word, { tipBody(b.side) }, "body", { skin = addonName, group = NS.MatsBar.Frame() })
end

local function hideTip(b)
    if hovered ~= b then return end
    hovered = nil
    if Tip and type(Tip.HideFor) == "function" then Tip.HideFor(nil, b) end
end

-- ── the look ────────────────────────────────────────────────────────────────────────────────

local function hudFont(fs, size)
    local S = NS.Skin
    S.HudFont(fs, { size = S.HudFontSize(size, true), flags = S.FROM_SKIN, shadowFromSkin = true })
end

-- The icon in its side's label color; the library colors the word itself, hover included.
local function tintArt(b, hot)
    local token = b.lit and "btnPrimary.text" or (hot and "btn.hover") or "btn.icon"
    if not b:IsEnabled() then token = "text.disabled" end
    local r, g, bl = NS.SkinColor(token)
    if r then b.art:SetVertexColor(r, g, bl, 1) end
end

-- Both sides as `shown` says: the lit one primary, Account disabled with no data addon.
local function light()
    for side, b in pairs(sides) do
        b.lit = side == shown.lit
        b:SetEnabled(side == "character" or shown.available)
        NS.Skin.Button(b, { primary = b.lit })
        hudFont(b.text, WORD_SIZE)   -- after S.Button, which gives the label the body font
        tintArt(b, b == hovered)
    end
end

-- ── the layout ──────────────────────────────────────────────────────────────────────────────

local function textWidth(fs) return math.ceil(Compat.TextWidth(fs) or 0) end

-- What fits a strip `w` px wide: "title" (title and words), "words" or "icons"; and each word side's width.
local function fit(w)
    local char = textWidth(sides.character.text) + 2 * WORD_PAD
    local acct = textWidth(sides.account.text) + 2 * WORD_PAD
    local words = char + acct + 2 * EDGE_GAP
    if TITLE_X + textWidth(strip.label) + TITLE_GAP + words <= w then return "title", char, acct end
    if words <= w then return "words", char, acct end
    return "icons", ICON_W, ICON_W
end

local function layout()
    local inset = NS.MatsBarSlot.EdgeInset()
    local w, h = laidW - 2 * inset, BAR.HEADER_H - inset
    strip:ClearAllPoints()
    strip:SetPoint("TOPLEFT", strip:GetParent(), "TOPLEFT", inset, -inset)
    strip:SetSize(w, h)
    local mode, char, acct = fit(w)
    shown.mode = mode
    strip.label:SetShown(mode == "title")
    for side, b in pairs(sides) do
        b:SetSize(side == "character" and char or acct, h - V_MARGIN)
        b.text:SetShown(mode ~= "icons")
        b.art:SetShown(mode == "icons")
        b:ClearAllPoints()
    end
    if mode == "icons" then
        sides.character:SetPoint("RIGHT", strip, "CENTER", 0, 0)
        sides.account:SetPoint("LEFT", strip, "CENTER", 0, 0)
    else
        sides.account:SetPoint("RIGHT", strip, "RIGHT", -EDGE_GAP, 0)
        sides.character:SetPoint("RIGHT", sides.account, "LEFT", 0, 0)
    end
end

-- ── building ────────────────────────────────────────────────────────────────────────────────

local function buildSide(side, word, icon)
    local b = CreateFrame("Button", nil, strip)
    b.side, b.word = side, word
    b:RegisterForClicks("LeftButtonUp")
    b:SetMotionScriptsWhileDisabled(true)   -- a disabled Account still says why, and holds the bar's fade
    b.text = b:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    b.text:SetPoint("CENTER", b, "CENTER", 0, 0)
    b.text:SetWordWrap(false)
    b.text:SetText(word)
    b.art = b:CreateTexture(nil, "ARTWORK")
    b.art:SetPoint("CENTER", b, "CENTER", 0, 0)
    b.art:SetSize(ICON_ART, ICON_ART)
    b.art:SetTexture(icon)
    b:SetScript("OnEnter", function(self)
        NS.MatsBar.UpdateFade()
        tintArt(self, true)
        showTip(self)
    end)
    b:SetScript("OnLeave", function(self)
        NS.MatsBar.UpdateFade()
        tintArt(self, false)
        hideTip(self)
    end)
    b:SetScript("OnClick", function() MH.Pick(side) end)
    sides[side] = b
end

-- Every paint the skin drives, now and after a switch: the faces first, since the fit measures them.
local function paintLook()
    hudFont(strip.label, TITLE_SIZE)
    local r, g, b = NS.SkinColor("title.text")
    if r then strip.label:SetTextColor(r, g, b, 1) end
    light()
    layout()
end

local function build(frame)
    strip = CreateFrame("Frame", nil, frame)
    strip:SetFrameLevel((tonumber(frame:GetFrameLevel()) or 0) + LAYERS.LEVEL.CONTENT)
    strip:EnableMouse(false)
    strip.label = strip:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    strip.label:SetPoint("LEFT", strip, "LEFT", TITLE_X, 0)
    strip.label:SetWordWrap(false)
    strip.label:SetText(L["Mats"])
    strip.rule = strip:CreateTexture(nil, "ARTWORK")
    strip.rule:SetPoint("BOTTOMLEFT", strip, "BOTTOMLEFT", 0, 0)
    strip.rule:SetPoint("BOTTOMRIGHT", strip, "BOTTOMRIGHT", 0, 0)
    strip.rule:SetHeight(1)
    NS.Skin.TitleBar(strip, {})   -- the fill alone: the title takes the HUD face, not the window title's
    NS.Skin.Divider(strip.rule)
    buildSide("character", L["Character"], NS.Icon("person"))
    buildSide("account", L["Account"], NS.Icon("people"))
end

-- ── the surface the bar calls ───────────────────────────────────────────────────────────────

--- Light the switch for the state as it is now, touching nothing while it is the one on screen.
--- Answers whether it moved.
--- @return boolean
function MH.Relight()
    if not strip or MH.Height() == 0 then return false end
    local lit, available = MH.State()
    if lit == shown.lit and available == shown.available then return false end
    shown.lit, shown.available = lit, available
    light()
    if hovered then showTip(hovered) end
    return true
end

--- Lay the header on the bar `frame`, `width` px wide, built on first need and lit for the state now;
--- hidden while Show header is off.
--- @param frame table
--- @param width number
function MH.Paint(frame, width)
    if MH.Height() == 0 then
        if strip then
            strip:Hide()
            if hovered then hideTip(hovered) end
        end
        return
    end
    laidW = width
    if not strip then
        shown.lit, shown.available = MH.State()
        build(frame)
        NS.SkinPaint(strip, paintLook)
    else
        MH.Relight()
        layout()
    end
    strip:Show()
end

--- Whether the pointer is on one of the switch's sides (the flyout's outside press asks: a click on
--- the switch re-counts an open flyout, it does not close it).
--- @return boolean
function MH.IsOver()
    if not (strip and strip:IsVisible()) then return false end
    return sides.character:IsMouseOver() == true or sides.account:IsMouseOver() == true
end

--- The header's frame, nil before the bar first needed it.
function MH.Frame() return strip end

--- The switch's button for `side`, and what it shows now: "title", "words" or "icons" (the suites' read).
--- @return table|nil, string|nil
function MH.Side(side) return sides[side], shown.mode end
