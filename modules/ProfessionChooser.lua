local addonName, NS = ...
-- modules/ProfessionChooser.lua — NS.ProfessionChooser: the one-time question "TradeCraft or EllesmereUI
-- for the profession window's recipe rows" (owner feedback round 9, R9-TC4; when it is asked and what
-- a pick does are modules/ProfessionChoice.lua's).
--
-- WHAT IT DRAWS (the owner's mockup, "TradeCraft or EllesmereUI chooser"): a title bar "TradeCraft"
-- with its close mark (TreeChrome.BuildHud), a line saying why it asks, two cards side by side and a
-- footer line saying where to change it later. Each card: its name, a live preview of four sample
-- recipe rows under a category header ("Elixirs"), three bullets and its button.
--   * TradeCraft's preview paints its sample rows with the recipe list's own painter
--     (NS.RecipeList.PaintSample: the same pip, profit and name paint, in the current skin).
--   * EllesmereUI's preview copies its DecorateRow layout (EUI_BlizzardSkin_ProfessionTabs.lua:564-620,
--     C.CHOOSER's EUI_* sizes): the recipe's item icon, the name in the item's quality color, the 6 px
--     difficulty dot and the 34 px chance in a muted gray. It is an imitation drawn by TradeCraft,
--     not EllesmereUI's own frames, so a later EllesmereUI look can differ.
-- No screenshot ships: both previews are frames, so they follow the skin and cost no texture.
-- THE MARKER (the 2026-12-16 test-sim re-look's TS-1): the previews are synthetic, so the window wears
-- LibKa0s-Widgets' amber TestStrip under its title band (`dock = "title"`; preview-mode, "a preview that
-- is not the test mode wears the test strip"), shown whenever the chooser shows, the body moved down by
-- its height. It has no end mark: the × already ends the preview, and an end that closed the window
-- would dismiss the question for the session (ProfessionChoice.Dismiss), which the player did not ask.
--
-- A button stores the pick (NS.ProfessionChoice.Choose) and closes the window. The close mark and
-- Escape close it unanswered (ProfessionChoice.Dismiss: quiet until the next session). Every close
-- but a quiet one (the stand-down, a profile change) offers the skin picker, which waited behind it.
-- THE FADE (TC-30, FF-2): shown and closed through the library's fader (NS.FadeShow, NS.FadeHide), so
-- its OnHide runs at the fade-out's end; the quiet hides land at once (NS.HideNow), inside `quiet`.
-- Layering: DIALOG strata, toplevel, clamped, dragged by its title bar (frame-layering-§1, T6).

NS.ProfessionChooser = NS.ProfessionChooser or {}
local PCW = NS.ProfessionChooser
local L, C = NS.L, NS.Constants
local CH, LAYERS = C.CHOOSER, C.LAYERS

local frame, chrome
local cards = {}          -- [owner] = { card, rows, button }
local answered = false    -- this showing closed through a button
local quiet = false       -- this hide is ours (stand-down, profile change): no dismiss, no skin picker

-- The four sample recipes both previews show (alchemy elixirs on WoW Forever): their made item (the
-- icon, quality and the client's name for it; `name` stands in while the item is uncached), what TradeCraft's pip, name color and profit would read, and
-- EllesmereUI's difficulty band and skill-up chance.
local SAMPLES = {
    { name = "Elixir of the Mongoose", item = 13452, quality = 1, eval = { state = "full", now = 3 },
      token = "tc.diffOrange", profit = 4520, diff = 0, chance = 100 },
    { name = "Elixir of Giants", item = 9206, quality = 1, eval = { state = "partial", satisfied = 1, total = 3 },
      token = "tc.diffYellow", profit = 1830, diff = 1, chance = 75 },
    { name = "Elixir of Superior Defense", item = 13445, quality = 1, eval = { state = "sub", extra = 2 },
      token = "tc.diffGreen", profit = -240, diff = 2, chance = 40 },
    { name = "Elixir of Brute Force", item = 13453, quality = 1, eval = { state = "full", now = 1 },
      token = "tc.diffGray", profit = 980, diff = 3 },
}
-- EllesmereUI's difficulty dot colors and its muted text (EUI_BlizzardSkin_ProfessionTabs.lua:52-59).
local EUI_DIFF = { [0] = { 1, 0.5, 0.25 }, [1] = { 1, 0.82, 0 }, [2] = { 0.25, 0.75, 0.25 }, [3] = { 0.5, 0.5, 0.5 } }
local EUI_MUTED = { 0.62, 0.64, 0.67 }
local FALLBACK_ICON = "Interface\\Icons\\INV_Potion_32"

local function text(parent, role, size)
    local fs = parent:CreateFontString(nil, "OVERLAY", size == "small" and "GameFontHighlightSmall" or "GameFontHighlight")
    NS.Skin.Text(fs, role)
    return fs
end

local function header(parent)
    local fs = text(parent, "heading", "small")
    fs:SetPoint("TOPLEFT", parent, "TOPLEFT", 4, -4)
    fs:SetText(L["Elixirs"])
    return fs
end

local function sampleRow(parent, i)
    local row = CreateFrame("Button", nil, parent)
    row:SetHeight(CH.ROW_H)
    row:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, -i * CH.ROW_H)
    row:SetPoint("TOPRIGHT", parent, "TOPRIGHT", 0, -i * CH.ROW_H)
    row:EnableMouse(false)
    return row
end

-- TradeCraft's sample rows: the client's name at its place, painted by the recipe list's painter.
local function tradecraftPreview(preview)
    header(preview)
    local rows = {}
    for i, s in ipairs(SAMPLES) do
        local row = sampleRow(preview, i)
        row.Label = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        row.Label:SetPoint("LEFT", row, "LEFT", CH.LABEL_X, 0)
        row.Label:SetText(NS.Compat.ItemName(s.item) or s.name)
        rows[i] = row
    end
    local function paint()
        for i, row in ipairs(rows) do NS.RecipeList.PaintSample(row, SAMPLES[i]) end
    end
    NS.SkinPaint(preview, paint)
    return rows
end

-- EllesmereUI's sample rows, as its DecorateRow lays a recipe row out.
local function ellesmerePreview(preview)
    header(preview)
    local rows = {}
    for i, s in ipairs(SAMPLES) do
        local row = sampleRow(preview, i)
        local icon = row:CreateTexture(nil, "OVERLAY")
        icon:SetSize(CH.EUI_ICON, CH.EUI_ICON)
        icon:SetPoint("LEFT", row, "LEFT", CH.EUI_ICON_X, 0)
        icon:SetTexture(NS.Compat.ItemIcon(s.item) or FALLBACK_ICON)
        NS.CropIcon(icon)
        local name = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        name:SetPoint("LEFT", icon, "RIGHT", CH.EUI_NAME_GAP, 0)
        name:SetText(NS.Compat.ItemName(s.item) or s.name)
        local r, g, b = NS.Compat.QualityColor(s.quality)
        if r then name:SetTextColor(r, g, b, 1) end
        local pct = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        pct:SetPoint("RIGHT", row, "RIGHT", -CH.EUI_PCT_PAD, 0)
        pct:SetWidth(CH.EUI_PCT_W)
        pct:SetJustifyH("RIGHT")
        pct:SetTextColor(EUI_MUTED[1], EUI_MUTED[2], EUI_MUTED[3], 1)
        pct:SetText(s.chance and L["%d%%"]:format(s.chance) or "")
        local dot = row:CreateTexture(nil, "OVERLAY")
        dot:SetSize(CH.EUI_DOT, CH.EUI_DOT)
        dot:SetPoint("RIGHT", pct, "LEFT", -CH.EUI_DOT_GAP, 0)
        local c = EUI_DIFF[s.diff]
        dot:SetColorTexture(c[1], c[2], c[3], 1)
        row.icon, row.name, row.pct, row.dot = icon, name, pct, dot
        rows[i] = row
    end
    return rows
end

local function button(parent, label, onClick)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(CH.BTN_W, CH.BTN_H)
    b.Text = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    b.Text:SetPoint("CENTER", b, "CENTER", 0, 0)
    b.Text:SetText(label)
    b:SetFontString(b.Text)
    b:SetScript("OnClick", onClick)
    NS.SkinPaint(b, NS.Skin.Button)
    return b
end

local function pick(owner)
    if answered then return end   -- a second press while the pick's fade-out runs
    answered = true
    NS.ProfessionChoice.Choose(owner)
    if frame then NS.FadeHide(frame) end
end

-- One card: its name, the preview (a header and four rows), three bullets and its button.
local function card(owner, x, title, bullets, label, preview)
    local cw = CH.CARD_W - 2 * CH.CARD_PAD
    local f = CreateFrame("Frame", nil, frame.body, "BackdropTemplate")
    f:SetSize(CH.CARD_W, CH.CARD_H)
    f:SetPoint("TOPLEFT", frame.body, "TOPLEFT", x, -(CH.INTRO_H + CH.GAP))
    local name = text(f, "heading")
    name:SetPoint("TOPLEFT", f, "TOPLEFT", CH.CARD_PAD, -CH.CARD_PAD)
    name:SetText(title)
    NS.SkinPaint(f, function() NS.Skin.Card(f, { title = name }) end)
    local pv = CreateFrame("Frame", nil, f)
    pv:SetSize(cw, CH.ROW_H * (#SAMPLES + 1))
    pv:SetPoint("TOPLEFT", name, "BOTTOMLEFT", 0, -CH.CARD_PAD)
    local rows = preview(pv)
    local prev = pv
    for _, line in ipairs(bullets) do
        local fs = text(f, "body", "small")
        fs:SetWidth(cw)
        fs:SetJustifyH("LEFT")
        fs:SetPoint("TOPLEFT", prev, "BOTTOMLEFT", 0, -CH.CARD_PAD / 2)
        fs:SetText(L["• %s"]:format(line))
        prev = fs
    end
    local b = button(f, label, function() pick(owner) end)
    b:SetPoint("BOTTOM", f, "BOTTOM", 0, CH.CARD_PAD)
    cards[owner] = { card = f, rows = rows, button = b, title = name }
end

local function onHide()
    local unanswered = not answered and not quiet
    answered = false
    if unanswered then NS.ProfessionChoice.Dismiss() end
    if not quiet then NS.MaybeShowSkinPicker() end
end

-- The body under the title band and, while it shows, the strip; the window sized to fit both.
local function placeBody(f, top)
    top = tonumber(top) or 0
    f.body:ClearAllPoints()
    f.body:SetPoint("TOPLEFT", chrome.top, "BOTTOMLEFT", CH.PAD, -(CH.PAD + top))
    f.body:SetPoint("TOPRIGHT", chrome.top, "BOTTOMRIGHT", -CH.PAD, -(CH.PAD + top))
    f:SetHeight(chrome:HeightFor(2 * CH.PAD + top + f.body:GetHeight()))
end

-- The PREVIEW strip (THE MARKER above): no onEnd, so no end mark. With no library, no strip.
local function buildStrip(f)
    f.strip = NS.Widgets.TestStrip(f, {
        text = L["PREVIEW: the cards show sample recipes, not yours."], owner = addonName,
        icon = NS.Icon("info"), dock = "title", titleBar = chrome.titleBar, window = f,
        onOffset = function(top) placeBody(f, top) end,
    })
    if f.strip then
        f.strip:SetFrameLevel(f:GetFrameLevel() + LAYERS.LEVEL.OVERLAY)
        f.strip:Show()
    end
    placeBody(f, f.strip and f.strip:BodyOffset() or 0)
end

local function build()
    local f = CreateFrame("Frame", CH.NAME, UIParent, "BackdropTemplate")
    f:SetFrameStrata(LAYERS.STRATA.DIALOG)
    f:SetToplevel(true)
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:SetWidth(CH.W)
    f:Hide()
    frame = f
    chrome = NS.TreeChrome.BuildHud(f, {
        title = C.BRAND_SHORT, close = function() NS.FadeHide(f) end,
        onDragStart = function() f:StartMoving() end,
        onDragStop = function() f:StopMovingOrSizing() end,
    })
    f.body = CreateFrame("Frame", nil, f)
    f.body:SetHeight(CH.INTRO_H + CH.GAP + CH.CARD_H + CH.GAP + CH.FOOT_H)
    f.intro = text(f.body, "body")
    f.intro:SetPoint("TOPLEFT", f.body, "TOPLEFT", 0, 0)
    f.intro:SetWidth(CH.W - 2 * CH.PAD)
    f.intro:SetJustifyH("LEFT")
    f.intro:SetText(L["EllesmereUI also restyles the profession window's recipe list, so the two draw over each other. Pick one to style the recipe rows. TradeCraft's shopping list, tracker, recipe tree, reagent badges and row tooltip stay either way."])
    card("tradecraft", 0, L["TradeCraft"], {
        L["Craftable count, name in difficulty color, profit on every row"],
        L["EllesmereUI's Profession Tabs option goes off (account-wide): its recipe icons, skill-up chance, SKILL UP panel, profession tabs, Most profitable and Unlearned lists"],
        L["Needs a UI reload"],
    }, L["Use TradeCraft"], tradecraftPreview)
    card("ellesmere", CH.CARD_W + CH.GAP, L["EllesmereUI"], {
        L["Recipe icon, name in item quality color, difficulty dot and skill-up chance"],
        L["TradeCraft stops painting the rows: no count box, profit or name color (profit stays in the row tooltip)"],
        L["No reload"],
    }, L["Use EllesmereUI"], ellesmerePreview)
    f.footer = text(f.body, "muted", "small")
    f.footer:SetPoint("BOTTOMLEFT", f.body, "BOTTOMLEFT", 0, 0)
    f.footer:SetText(L["Change it later: TradeCraft settings, Recipe list, \"Profession window\"."])
    buildStrip(f)
    f:SetScript("OnHide", onHide)
    if type(UISpecialFrames) == "table" then tinsert(UISpecialFrames, CH.NAME) end
    return f
end

--- Show the chooser (ProfessionChoice.MaybeAsk decides when): the skin picker is taken down
--- unanswered while it is up. Answers the window.
--- @return table
function PCW.Show()
    if not frame then build() end
    NS.HideSkinPicker()
    answered = false
    frame:ClearAllPoints()
    frame:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
    NS.FadeShow(frame)
    frame:Raise()
    NS.Debug("List", "profession window chooser shown")
    return frame
end

--- Take the chooser down. `silent`: ours (the stand-down, a profile change), so it goes at once, is
--- not dismissed for the session and is not followed by the skin picker.
--- @param silent boolean|nil
function PCW.Hide(silent)
    if not frame then return end
    if not silent then NS.FadeHide(frame) return end
    quiet = true
    NS.HideNow(frame)
    quiet = false
end

--- Whether the chooser is up, false from the start of its fade-out.
--- @return boolean
function PCW.IsShown() return frame ~= nil and NS.FadeShown(frame) end

--- The window, nil until first shown (diagnostics, the suites).
function PCW.Frame() return frame end

--- A card's parts: { card, rows, button, title } for "tradecraft" or "ellesmere" (the suites).
function PCW.Card(owner) return cards[owner] end

--- The sample recipes the previews show (the suites).
PCW.SAMPLES = SAMPLES
