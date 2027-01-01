local addonName, NS = ...
-- core/SkinSetup.lua — the LibKa0s-Skin-1.0 seam (skinning): registers this addon as a skin owner
-- at file load, publishes NS.Skin, and holds the stored choice, the first-run skin picker and the
-- `skin` verb's act.
--
-- LOAD-BEARING: RegisterOwner runs at FILE LOAD, before EllesmereUI dispatches; NS.DEFAULT_SKIN is
-- read by defaults/Profile.lua and the option lists by settings/General.lua, both at file load.

local Skin = LibStub and LibStub("LibKa0s-Skin-1.0", true)

local SOURCE_PATH, SKIN_PATH = "skin.source", "skin.skin"
local PANEL_PATH, FONTS_PATH = "skin.ignorePanel", "skin.ignoreFonts"
local FONT_PATH, TEXTURE_PATH = "skin.font", "skin.texture"
local OUTLINE_PATH = "skin.outline"
local PICKER_PATH = "skin.pickerSeen"
local DEFAULT = "ka0s"

-- The library answers the per-client default (skinning-§2): WoW Forever on this client. The addon
-- never asks which client it is on.
NS.DEFAULT_SKIN = (Skin and type(Skin.DefaultSkin) == "function") and Skin:DefaultSkin() or DEFAULT

NS.SKIN_SOURCE_OPTIONS = {
    { value = "ka0s", text = NS.L["Ka0s skins"] },
    { value = "eui",  text = "EllesmereUI" },
}
NS.SKIN_OUTLINE_OPTIONS = {
    { value = "all", text = NS.L["All text"] },
    { value = "hud", text = NS.L["HUD text only"] },
    { value = "off", text = NS.L["Off"] },
}
NS.SKIN_OPTIONS = {}
if Skin and type(Skin.Skins) == "function" then
    for _, def in ipairs(Skin:Skins()) do
        NS.SKIN_OPTIONS[#NS.SKIN_OPTIONS + 1] = { value = def.key, text = def.label or def.key }
    end
end
if #NS.SKIN_OPTIONS == 0 then NS.SKIN_OPTIONS[1] = { value = DEFAULT, text = NS.L["Ka0s Default"] } end

-- The owner tokens (LibKa0s-Skin-1.0's owner tokens): each `default` is the value Ka0s Default
-- draws, each `follow` the nearest library ROLE token, so every other skin, and the eui source,
-- draws it in its own palette. The recipe list's mats pips read them (the plan's M3): craft now,
-- some mats, and craftable through sub-recipes, each a text color over its own fill (the plan's
-- #9ff0a6 on #1f4d23, #ffd36a on #4d3a0d, #9fd0ff on #13314d); every other skin draws the text in
-- its meaning color over its card fill. `tc.dim` is the Have mats filter's dim over a row with no
-- pip, the skin's own cover dim elsewhere. The reagent source badges (the plan's M4) are text in
-- their kind's color: Gathered teal #33ccb3 and Vendor orchid #f28cf2 under every Ka0s skin (round
-- 5c: never the Have column's green or gold), Crafted #7fbfff under Ka0s Default; the meaning colors
-- good, warn and info where a skin answers only the follow (EllesmereUI), and info for Crafted under
-- every other skin. An unknown kind (no source known yet,
-- ForeverDB not loaded) is gray #9e9e9e, the meaning color unknown elsewhere (the tracker's bars).
-- The recipe card's skill bands (v0.2.0's M5) are the game's recipe difficulty colors under Ka0s
-- Default (orange, yellow, green, gray: the bar's fill and the threshold line), and the meaning colors
-- danger, warn, good and unknown elsewhere. The Recipe tree's header bands (the window redo's R1) fill
-- in `tc.headerBg`, Character Ledger's `cl.headerBg`: black at 0.35 under Ka0s Default, the skin's
-- list header band elsewhere. The recipe card's skill bar (the window redo's R2) draws its four bands
-- in the skill band tokens, inside a 1 px edge in `tc.barEdge` (black under Ka0s Default, the skin's
-- bar border elsewhere), with the player's skill marked in `tc.barMarker` (the mockup's #f1efe6, the
-- skin's body text elsewhere). The tracker's mat bars (the window redo's R4, Character Ledger's look) are
-- a trough in `tc.barTrough` (the mockup's #0d0c0a, the skin's bar background elsewhere) inside the
-- `tc.barEdge` edge, filled in `tc.barFill` while short (the mockup's blue, the skin's bar fill
-- elsewhere) and in `tc.barDone` once the need is held (the mockup's green; the library has no bar
-- done token, so the meaning color good elsewhere). The mats bar's category accents (the window redo's
-- R5: a category's label with Category accents on, and the slot edge with Slot border by category)
-- are one token per family of categories (core/Constants.lua C.CATEGORY_ACCENT): herbs green, metal
-- and stone steel, cloth and leather tan, food orange, elemental and enchanting violet, the rest gray.
-- They are meaning colors (skinning-§9: a category hue where the color is the information), so they
-- follow no library token and keep their hue under every skin: a named meaning table, no companion.
-- Round 3 R1 (ItemTree's skill bar): a 1 px outer edge in `tc.barOuter` (the mockup's #4a3f2c, the
-- skin's window border elsewhere) round the `tc.barEdge` border; a gloss on each band, a light at the
-- top in `tc.barGlossHi` (white at 0.28) fading to a shade at the bottom in `tc.barGlossLo` (black at
-- 0.35), a light and a shade rather than a hue, so they follow no library token. Round 3 R2 (the
-- separated right pane): a 1 px hairline in `tc.paneHairline` (the mockup's #3a3122, the skin's
-- window border elsewhere) between the panes; round 4 took R2's 2 px black divider
-- (`tc.paneDivider`) away (the owner: the split "the same as the window border"). Round 4 took R2's own right-pane fill away (the pane sits on the window's fill,
-- as the tree pane does: the owner's "match the left pane"), and with the row ↗ mark and the needle's
-- glow went `tc.markGlow` and `tc.barNeedleGlow`. Round 4's tree-row washes: the hover in
-- `tc.rowHover` (white at 0.16, the skin's `list.hover` elsewhere), the selection in `tc.rowSel` (gold
-- at 0.30, `list.sel` elsewhere) with its left accent in `tc.rowSelEdge` (gold, the selected tab's
-- line, `tab.onLine`, elsewhere). Under Ka0s Default the library's own hover and selection are
-- both gold (.16 and .26), which the owner could not tell apart; a neutral hover and a stronger gold
-- selection with an edge read apart, and neither is fainter than the library's (skinning-§7's hover,
-- stripe and selection floors: the hover 18 L* off the window and 16 off a stripe, the selection 9
-- off the hover). Round 3 R3: the
-- reagent card's tab underline drawn without the library (modules/TreeCardList.lua) in `tc.tabLine`
-- (gold, the library's selected-tab line, `tab.onLine`, when it is there): an owner token, so the
-- fallback facade, which resolves owner tokens alone, still answers it.
local DIFF_ORANGE = { 1.00, 0.50, 0.25, 1 }   -- the game's difficulty orange (the "optimal" band)
-- Round 5c (the owner: "change the color of Gathered and Vendor so it doesn't overlap the color of the
-- Have column ... wherever this is used"): the source colors leave green and gold to the Have column
-- (tc.pipFull, tc.pipPartial), blue to Crafted and orange to the difficulty band. Every Ka0s skin
-- answers them through skinning-§1's `skins` (a follow alone gave sem.good and sem.statusWarn, the
-- Have column's own colors); EllesmereUI, which answers only the follow, still draws those.
local SRC_GATHERED = { 0.20, 0.80, 0.70, 1 }  -- teal
local SRC_VENDOR   = { 0.95, 0.55, 0.95, 1 }  -- orchid
local function everySkin(c)
    return { obsidian = c, azeroth = c, glass = c, contrast = c, ember = c, wow = c, midnight = c, forever = c }
end

NS.SKIN_TOKENS = {
    ["tc.pipFull"]      = { default = { 0.624, 0.941, 0.651, 1 }, follow = "sem.good" },
    ["tc.pipFullBg"]    = { default = { 0.122, 0.302, 0.137, 0.95 }, follow = "card.bg" },
    ["tc.pipPartial"]   = { default = { 1.000, 0.827, 0.416, 1 }, follow = "sem.statusWarn" },
    ["tc.pipPartialBg"] = { default = { 0.302, 0.227, 0.051, 0.95 }, follow = "card.bg" },
    ["tc.pipSub"]       = { default = { 0.624, 0.816, 1.000, 1 }, follow = "sem.info" },
    ["tc.pipSubBg"]     = { default = { 0.075, 0.192, 0.302, 0.95 }, follow = "card.bg" },
    ["tc.dim"]          = { default = { 0, 0, 0, 0.6 }, follow = "cover.dim" },
    ["tc.badgeGathered"] = { default = SRC_GATHERED, follow = "sem.good", skins = everySkin(SRC_GATHERED) },
    ["tc.badgeVendor"]   = { default = SRC_VENDOR, follow = "sem.statusWarn", skins = everySkin(SRC_VENDOR) },
    ["tc.badgeCrafted"]  = { default = { 0.498, 0.749, 1.000, 1 }, follow = "sem.info" },
    ["tc.badgeUnknown"]  = { default = { 0.620, 0.620, 0.620, 1 }, follow = "sem.unknown" },
    -- The orange band keeps the game's difficulty orange in every Ka0s skin (round 5b, the owner: "make
    -- the red part of this bar more orange", as SkillUp Forever draws it): `sem.danger` is a red, which
    -- reads wrong for a skill band (skinning-§1's `skins`). EllesmereUI still answers the follow.
    -- TradeCraft #1, #3: the bank and alt counts' hint and notes, a pale blue apart from the Have
    -- column's green and gold and from Crafted's blue (follows sem.info under other skins).
    ["tc.elsewhere"]    = { default = { 0.663, 0.784, 0.902, 1 }, follow = "sem.info" },
    ["tc.diffOrange"]   = { default = DIFF_ORANGE, follow = "sem.danger", skins = {
        obsidian = DIFF_ORANGE, azeroth = DIFF_ORANGE, glass = DIFF_ORANGE, contrast = DIFF_ORANGE,
        ember = DIFF_ORANGE, wow = DIFF_ORANGE, midnight = DIFF_ORANGE, forever = DIFF_ORANGE } },
    ["tc.diffYellow"]   = { default = { 1.00, 1.00, 0.00, 1 }, follow = "sem.statusWarn" },
    ["tc.diffGreen"]    = { default = { 0.25, 0.75, 0.25, 1 }, follow = "sem.good" },
    ["tc.diffGray"]     = { default = { 0.50, 0.50, 0.50, 1 }, follow = "sem.unknown" },
    ["tc.headerBg"]     = { default = { 0, 0, 0, 0.35 }, follow = "list.header.bg" },
    ["tc.barEdge"]      = { default = { 0, 0, 0, 1 }, follow = "bar.border" },
    ["tc.barMarker"]    = { default = { 0.945, 0.937, 0.902, 1 }, follow = "text.body" },
    ["tc.barTrough"]    = { default = { 0.051, 0.047, 0.039, 1 }, follow = "bar.bg" },
    ["tc.barFill"]      = { default = { 0.310, 0.561, 0.847, 1 }, follow = "bar.fill" },
    ["tc.barDone"]      = { default = { 0.345, 0.761, 0.353, 1 }, follow = "sem.good" },
    ["tc.barOuter"]     = { default = { 0.290, 0.247, 0.173, 1 }, follow = "win.border" },
    ["tc.barGlossHi"]   = { default = { 1, 1, 1, 0.28 } },
    ["tc.barGlossLo"]   = { default = { 0, 0, 0, 0.35 } },
    ["tc.rowHover"]     = { default = { 1, 1, 1, 0.16 }, follow = "list.hover" },
    ["tc.rowSel"]       = { default = { 1, 0.82, 0, 0.30 }, follow = "list.sel" },
    ["tc.rowSelEdge"]   = { default = { 1, 0.82, 0, 1 }, follow = "tab.onLine" },
    ["tc.paneHairline"] = { default = { 0.227, 0.192, 0.133, 1 }, follow = "win.border" },
    ["tc.tabLine"]      = { default = { 1, 0.82, 0, 1 }, follow = "tab.onLine" },
    -- round 5d: the reagent card list's always-shown scroll bar (modules/TreeCardList.lua)
    ["tc.scrollTrack"]  = { default = { 0.24, 0.24, 0.27, 0.4 }, follow = "scroll.track" },
    ["tc.scrollThumb"]  = { default = { 0.5, 0.5, 0.55, 0.85 }, follow = "scroll.thumb" },
    ["tc.catHerb"]      = { default = { 0.435, 0.827, 0.478, 1 } },
    ["tc.catMetal"]     = { default = { 0.620, 0.659, 0.718, 1 } },
    ["tc.catHide"]      = { default = { 0.800, 0.620, 0.400, 1 } },
    ["tc.catFood"]      = { default = { 1.000, 0.553, 0.349, 1 } },
    ["tc.catMagic"]     = { default = { 0.702, 0.553, 1.000, 1 } },
    ["tc.catOther"]     = { default = { 0.620, 0.620, 0.620, 1 } },
    -- MA-04 (the account-wide mats bar, modules/MatsBarSlot.lua): the 0 of a mat held only elsewhere
    -- (the skin's unknown gray). The account total's gold (tc.matsTotal) is retired by ML-01: the total
    -- draws in its own Font block's color, the count's hud.text by default.
    ["tc.matsAway"]     = { default = { 0.600, 0.600, 0.600, 1 }, follow = "sem.unknown" },
    -- ML-02: the mats bar slot's background while bar.slotBgFromSkin is on. Clear, and following no
    -- library token, because the slots have never drawn a background: a fresh profile looks as it did,
    -- and no library token names a slot's fill (bar.bg would stack a second shade under every icon).
    ["tc.matsSlotBg"]   = { default = { 0, 0, 0, 0 } },
}

--- A color token's components as a call site writes them: r, g, b for an opaque color and r, g,
--- b, a otherwise. nil for a token the skin leaves alone. Read through NS.Skin at call time.
function NS.SkinColor(name)
    local r, g, b, a = NS.Skin.Color(name)
    if r == nil then return nil end
    if a == nil or a == 1 then return r, g, b end
    return r, g, b, a
end

--- `text` in the color of `token` as an inline escape (the token as the skin draws it now; alpha
--- dropped, each channel clamped to [0, 1] and rounded), or `tostring(text)` for a token the skin
--- leaves alone. LibKa0s-Skin-1.0 minor 19 (v1.129.0) carries the escape as the facade's `S.Escape`,
--- built from this body (TC-35), so this answers it; the body below is the stub for a Skin without it.
--- A caller that caches the result rebuilds it on a skin switch.
--- @param token string
--- @param text any
--- @return string
function NS.SkinEscape(token, text)
    local escape = NS.Skin and NS.Skin.Escape
    if type(escape) == "function" then return escape(token, text) end
    local r, g, b = NS.SkinColor(token)
    if not r then return tostring(text) end
    local function hex(x) return math.floor(math.max(0, math.min(1, x)) * 255 + 0.5) end
    return ("|cff%02x%02x%02x%s|r"):format(hex(r), hex(g), hex(b), tostring(text))
end

-- Surfaces this addon paints itself, each with the function that paints it (weak-keyed).
local painted = setmetatable({}, { __mode = "k" })

--- Paint `target` with `paint(target)` now, and again after every skin switch. Answers `target`.
function NS.SkinPaint(target, paint)
    if type(target) ~= "table" or type(paint) ~= "function" then return target end
    painted[target] = paint
    paint(target)
    return target
end

--- Re-run every recorded host paint (the skin-switch listener, and a suite's handle).
function NS.SkinRepaint()
    for target, paint in pairs(painted) do paint(target) end
end

-- AceGUI keeps ONE callback per event name (options-ui-§19): without the library's chain the host's
-- work takes the callback.
local function releaseByCallback(widget, fn)
    if type(widget) ~= "table" or type(fn) ~= "function" or type(widget.SetCallback) ~= "function" then
        return nil
    end
    widget:SetCallback("OnRelease", function(w) fn(w) end)
    return fn
end

local function stored(path)
    if not (NS.db and NS.GetSetting) then return nil end
    return NS.GetSetting(path)
end

local function storedKey(v)
    if type(v) == "string" and v ~= "" then return v end
    return ""
end

--- The stored skin choice: source, skin.
function NS.SkinChoice()
    return stored(SOURCE_PATH) or DEFAULT, stored(SKIN_PATH) or NS.DEFAULT_SKIN
end

--- The owner's writer: every part goes through the single write seam (architecture-§5).
function NS.WriteSkinChoice(source, skin, ignore, media)
    local set = NS.SetByPath
    if not (NS.db and set) then return end
    if source ~= nil then set(SOURCE_PATH, source) end
    if skin ~= nil then set(SKIN_PATH, skin) end
    if type(ignore) == "table" then
        set(PANEL_PATH, ignore.panel == true)
        set(FONTS_PATH, ignore.fonts == true)
    end
    if type(media) == "table" then
        set(FONT_PATH, storedKey(media.font))
        set(TEXTURE_PATH, storedKey(media.texture))
        if media.outline ~= nil then set(OUTLINE_PATH, media.outline) end
    end
end

-- ---------------------------------------------------------------------------------------------
-- The skin picker: first run on a fresh profile, and the `skin` verb (skinning-§3, §10).
-- Its preview is the test mode, the first of test / unlock / window / console this addon has.
-- ---------------------------------------------------------------------------------------------

local quietClose = false

local function pickerSpec()
    return {
        owner   = addonName,
        get     = NS.SkinChoice,
        set     = NS.WriteSkinChoice,
        page    = "general",
        tab     = "Appearance",
        preview = {
            mode     = "test",
            isActive = function() return NS.IsTestMode() end,
            isShown  = function() return NS.IsTestMode() end,
            enter    = function() if not NS.IsTestMode() then NS.ToggleTestMode() end end,
            exit     = function() if NS.IsTestMode() then NS.ToggleTestMode() end end,
        },
        onClose = function()
            if quietClose or not (NS.db and NS.SetByPath) then return end
            NS.SetByPath(PICKER_PATH, true)
        end,
    }
end
NS.SkinPickerSpec = pickerSpec

--- Take the picker down without marking it seen (a stand-down, a profile switch).
function NS.HideSkinPicker()
    local O = NS.Helpers
    if not (O and type(O.HideSkinPicker) == "function") then return end
    quietClose = true
    local ok, err = pcall(O.HideSkinPicker)
    quietClose = false
    if not ok then error(err, 0) end
end

--- Show the first-run picker when this profile has not closed it yet. Never in combat, never
--- while stood down. Answers the window or nil.
function NS.MaybeShowSkinPicker()
    local O = NS.Helpers
    if not (O and type(O.SkinPicker) == "function" and NS.db) then return nil end
    if NS.IsStoodDown() or NS.GetSetting(PICKER_PATH) == true then
        NS.HideSkinPicker()
        return nil
    end
    if NS.Compat.InCombatLockdown() then
        NS.DebugAtEnable("Skin", "picker not shown: in combat")   -- a login's too, held until logging is on
        return nil
    end
    -- R9-TC4: the profession window chooser goes first; its close offers this picker again.
    if NS.ProfessionChoice and NS.ProfessionChoice.Holding() then
        NS.DebugAtEnable("Skin", "picker not shown: behind the profession window question")
        return nil
    end
    return O.SkinPicker(pickerSpec())
end

--- The `skin` verb's act (slash-commands-§2): the library's SkinVerb, or one honest line.
function NS.RunSkinVerb()
    local O = NS.Helpers
    local win, why
    if O and type(O.SkinVerb) == "function" then
        win, why = O.SkinVerb(pickerSpec())
    else
        why = "absent"
    end
    if win == nil and why == "absent" then
        NS.Print(NS.L["%s is unavailable: the LibKa0s library did not load."]:format(NS.SLASH .. " skin"))
    end
    return win, why
end

if not Skin then
    -- Degrade, never error: an owner facade answering every member this addon calls, inert.
    local noop = function() end
    local S = { owner = addonName, apiVersion = 3, FROM_SKIN = "@skin" }
    for _, name in ipairs({
        "Shell", "Panel", "Inset", "FadeRegions", "FadeNineSlice", "Button", "WhiteButtonLabel",
        "StateButtonLabel", "EditBox", "Checkbox", "Dropdown", "ScrollBar", "Tab", "SetTabSelection",
        "CloseButton", "PageButton", "SquareIcon", "SortHeaderBar", "Font", "White", "ApplyBarFill",
        "GetAccentColor", "GetPanelColor", "GetFont",
        "TitleBar", "Divider", "Footer", "Card", "Slider", "NavItem", "Drawer", "ListRow", "MenuFrame",
        "Tooltip", "Strip", "Cover", "Text", "ChartStyle", "BarStyle", "IconBorder", "GlowColor",
        "BarTexture", "Mark", "HudTextColor", "HudLabelColor", "BarFillColor", "HudShadow", "BarGloss",
        "HoverArt", "Band", "Header",
    }) do S[name] = noop end
    -- The owner tokens answer their Ka0s Default value, so the pips keep their colors.
    S.Token = function(name) return NS.SKIN_TOKENS[name] and NS.SKIN_TOKENS[name].default or nil end
    S.Color = function(name)
        local c = NS.SKIN_TOKENS[name] and NS.SKIN_TOKENS[name].default
        if c then return c[1], c[2], c[3], c[4] or 1 end
    end
    S.Resolve = function(_, value)
        if value == S.FROM_SKIN then return nil end
        return value
    end
    S.FontFlags = function(value)
        if type(value) == "string" and value ~= S.FROM_SKIN then return value end
        return "OUTLINE"
    end
    S.HudFontSize = function(size)
        local n = tonumber(size)
        return (n and n > 0) and n or 12
    end
    S.MarkText = function(path, size)
        size = size or 14
        return ("|T%s:%d:%d|t"):format(path, size, size)
    end
    S.HudFont = noop
    S.BarBorder = function(style, show, size) return style, show, size end
    S.OnLooksChanged = function(fn) return fn end
    S.IsEnabled = function() return false end
    S.GetStyle = function() return "ka0s:" .. DEFAULT end
    NS.Skin = S
    function NS.ApplySkinChoice() return false, false end
    function NS.ApplySkinIgnore() return false, false end
    function NS.ApplySkinOverride() return false end
    function NS.ApplySkinOutline() return false end
    function NS.SkinPaintAceTree() return 0 end
    function NS.SkinPaintAce() return false end
    NS.SkinOnRelease = releaseByCallback
    return
end

NS.Skin = Skin:For(addonName)
Skin:RegisterOwner(addonName, {
    label  = NS.Constants.BRAND,
    get    = NS.SkinChoice,
    set    = NS.WriteSkinChoice,
    tokens = NS.SKIN_TOKENS,
})
-- Every host paint runs again after a switch (the library fires listeners in registration order).
NS.Skin.OnLooksChanged(function() NS.SkinRepaint() end)

--- An AceGUI row painted in the skin (SkinAce.lua), when the member is there.
function NS.SkinPaintAce(widget)
    if type(Skin.PaintAce) ~= "function" then return false end
    return Skin:PaintAce(addonName, widget)
end

--- A release hook on an AceGUI widget that keeps the skin's own restore in the chain.
function NS.SkinOnRelease(widget, fn)
    if type(Skin.OnRelease) ~= "function" then return releaseByCallback(widget, fn) end
    return Skin:OnRelease(widget, fn)
end

function NS.SkinPaintAceTree(container)
    if type(Skin.PaintAceTree) ~= "function" then return 0 end
    return Skin:PaintAceTree(addonName, container)
end

local RELOAD_LINE = NS.L["Reload your interface (/reload) to finish changing the skin."]
local KNOWN = {}
for _, opt in ipairs(NS.SKIN_OPTIONS) do KNOWN[opt.value] = true end

function NS.ApplySkinIgnore(panel, fonts)
    if type(Skin.SetIgnore) ~= "function" then return false, false end
    if panel == nil and fonts == nil then panel, fonts = stored(PANEL_PATH) == true, stored(FONTS_PATH) == true end
    local changed, reload = Skin:SetIgnore(addonName, panel, fonts)
    if reload then NS.Print(RELOAD_LINE) end
    return changed, reload
end

function NS.ApplySkinOverride(font, texture)
    if type(Skin.SetOverride) ~= "function" then return false end
    if font == nil and texture == nil then
        font, texture = storedKey(stored(FONT_PATH)), storedKey(stored(TEXTURE_PATH))
    end
    if font == "" then font = false end
    if texture == "" then texture = false end
    return Skin:SetOverride(addonName, font, texture)
end

function NS.ApplySkinOutline(mode)
    if type(Skin.SetOutline) ~= "function" then return false end
    if mode == nil then mode = stored(OUTLINE_PATH) end
    return Skin:SetOutline(addonName, mode)
end

--- Apply the stored choice (no arguments: the whole choice, Scope and media included).
function NS.ApplySkinChoice(source, skin)
    local whole = source == nil and skin == nil
    if whole then source, skin = NS.SkinChoice() end
    if skin ~= nil and not KNOWN[skin] then skin = NS.DEFAULT_SKIN end
    local changed, reload = Skin:SetChoice(addonName, source, skin)
    if reload then NS.Print(RELOAD_LINE) end
    if whole then
        NS.ApplySkinIgnore()
        NS.ApplySkinOverride()
        NS.ApplySkinOutline()
    end
    return changed, reload
end
