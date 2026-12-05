local addonName, NS = ...
-- modules/TreeReopen.lua — NS.TreeReopen, the Recipe tree's reopen tab: the way back in once the tree
-- is closed. A slim vertical Button of ours (C.RECIPE_TREE.TAB_W x TAB_H) whose left edge sits on the
-- Professions window's right edge, past other addons' side tabs (NS.RecipeTree.DockX, the docked
-- placement's own edge read), level with where the docked tree's title bar starts.
--
-- SHOWN exactly while the addon stands up, the Professions window is on screen (the Recipe tree's
-- follower IsVisible) and the Recipe tree is not shown, in either placement. Test mode's sample
-- window is the tree itself, so it covers the tab with no rule of its own. NS.RecipeTree calls
-- Update on the window's OnShow / OnHide, the follower's OnShow / OnHide, ApplySettings and the
-- stand-down; nothing polls (no OnUpdate).
--
-- A CLICK is a show the player asked for: RT.ShowRecipe on the Professions window's current recipe
-- (NS.ReagentBadges.Current, what the `Recipe tree ›` button sends), else RT.Show; either writes
-- tree.open = true and docks while tree.dock. Refused while stood down, as every opener is.
--
-- THE LOOK: the skin's button box (S.Button: the `btn.*` fill and edge), the `chevron-right` catalog
-- art (NS.TreeChrome.Art, the marks' helper; the `›` glyph only were the art pending) in `btn.icon`,
-- `btn.hover` under the pointer, all repainted on a skin switch (NS.SkinPaint). The tooltip `Open the
-- Recipe Tree` is LibKa0s-Tooltip-1.0's ShowLines (Own, then PlaceOr's body placement: beside it).
--
-- TAINT: the tab is UIParent's child, like the tree window, only anchored to ProfessionsFrame at the
-- host's strata (Compat.FrameStrata). Nothing is hooked on ProfessionsFrame and no field is written
-- to it (docs/taint.md).
--
-- Conventional: built on first need, read by NS.RecipeTree at call time.

NS.TreeReopen = NS.TreeReopen or {}
local TR = NS.TreeReopen
local L, C = NS.L, NS.Constants
local WIN = C.RECIPE_TREE
local Compat = NS.Compat

local tab

local Tip = LibStub and LibStub("LibKa0s-Tooltip-1.0", true)

--- The tab, nil until the first time it was wanted.
--- @return table|nil
function TR.Tab() return tab end

-- The Professions window, through the tree's follower: nil until it is attached.
local function host()
    local follower = NS.RecipeTree.Follower()
    if not follower then return nil end
    return Compat.ProfessionsFrame(), follower
end

--- Whether the tab should show: standing up, the host on screen and the tree not shown.
--- @return boolean
function TR.Wanted()
    if NS.IsStoodDown() then return false end
    local pf, follower = host()
    if not (pf and follower:IsVisible() == true) then return false end
    return not NS.RecipeTree.IsShown()
end

-- The mark's color: `btn.hover` under the pointer, `btn.icon` at rest.
local function tint(hot)
    if not tab then return end
    local r, g, b, a = NS.SkinColor(hot and "btn.hover" or "btn.icon")
    if r then
        tab.art:SetVertexColor(r, g, b, a)
        if tab.glyph then tab.glyph:SetTextColor(r, g, b, a) end
    end
end

local function onEnter(self)
    tint(true)
    if Tip and type(Tip.ShowLines) == "function" then
        Tip.ShowLines(self, L["Open the Recipe Tree"], {}, "body", { skin = addonName })
    end
end

local function onLeave(self)
    tint(false)
    if Tip and type(Tip.HideFor) == "function" then Tip.HideFor(nil, self) end
end

--- The click: the tree on the Professions window's current recipe, as the player asked.
--- @return boolean shown
function TR.Click()
    if NS.IsStoodDown() then return false end
    local RT = NS.RecipeTree
    local id = NS.ReagentBadges and NS.ReagentBadges.Current()
    if id then return RT.ShowRecipe(id) end
    return RT.Show()
end

local function paint(b)
    NS.Skin.Button(b)
    tint(false)
end

local function build()
    local b = CreateFrame("Button", nil, UIParent, "BackdropTemplate")
    b:Hide()
    b:EnableMouse(true)
    b:RegisterForClicks("LeftButtonUp")
    b.art = b:CreateTexture(nil, "ARTWORK")
    b.art:SetSize(WIN.TAB_ICON, WIN.TAB_ICON)
    b.art:SetPoint("CENTER", b, "CENTER", 0, 0)
    local art = NS.TreeChrome.Art("chevron-right")
    if art then
        b.art:SetTexture(NS.Icon(art))
    else
        b.glyph = b:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        b.glyph:SetPoint("CENTER", b, "CENTER", 0, 0)
        b.glyph:SetText(L["›"])
    end
    -- Our scripts first: S.Button hooks OnEnter / OnLeave after them, never over them.
    b:SetScript("OnClick", function() TR.Click() end)
    b:SetScript("OnEnter", onEnter)
    b:SetScript("OnLeave", onLeave)
    tab = b
    NS.SkinPaint(b, paint)
    return b
end

-- Lay the tab on the host's right edge (the docked tree's edge read), at its strata.
local function place(pf)
    tab:ClearAllPoints()
    tab:SetPoint("TOPLEFT", pf, "TOPRIGHT", NS.RecipeTree.DockX(), -NS.TreeChrome.TITLE_INSET)
    tab:SetSize(WIN.TAB_W, WIN.TAB_H)
    tab:SetFrameStrata(Compat.FrameStrata(pf))
end

--- Show or hide the tab for the current state (see the header), placing it when it shows.
function TR.Update()
    local want = TR.Wanted()
    if want and not tab then build() end
    if not tab then return end
    if want then place((host())) end
    tab:SetShown(want)
end

--- The stand-down: the tab comes down with the addon.
function TR.Hide()
    if tab then tab:Hide() end
end
