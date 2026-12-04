local _, NS = ...
-- modules/TreePanel.lua — NS.TreePanel, the Recipe tree docked on the Professions window (the plan's
-- M5, the design's §6.3 and §6.4, the mockup's 2A), and the RECIPE_SELECTED sender.
--
-- HOW IT HANGS ON. Every stand-up registers one callback on the client's EventRegistry for
-- "ProfessionsRecipeListMixin.Event.OnRecipeSelected" (owner NS.TreePanel), and the stand-down
-- unregisters it. The callback reads the recipeInfo in either shape the registry may use,
-- (owner, recipeInfo, list) or (recipeInfo, list), sends RECIPE_SELECTED(recipeID), and the panel
-- follows that message. Attach() waits for Blizzard_Professions (EventUtil.ContinueOnAddOnLoaded)
-- and builds the panel. Nothing hooks CraftRecipe, CraftingPage:Init or ShowUIPanel, nothing
-- protected is called, and nothing is hooked on ProfessionsFrame itself.
--
-- WHERE IT SITS. The panel and its collapse tab are our own frames, parented to ProfessionsFrame
-- (so they show and hide with it and take its strata), anchored on its right edge. Other addons hang
-- side tabs there (ForeverCore, WhatsTraining): on every show of the panel and of the tab (so a
-- collapsed dock re-reads it too, each time the window opens) the window's shown children are read,
-- once at once and once more on the next frame (a tab another addon places from its own OnShow), and
-- the panel and the tab move past the widest one at that edge (Compat.RightEdgeTabs). A tab parented
-- elsewhere is not seen (smoke row TREE-6). The panel's show also repaints the tree (bags may have
-- changed while the window was closed), and a re-fired selection of the same recipe keeps its folds. The tab is a
-- narrow button on the edge (past those tabs); the panel hangs from the tab's right. The tab's
-- chevron points right while collapsed (open me) and left while open. Collapsing is for the session.
--
-- NOTHING IS WRITTEN TO A BLIZZARD FRAME: the offset, the collapse and the view live here. tree.dock
-- off hides the panel and the tab; the schematic's "Recipe tree ›" button (TREE_OPEN) then opens the
-- standalone window instead.

NS.TreePanel = NS.TreePanel or {}
local TP = NS.TreePanel
local L, C = NS.L, NS.Constants
local PANEL, LAYERS = C.TREE_PANEL, C.LAYERS
local Compat = NS.Compat

TP.SELECTED_EVENT = "ProfessionsRecipeListMixin.Event.OnRecipeSelected"

local panel, tab, view, pf
local requested = false   -- Attach() handed its build to EventUtil and it has not failed
local collapsed = false   -- the session's collapse
local offset = 0          -- how far past the window's edge other addons' tabs reach
local registered = false  -- the EventRegistry callback is in
local current             -- the recipe the panel follows
local painted = false     -- the panel's OnShow painted the tree during the current ApplySettings

local function running() return not NS.IsStoodDown() end
local function docked() return NS.GetSetting("tree.dock") == true end

-- ── placement ───────────────────────────────────────────────────────────────────────────────

--- Re-read the side tabs on the window's right edge and move the tab and the panel past them.
function TP:Reanchor()
    if not (tab and pf) then return end
    offset = Compat.RightEdgeTabs(pf, { [panel] = true, [tab] = true })
    tab:ClearAllPoints()
    tab:SetPoint("TOPLEFT", pf, "TOPRIGHT", offset + PANEL.GAP, PANEL.TAB_Y)
    panel:ClearAllPoints()
    panel:SetPoint("TOPLEFT", pf, "TOPRIGHT", offset + PANEL.GAP + PANEL.TAB_W, 0)
    panel:SetPoint("BOTTOMLEFT", pf, "BOTTOMRIGHT", offset + PANEL.GAP + PANEL.TAB_W, 0)
end

local function paintTab()
    if not tab then return end
    tab.chevron:SetTexture(NS.Icon("chevron-right"))
    if collapsed then
        tab.chevron:SetTexCoord(0, 1, 0, 1)
    else
        tab.chevron:SetTexCoord(1, 0, 0, 1)   -- mirrored: points left, "fold away"
    end
end

-- Whether the panel's tree is on screen (the view's loads and refreshes ask).
local function isOpen()
    return panel ~= nil and running() and docked() and not collapsed and Compat.Shown(pf) and panel:IsShown()
end

-- The tree on the followed recipe: a rebuild when it already shows it (folds kept), else a new root.
local function paintView()
    if not current then return end
    local root = view:Root()
    if root and root.recipeID == current then
        view:Refresh()
    else
        view:SetRoot({ recipeID = current })
    end
end

-- Re-read the edge now and once more on the next frame.
local function reanchorSoon()
    TP:Reanchor()
    NS.addon:ScheduleTimer(function() TP:Reanchor() end, 0)
end

--- Show or hide the panel and the tab from the dock setting, the collapse and the latch.
function TP:ApplySettings()
    if not panel then return end
    local on = running() and docked()
    painted = false
    tab:SetShown(on)
    panel:SetShown(on and not collapsed)   -- the client's OnShow may paint the tree here
    paintTab()
    if on and not collapsed and not painted then paintView() end
end

-- ── building ────────────────────────────────────────────────────────────────────────────────

local function buildTab()
    tab = CreateFrame("Button", nil, pf)
    tab:SetSize(PANEL.TAB_W, PANEL.TAB_H)
    tab:SetFrameLevel((tonumber(Compat.Call(pf, "GetFrameLevel")) or 0) + LAYERS.LEVEL.CONTENT)
    tab.chevron = tab:CreateTexture(nil, "ARTWORK")
    tab.chevron:SetSize(12, 12)
    tab.chevron:SetPoint("CENTER", tab, "CENTER", 0, 0)
    tab:SetScript("OnClick", function() TP:SetCollapsed(not collapsed) end)
    tab:SetScript("OnShow", function() reanchorSoon() end)
    NS.SkinPaint(tab, NS.Skin.Button)
end

local function buildPanel()
    panel = CreateFrame("Frame", nil, pf, "BackdropTemplate")
    panel:SetWidth(PANEL.WIDTH)
    panel:SetFrameLevel((tonumber(Compat.Call(pf, "GetFrameLevel")) or 0) + LAYERS.LEVEL.CONTENT)
    panel:EnableMouse(true)
    panel.title = panel:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    panel.title:SetPoint("TOPLEFT", panel, "TOPLEFT", C.TREE.PAD, -C.TREE.PAD)
    panel.title:SetText(L["Recipe tree"])
    panel.host = CreateFrame("Frame", nil, panel)
    panel.host:SetPoint("TOPLEFT", panel, "TOPLEFT", 0, -(C.TREE.PAD + 14))
    panel.host:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", 0, 0)
    view = NS.TreeView:Create(panel.host, { width = PANEL.WIDTH, isOpen = isOpen })
    view:Clear(L["Select a recipe to see its mats."])
    panel:SetScript("OnShow", function()
        reanchorSoon()
        if running() and docked() and not collapsed then
            paintView()
            painted = true
        end
    end)
    NS.SkinPaint(panel, function(p) NS.Skin.Shell(p, { noTopBar = true }) end)
end

--- Build the panel on ProfessionsFrame. Once; true when built.
--- @return boolean
function TP:Hook()
    if panel then return true end
    pf = Compat.ProfessionsFrame()
    if not pf then
        NS.Debug("Tree", "ProfessionsFrame not found: no docked panel")
        return false
    end
    buildTab()
    buildPanel()
    TP:Reanchor()
    TP:ApplySettings()
    NS.Debug("Tree", "docked panel attached")
    return true
end

--- Build once Blizzard_Professions has loaded (at once if it already has). Idempotent.
function TP:Attach()
    if panel or requested then return end
    requested = true
    local queued = Compat.ContinueOnAddOnLoaded("Blizzard_Professions", function()
        if not TP:Hook() then requested = false end
    end)
    if not queued then
        requested = false
        TP:Hook()
    end
end

-- ── the selection ───────────────────────────────────────────────────────────────────────────

-- The recipe id among a callback's arguments: the first table carrying a recipeID.
local function recipeIn(...)
    for i = 1, select("#", ...) do
        local v = select(i, ...)
        local id = type(v) == "table" and Compat.PlainNumber(Compat.Field(v, "recipeID"))
        if id then return id end
    end
    return nil
end

--- The list's OnRecipeSelected callback, in either shape: sends RECIPE_SELECTED(recipeID).
function TP.OnRecipeSelected(...)
    if not running() then return end
    local id = recipeIn(...)
    if id then NS.bus:SendMessage(NS.MSG.RECIPE_SELECTED, id) end
end

local function follow(_, recipeID)
    current = recipeID
    if panel and isOpen() then paintView() end
end

-- TREE_OPEN (the schematic's "Recipe tree ›" button): the docked panel, opened, on that recipe; with the
-- dock off or the window closed, the standalone window.
local function open(_, recipeID)
    if not running() then return end
    if panel and docked() and Compat.Shown(pf) then
        current = recipeID
        TP:SetCollapsed(false)   -- ApplySettings paints the tree on `current`, once
        return
    end
    NS.TreeWindow.ShowRecipe(recipeID)
end

function TP:SetCollapsed(on)
    collapsed = on == true
    TP:ApplySettings()
end

function TP:IsCollapsed() return collapsed end
function TP:Frame() return panel end
function TP:Tab() return tab end
function TP:View() return view end
function TP:Offset() return offset end
function TP:IsAttached() return panel ~= nil end
function TP.Current() return current end

-- ── wiring ──────────────────────────────────────────────────────────────────────────────────

local function selectionCallback(...) TP.OnRecipeSelected(...) end

local target = NS.NewBusTarget()
if target then
    target:RegisterMessage(NS.MSG.RECIPE_SELECTED, follow)
    target:RegisterMessage(NS.MSG.TREE_OPEN, open)
end

NS.STAND_DOWN = NS.STAND_DOWN or {}
NS.STAND_DOWN[#NS.STAND_DOWN + 1] = function()
    if registered then Compat.UnregisterCallback(TP.SELECTED_EVENT, TP) end
    registered = false
    TP:ApplySettings()
end
NS.STAND_UP = NS.STAND_UP or {}
NS.STAND_UP[#NS.STAND_UP + 1] = function()
    if not registered then registered = Compat.RegisterCallback(TP.SELECTED_EVENT, selectionCallback, TP) end
    TP:Attach()
    TP:ApplySettings()
end
