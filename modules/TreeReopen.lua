local addonName, NS = ...
-- modules/TreeReopen.lua — NS.TreeReopen, the Recipe tree's side button: the tree's own tab in the
-- Professions window's side-tab column, a toggle for the tree. Round 4 (the owner: "make it like a button on the right side of the profession pane, like
-- the SkillUp button", and "make sure it doesn't overlap any other addons"): a square icon Button of
-- ours in the column of side tabs other addons hang off the Professions window's right edge
-- (ForeverCore's profession tabs, SkillUp's button, ...), in the first free slot under them.
--
-- THE SLOT (TR.Slot). Compat.EdgeColumn lists every shown frame, the Professions window's child or
-- UIParent's, at most C.RECIPE_TREE.SIDE_MAX px each way, that starts on the window's right edge: the
-- column's tabs, whoever made them, top first. The button takes the column's size (the tabs' median
-- width, kept within SIDE_MIN..SIDE_MAX) and its spacing (the median gap between two tabs, SIDE_GAP
-- when there is none), and walks down from the top tab: the first gap that holds it with that spacing
-- on both sides, else under the last tab while that still fits the window's height. Nothing is ever
-- placed over a frame the scan found. With no column, or no room in it, the button stands past every
-- other side tab (NS.RecipeTree.DockX with the button skipped), level with the docked title bar,
-- SIDE_DEFAULT square; the docked tree's own edge read counts the button, so it stands past it. The slot is read on every Update, and again C.RECIPE_TREE.SIDE_RECHECK s
-- after a show, since another addon may lay its own tab out after the Professions window's OnShow.
--
-- SHOWN exactly while the addon stands up and the Professions window is on screen (the Recipe tree's
-- follower IsVisible), whatever the tree's state (round 5, the owner: "when the recipe tree is opened,
-- the icon goes away"); CHECKED while the tree shows, in either placement, as a profession tab is
-- while its page shows. NS.RecipeTree calls
-- Update on the window's OnShow / OnHide, the follower's OnShow / OnHide, ApplySettings and the
-- stand-down; nothing polls (no OnUpdate; the recheck is one AceTimer per show).
--
-- A CLICK toggles the tree: shown, RT.Hide; else a show the player asked for, RT.ShowRecipe on the
-- Professions window's current recipe (NS.ReagentBadges.Current, what the `Recipe tree ›` button
-- sends), else RT.Show, docked while tree.dock. Refused while stood down, as every opener is.
-- The CheckButton checks itself on the click; the click then sets the check from the tree's state,
-- so a show the tree refuses leaves it unchecked. No path writes tree.open (the player's setting).
--
-- THE LOOK (round 5, TR.Look): "sidetab", one more tab of the strip, a CheckButton made from the
-- client's own C.RECIPE_TREE.SIDE_TEMPLATE (LargeSideTabButtonTemplate, the profession tabs', and
-- ForeverCore's and SkillUp's), SIDE_ICON (`Ability_Repair`, the owner's pick) filling its interior
-- through SetFillToInterior as the strip's tabs do. It wears the host's art, not the skin: the
-- accepted deviation in docs/ARCHITECTURE.md (skinning-§1 / §9); EllesmereUI leaves these tabs stock,
-- so it matches with or without it. A client without the template gets "ka0s", round 4's look: the
-- icon inside the skin's icon edge (S.IconBorder) and a `btn.hover` wash under the pointer (`btn.hot`,
-- ADD-blend, repainted on a skin switch). Either way the tooltip, `Close the Recipe Tree` while the
-- tree shows and `Open the Recipe Tree` while it does not, is LibKa0s-Tooltip-1.0's ShowLines (Own,
-- then PlaceOr's body placement: beside it).
--
-- THE DOCKED TREE follows the button: the button is placed before the tree on the host's show, so
-- the tree's edge read counts it from the first frame, and a button that moves (the recheck, a tab
-- another addon laid out) re-places a shown tree (NS.RecipeTree.Replace).
--
-- TAINT: the button is ProfessionsFrame's child (round 5), as the tree's follower already is and as
-- ForeverCore's tabs are, so ForeverCore's column walk, which reads the window's children, sees it and
-- stacks its own tabs under it. Creating a child writes no field on the window; nothing is hooked on
-- ProfessionsFrame or on another addon's tab, and no field is written to either (docs/taint.md).
--
-- Conventional: built on first need, read by NS.RecipeTree at call time.

NS.TreeReopen = NS.TreeReopen or {}
local TR = NS.TreeReopen
local L, C = NS.L, NS.Constants
local WIN = C.RECIPE_TREE
local Compat = NS.Compat

local tab
local look   -- "sidetab" (the host's LargeSideTabButtonTemplate) | "ka0s" (round 4's look, the fallback)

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

--- Which look the button was built in: "sidetab" or "ka0s"; nil before it is built.
--- @return string|nil
function TR.Look() return look end

--- Whether the button should show: standing up and the host on screen, whatever the tree's state
--- (round 5: it stays while the tree is open, checked).
--- @return boolean
function TR.Wanted()
    if NS.IsStoodDown() then return false end
    local pf, follower = host()
    return pf ~= nil and follower:IsVisible() == true
end

-- The Ka0s fallback's hover wash: `btn.hover` over the icon while the pointer is on the button.
local function tint(hot)
    if not (tab and tab.hot) then return end
    tab.hot:SetShown(hot == true)
end

local function paintHot(tex)
    local r, g, b = NS.SkinColor("btn.hover")
    if r then tex:SetColorTexture(r, g, b, 0.25) end
end

local function onEnter(self)
    tint(true)
    if Tip and type(Tip.ShowLines) == "function" then
        local title = NS.RecipeTree.IsShown() and L["Close the Recipe Tree"] or L["Open the Recipe Tree"]
        Tip.ShowLines(self, title, {}, "body", { skin = addonName })
    end
end

local function onLeave(self)
    tint(false)
    if Tip and type(Tip.HideFor) == "function" then Tip.HideFor(nil, self) end
end

--- The click: the tree shown closes it; otherwise the tree on the Professions window's current
--- recipe, as the player asked.
--- @return boolean shown
function TR.Click()
    if NS.IsStoodDown() then return false end
    local RT = NS.RecipeTree
    if RT.IsShown() then
        RT.Hide()
        return false
    end
    local id = NS.ReagentBadges and NS.ReagentBadges.Current()
    if id then return RT.ShowRecipe(id) end
    return RT.Show()
end

-- The host's look: one more tab of the side-tab strip, from the strip's own template, its icon
-- filling the tab's interior as the profession tabs' do (an unsized template Icon draws nothing).
-- No NS.Skin call reaches it (the accepted deviation, docs/ARCHITECTURE.md); its game icon still takes
-- the library's 0.08 crop like every other (R10, skinning-§11). Nil without the template.
local function buildSideTab(pf)
    local ok, b = pcall(CreateFrame, "CheckButton", nil, pf, WIN.SIDE_TEMPLATE)
    if not (ok and b) then return nil end
    local icon = rawget(b, "Icon") or (type(b.Icon) == "table" and b.Icon) or nil
    if type(icon) ~= "table" or type(icon.SetTexture) ~= "function" then
        b:Hide()   -- a frame without the template's Icon: not the strip's tab
        return nil
    end
    NS.SetIcon(b.Icon, WIN.SIDE_ICON)
    if type(b.SetFillToInterior) == "function" then
        b:SetFillToInterior(true)
    else
        b.Icon:SetSize(WIN.SIDE_ICON_SIZE, WIN.SIDE_ICON_SIZE)
    end
    if type(b.SetChecked) == "function" then b:SetChecked(false) end
    look = "sidetab"
    return b
end

-- Round 4's look, kept for a client without the template: the icon in the skin's icon edge and a
-- `btn.hover` wash under the pointer.
local function buildKa0s(pf)
    local b = CreateFrame("Button", nil, pf)
    b.art = b:CreateTexture(nil, "ARTWORK")
    b.art:SetAllPoints(b)
    NS.SetIcon(b.art, WIN.SIDE_ICON)
    NS.Skin.IconBorder(b.art)
    b.hot = b:CreateTexture(nil, "HIGHLIGHT")
    b.hot:SetAllPoints(b)
    b.hot:SetBlendMode("ADD")
    b.hot:Hide()
    NS.SkinPaint(b.hot, paintHot)
    look = "ka0s"
    return b
end

local function build(pf)
    local b = buildSideTab(pf) or buildKa0s(pf)
    b:Hide()
    b:EnableMouse(true)
    b:RegisterForClicks("LeftButtonUp")
    b:SetScript("OnClick", function(self)
        TR.Click()
        if type(self.SetChecked) == "function" then self:SetChecked(NS.RecipeTree.IsShown() == true) end
    end)
    b:SetScript("OnEnter", onEnter)
    b:SetScript("OnLeave", onLeave)
    tab = b
    return b
end

-- The middle value of `list` (nil for none).
local function median(list)
    if #list == 0 then return nil end
    table.sort(list)
    return list[math.floor((#list + 1) / 2)]
end

-- The column's button size and spacing, read off its tabs.
local function columnShape(tabs)
    local widths, gaps = {}, {}
    for i, t in ipairs(tabs) do
        widths[#widths + 1] = t.w
        local nxt = tabs[i + 1]
        if nxt and nxt.y - (t.y + t.h) > 0 then gaps[#gaps + 1] = nxt.y - (t.y + t.h) end
    end
    local size = math.max(WIN.SIDE_MIN, math.min(WIN.SIDE_MAX, math.floor(median(widths) + 0.5)))
    local gap = median(gaps) or WIN.SIDE_GAP
    return size, math.max(WIN.SIDE_GAP_MIN, math.min(WIN.SIDE_GAP_MAX, math.floor(gap + 0.5)))
end

--- Where the button goes in the column of side tabs on `pf`'s right edge (see the header): x px past
--- the edge, y px down from its top, and its size; nil with no column or no room in it. The x is the
--- column's median (2026-12-13 TC-36, the owner: the button stood partly inside the window): the
--- edge read takes a frame starting up to EDGE_SLACK px inside the edge, and the leftmost one of those
--- pulled the button under the window, where the column's own tabs stand flush on the edge.
--- @return number|nil, number|nil, number|nil
function TR.Slot(pf)
    local tabs = Compat.EdgeColumn(pf, { [tab or false] = true }, WIN.SIDE_MAX)
    if #tabs == 0 then return nil end
    local size, gap = columnShape(tabs)
    local xs = {}
    for _, t in ipairs(tabs) do xs[#xs + 1] = t.x end
    local x = median(xs)
    local y = tabs[1].y
    for _, t in ipairs(tabs) do
        if t.y >= y + size + gap then return x, y, size end
        y = math.max(y, t.y + t.h + gap)
    end
    local top, bottom = Compat.Call(pf, "GetTop"), Compat.Call(pf, "GetBottom")
    local height = tonumber(top) and tonumber(bottom) and (top - bottom) or nil
    if height and y + size > height then return nil end
    return x, y, size
end

local laidAt   -- "x,y,size" where the button was last laid

-- Lay the button in its slot in the side-tab column, else past every other side tab (the docked
-- tree's edge read with this button skipped, so the docked tree then stands past the button), level
-- with the docked title bar, at the host's strata. A move re-places a shown tree (see the header).
local function place(pf)
    local x, y, size = TR.Slot(pf)
    if not x then
        x, y, size = NS.RecipeTree.DockX(tab), NS.TreeChrome.TITLE_INSET, WIN.SIDE_DEFAULT
    end
    tab:ClearAllPoints()
    tab:SetPoint("TOPLEFT", pf, "TOPRIGHT", x, -y)
    tab:SetSize(size, size)
    tab:SetFrameStrata(Compat.FrameStrata(pf))
    local at = x .. "," .. y .. "," .. size
    local moved = laidAt ~= nil and laidAt ~= at
    laidAt = at
    if moved and tab:IsShown() then NS.RecipeTree.Replace() end
end

-- One recheck of the slot a moment after a show (another addon's tab may come up after ours).
local function recheck()
    if tab and tab:IsShown() and TR.Wanted() then place((host())) end
end

--- Show or hide the button for the current state (see the header), placing it when it shows; it is
--- checked while the tree shows.
function TR.Update()
    local want = TR.Wanted()
    if want and not tab then build((host())) end
    if not tab then return end
    local was = tab:IsShown()
    if want then place((host())) end
    tab:SetShown(want)
    if type(tab.SetChecked) == "function" then tab:SetChecked(NS.RecipeTree.IsShown() == true) end
    if want and not was and NS.addon and type(NS.addon.ScheduleTimer) == "function" then
        pcall(NS.addon.ScheduleTimer, NS.addon, recheck, WIN.SIDE_RECHECK)   -- a clock that will not read skips it
    end
end

--- The stand-down: the tab comes down with the addon.
function TR.Hide()
    if tab then tab:Hide() end
end
