local addonName, NS = ...
-- modules/TreeReopen.lua — NS.TreeReopen, the Recipe tree's side button: the way back in once the tree
-- is closed. Round 4 (the owner: "make it like a button on the right side of the profession pane, like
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
-- placed over a frame the scan found. With no column, or no room in it, the button stands where the
-- docked tree would start (NS.RecipeTree.DockX: past every side tab), level with its title bar,
-- SIDE_DEFAULT square. The slot is read on every Update, and again C.RECIPE_TREE.SIDE_RECHECK s
-- after a show, since another addon may lay its own tab out after the Professions window's OnShow.
--
-- SHOWN exactly while the addon stands up, the Professions window is on screen (the Recipe tree's
-- follower IsVisible) and the Recipe tree is not shown, in either placement. Test mode's sample
-- window is the tree itself, so it covers the button with no rule of its own. NS.RecipeTree calls
-- Update on the window's OnShow / OnHide, the follower's OnShow / OnHide, ApplySettings and the
-- stand-down; nothing polls (no OnUpdate; the recheck is one AceTimer per show).
--
-- A CLICK is a show the player asked for: RT.ShowRecipe on the Professions window's current recipe
-- (NS.ReagentBadges.Current, what the `Recipe tree ›` button sends), else RT.Show; either writes
-- tree.open = true and docks while tree.dock. Refused while stood down, as every opener is.
--
-- THE LOOK: an in-game tree icon (C.RECIPE_TREE.SIDE_ICONS, the first the client loads; the owner
-- asked for the client's own art, not a LibKa0s glyph) inside the skin's icon edge (S.IconBorder), and
-- under the pointer a wash in `btn.hover` over it (`btn.hot`, ADD-blend), repainted on a skin switch
-- (NS.SkinPaint). The tooltip `Open the Recipe Tree` is LibKa0s-Tooltip-1.0's ShowLines (Own, then
-- PlaceOr's body placement: beside it). The other tabs' gold frame is the client's spellbook art;
-- the button keeps the Ka0s icon edge (skinning) rather than borrowing it.
--
-- TAINT: the button is UIParent's child, like the tree window, only anchored to ProfessionsFrame at
-- the host's strata (Compat.FrameStrata). Nothing is hooked on ProfessionsFrame or on another addon's
-- tab, and no field is written to either (docs/taint.md).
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

-- The hover wash: `btn.hover` over the logo while the pointer is on the button.
local function tint(hot)
    if not tab then return end
    tab.hot:SetShown(hot == true)
end

local function paintHot(tex)
    local r, g, b = NS.SkinColor("btn.hover")
    if r then tex:SetColorTexture(r, g, b, 0.25) end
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

--- Put the side button's icon on `tex`: the first of C.RECIPE_TREE.SIDE_ICONS the client loads (a
--- SetTexture that answers false moves on to the next), cropped as the client crops its own icons.
--- @return string the path set
function TR.SetIcon(tex)
    local icons, set = WIN.SIDE_ICONS, nil
    for _, path in ipairs(icons) do
        set = path
        if tex:SetTexture(path) ~= false then break end
    end
    tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    return set
end

local function build()
    local b = CreateFrame("Button", nil, UIParent)
    b:Hide()
    b:EnableMouse(true)
    b:RegisterForClicks("LeftButtonUp")
    b.art = b:CreateTexture(nil, "ARTWORK")
    b.art:SetAllPoints(b)
    TR.SetIcon(b.art)
    NS.Skin.IconBorder(b.art)
    b.hot = b:CreateTexture(nil, "HIGHLIGHT")
    b.hot:SetAllPoints(b)
    b.hot:SetBlendMode("ADD")
    b.hot:Hide()
    NS.SkinPaint(b.hot, paintHot)
    b:SetScript("OnClick", function() TR.Click() end)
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
--- the edge, y px down from its top, and its size; nil with no column or no room in it.
--- @return number|nil, number|nil, number|nil
function TR.Slot(pf)
    local tabs = Compat.EdgeColumn(pf, { [tab or false] = true }, WIN.SIDE_MAX)
    if #tabs == 0 then return nil end
    local size, gap = columnShape(tabs)
    local x = tabs[1].x
    for _, t in ipairs(tabs) do x = math.min(x, t.x) end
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

-- Lay the button in its slot in the side-tab column, else where the docked tree would start, at the
-- host's strata.
local function place(pf)
    local x, y, size = TR.Slot(pf)
    if not x then
        x, y, size = NS.RecipeTree.DockX(), NS.TreeChrome.TITLE_INSET, WIN.SIDE_DEFAULT
    end
    tab:ClearAllPoints()
    tab:SetPoint("TOPLEFT", pf, "TOPRIGHT", x, -y)
    tab:SetSize(size, size)
    tab:SetFrameStrata(Compat.FrameStrata(pf))
end

-- One recheck of the slot a moment after a show (another addon's tab may come up after ours).
local function recheck()
    if tab and tab:IsShown() and TR.Wanted() then place((host())) end
end

--- Show or hide the button for the current state (see the header), placing it when it shows.
function TR.Update()
    local want = TR.Wanted()
    if want and not tab then build() end
    if not tab then return end
    local was = tab:IsShown()
    if want then place((host())) end
    tab:SetShown(want)
    if want and not was and NS.addon and type(NS.addon.ScheduleTimer) == "function" then
        pcall(NS.addon.ScheduleTimer, NS.addon, recheck, WIN.SIDE_RECHECK)   -- a clock that will not read skips it
    end
end

--- The stand-down: the tab comes down with the addon.
function TR.Hide()
    if tab then tab:Hide() end
end
