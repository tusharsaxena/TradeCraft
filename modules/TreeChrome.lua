local addonName, NS = ...
-- modules/TreeChrome.lua — NS.TreeChrome, the Ka0s window chrome the windows share (v0.2.0's M3, its
-- spec 3 and 4): the Recipe tree and the shopping list (M6); v0.2.0's second tree window used it too
-- until round 3 R4 retired it. The name is the tree's (it brought it in).
--
-- WHAT IT BUILDS on a host's window frame, top to bottom (Search Master's window is the pattern):
--   the title bar     the title (`TradeCraft - <Window Name>`, NS.TreeChrome.Title, one title in every
--                     placement, owner ruling 1) through S.TitleBar with `place`, so the bar takes the
--                     skin's title.height (D7 retired here); the drag scripts are the host's.
--   the header marks  the library's HeaderButtons: the host's extras in its order, then settings
--                     (none on a companion), then close. Art is a catalog NAME (NS.TreeChrome.Art,
--                     nil while its file waits on the owner's restore, C.ICONS_PENDING, so the mark
--                     draws its glyph). With no library, a plain close through NS.MakeCloseButton.
--   the test strip    LibKa0s-Widgets' TestStrip, docked under the title bar (`dock = "title"`); its
--                     offset moves `chrome.top`, the anchor everything below hangs from.
--   the column header the skin's list header band (S.SortHeaderBar) with one label per column; the
--                     fixed columns sit right to left inside a region the host sizes
--                     (chrome:SetColumnsWidth, the view's tree pane), the flex column at its left
--                     (any fixed column before the flex one, the shopping list's box, leads it).
--   the body          the host's content, from under the header to above the action bar.
--   the action bar    optional (`spec.actions`): ACTION_H high, above the Footer, for the host's buttons.
--   the Footer        LibKa0s-Widgets' Footer (NS.MakeFooter): the status line left (chrome:SetStatus)
--                     and `v<version>` right. Its pixel watch stops at our window (pixelStopAt,
--                     LibKa0s#132): it post-hooks SetScale on the window alone, never an ancestor,
--                     so it reaches neither ProfessionsFrame (TC-07 retired) nor UIParent's SetScale
--                     (tests/test_tree_chrome.lua). UIParent's OnSizeChanged HookScript, made once
--                     for every Ka0s window, still re-lays it on a UI scale change (docs/taint.md).
-- The shell and the title band are painted by S.Shell and S.Header, as every Ka0s window is.
--
-- A HUD DISPLAY (NS.TreeChrome.BuildHud, the tracker: the window redo's R4, spec 7) takes the title bar
-- and its marks alone: no test strip (the display docks its own outside its edge, preview-mode), no
-- column header, no body and no Footer. Its content hangs from `chrome.top`, and HeightFor counts the
-- title bar and the content only.
--
-- THE MINIMIZE MARK (MIN-TC, the M6 minimize rollout; standalone-windows): a host passing
-- `spec.minimize` gets the library's stock minimize mark (HeaderButtons' `spec.minimize`, inward of
-- settings) and one `lib.Fold` (`chrome.fold`) that folds the window to its title bar: the column
-- header, the body, the action bar and the Footer hide (a HUD folds no frame of ours: its host lays
-- its rows in `onFold`), and the test strip with them. The fold sets no height (`resize = false`):
-- the host lays its own from `chrome:IsFolded()` and `chrome:FoldedHeight()`, so a repaint that sizes
-- the window from its rows respects the fold. The state is the host's (`get` and `set`, a profile
-- row, like Lock). The mark is NOT attached to the fold: the face turns in `onFold`, and only on a
-- state change (MultiMeters' lesson: a host that repaints on every config pass must not repaint the
-- mark each time). A fold never writes a saved size or point; `TC.FoldPoint` anchors a folded
-- window by its top edge where the expanded one's would be, so the title bar does not move.
-- A folded window has no room for its test strip, so in test mode its title bar carries the marker
-- instead (preview-mode, "A minimized window keeps a marker"; the 2026-12-14 test-sim re-look's TS-1):
-- the fold's own mode marker (LibKa0s-Widgets-1.0 WidgetsHeader 6, `spec.marker`; FF-3, plan call C6),
-- the word `TEST` at the title bar's left in the skin's strip.test color, the title fitted after it so
-- a short bar cuts the name, not the word. The fold keeps the strip hidden while folded. Expanded, or
-- with test mode off, the word goes: one marker per mode on screen. A HUD never takes the word: its
-- own strip docks outside its edge and stays folded (Tracker.lua).
--
-- The fields the hosts and suites read are mirrored onto the host's own frame (`f.titleBar`, `f.title`,
-- `f.headerButtons`, `f.strip`, `f.top`, `f.closeButton`, `f.settingsButton`): it is our frame.

NS.TreeChrome = NS.TreeChrome or {}
local TC = NS.TreeChrome
local L, C = NS.L, NS.Constants
local TREE, LAYERS = C.TREE, C.LAYERS

-- What a centered title keeps clear of at each edge, the table S.TitleBar's `place` is given.
local TITLE_PLACE = { left = 8, right = 8 }
-- A fitted title's gap to the leftmost mark (Chrome:SetTitleFit, the folded Recipe tree).
local TITLE_GAP = 4
-- The title bar's inset from the window's top edge, and the body's gap under the column header.
local TITLE_INSET, BODY_GAP = 1, 2
-- Read by NS.TrackerRows: the tracker's rows hang from the title bar, this far in from each side.
TC.TITLE_INSET = TITLE_INSET

local Chrome = {}
Chrome.__index = Chrome

--- A window title: `TradeCraft - <name>` (C.BRAND_SHORT), the same in every placement.
--- @param name string
--- @return string
function TC.Title(name)
    return L["%s - %s"]:format(C.BRAND_SHORT, name)
end

--- The Footer's right line: `v<version>`.
--- @return string
function TC.VersionText()
    return L["v%s"]:format(NS.Version())
end

--- A catalog art name, or nil while its file waits on the owner's restore under libs/ (plan D6,
--- C.ICONS_PENDING): LibKa0s-Media resolves a name with no file to a blank texture, so the mark draws
--- its glyph instead.
--- @param name string
--- @return string|nil
function TC.Art(name)
    if type(C.ICONS_PENDING) == "table" and C.ICONS_PENDING[name] then return nil end
    return name
end

-- ── the − + × controls (round 5: the shopping list's rows and the tracker's bands) ───────────

local QtyTip = LibStub and LibStub("LibKa0s-Tooltip-1.0", true)

-- The ink box of an icon whose drawing does not fill its 64 px square (left, right, top, bottom, in
-- 0..1), measured off the vendored file: `dash`'s bar is 28 x 14 px at its middle, where `add` and
-- `close` run edge to edge. Cropped to it, the − draws as wide as the + and the × (round 5b, the
-- owner: "horribly sized").
local INK = { dash = { 18 / 64, 46 / 64, 25 / 64, 39 / 64 } }

-- One small control: the catalog art `art` (its glyph while the art waits, TC.Art), a Ka0s tooltip.
-- The control is TREE.CTL square to point at; its art CTL_ART on its longer side, centered in it.
local function qtyControl(parent, art, glyph, tip, spec)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(TREE.CTL, TREE.CTL)
    b:RegisterForClicks("LeftButtonUp")
    b:SetFrameLevel(parent:GetFrameLevel() + LAYERS.LEVEL.CHROME)
    local name = TC.Art(art)
    if name then
        b.art = b:CreateTexture(nil, "ARTWORK")
        b.art:SetPoint("CENTER", b, "CENTER", 0, 0)
        local ink = INK[art]
        if ink then
            b.art:SetTexCoord(ink[1], ink[2], ink[3], ink[4])
            local w, h = ink[2] - ink[1], ink[4] - ink[3]
            b.art:SetSize(TREE.CTL_ART, math.max(1, math.floor(TREE.CTL_ART * h / w + 0.5)))
        else
            b.art:SetSize(TREE.CTL_ART, TREE.CTL_ART)
        end
        b.art:SetTexture(NS.Icon(name))
        NS.SkinPaint(b.art, function(tex)
            local r, g, bl = NS.SkinColor("icon.tint")
            if r then tex:SetVertexColor(r, g, bl, 1) end
        end)
    else
        b.text = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        b.text:SetPoint("CENTER", b, "CENTER", 0, 0)
        b.text:SetText(glyph)
    end
    b.__tip = tip
    b:SetScript("OnEnter", function(self)
        if spec.onEnter then spec.onEnter(self) end
        if QtyTip and type(QtyTip.ShowLines) == "function" then
            QtyTip.ShowLines(self, tip, {}, "body", { skin = addonName })
        end
    end)
    b:SetScript("OnLeave", function(self)
        if QtyTip and type(QtyTip.HideFor) == "function" then QtyTip.HideFor(nil, self) end
        if spec.onLeave then spec.onLeave(self) end
    end)
    b:Hide()
    return b
end

--- The − + × controls on `parent` (a shopping row, a tracker band), right to left from `spec.anchor`'s
--- left edge: `parent.remove`, `parent.plus`, `parent.minus`, born hidden (TC.ShowQtyControls). Each
--- click runs `spec.onMinus` / `onPlus` / `onRemove` (parent); `spec.tips` = { minus, plus, remove };
--- `spec.onEnter` / `onLeave` (control) keep the parent's hover while the pointer is on one.
--- @param parent table
--- @param spec table
function TC.QtyControls(parent, spec)
    local tips = spec.tips or {}
    parent.remove = qtyControl(parent, "close", L["x"], tips.remove, spec)
    parent.plus = qtyControl(parent, "add", L["+"], tips.plus, spec)
    parent.minus = qtyControl(parent, "dash", L["-"], tips.minus, spec)
    parent.remove:SetPoint("RIGHT", spec.anchor, "LEFT", -TREE.CTL_GAP, 0)
    parent.plus:SetPoint("RIGHT", parent.remove, "LEFT", -TREE.CTL_GAP, 0)
    parent.minus:SetPoint("RIGHT", parent.plus, "LEFT", -TREE.CTL_GAP, 0)
    parent.remove:SetScript("OnClick", function() spec.onRemove(parent) end)
    parent.plus:SetScript("OnClick", function() spec.onPlus(parent) end)
    parent.minus:SetScript("OnClick", function() spec.onMinus(parent) end)
end

--- Show or hide `parent`'s − + × controls (TC.QtyControls).
--- @param parent table
--- @param on boolean
function TC.ShowQtyControls(parent, on)
    for _, k in ipairs({ "minus", "plus", "remove" }) do
        if parent[k] then parent[k]:SetShown(on == true) end
    end
end

-- THE WINDOW SCALE (`tree.scale`, `shop.scale`, `tracker.scale`: docs/settings/2026-12-30/, D-1). A
-- frame's own points and box are in its own scaled units, while every saved drop is in the screen's
-- (UIParent's), so a window keeps its place while its size changes: ScreenPoint multiplies on the way
-- out, PlaceAt divides on the way in. At scale 1 both are what they always were.

local function scaleOf(frame)
    local s = tonumber(frame:GetScale())
    return s and s > 0 and s or 1
end

--- `v` of the screen's units in `frame`'s own.
--- @param frame table
--- @param v number
--- @return number
function TC.Unscaled(frame, v) return v / scaleOf(frame) end

--- Give `frame` the scale its setting asks for. Answers whether it changed: its points are in its
--- own units, so the caller places it again.
--- @param frame table
--- @param path string "tree.scale", "shop.scale" or "tracker.scale"
--- @return boolean changed
function TC.ApplyScale(frame, path)
    local want = tonumber(NS.GetSetting(path)) or 1
    if want == scaleOf(frame) then return false end
    frame:SetScale(want)
    return true
end

--- Anchor `frame` (its points cleared by the caller) at a saved point { point, relativePoint, x, y },
--- against UIParent. `expandedH`, the expanded window's height in its own units, is given for a window
--- folded to its title bar: it then stands by its top edge (TC.FoldPoint).
--- @param frame table
--- @param pt table
--- @param expandedH number|nil
function TC.PlaceAt(frame, pt, expandedH)
    local s = scaleOf(frame)
    if expandedH then pt = TC.FoldPoint(pt, expandedH * s) end
    frame:SetPoint(pt[1], UIParent, pt[2] or pt[1], (tonumber(pt[3]) or 0) / s, (tonumber(pt[4]) or 0) / s)
end

--- The window's top-left corner against the screen's bottom-left, as a saved point; nil with no box to
--- read (a window not yet on screen).
--- @param frame table
--- @return table|nil { point, relativePoint, x, y }
function TC.TopLeft(frame)
    local left, top = tonumber(frame:GetLeft()), tonumber(frame:GetTop())
    if not (left and top) then return nil end
    local s = scaleOf(frame)
    return { "TOPLEFT", "BOTTOMLEFT", left * s, top * s }
end

--- Where a dragged window was dropped, as the point its window saves and restores against UIParent:
--- its own first anchor while that is against UIParent (or the screen), else its top-left against
--- UIParent's bottom-left, so a window still anchored to another frame (the merchant) is saved
--- where it stands. `byTop` (a window dropped while folded, TC-M6REV) always saves the top-left:
--- the client re-anchors a drop by its nearest point, and a BOTTOM or CENTER point read off the
--- folded frame would be restored against the expanded one's height (TC.FoldPoint), moving the
--- title bar. In the screen's units (THE WINDOW SCALE). Nil with no anchor, or no box to read.
--- @param frame table
--- @param byTop boolean|nil
--- @return table|nil { point, relativePoint, x, y }
function TC.ScreenPoint(frame, byTop)
    local point, rel, relativePoint, x, y = frame:GetPoint(1)
    if not point then return nil end
    if byTop or not (rel == nil or rel == UIParent) then return TC.TopLeft(frame) end
    local s = scaleOf(frame)
    return { point, relativePoint, (tonumber(x) or 0) * s, (tonumber(y) or 0) * s }
end

-- ── the title bar ───────────────────────────────────────────────────────────────────────────

local function placeTop(chrome, top)
    local t = chrome.top
    chrome.topOffset = top or 0
    t:ClearAllPoints()
    t:SetPoint("TOPLEFT", chrome.titleBar, "BOTTOMLEFT", 0, -(top or 0))
    t:SetPoint("TOPRIGHT", chrome.titleBar, "BOTTOMRIGHT", 0, -(top or 0))
end

-- The minimize mark's spec for HeaderButtons, or nil without `spec.minimize`. No `fold` is handed
-- over, so the library does not attach the mark (the face turns in onFold, on a change only); the
-- click is the host's `onClick`, else the chrome's own toggle.
local function minimizeSpec(chrome, spec)
    local m = spec.minimize
    if type(m) ~= "table" then return nil end
    return {
        get = function() return m.get() == true end, shown = m.shown,
        onClick = function()
            if type(m.onClick) == "function" then return m.onClick() end
            chrome:ToggleFold()
        end,
    }
end

local function buildMarks(chrome, f, spec)
    local bar = chrome.titleBar
    local hb = NS.Widgets.HeaderButtons(bar, {
        owner = addonName, frame = f, point = "RIGHT", y = 0,
        makeClose = NS.MakeCloseButton, close = spec.close, companion = spec.companion,
        settings = spec.settings,
        settingsTip = L["Open the settings panel"],
        minimize = minimizeSpec(chrome, spec),
        extras = spec.extras or {},
    })
    if not hb then
        local close = NS.MakeCloseButton(bar, spec.close)
        if close then close:SetPoint("RIGHT", bar, "RIGHT", -6, 0) end
        hb = { close = close, extras = {}, right = {}, order = { "close" } }
    end
    chrome.hb = hb
    f.headerButtons, f.closeButton, f.settingsButton = hb, hb.close, hb.settings
    local level = f:GetFrameLevel() + LAYERS.LEVEL.CHROME
    for _, e in ipairs(hb.right or {}) do e.frame:SetFrameLevel(level) end
end

local function buildTitle(chrome, f, spec)
    local bar = CreateFrame("Frame", nil, f)
    bar:SetPoint("TOPLEFT", f, "TOPLEFT", TITLE_INSET, -TITLE_INSET)
    bar:SetPoint("TOPRIGHT", f, "TOPRIGHT", -TITLE_INSET, -TITLE_INSET)
    bar:EnableMouse(true)
    bar:RegisterForDrag("LeftButton")
    if spec.onDragStart then bar:SetScript("OnDragStart", spec.onDragStart) end
    if spec.onDragStop then bar:SetScript("OnDragStop", spec.onDragStop) end
    chrome.titleBar = bar
    chrome.title = bar:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    chrome.title:SetPoint("CENTER", bar, "CENTER", 0, 0)
    chrome.title:SetText(spec.title or "")
    -- `place` gives the bar the skin's title.height; with no library the header marks' own metrics.
    NS.Skin.TitleBar(bar, { text = chrome.title, place = TITLE_PLACE })
    if (tonumber(bar:GetHeight()) or 0) <= 0 then
        local H = NS.Widgets.HEADER
        bar:SetHeight(H.SIZE + 2 * H.PAD)
    end
    buildMarks(chrome, f, spec)
    chrome.top = CreateFrame("Frame", nil, f)
    chrome.top:SetHeight(1)
    placeTop(chrome, 0)
end

local function buildStrip(chrome, f, spec)
    -- The test-mode marker (preview-mode): docked by the library directly under the title bar.
    chrome.strip = NS.Widgets.TestStrip(f, {
        text  = spec.testText or "",
        owner = addonName, icon = NS.Icon("info"),
        onEnd = function() NS.ToggleTestMode() end,
        dock = "title", titleBar = chrome.titleBar, window = f,
        onOffset = function(top) placeTop(chrome, top) end,
    })
    if chrome.strip then
        chrome.strip:SetFrameLevel(f:GetFrameLevel() + LAYERS.LEVEL.OVERLAY)
        chrome.strip:Hide()
    end
end

-- ── the column header ───────────────────────────────────────────────────────────────────────

local function buildHeader(chrome, f)
    local h = CreateFrame("Frame", nil, f)
    h:SetPoint("TOPLEFT", chrome.top, "BOTTOMLEFT", 0, 0)
    h:SetPoint("TOPRIGHT", chrome.top, "BOTTOMRIGHT", 0, 0)
    h:SetHeight(TREE.HEADER_H)
    chrome.header = h
    -- The columns' region: the view's tree pane, PAD in from the left, sized by SetColumnsWidth.
    chrome.columns = CreateFrame("Frame", nil, h)
    chrome.columns:SetPoint("TOPLEFT", h, "TOPLEFT", TREE.PAD, 0)
    chrome.columns:SetPoint("BOTTOMLEFT", h, "BOTTOMLEFT", TREE.PAD, 0)
    chrome.columns:SetWidth(1)
    chrome.headerTexts = {}
end

local function headerText(chrome, key)
    local fs = chrome.headerTexts[key]
    if not fs then
        fs = chrome.header:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        chrome.headerTexts[key] = fs
    end
    return fs
end

-- The flex column's index (the first with no width), or nil when every column is fixed.
local function flexIndex(columns)
    for i, col in ipairs(columns) do if not col.width then return i end end
    return nil
end

local function placeLabel(self, col)
    local fs = headerText(self, col.key)
    fs:ClearAllPoints()
    fs:SetText(col.title or "")
    fs:SetJustifyH(col.justify or "LEFT")
    fs:Show()
    return fs
end

-- The depth-0 name's offset in a tree row: where a flex label sits unless its column says (`inset`).
local DEPTH0 = TREE.TOGGLE + 2 + TREE.ICON + TREE.GAP

--- Lay the column labels: the fixed columns after the flex column (width nil) right to left from the
--- region's right edge, any fixed columns before it left to right from its left edge (the shopping
--- list's check column), and the flex column between them, from its `inset` (default: a tree row's
--- depth-0 name) up to the right-hand ones. Repaints the band with every label.
--- @param columns table { { key, title, width = px|nil, justify, inset = px|nil } }
function Chrome:SetColumns(columns)
    self.columnSpec = columns or {}
    for _, fs in pairs(self.headerTexts) do fs:Hide() end
    local spec = self.columnSpec
    local flexAt = flexIndex(spec)
    local right, left = 0, 0
    for i = #spec, (flexAt or 0) + 1, -1 do
        local fs = placeLabel(self, spec[i])
        fs:SetPoint("RIGHT", self.columns, "RIGHT", -right - TREE.GAP, 0)
        fs:SetWidth(spec[i].width - TREE.GAP)
        right = right + spec[i].width
    end
    for i = 1, (flexAt or 1) - 1 do
        local fs = placeLabel(self, spec[i])
        fs:SetPoint("LEFT", self.columns, "LEFT", left, 0)
        fs:SetWidth(spec[i].width)
        left = left + spec[i].width
    end
    if flexAt then
        local fs = placeLabel(self, spec[flexAt])
        fs:SetPoint("LEFT", self.columns, "LEFT", tonumber(spec[flexAt].inset) or math.max(left, DEPTH0), 0)
        fs:SetPoint("RIGHT", self.columns, "RIGHT", -right - TREE.GAP, 0)
    end
    local texts = {}
    for _, col in ipairs(spec) do texts[#texts + 1] = self.headerTexts[col.key] end
    NS.Skin.SortHeaderBar(self.header, { texts = texts })
end

--- The body's width in a window `w` wide: the header hangs from the title bar, TITLE_INSET in from
--- the left, and the body keeps TITLE_INSET from the right. A host lays its panes out in this width.
--- @param w number
--- @return number
function Chrome:BodyWidth(w) return (tonumber(w) or 0) - 2 * TITLE_INSET end

--- How far the body's top sits under the column header's top (the header and the gap under it): a
--- pane that should reach up through the header band rises this far (round 3 R2's right pane).
--- @return number
function Chrome:HeaderRise() return TREE.HEADER_H + BODY_GAP end

--- Confine the column header band to `width` px from its left (the Recipe tree's tree pane, so the
--- right pane's own fill reaches the top of the body, round 3 R2), or across the window again (nil).
--- @param width number|nil
function Chrome:SetHeaderSpan(width)
    local h = self.header
    h:ClearAllPoints()
    h:SetPoint("TOPLEFT", self.top, "BOTTOMLEFT", 0, 0)
    width = tonumber(width)
    if width and width > 0 then
        h:SetWidth(width)
    else
        h:SetPoint("TOPRIGHT", self.top, "BOTTOMRIGHT", 0, 0)
    end
end

--- The columns' region width (the view's tree pane), so the labels sit over the row cells.
--- @param width number
function Chrome:SetColumnsWidth(width)
    width = tonumber(width)
    if width and width > 0 then self.columns:SetWidth(width) end
end

-- ── the body, the action bar and the Footer ─────────────────────────────────────────────────

local function bottomInset(chrome)
    local inset = NS.Widgets.FOOTER.HEIGHT + TREE.GAP
    if chrome.actionBar and chrome.actionBar:IsShown() then inset = inset + TREE.ACTION_H end
    return inset
end

--- How far the body's bottom sits over the footer's top (the action bar and the gap over it, read
--- now): a pane line that should run down to the footer drops this far (round 4's hairline).
--- @return number
function Chrome:BodyDrop() return bottomInset(self) - NS.Widgets.FOOTER.HEIGHT end

local function placeBody(chrome)
    local b, f = chrome.body, chrome.frame
    b:ClearAllPoints()
    b:SetPoint("TOPLEFT", chrome.header, "BOTTOMLEFT", 0, -BODY_GAP)
    b:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -TITLE_INSET, bottomInset(chrome))
end

local function buildBottom(chrome, f, spec)
    chrome.footer = NS.MakeFooter(f)
    chrome.footer:SetRight(TC.VersionText())
    if spec.actions then
        local a = CreateFrame("Frame", nil, f)
        a:SetHeight(TREE.ACTION_H)
        a:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", TREE.PAD, NS.Widgets.FOOTER.HEIGHT)
        a:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -TREE.PAD, NS.Widgets.FOOTER.HEIGHT)
        chrome.actionBar = a
    end
    chrome.body = CreateFrame("Frame", nil, f)
    placeBody(chrome)
end

--- The window height that leaves the body `bodyH` pixels, read from the chrome's own layout: the title
--- bar's inset and height (the skin's title.height), the test strip's offset, the spacer under them,
--- the column header and the body's gap under it, and below the body the action bar (when shown) and
--- the Footer. A host sizing its window to its content asks this instead of copying the geometry.
--- @param bodyH number
--- @return number
function Chrome:HeightFor(bodyH)
    local title = tonumber(self.titleBar:GetHeight()) or 0
    local spacer = tonumber(self.top:GetHeight()) or 0
    if self.hud then return TITLE_INSET + title + spacer + (tonumber(bodyH) or 0) end
    return TITLE_INSET + title + (self.topOffset or 0) + spacer + TREE.HEADER_H + BODY_GAP
        + (tonumber(bodyH) or 0) + bottomInset(self)
end

-- The fold's mode word (FF-3) on screen now, or nil.
local function shownMarker(chrome)
    local fold = chrome.fold
    if fold and type(fold.MarkerShown) == "function" and fold:MarkerShown() then return fold:Marker() end
    return nil
end

-- The narrow title: LEFT at TITLE_PLACE.left (after the fold's mode word while it shows, FF-3), its
-- right bound TITLE_GAP px left of the leftmost mark (`hb.right` is outermost first), one line, so the
-- client cuts it with an ellipsis. Wide again with no word, the skin's own anchor and alignment come
-- back through S.TitleBar.
local function fitTitle(chrome)
    local fs, bar = chrome.title, chrome.titleBar
    local marker = shownMarker(chrome)
    if not chrome.titleNarrow and not marker then
        if not chrome.titleFitted then return end
        chrome.titleFitted = false
        fs:ClearAllPoints()
        fs:SetPoint("CENTER", bar, "CENTER", 0, 0)
        NS.Skin.TitleBar(bar, { text = fs, place = TITLE_PLACE })
        return
    end
    local right = chrome.hb and chrome.hb.right or {}
    -- Without the library's marks (HeaderButtons missing) the chrome's own close button is the bound.
    local leftmost = right[#right] and right[#right].frame or (chrome.hb and chrome.hb.close)
    fs:ClearAllPoints()
    if marker then
        fs:SetPoint("LEFT", marker, "RIGHT", TITLE_GAP, 0)
    else
        fs:SetPoint("LEFT", bar, "LEFT", TITLE_PLACE.left, 0)
    end
    if leftmost then
        fs:SetPoint("RIGHT", leftmost, "LEFT", -TITLE_GAP, 0)
    else
        fs:SetPoint("RIGHT", bar, "RIGHT", -TITLE_PLACE.right, 0)
    end
    fs:SetJustifyH("LEFT")
    fs:SetWordWrap(false)
    chrome.titleFitted = true
end

--- Fit the title to a narrow window (round 3 R2: the Recipe tree folded to its tree pane, about
--- 342 px): left-anchored and bounded by the leftmost mark, so it shortens rather than runs under the
--- marks. Off, it is placed by the skin again (centered under every skin today). A skin switch's
--- re-anchor (S.TitleBar's `place`) is undone after it: the fit is a NS.SkinPaint target.
--- @param narrow boolean
function Chrome:SetTitleFit(narrow)
    self.titleNarrow = narrow == true
    if not self.fitPainted then
        self.fitPainted = true
        NS.SkinPaint(self.title, function() if self.titleNarrow or shownMarker(self) then fitTitle(self) end end)
    end
    fitTitle(self)
end

--- The Footer's left line (the host's status: a roll-up, a count, a total).
function Chrome:SetStatus(text) self.footer:SetLeft(text or "") end

-- ── the minimize fold (MIN-TC) ──────────────────────────────────────────────────────────────

--- The window's height folded: its title bar with the same inset above and below it.
--- @return number
function Chrome:FoldedHeight()
    return 2 * TITLE_INSET + (tonumber(self.titleBar:GetHeight()) or 0)
end

--- Whether the window is folded to its title bar now (false with no fold).
--- @return boolean
function Chrome:IsFolded() return self.fold ~= nil and self.fold:IsFolded() == true end

--- Lay the fold out from the host's state, writing nothing (a host re-laying its window calls it).
function Chrome:ApplyFold() if self.fold then self.fold:Apply() end end

--- The minimize mark's default click: fold or expand through the host's `set`.
--- @return boolean|nil
function Chrome:ToggleFold() if self.fold then return self.fold:Toggle() end end

--- Show or hide the minimize mark (the Recipe tree: only while it floats). A change re-lays the marks.
--- @param on boolean
function Chrome:SetMinimizeShown(on)
    local mark = self.hb and self.hb.minimize
    if mark and type(mark.SetShownState) == "function" then mark:SetShownState(on == true) end
end

-- The fold's mode word re-read (it follows NS.IsTestMode), then the title fitted around it.
local function refreshMarker(chrome)
    if chrome.fold and type(chrome.fold.RefreshMarker) == "function" then chrome.fold:RefreshMarker() end
    fitTitle(chrome)
end

--- Show the test strip while `on` and the window is not folded (a folded window has no room under its
--- title bar: the fold's mode word stands in, TS-1 / FF-3). A host calls this instead of the strip's
--- SetShown, on every lay-out and on a test-mode change.
--- @param on boolean
function Chrome:ShowStrip(on)
    if self.strip then self.strip:SetShown(on == true and not self:IsFolded()) end
    refreshMarker(self)
end

--- Where a window saved at `pt` ({ point, relativePoint, x, y }) stands folded so its top edge sits
--- where its top would be at `expandedH`: a TOP point is kept; a BOTTOM point turns TOP and rises by
--- the height; CENTER, LEFT and RIGHT turn TOP, TOPLEFT and TOPRIGHT and rise by half. The saved
--- point is never written: this only answers where to anchor.
--- @param pt table
--- @param expandedH number
--- @return table { point, relativePoint, x, y }
function TC.FoldPoint(pt, expandedH)
    local point, rel, x, y = pt[1], pt[2] or pt[1], tonumber(pt[3]) or 0, tonumber(pt[4]) or 0
    local h = tonumber(expandedH) or 0
    if point:find("TOP", 1, true) then return { point, rel, x, y } end
    if point:find("BOTTOM", 1, true) then return { (point:gsub("BOTTOM", "TOP")), rel, x, y + h } end
    local top = point == "CENTER" and "TOP" or ("TOP" .. point)
    return { top, rel, x, y + h / 2 }
end

-- What folds away: a window's column header, body, action bar and Footer; nothing on a HUD.
local function foldBody(chrome)
    if chrome.hud then return {} end
    local out = {}
    for _, key in ipairs({ "header", "body", "actionBar", "footer" }) do
        if chrome[key] then out[#out + 1] = chrome[key] end
    end
    return out
end

-- A window on screen whose fold changed is pinned by its top-left where it stands (no saved point is
-- written), so the height changes under its title bar. One already anchored by a TOP point (a saved
-- drop, the merchant's side) stays as it is; one the client cannot place is left alone.
local function pinTop(f)
    if not (f:IsShown() and type(f.GetPoint) == "function") then return end
    local point = f:GetPoint(1)
    if type(point) ~= "string" or point:find("TOP", 1, true) then return end
    local left, top = tonumber(f:GetLeft()), tonumber(f:GetTop())
    if not (left and top) then return end
    f:ClearAllPoints()
    f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)
end

-- After every lay-out: the mark's face on a change only, the strip, then the host's own lay-out.
local function onFold(chrome, m, down, changed)
    if changed then pinTop(chrome.frame) end
    local mark = chrome.hb and chrome.hb.minimize
    if mark and type(mark.GetMinimized) == "function" and mark:GetMinimized() ~= down then
        mark:SetMinimized(down)
    end
    if chrome.strip and down then chrome.strip:Hide() end
    if chrome.strip and not down then chrome.strip:SetShown(NS.IsTestMode()) end
    -- The fold re-reads its marker after this; read it now too, so the title fits around the word.
    refreshMarker(chrome)
    if type(m.onFold) == "function" then m.onFold(down, changed) end
end

-- The window's one Fold, or nil without `spec.minimize` or the library's Fold.
local function buildFold(chrome, f, spec)
    local m = spec.minimize
    if type(m) ~= "table" or type(NS.Widgets.Fold) ~= "function" then return end
    chrome.fold = NS.Widgets.Fold(f, {
        host = chrome, resize = false, secure = m.secure,
        header = function() return chrome:FoldedHeight() end,
        body = foldBody(chrome),
        get = function() return m.get() == true end,
        set = function(_, down) m.set(down) end,
        onFold = function(_, down, changed) onFold(chrome, m, down, changed) end,
        owner = addonName,
        -- FF-3 (C6): a folded window's mode word. A HUD keeps its own strip outside its edge instead.
        marker = not chrome.hud and {
            mode = function() return NS.IsTestMode() and "test" or nil end,
            word = L["TEST"],
            parent = chrome.titleBar,
            anchor = function() return chrome.title end,
            strips = chrome.strip,
            place = function(fs) fs:SetPoint("LEFT", chrome.titleBar, "LEFT", TITLE_PLACE.left, 0) end,
        } or nil,
    })
    refreshMarker(chrome)
end

-- ── building ────────────────────────────────────────────────────────────────────────────────

--- Build the chrome on `f`, a host window frame (BackdropTemplate), and paint its shell.
--- @param f table
--- @param spec table { title, close, companion, settings, extras, columns, actions, testText, onDragStart,
---   onDragStop, minimize = { get, set(folded), onFold(folded, changed), onClick, shown, secure } }
--- @return table chrome
function TC.Build(f, spec)
    spec = spec or {}
    local chrome = setmetatable({ frame = f }, Chrome)
    buildTitle(chrome, f, spec)
    buildStrip(chrome, f, spec)
    buildHeader(chrome, f)
    buildBottom(chrome, f, spec)
    buildFold(chrome, f, spec)
    chrome:SetColumns(spec.columns)
    f.titleBar, f.title, f.strip, f.top = chrome.titleBar, chrome.title, chrome.strip, chrome.top
    NS.ApplySkin(f)
    NS.Skin.Shell(f, { noTopBar = true })
    NS.Skin.Header(f, { bars = { chrome.titleBar } })
    return chrome
end

--- Build the title bar and its marks alone on `f`, a HUD display's frame (BackdropTemplate), and paint
--- its shell: the tracker (the window redo's R4). Its content hangs from `chrome.top`; HeightFor
--- answers the frame height for a content height.
--- @param f table
--- @param spec table { title, close, settings, extras, onDragStart, onDragStop, minimize }
--- @return table chrome
function TC.BuildHud(f, spec)
    spec = spec or {}
    local chrome = setmetatable({ frame = f, hud = true }, Chrome)
    buildTitle(chrome, f, spec)
    buildFold(chrome, f, spec)
    f.titleBar, f.title, f.top = chrome.titleBar, chrome.title, chrome.top
    NS.ApplySkin(f)
    NS.Skin.Shell(f, { noTopBar = true })
    NS.Skin.Header(f, { bars = { chrome.titleBar } })
    return chrome
end
