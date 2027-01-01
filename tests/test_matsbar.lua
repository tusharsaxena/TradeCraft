-- tests/test_matsbar.lua — the mats bar (the plan's M6): NS.MatsBar (modules/MatsBar.lua: the model
-- from a bag scan, the host frame, its switch and verb, the Master controls' visibility, scale,
-- opacity and lock, the reset position, the slot clicks and the hidden list), the slot tooltip and the
-- Mats bar settings page. Review Focus 2's "uncached item" for the bar is here, and MA-03's account-wide
-- model (ranks by the Locations order, totals, away mats, HOLDINGS_CHANGED). The bar, the grid and
-- the flyout are tests/test_matsbar_layout.lua's; the slot's look, the backdrop and the drag strip
-- tests/test_matsbar_look.lua's. The fixture is tests/matsbar_env.lua's.
local T = _G.TC_TEST
local test, assertEqual, assertTrue, assertFalse = T.test, T.assertEqual, T.assertTrue, T.assertFalse
local E = dofile("tests/matsbar_env.lua")
local bags, HELD = E.bags, E.HELD
local HERB_A, HERB_B, CLOTH, STONE, SWORD, keys = E.HERB_A, E.HERB_B, E.CLOTH, E.STONE, E.SWORD, E.keys

-- ── the scaffold's cases: the switch, the Master controls ───────────────────────────────────

test("mats bar: the model is empty with empty bags, so a locked bar hides", function()
    local NS = T.enableAddon()
    assertEqual(#NS.MatsBar.Model(), 0)
    assertFalse(NS.MatsBar.IsShown())
end)

test("mats bar: unlocked, it stays on screen to be placed, its drag strip shown", function()
    local NS = T.enableAddon()
    NS.SetByPath("locked", false)
    assertTrue(NS.MatsBar.IsShown())
    local h = NS.MatsBar.Frame().handle
    assertTrue(h == nil or h:IsShown(), "the drag strip shows")
    NS.SetByPath("locked", true)
    assertFalse(NS.MatsBar.IsShown())
end)

test("mats bar: `/tc bar` flips bar.enabled through the seam", function()
    local NS = T.enableAddon()
    NS.Slash:OnSlash("bar")
    assertEqual(NS.GetSetting("bar.enabled"), false)
    NS.Slash:OnSlash("bar")
    assertEqual(NS.GetSetting("bar.enabled"), true)
end)

test("mats bar: visibility follows combat", function()
    local NS, _, m = T.enableAddon()
    NS.SetByPath("locked", false)
    NS.SetByPath("visibility", "inCombat")
    assertFalse(NS.MatsBar.IsShown(), "out of combat")
    m.inCombat = true
    NS.addon:OnMatsBarCombat("PLAYER_REGEN_DISABLED")
    assertTrue(NS.MatsBar.IsShown(), "in combat")
    NS.SetByPath("visibility", "never")
    assertFalse(NS.MatsBar.IsShown(), "never")
end)

test("mats bar: the combat-start edge counts before lockdown begins (events-frames-taint-§2)", function()
    -- red under: InCombatLockdown() read inside PLAYER_REGEN_DISABLED, where it is still false
    local NS, _, m = T.enableAddon()
    NS.SetByPath("locked", false)
    NS.SetByPath("visibility", "inCombat")
    m.inCombat = false
    m.__fireEvent("PLAYER_REGEN_DISABLED")
    assertTrue(NS.MatsBar.IsShown(), "inCombat: shown at the combat-start edge")
    m.__fireEvent("PLAYER_REGEN_ENABLED")
    assertFalse(NS.MatsBar.IsShown(), "inCombat: hidden once combat ends")
    NS.SetByPath("visibility", "outOfCombat")
    assertTrue(NS.MatsBar.IsShown(), "outOfCombat: shown out of combat")
    m.__fireEvent("PLAYER_REGEN_DISABLED")
    assertFalse(NS.MatsBar.IsShown(), "outOfCombat: hidden at the combat-start edge")
    m.__fireEvent("PLAYER_REGEN_ENABLED")
    assertTrue(NS.MatsBar.IsShown(), "outOfCombat: back after combat")
end)

test("mats bar: scale and opacity from the Master controls", function()
    local NS = T.enableAddon()
    NS.SetByPath("locked", false)
    local f = NS.MatsBar.Frame()
    local scale, alpha
    f.SetScale = function(_, v) scale = v end
    f.SetAlpha = function(_, v) alpha = v end
    NS.SetByPath("scale", 1.5)
    NS.SetByPath("alpha", 0.5)
    assertEqual(scale, 1.5)
    assertEqual(alpha, 0.5)
end)

test("mats bar: reset position forgets the drop point", function()
    local NS = T.enableAddon()
    NS.SetByPath("locked", false)
    NS.db.profile.bar.point = { "TOPLEFT", "TOPLEFT", 10, -10 }
    NS.MatsBar.ResetPosition()
    assertEqual(NS.db.profile.bar.point, nil)
end)

test("mats bar: SetLayout writes bar.layout and refuses a bad value", function()
    local NS = T.enableAddon()
    assertTrue(NS.MatsBar.SetLayout("grid"))
    assertEqual(NS.GetSetting("bar.layout"), "grid")
    assertFalse(NS.MatsBar.SetLayout("ring"))
    assertTrue(NS.MatsBar:SetLayout("bar"), "the plan's colon form works too")
    assertEqual(NS.GetSetting("bar.layout"), "bar")
end)

-- ── the model (the plan's M6 Step 1) ────────────────────────────────────────────────────────

test("mats bar: held-only model, stacks summed, non-mats and empty categories left out", function()
    local B = bags(HELD)
    local model = B.model()
    assertEqual(keys(model), "Herb,Cloth", "held categories only, in the default order")
    local herb = B.cat("Herb")
    assertEqual(herb.total, 45, "two stacks of one herb are summed")
    assertEqual(#herb.items, 2)
    assertEqual(B.cat("Cloth").total, 8)
    assertEqual(B.cat("Stone"), nil, "a category with nothing held is dropped")
    for _, c in ipairs(model) do
        for _, it in ipairs(c.items) do assertTrue(it.itemID ~= SWORD, "a weapon is not a mat") end
    end
end)

test("mats bar: category order from profile", function()
    local B = bags(HELD)
    local order = {}
    for i, k in ipairs(B.NS.Constants.CATEGORIES) do order[i] = k end
    table.remove(order, 5)                -- Cloth
    table.insert(order, 1, "Cloth")
    assertTrue(B.NS.SetByPath("bar.order", order), "a full permutation is accepted")
    assertEqual(keys(B.model()), "Cloth,Herb")
    assertFalse(B.NS.SetByPath("bar.order", { "Herb", "Herb" }), "a list that is not a permutation is refused")
    assertFalse(B.NS.SetByPath("bar.order", { "Herb", "Nope" }), "an unknown key is refused")
    B.NS.MatsBar.MoveCategory("Herb", -1)
    assertEqual(keys(B.model()), "Herb,Cloth", "MoveCategory moves one place up through the seam")
    assertEqual(B.NS.GetSetting("bar.order")[1], "Herb")
    assertFalse(B.NS.MatsBar.MoveCategory("Herb", -1), "the first cannot move up")
end)

test("mats bar: a stored order missing categories still lists every held one", function()
    local B = bags(HELD)
    B.NS.db.profile.bar.order = { "Cloth" }   -- an older or hand-edited list
    B.bump()
    assertEqual(keys(B.model()), "Cloth,Herb", "the missing keys follow in the default order")
end)

test("mats bar: top item is most-held, items listed most-held first", function()
    local B = bags(HELD)
    local herb = B.cat("Herb")
    assertEqual(herb.top.itemID, HERB_B)
    assertEqual(herb.top.n, 30)
    assertEqual(herb.items[1].itemID, HERB_B)
    assertEqual(herb.items[2].itemID, HERB_A)
    assertEqual(herb.items[2].n, 15)
end)

test("mats bar: hidden items excluded, and unhiding brings them back", function()
    local B = bags(HELD)
    assertTrue(B.NS.MatsBar.HideItem(HERB_B))
    assertEqual(B.NS.GetSetting("bar.hidden")[HERB_B], true, "written to bar.hidden through the seam")
    local herb = B.cat("Herb")
    assertEqual(herb.total, 15)
    assertEqual(herb.top.itemID, HERB_A)
    B.NS.MatsBar.HideItem(HERB_A)
    assertEqual(B.cat("Herb"), nil, "a category whose every item is hidden is dropped")
    B.NS.MatsBar.UnhideItem(HERB_A)
    B.NS.MatsBar.UnhideItem(HERB_B)
    assertEqual(B.cat("Herb").total, 45)
    assertFalse(B.NS.SetByPath("bar.hidden", { [HERB_A] = "yes" }), "a hidden list keyed by id to true only")
end)

test("mats bar: the model re-reads the bags after BAGS_CHANGED", function()
    local B = bags({ { CLOTH, 8 } })
    assertEqual(keys(B.model()), "Cloth")
    B.slots[#B.slots + 1] = { HERB_A, 3 }
    assertEqual(keys(B.model()), "Cloth", "cached for the bag generation")
    B.bump()
    assertEqual(keys(B.model()), "Herb,Cloth", "a new generation scans again")
end)

-- ── owner ruling 8: the slot tooltip is the game's item tooltip ─────────────────────────────

test("mats bar: a slot tooltip is the game item tooltip (SetItemByID on GameTooltip, placed beside the bar) with no TradeCraft block, then the shopping-list need, then one hint line", function()
    -- red under: the v0.1.0 Ka0s line tooltip, the TradeCraft block written on our own slot (the window
    -- redo's spec 6), the need missing, or the three v0.2.0 hint lines; or a placement over the
    -- neighboring slots
    local B = bags(HELD)
    local NS, L = B.NS, B.NS.L
    local Tip = B.m.LibStub("LibKa0s-Tooltip-1.0")
    local placed, real = nil, Tip.PlaceOr
    Tip.PlaceOr = function(tip, el, kind, group, ...)
        placed = { tip = tip, el = el, kind = kind, group = group }
        return real(tip, el, kind, group, ...)
    end
    NS.Shopping.List = function() return { { itemID = HERB_B, n = 4, need = 4, ["for"] = {} } } end
    NS.SetByPath("bar.layout", "grid")
    local slot = B.slotFor(HERB_B)
    slot:__fire("OnEnter")
    local tip = B.m.GameTooltip
    assertEqual(tip.items[#tip.items], HERB_B, "SetItemByID on GameTooltip")
    assertTrue(tip:GetOwner() == slot, "owned by the slot")
    assertTrue(placed and placed.tip == tip and placed.el == slot, "placed through the library")
    assertEqual(placed.group, NS.MatsBar.Frame(), "beside the whole bar")
    assertTrue(NS.db.profile.tooltip.enabled, "the block is on for the rest of the game")
    local want = { "Amberweed", L["Shopping list: need %d more"]:format(4),
                   L["Click: where it's used · Shift-click: link · Alt-click: hide · Right-click: menu"] }
    assertEqual(table.concat(tip.lines, " / "), table.concat(want, " / "), "the item, the need, one hint")
    slot:__fire("OnLeave")
    assertFalse(tip:IsShown(), "the leave hides it")
    -- a flyout slot: beside the bar and its open flyout
    NS.SetByPath("bar.layout", "bar")
    NS.MatsBar.Icons()[1]:__fire("OnEnter")
    local fslot = B.slotFor(HERB_B)
    fslot:__fire("OnEnter")
    Tip.PlaceOr = real
    local g = placed.group
    assertTrue(type(g) == "table" and g[1] == NS.MatsBar.Frame() and g[2] == NS.MatsBarBar.Flyout(),
        "beside the bar and its open flyout, the bar first")
end)

test("mats bar: a slot the shopping list does not need says what is held, block on or off", function()
    -- red under: a slot tooltip with no need line when nothing is on the shopping list, or one whose
    -- lines change with the tooltip.enabled switch (the block is never on our own slots)
    for _, enabled in ipairs({ true, false }) do
        local B = bags(HELD)
        local NS, L = B.NS, B.NS.L
        NS.SetByPath("tooltip.enabled", enabled)
        NS.SetByPath("bar.layout", "grid")
        B.slotFor(HERB_B):__fire("OnEnter")
        local want = { "Amberweed", L["Held: %d"]:format(30), L["Click: where it's used · Shift-click: link · Alt-click: hide · Right-click: menu"] }
        assertEqual(table.concat(B.m.GameTooltip.lines, " / "), table.concat(want, " / "), "enabled " .. tostring(enabled))
    end
end)

test("mats bar: an uncached slot item refills on GET_ITEM_INFO_RECEIVED while hovered", function()
    -- red under: a slot tooltip stuck on "Loading item N", or one that refills after the pointer left
    local B = bags(HELD)
    local NS, L = B.NS, B.NS.L
    NS.SetByPath("bar.layout", "grid")
    local slot = B.slotFor(HERB_B)
    B.names[HERB_B] = nil
    slot:__fire("OnEnter")
    local tip = B.m.GameTooltip
    assertEqual(tip.lines[1], L["Loading item %d"]:format(HERB_B), "loading")
    local items = #tip.items
    B.names[HERB_B] = "Amberweed"
    B.m.__fireEvent("GET_ITEM_INFO_RECEIVED", HERB_B, true)
    assertEqual(#tip.items, items + 1, "refilled through SetItemByID")
    assertEqual(tip.lines[1], "Amberweed")
    assertEqual(tip.lines[#tip.lines], L["Click: where it's used · Shift-click: link · Alt-click: hide · Right-click: menu"], "with its extras")
    slot:__fire("OnLeave")
    B.m.__fireEvent("GET_ITEM_INFO_RECEIVED", HERB_B, true)
    assertEqual(#tip.items, items + 1, "no refill once the pointer left")
end)

test("mats bar: a client refresh of a slot's item tooltip keeps its extras, the hint still last", function()
    -- red under: extras added only after ShowItem's own SetItemByID, so the client's refresh (its
    -- TOOLTIP_DATA_UPDATE re-running the item fill and the post calls, never our AddLines) drops them
    local B = bags(HELD)
    local NS, L = B.NS, B.NS.L
    NS.Shopping.List = function() return { { itemID = HERB_B, n = 4, need = 4, ["for"] = {} } } end
    NS.SetByPath("bar.layout", "grid")
    local slot = B.slotFor(HERB_B)
    slot:__fire("OnEnter")
    local tip = B.m.GameTooltip
    local before = #tip.lines
    tip:SetItemByID(HERB_B)   -- the client's own refill, no ShowItem
    assertEqual(#tip.lines, before, "the same lines after the refresh: " .. table.concat(tip.lines, " / "))
    assertFalse(B.tipHas(NS.Constants.BRAND_SHORT), "no block on the refresh either")
    assertTrue(B.tipHas(L["Shopping list: need %d more"]:format(4)), "the need again")
    assertEqual(B.tipCount(L["Click: where it's used"]), 1, "the hint once")
    assertEqual(tip.lines[#tip.lines], L["Click: where it's used · Shift-click: link · Alt-click: hide · Right-click: menu"], "and still last")
    slot:__fire("OnLeave")
    tip:SetItemByID(HERB_B)
    assertEqual(B.tipCount(L["Click: where it's used"]), 0, "no extras once the slot let the tooltip go")
end)

test("mats bar: the slot's extra lines wrap, its click hints stay one line", function()
    -- red under: AddLine without the wrap flag, so a long extra line stretches the item tooltip
    local B = bags(HELD)
    local NS, L = B.NS, B.NS.L
    NS.SetByPath("tooltip.enabled", false)
    NS.SetByPath("bar.layout", "grid")
    local tip = B.m.GameTooltip
    local wraps, add = {}, tip.AddLine
    rawset(tip, "AddLine", function(self, text, r, g, b, wrap)
        wraps[tostring(text)] = wrap
        return add(self, text, r, g, b, wrap)
    end)
    B.slotFor(HERB_B):__fire("OnEnter")
    assertEqual(wraps[L["Held: %d"]:format(30)], true, "an extra line wraps")
    assertEqual(wraps[L["Click: where it's used · Shift-click: link · Alt-click: hide · Right-click: menu"]], false, "the hint line stays one line")
end)

test("mats bar: an uncached slot item is asked for once however often its slot is hovered", function()
    -- red under: Compat.RequestItem on every show of an uncached item
    local B = bags(HELD)
    B.NS.SetByPath("bar.layout", "grid")
    local slot = B.slotFor(HERB_B)
    B.names[HERB_B] = nil
    local before = #B.requested
    for _ = 1, 3 do
        slot:__fire("OnEnter")
        slot:__fire("OnLeave")
    end
    local asked = 0
    for i = before + 1, #B.requested do if B.requested[i] == HERB_B then asked = asked + 1 end end
    assertEqual(asked, 1, "one request for three hovers")
end)

-- ── the clicks ──────────────────────────────────────────────────────────────────────────────

test("mats bar: a slot click opens the Recipe Tree's mat view, the mat as the only band and the card on Used in; Shift-click still links and Alt-click still hides", function()
    -- red under: the slot opening the retired Mats tree, the Recipe tree on the mat's crafting tree
    -- rather than its mat view, the card left on Sources, or the slot's hint still naming the Mats tree
    local B = bags(HELD)
    local NS, L = B.NS, B.NS.L
    NS.SetByPath("bar.layout", "grid")
    local RT = NS.RecipeTree
    NS.MatsBar.Slots()[1]:__fire("OnClick", "LeftButton")
    assertTrue(RT.IsShown(), "the Recipe tree opened")
    local root = RT.Root()
    assertTrue(root.itemID == HERB_B and root.mat == true, "on the mat view of the slot's item")
    local view = RT.View()
    assertEqual(#view:Rows(), 1, "the mat is the only row")
    assertTrue(NS.TreeRows.IsBand(view, view:Rows()[1].node), "drawn as a band")
    assertEqual(NS.TreeCard.Tab(view), "usedIn", "the card on Used in")
    assertFalse(RT.IsFollowing(), "pinned")
    local extras = NS.MatsBarSlot.TooltipExtras({ itemID = HERB_B, n = 30 })
    assertEqual(extras[2].left, L["Click: where it's used · Shift-click: link · Alt-click: hide · Right-click: menu"],
        "the slot's hint names the new route")
    RT.Hide()
    B.shift = true
    NS.MatsBar.Slots()[1]:__fire("OnClick", "LeftButton")
    B.shift = false
    assertEqual(#B.links, 1, "Shift-click still links")
    assertFalse(RT.IsShown(), "and opens nothing")
    B.alt = true
    NS.MatsBar.Slots()[1]:__fire("OnClick", "LeftButton")
    B.alt = false
    assertEqual(NS.GetSetting("bar.hidden")[HERB_B], true, "Alt-click still hides")
    assertFalse(RT.IsShown(), "and opens nothing")
end)

test("mats bar: Shift+click links the item, Alt+click hides it", function()
    local B = bags(HELD)
    B.NS.SetByPath("bar.layout", "grid")
    B.shift = true
    B.NS.MatsBar.Slots()[1]:__fire("OnClick", "LeftButton")
    B.shift = false
    assertEqual(#B.links, 1)
    assertTrue(B.links[1]:find("|Hitem:" .. HERB_B, 1, true) ~= nil, "the item's link")
    assertFalse(B.NS.RecipeTree.IsShown(), "a link opens nothing")
    B.alt = true
    B.NS.MatsBar.Slots()[1]:__fire("OnClick", "LeftButton")
    B.alt = false
    assertEqual(B.NS.GetSetting("bar.hidden")[HERB_B], true)
    assertEqual(#B.NS.MatsBar.Slots(), 2, "the bar rebuilt without it")
end)

test("mats bar: a right or middle click takes no left-click action", function()
    -- red under: any button acting as a plain left click (a right-click opens the slot's menu:
    -- tests/test_matsbar_items.lua)
    local B = bags(HELD)
    B.NS.SetByPath("bar.layout", "grid")
    B.NS.MatsBar.Slots()[1]:__fire("OnClick", "RightButton")
    B.NS.MatsBar.Slots()[1]:__fire("OnClick", "MiddleButton")
    assertFalse(B.NS.RecipeTree.IsShown(), "no tree opened")
    B.NS.SetByPath("bar.layout", "bar")
    B.NS.SetByPath("bar.flyout", "click")
    B.NS.MatsBar.Icons()[1]:__fire("OnClick", "RightButton")
    local fly = B.NS.MatsBarBar.Flyout()
    assertTrue(fly == nil or not fly:IsShown(), "no flyout toggled")
end)

test("mats bar: Shift+click says why it cannot link (no chat box, or the item still loading)", function()
    -- red under: a silent Shift+click
    local B = bags(HELD)
    B.NS.SetByPath("bar.layout", "grid")
    B.m.ChatEdit_InsertLink = function() return false end
    local printed = #B.m.__printed()
    B.shift = true
    B.NS.MatsBar.Slots()[1]:__fire("OnClick", "LeftButton")
    local out = B.m.__printed()
    assertEqual(#out, printed + 1, "one line printed")
    assertTrue(tostring(out[#out]):find("chat box", 1, true) ~= nil, "it says to open the chat box")
    B.names[HERB_B] = nil
    local asked = #B.requested
    B.NS.MatsBar.Slots()[1]:__fire("OnClick", "LeftButton")
    B.shift = false
    out = B.m.__printed()
    assertEqual(#out, printed + 2)
    assertTrue(tostring(out[#out]):find("still loading", 1, true) ~= nil, "it says the item is loading")
    assertEqual(#B.requested, asked + 1, "and asks for the item")
end)

test("mats bar: a click in combat still works (no secure template, nothing protected)", function()
    local B = bags(HELD)
    B.NS.SetByPath("bar.layout", "grid")
    B.m.inCombat = true
    B.NS.MatsBar.Slots()[1]:__fire("OnClick", "LeftButton")
    assertTrue(B.NS.RecipeTree.IsShown(), "the mat view opens in combat")
    for _, made in ipairs(B.made) do
        assertTrue(not tostring(made.template or ""):find("Secure", 1, true), "no secure template: " .. tostring(made.template))
    end
    B.m.inCombat = false
end)

-- ── Review Focus 2: an uncached item ────────────────────────────────────────────────────────

test("mats bar: uncached item renders a placeholder, asks once and refreshes on ITEM_DATA_LOAD_RESULT", function()
    local B = bags({ { HERB_A, 4 } })
    B.names[HERB_A], B.icons[HERB_A] = nil, nil
    B.NS.SetByPath("bar.layout", "grid")
    local slot = B.NS.MatsBar.Slots()[1]
    assertEqual(slot.icon:GetTexture(), B.NS.TreeModel.PLACEHOLDER_ICON, "a placeholder icon")
    B.NS.MatsBar.Refresh()
    assertEqual(#B.requested, 1, "the item's data is asked for once")
    assertEqual(B.requested[1], HERB_A)
    B.names[HERB_A], B.icons[HERB_A] = "Bitterleaf", 777
    B.m.__fireEvent("ITEM_DATA_LOAD_RESULT", HERB_A, true)
    B.m.__fireTimers()
    assertEqual(B.NS.MatsBar.Slots()[1].icon:GetTexture(), 777, "repainted once the data arrived")
    local ok = pcall(function() B.m.__fireEvent("ITEM_DATA_LOAD_RESULT", 990999, false) end)
    assertTrue(ok, "an unrelated or failed load raises nothing")
end)

-- ── test mode ───────────────────────────────────────────────────────────────────────────────

test("mats bar: test mode sample data replaces the bags and shows the strip", function()
    local B = bags(HELD)
    B.NS.ToggleTestMode()
    local model = B.model()
    assertEqual(#model, #B.NS.TestMode.BarModel(), "the sample")
    assertEqual(model[1].key, B.NS.TestMode.BarModel()[1].key)
    assertEqual(#B.NS.MatsBar.Icons(), #model)
    local strip = B.NS.MatsBar.Frame().strip
    assertTrue(strip == nil or strip:IsShown())
    B.NS.ToggleTestMode()
    assertEqual(keys(B.model()), "Herb,Cloth", "back to the bags")
end)

test("mats bar: stand-down hides the bar and its flyout", function()
    local B = bags(HELD)
    B.NS.MatsBar.Icons()[1]:__fire("OnEnter")
    B.NS.SetByPath("enabled", false)
    assertFalse(B.NS.MatsBar.IsShown())
    local fly = B.NS.MatsBarBar.Flyout()
    assertTrue(fly == nil or not fly:IsShown(), "the flyout is down too")
end)


-- ── the settings page: General, Layout, Look, Counts and names, Items and Order ─────────────────────────

-- Render the Mats Bar page on its tab `tab` (default Order): tests/matsbar_env.lua's.
local renderListsTab = E.renderTab

-- A rendered tab's labels and subsection headings in the order they were made: a heading reads
-- "# <text>", a labeled control its label.
local function drawnOrder(view)
    local out = {}
    for _, w in ipairs(view.made) do
        if w.type == "Heading" and type(w.text) == "string" and w.text ~= "" then out[#out + 1] = "# " .. w.text
        elseif type(w.labelText) == "string" and w.labelText ~= "" then out[#out + 1] = w.labelText end
    end
    return out
end

local function indexOf(list, value)
    for i, v in ipairs(list) do if v == value then return i end end
end

-- Every row the window redo's R5 adds to the Mats Bar page (the plan's bar schema paths).
local R5_ROWS = {
    "bar.grow", "bar.wrapAfter", "bar.wrapGrow", "bar.padding",
    "bar.flyGrow", "bar.flyColumnMax", "bar.flyCols", "bar.flySort", "bar.flyScale", "bar.flyGap",
    "bar.flyCloseDelay",
    "bar.backdrop", "bar.backdropColor", "bar.backdropColorFromSkin", "bar.border", "bar.borderColor",
    "bar.borderColorFromSkin", "bar.borderSize",
    "bar.fadeAlpha", "bar.show", "bar.combatAlpha",
    "bar.slotBorder", "bar.iconZoom", "bar.countPoint", "bar.labelText", "bar.labelPoint", "bar.labelSize",
    "bar.accents",
}

test("mats bar settings: the page has General, Layout, Look, Counts and names, Items and Order tabs, and every new row is a schema row with a default", function()
    -- red under: the numbers and names left on Look, past 12 rows a section (options-ui-§34; the
    -- 2026-12-30 settings review's D-8),
    -- v0.2.0's one-group page (Mats bar, Look, Order and hidden mats), the window redo's
    -- four tabs with the page's switch on Layout (settings rework D-3), a new setting with no row or no
    -- default, bar.orientation kept beside bar.grow, or Scale and Opacity missing from the tabs they
    -- are drawn on
    local B = bags(HELD)
    local NS, L = B.NS, B.NS.L
    local groups, seen = {}, {}
    for _, row in ipairs(NS.SchemaForPage("bar")) do
        if not seen[row.group] then
            seen[row.group] = true
            groups[#groups + 1] = row.group
        end
    end
    assertEqual(table.concat(groups, ","),
        table.concat({ L["General"], L["Layout"], L["Look"], L["Counts and names"], L["Items"], L["Order"] }, ","),
        "six tabs, General first (options-ui-§13, §14)")
    for _, path in ipairs(R5_ROWS) do
        local row = NS.FindSchemaRow(path)
        assertTrue(row ~= nil and row.page == "bar", path .. " is a Mats bar row")
        assertTrue(row.default ~= nil, path .. " has a default")
        assertTrue(NS.__schemaLib.SameValue(NS.GetSetting(path), row.default), path .. " reads its default")
    end
    assertEqual(NS.FindSchemaRow("bar.orientation"), nil, "orientation is folded into bar.grow")
    local general = renderListsTab(B, L["General"])
    for _, label in ipairs({ L["Show the mats bar"], L["When the bar shows"], L["Combat opacity (%)"],
        L["Faded opacity (%)"] }) do
        assertTrue(general.labeled(label) ~= nil, "General draws " .. label)
    end
    assertTrue(general.labeled(NS.FindSchemaRow("alpha").label) ~= nil, "General draws the Master controls' Opacity")
    local layout = renderListsTab(B, L["Layout"])
    for _, label in ipairs({ L["Growth direction"], L["Buttons before wrap (0 = never)"], L["Wrap growth direction"], L["Padding (px)"],
        L["Flyout growth direction"], L["Maximum items in one column"], L["Items per row after that"], L["Close delay (seconds)"] }) do
        assertTrue(layout.has(label), "Layout draws " .. label)
    end
    assertEqual(layout.labeled(L["Show the mats bar"]), nil, "the page's switch left Layout")
    local scale = layout.labeled(NS.FindSchemaRow("scale").label)
    assertTrue(scale ~= nil, "Layout draws the Master controls' Scale")
    scale:__fire("OnValueChanged", 1.25)
    scale:__fire("OnMouseUp", 1.25)
    assertEqual(NS.GetSetting("scale"), 1.25, "and it writes the Master controls' path")
    local look = renderListsTab(B, L["Look"])
    for _, label in ipairs({ L["Show bar backdrop"], L["Backdrop color"], L["Show bar border"], L["Border color"],
        L["Border thickness (px, 0 = the skin's)"], L["Slot border color"], L["Border style"], L["Background color"], L["Icon zoom (%)"] }) do
        assertTrue(look.has(label), "Look draws " .. label)
    end
    local names = renderListsTab(B, L["Counts and names"])
    for _, label in ipairs({ L["Show counts"], L["Gray a 0 held only elsewhere"], L["Count position"], L["Total position"],
        L["Show category names"], L["Label text"], L["Label position"], L["Label font size"], L["Category accents"] }) do
        assertTrue(names.has(label), "Counts and names draws " .. label)
        assertFalse(look.has(label), "and Look no longer does: " .. label)
    end
    for _, label in ipairs({ L["When the bar shows"], L["Combat opacity (%)"], L["Faded opacity (%)"],
        NS.FindSchemaRow("alpha").label }) do
        assertEqual(look.labeled(label), nil, "Look no longer draws " .. label)
    end
    local wrap = NS.FindSchemaRow("bar.wrapGrow")
    local function wraps()
        local out = {}
        for _, v in ipairs(type(wrap.values) == "function" and wrap.values() or wrap.values) do out[#out + 1] = v.value end
        return table.concat(out, ",")
    end
    assertEqual(wraps(), "down,up", "a bar growing sideways wraps down or up")
    NS.SetByPath("bar.grow", "down")
    assertEqual(wraps(), "right,left", "a bar growing downward wraps right or left")
    assertTrue(wraps():find(NS.GetSetting("bar.wrapGrow"), 1, true) ~= nil,
        "the stored wrap is brought across the new grow, so the dropdown shows one of its values")
    assertEqual(NS.GetSetting("bar.wrapGrow"), NS.MatsBar.Look().wrapGrow, "the panel and the bar agree")
end)

test("mats bar settings: every row but Show the mats bar is dimmed while the bar is off; each layout's own rows switch with it", function()
    -- red under: a Look row whose own disabledIf replaced the bar-off one (M.with), wrap and flyout
    -- rows that only dim under the grid, which neither wraps nor opens a flyout, or the grid's sort
    -- left drawn under the bar (options-ui-§22: hidden, not dimmed; settings rework S-1)
    local B = bags(HELD)
    local NS = B.NS
    local function dimmed(path)
        local row = NS.FindSchemaRow(path)
        return type(row.disabledIf) == "function" and row.disabledIf(row) == true
    end
    NS.SetByPath("bar.enabled", false)
    for _, row in ipairs(NS.SchemaForPage("bar")) do
        if row.path and row.path ~= "bar.enabled" and row.type ~= "map" then
            assertTrue(dimmed(row.path), row.path .. " is dimmed while the bar is off")
        end
    end
    NS.SetByPath("bar.enabled", true)
    assertFalse(dimmed("bar.flyGrow"), "the bar layout's flyout rows are live")
    for _, path in ipairs({ "bar.wrapAfter", "bar.wrapGrow", "bar.flyout", "bar.flyGrow", "bar.flyColumnMax",
        "bar.flyCols", "bar.flySort", "bar.flyScale", "bar.flyGap", "bar.flyCloseDelay" }) do
        local when = NS.FindSchemaRow(path).shownWhen
        assertTrue(type(when) == "table" and when.path == "bar.layout" and when.equals == "bar",
            path .. " is shown under the bar layout only")
    end
    local sort = NS.FindSchemaRow("bar.gridSort").shownWhen
    assertTrue(type(sort) == "table" and sort.path == "bar.layout" and sort.equals == "grid",
        "the grid's sort is shown under the grid only")
    NS.SetByPath("bar.layout", "grid")
    assertFalse(dimmed("bar.flyGrow"), "a hidden row is not dimmed by the layout as well")
    NS.SetByPath("bar.wrapAfter", 0)
    NS.SetByPath("bar.layout", "bar")
    assertTrue(dimmed("bar.wrapGrow"), "Wrap growth direction still dims at Buttons before wrap 0 (a boolean-style dependency)")
end)

test("mats bar settings: Layout draws only the rows its layout uses, and the Scale mirror once after the last of Bar", function()
    -- red under: the Flyout block, Buttons before wrap or Wrap growth direction drawn under the grid, Sort the
    -- grid drawn under the bar (options-ui-§22; settings rework S-1, amendment 3), or the Scale mirror
    -- (afterSubgroup[Bar]) lost or drawn twice once the subsection's last declared row is hidden
    local B = bags(HELD)
    local NS, L = B.NS, B.NS.L
    local scaleLabel = NS.FindSchemaRow("scale").label
    local barOnly = { L["Buttons before wrap (0 = never)"], L["Wrap growth direction"], L["Opens on"], L["Flyout growth direction"],
        L["Maximum items in one column"], L["Items per row after that"], L["Sort the flyout"], L["Flyout scale (%)"], L["Flyout spacing (px)"],
        L["Close delay (seconds)"] }
    local function count(order, value)
        local n = 0
        for _, v in ipairs(order) do if v == value then n = n + 1 end end
        return n
    end
    local function layoutUnder(layout)
        NS.SetByPath("bar.layout", layout)
        return drawnOrder(renderListsTab(B, L["Layout"]))
    end
    local bar = layoutUnder("bar")
    for _, label in ipairs(barOnly) do assertTrue(indexOf(bar, label) ~= nil, "the bar layout draws " .. label) end
    assertEqual(indexOf(bar, L["Sort the grid"]), nil, "the bar layout hides Sort the grid")
    assertEqual(count(bar, scaleLabel), 1, "bar: Scale drawn once")
    assertEqual(indexOf(bar, scaleLabel), indexOf(bar, L["Padding (px)"]) + 1, "bar: Scale follows Padding, the last row drawn")
    assertEqual(indexOf(bar, "# " .. L["Flyout"]), indexOf(bar, scaleLabel) + 1, "bar: then the Flyout block")
    local grid = layoutUnder("grid")
    for _, label in ipairs(barOnly) do assertEqual(indexOf(grid, label), nil, "the grid hides " .. label) end
    assertEqual(indexOf(grid, "# " .. L["Flyout"]), nil, "the grid hides the Flyout heading")
    assertTrue(indexOf(grid, L["Sort the grid"]) ~= nil, "the grid draws Sort the grid")
    assertEqual(count(grid, scaleLabel), 1, "grid: Scale drawn once")
    assertEqual(indexOf(grid, scaleLabel), indexOf(grid, L["Sort the grid"]) + 1, "grid: Scale follows Sort the grid")
    assertEqual(grid[#grid], scaleLabel, "grid: Scale is the tab's last control")
end)

test("mats bar settings: General leads with the unheaded switch, then Visibility; Look and Layout keep their subsections", function()
    -- red under: Show the mats bar under a heading or off the General tab (options-ui-§7, §14), the
    -- Opacity mirror still hooked to Backdrop and border, a Colors or When to show subsection left on
    -- Look, or Category accents split from the Slots rows it colors (settings rework D-1, D-2, D-5)
    local B = bags(HELD)
    local NS, L = B.NS, B.NS.L
    local alpha = NS.FindSchemaRow("alpha").label
    local general = drawnOrder(renderListsTab(B, L["General"]))
    assertEqual(table.concat(general, " | "), table.concat({ L["Show the mats bar"], "# " .. L["Visibility"],
        L["When the bar shows"], L["Combat opacity (%)"], L["Faded opacity (%)"], alpha }, " | "),
        "the switch first, unheaded, then Visibility with the Opacity mirror last")
    local look = drawnOrder(renderListsTab(B, L["Look"]))
    local headings = {}
    for _, v in ipairs(look) do if v:sub(1, 2) == "# " then headings[#headings + 1] = v:sub(3) end end
    assertEqual(table.concat(headings, ","),
        table.concat({ L["Backdrop and border"], L["Flyout"], L["Slots"] }, ","),
        "Look holds three subsections: the flyout's own look follows the bar's (ML-03)")
    assertTrue(indexOf(look, L["Show flyout backdrop"]) > indexOf(look, "# " .. L["Flyout"]), "the flyout's own rows sit under Look > Flyout")
    NS.SetByPath("bar.layout", "grid")
    local gridLook = drawnOrder(renderListsTab(B, L["Look"]))
    assertEqual(indexOf(gridLook, L["Show flyout backdrop"]), nil, "the grid has no flyout: Look hides its rows (options-ui-§22)")
    assertTrue(indexOf(gridLook, "# " .. L["Flyout"]) ~= nil, "a note stands in their place, under the heading")
    NS.SetByPath("bar.layout", "bar")
    local names = drawnOrder(renderListsTab(B, L["Counts and names"]))
    assertEqual(names[1], L["Show counts"], "Counts and names opens on Show counts, unheaded")
    assertEqual(names[2], L["Gray a 0 held only elsewhere"], "then the gray 0")
    assertEqual(names[3], "# " .. L["Bags count"], "then the Bags count")
    assertTrue(indexOf(names, L["Count position"]) > 3, "the count's place sits under it")
    assertTrue(indexOf(names, "# " .. L["Account total"]) > indexOf(names, L["Count position"]), "then the Account total")
    assertTrue(indexOf(names, L["Total position"]) > indexOf(names, "# " .. L["Account total"]), "with the total's place")
    assertEqual(indexOf(names, L["Show category names"]), indexOf(names, "# " .. L["Category names"]) + 1, "then the names, their switch first")
    assertTrue(indexOf(names, L["Category accents"]) > indexOf(names, L["Label font size"]), "the accents follow the name rows")
    assertTrue(indexOf(look, L["Backdrop color"]) == indexOf(look, L["Show bar backdrop"]) + 1, "the backdrop's swatch follows its toggle")
    -- LibKa0s#135 S-2 (options-ui-§17): Use class color sits immediately right of each swatch, and Use
    -- the skin's color follows it onto the next line
    for _, sw in ipairs({ L["Backdrop color"], L["Border color"] }) do
        local at = indexOf(look, sw)
        assertEqual(look[at + 1], L["Use class color"], sw .. ": Use class color beside it")
        assertEqual(look[at + 2], L["Use the skin's color"], sw .. ": then Use the skin's color")
    end
    local layout = drawnOrder(renderListsTab(B, L["Layout"]))
    assertEqual(layout[1], "# " .. L["Bar"], "Layout opens on its Bar subsection")
end)

test("mats bar settings: no section passes 12 rows, no tab 6 sections (options-ui-§34)", function()
    -- red under: Look's Slots at 17 rows and Bags count at 13 (the 2026-12-30 settings review, D-8)
    local B = bags(HELD)
    local perSection, sections, seen = {}, {}, {}
    for _, row in ipairs(B.NS.SchemaForPage("bar")) do
        if not row.skipRender and row.type ~= "note" then
            local key = row.group .. " > " .. tostring(row.subgroup)
            perSection[key] = (perSection[key] or 0) + 1
            if not seen[key] then
                seen[key] = true
                sections[row.group] = (sections[row.group] or 0) + 1
            end
        end
    end
    for key, n in pairs(perSection) do assertTrue(n <= 12, key .. " holds " .. n .. " rows") end
    for group, n in pairs(sections) do assertTrue(n <= 6, group .. " holds " .. n .. " sections") end
end)

test("mats bar settings: under the grid, Look says why its flyout settings are gone (options-ui-§22)", function()
    -- red under: the Flyout section vanishing with nothing that names Bar layout, chosen on another tab
    local B = bags(HELD)
    local NS, L = B.NS, B.NS.L
    local note
    for _, row in ipairs(NS.SchemaForPage("bar")) do if row.type == "note" then note = row end end
    assertTrue(note ~= nil and note.path == nil, "a text row, with no path")
    assertEqual(note.group, L["Look"])
    assertEqual(note.subgroup, L["Flyout"], "in the hidden section's place")
    assertEqual(note.shownWhen.equals, "grid", "shown while the grid hides the section")
    assertTrue(rawget(L, note.text) ~= nil, "its text is a locale key")
    assertTrue(note.text:find("> Layout", 1, true) ~= nil, "it says where the layout is chosen")
end)

test("mats bar settings: every row the bar's switch dims names it, with its location off the General tab", function()
    -- red under: a dimmed row whose tooltip says nothing of Show the mats bar (options-ui-§21,
    -- Dependent rows; settings rework D-3), the location tail on a General-tab row, or the Master
    -- tail missing or not last on the rows Master scale and Master opacity multiply
    local B = bags(HELD)
    local NS, L = B.NS, B.NS.L
    local function tip(path)
        local row = NS.FindSchemaRow(path)
        return type(row.tooltip) == "function" and row.tooltip(row) or row.tooltip
    end
    local here, there = L["Needs Show the mats bar."], L["Needs Show the mats bar (Mats Bar > General)."]
    for _, row in ipairs(NS.SchemaForPage("bar")) do
        if row.path and row.path ~= "bar.enabled" and row.type ~= "map" then
            local want = row.group == L["General"] and here or there
            assertTrue(tip(row.path):find(want, 1, true) ~= nil, row.path .. " names the switch it needs")
        end
    end
    assertTrue(tip("bar.enabled"):find("Needs", 1, true) == nil, "the switch needs nothing")
    local opacity = L["Multiplied by Master opacity on the General page > Master controls."]
    local scale = L["Multiplied by Master scale on the General page > Master controls."]
    for path, tail in pairs({ ["bar.combatAlpha"] = opacity, ["bar.fadeAlpha"] = opacity, ["bar.flyScale"] = scale }) do
        local text = tip(path)
        assertEqual(text:sub(-#tail), tail, path .. " ends with the Master row that multiplies it")
    end
end)

test("mats bar settings: the page's Defaults tooltip leads with the player's lists it resets", function()
    -- red under: a Defaults tooltip that hides the lists in a trailing clause or leaves one out
    -- (options-ui-§13; amendment 4 of the settings rework's approval: a page reset has no per-row veto,
    -- so the Mats bar's Defaults wipes Always show, Never show, the moves, My categories and the order)
    local B = bags(HELD)
    local tip = B.NS.Helpers.__panelFor("bar").panel.defaultsTooltip
    local first = tip:match("^[^.]*%.")
    assertTrue(first ~= nil, "a first sentence")
    for _, needle in ipairs({ "Always show", "Never show", "moved to another category", "My categories", "category order" }) do
        assertTrue(first:find(needle, 1, true) ~= nil, "the first sentence names " .. needle)
    end
    assertTrue(tip:find("belong to the General page and stay", 1, true) ~= nil, "and says Scale and Opacity are not this page's")
end)

test("mats bar: MoveCategoryTo moves one category to a new place and writes the whole order", function()
    -- characterization of the order list's write (the up/down buttons' result, now any distance):
    -- red under: a swap instead of a move, or a write that skips the seam
    local B = bags(HELD)
    local MB = B.NS.MatsBar
    assertTrue(MB.MoveCategoryTo(5, 4), "Cloth one place up")
    local order = B.NS.GetSetting("bar.order")
    assertEqual(order[4], "Cloth")
    assertEqual(order[5], "Stone", "the one it passed moves down a place")
    assertTrue(MB.MoveCategoryTo(4, 1), "Cloth to the top in one move")
    order = B.NS.GetSetting("bar.order")
    assertEqual(table.concat({ order[1], order[2], order[3], order[4], order[5] }, ","), "Cloth,Herb,Ore,Bar,Stone")
    assertEqual(table.concat({ order[13], order[14] }, ","), "Parts,Other", "nothing else moved")
    assertFalse(MB.MoveCategoryTo(1, 1), "a drop where it started writes nothing")
    assertFalse(MB.MoveCategoryTo(0, 3), "an index outside the list writes nothing")
    assertEqual(MB.Order()[1], "Cloth")
end)

test("mats bar page: the category order is a pooled drag list (options-ui-§18, LibKa0s#161), a drop writes through the seam", function()
    -- red under: paired Move up / Move down buttons (anti-pattern #75), a drop that skips the seam, a
    -- ReorderList controller rebuilt (and its rows) on every render, or a repaint that makes frames
    local B = bags(HELD)
    local L = B.NS.L
    local W = B.NS.Widgets
    local realList, lists = W.ReorderList, 0
    W.ReorderList = function(...) lists = lists + 1 return realList(...) end
    local realPool, made = W.ReorderPool, {}
    W.ReorderPool = function(parent, opts)
        local rl = realPool(parent, opts)
        made[#made + 1] = { list = rl, opts = opts }
        return rl
    end
    local view = renderListsTab(B)
    assertEqual(view.button(L["Move up"], 1), nil, "no up/down buttons")
    assertEqual(lists, 0, "no ReorderList controller")
    assertEqual(#made, 1, "one pooled list")
    local rl = made[1].list
    local n = #B.NS.Constants.CATEGORIES
    assertEqual(rl:Stats().count, n, "one row per category")
    assertEqual(rl:Stats().built, n, "each made once, with the library's handle")
    assertTrue(rl:RowFor(1).handle ~= nil, "a handle on the row")
    assertFalse(rl:IsDragging(), "no drag in flight (the documented read)")
    made[1].opts.onMove(5, 4)
    B.m.__fireTimers()
    local order = B.NS.GetSetting("bar.order")
    assertEqual(order[4], "Cloth", "the drop moved Cloth one place up")
    assertEqual(order[5], "Stone")
    assertTrue(B.NS.Settings.MatsBarPage.OrderRows()[4]:find(L["Cloth"], 1, true) ~= nil, "the rows rebound")
    local binds = rl:Stats().binds
    renderListsTab(B)
    W.ReorderPool, W.ReorderList = realPool, realList
    assertEqual(#made, 1, "the next render reuses the list")
    assertEqual(rl:Stats().built, n, "and makes no row")
    assertEqual(rl:Stats().binds, binds + n, "it binds every row again")
end)

test("mats bar page: the Never show list on the Items tab shows each hidden mat and Remove brings it back", function()
    local B = bags(HELD)
    B.NS.MatsBar.HideItem(HERB_B)
    local view = renderListsTab(B, B.NS.L["Items"])
    assertTrue(view.has("Amberweed"), "the hidden mat is listed by name")
    local remove
    for _, w in ipairs(view.made) do
        if w.type == "Button" and w.callbacks.OnClick and type(w.text) == "string" and w.text:find("Remove", 1, true) then
            remove = w
        end
    end
    assertTrue(remove ~= nil, "it has a Remove button")
    remove:__fire("OnClick")
    assertEqual(B.NS.GetSetting("bar.hidden")[HERB_B], nil, "Remove unhid it through the seam")
    assertEqual(B.cat("Herb").total, 45, "and the bar lists it again")
end)

-- A SetFrameLevel whose offset is a bare digit (`+ 2`), not a LAYERS.LEVEL member (frame-layering-§5).
local function literalLevel(line) return line:find("SetFrameLevel%(.-%+%s*%d") ~= nil end

test("layers: every SetFrameLevel offset in core/, modules/ and settings/ names a LAYERS.LEVEL member", function()
    -- red under: a bare literal level such as MatsBarSlot's `+ 2` (TC-15, F-006), left behind when a
    -- band is re-tuned in core/Constants.lua
    assertTrue(literalLevel("    overlay:SetFrameLevel((tonumber(b:GetFrameLevel()) or 0) + 2)"),
        "the scan catches a planted literal")
    assertFalse(literalLevel("    f:SetFrameLevel(f:GetFrameLevel() + LAYERS.LEVEL.OVERLAY)"), "and passes a named one")
    local list, scanned = io.popen("find core modules settings -name '*.lua' | sort"), 0
    for path in list:lines() do
        local n = 0
        for line in io.lines(path) do
            n = n + 1
            if line:find("SetFrameLevel", 1, true) then scanned = scanned + 1 end
            assertFalse(literalLevel(line), ("%s:%d sets a literal frame level"):format(path, n))
        end
    end
    list:close()
    assertTrue(scanned >= 8, "the scan reads the addon's SetFrameLevel calls")
end)

-- ── the account-wide model (MA-03, docs/superpowers/specs/2026-12-24-matsbar-account-design.md) ──

local H1, H2, H3, H4, H5 = E.HERBS[1], E.HERBS[2], E.HERBS[3], E.HERBS[4], E.HERBS[5]

-- A bar over `slots` with Loot History holding `byItem` (tests/matsbar_env.lua's E.lootHistory).
local function account(slots, byItem)
    local B = bags(slots)
    E.lootHistory(B, byItem)
    return B
end

-- Every field of the model the layouts read, flattened, so two models compare as one string.
local function dump(model)
    local out = {}
    for _, c in ipairs(model) do
        out[#out + 1] = ("%s|%s|%s"):format(c.key, tostring(c.total), tostring(c.account))
        for _, it in ipairs(c.items) do
            out[#out + 1] = ("%d:%s:%s:%s:%s:%s"):format(it.itemID, tostring(it.n), tostring(it.total),
                tostring(it.rank), tostring(it.away), tostring(it.grayed))
        end
    end
    return table.concat(out, ",")
end

-- The ids of category `key`'s items in model order.
local function idsOf(B, key)
    local out = {}
    for _, it in ipairs((B.cat(key) or { items = {} }).items) do out[#out + 1] = it.itemID end
    return table.concat(out, ",")
end

local function itemOf(B, key, itemID)
    for _, it in ipairs((B.cat(key) or { items = {} }).items) do if it.itemID == itemID then return it end end
end

-- Bags hold H1; the rest sit elsewhere, each in one location, the higher counts further down the list.
local SPREAD = {
    [H2] = { Me = { bank = 3 } },
    [H3] = { Me = { auctions = 40 } },
    [H4] = { Alt = { bags = 100 } },
    [H5] = { Me = { mail = 2 } },
}
local function spread()
    local out = {}
    for id, per in pairs(SPREAD) do
        out[id] = {}
        for h, cs in pairs(per) do
            out[id][h] = {}
            for k, n in pairs(cs) do out[id][h][k] = n end
        end
    end
    return out
end

test("mats bar: account off or no source, the model is the bags-only one (Review Focus 1)", function()
    -- red under: totals, ranks or away flags in the model without a source, or bar.account off not
    -- standing the account mode down
    local B = bags(HELD)
    local legacy = dump(B.model())
    for _, c in ipairs(B.model()) do
        assertEqual(c.account, nil, c.key .. ": no account total")
        for _, it in ipairs(c.items) do
            assertTrue(it.total == nil and it.rank == nil and it.away == nil, "no total, rank or away")
        end
    end
    assertEqual(idsOf(B, "Herb"), HERB_B .. "," .. HERB_A, "most held first, as before")
    E.lootHistory(B, { [HERB_A] = { Alt = { bank = 50 } }, [H1] = { Alt = { mail = 3 } } })
    assertTrue(dump(B.model()) ~= legacy, "a source and the switch on: account mode")
    assertTrue(B.NS.SetByPath("bar.account", false), "the switch off through the seam")
    assertEqual(dump(B.model()), legacy, "the switch off: the bags-only model, field for field")
end)

test("mats bar: account mats rank by the first location in the Locations order that holds them", function()
    -- red under: an account model sorted by count alone (the alt's 100 first), or a rank off by one
    local B = account({ { H1, 5 } }, spread())
    assertEqual(idsOf(B, "Herb"), table.concat({ H1, H2, H5, H3, H4 }, ","),
        "bags, bank, mail, auctions, alts' bags")
    local want = { [H1] = { 1, 5, 5 }, [H2] = { 2, 0, 3 }, [H5] = { 3, 0, 2 }, [H3] = { 4, 0, 40 }, [H4] = { 5, 0, 100 } }
    for id, w in pairs(want) do
        local it = itemOf(B, "Herb", id)
        assertEqual(it.rank, w[1], id .. " rank")
        assertEqual(it.n, w[2], id .. " bags")
        assertEqual(it.total, w[3], id .. " total")
    end
    local names = {}
    for i, it in ipairs(B.NS.MatsBar.SortItems(B.cat("Herb").items, "name")) do names[i] = it.itemID end
    assertEqual(table.concat(names, ","), idsOf(B, "Herb"), "SortItems keeps the rank before the name")
end)

test("mats bar: reordering Locations reorders the ranks", function()
    local B = account({ { H1, 5 } }, spread())
    assertTrue(B.NS.SetByPath("bar.whereOrder",
        { "altBags", "auctions", "bags", "bank", "mail", "altBank", "altMail", "altAuctions" }))
    assertEqual(idsOf(B, "Herb"), table.concat({ H4, H3, H1, H2, H5 }, ","), "alts' bags first now")
    assertEqual(itemOf(B, "Herb", H4).rank, 1)
end)

test("mats bar: an unticked location counts toward neither the total nor the rank", function()
    -- red under: the total summing every location, or a mat held only in an unticked one still shown
    local held = spread()
    held[H2].Me.auctions = 10
    local B = account({ { H1, 5 } }, held)
    assertEqual(itemOf(B, "Herb", H2).total, 13, "bank and auctions while both are ticked")
    assertTrue(B.NS.SetByPath("bar.where.auctions", false), "Auctions unticked through the seam")
    assertEqual(itemOf(B, "Herb", H2).total, 3, "the bank alone")
    assertEqual(itemOf(B, "Herb", H2).rank, 2, "ranked by the bank")
    assertEqual(itemOf(B, "Herb", H3), nil, "a mat held only at the auction house is gone")
    assertTrue(B.NS.SetByPath("bar.where.bank", false))
    assertEqual(itemOf(B, "Herb", H2), nil, "and one held only in unticked locations")
end)

test("mats bar: with Bags unticked a bag mat still shows, ranked last, its bags count live (Review Focus 3)", function()
    -- red under: a bag mat dropped with its row unticked, its bags count zeroed, or its bags in the total
    local B = account({ { H1, 5 }, { HERB_A, 15 } }, { [HERB_A] = { Alt = { bank = 2 } } })
    assertTrue(B.NS.SetByPath("bar.where.bags", false), "Bags unticked through the seam")
    assertEqual(idsOf(B, "Herb"), HERB_A .. "," .. H1, "the mat held elsewhere first, the bag-only mat last")
    local h1, a = itemOf(B, "Herb", H1), itemOf(B, "Herb", HERB_A)
    assertEqual(h1.n, 5, "the bags count is still the live bags")
    assertEqual(h1.total, 0, "the bags leave the total")
    assertEqual(h1.rank, #B.NS.Constants.LOCATIONS + 1, "ranked after every ticked location")
    assertEqual(a.n, 15)
    assertEqual(a.total, 2, "the alt's bank alone")
    assertEqual(B.cat("Herb").total, 20, "the category's bags total")
    assertEqual(B.cat("Herb").account, 2, "and its account total")
end)

test("mats bar: away is true only for a mat none of is in the bags but some is elsewhere", function()
    local held = spread()
    held[H1] = { Alt = { bank = 7 } }
    local B = account({ { H1, 5 } }, held)
    local h1 = itemOf(B, "Herb", H1)
    assertFalse(h1.away, "in the bags and elsewhere: not away")
    assertEqual(h1.total, 12)
    for _, id in ipairs({ H2, H3, H4, H5 }) do assertTrue(itemOf(B, "Herb", id).away == true, id .. " away") end
end)

test("mats bar: Never show hides an account mat; Always show keeps one held nowhere grayed, with no total", function()
    -- red under: Visible asked with the bags count alone (an alt-only Always show mat grayed), or a
    -- grayed mat given a total
    local B = account({ { H1, 5 } }, spread())
    local MI = B.NS.MatsBarItems
    assertTrue(MI.SetNever(H4, true))
    assertEqual(itemOf(B, "Herb", H4), nil, "Never show hides a mat held on an alt")
    assertTrue(MI.SetAlways(STONE, true))
    local stone = itemOf(B, "Stone", STONE)
    assertTrue(stone ~= nil, "an Always show mat held nowhere is listed")
    assertTrue(stone.grayed == true, "grayed")
    assertEqual(stone.total, nil, "with no total")
    assertFalse(stone.away == true, "and not away")
    assertTrue(MI.SetAlways(H3, true))
    local h3 = itemOf(B, "Herb", H3)
    assertTrue(not h3.grayed and h3.away == true, "an Always show mat held at the auction house is away, not grayed")
end)

test("mats bar: a category's account total is the sum of its items' totals", function()
    local B = account({ { H1, 5 }, { CLOTH, 8 } }, spread())
    assertEqual(B.cat("Herb").account, 150)
    assertEqual(B.cat("Herb").total, 5, "the bags total, as before")
    assertEqual(B.cat("Cloth").account, 8)
end)

-- Count the calls to one layout module's function `name` ("Lay" when nil) across `fn`.
local function lays(NS, module, fn, name)
    name = name or "Lay"
    local real, n = NS[module][name], 0
    NS[module][name] = function(...)
        n = n + 1
        return real(...)
    end
    fn()
    NS[module][name] = real
    return n
end

test("mats bar: HOLDINGS_CHANGED rescans, and recounts in place while the shape holds (Review Focus 4)", function()
    -- red under: a bar that follows BAGS_CHANGED alone, a memo keyed on the bag generation alone, or
    -- the laid counts leaving the totals out (a total-only change never recounting the slots)
    local held = { [H2] = { Alt = { bank = 3 } } }
    local B = account({ { H1, 5 }, { CLOTH, 8 } }, held)
    local NS, MB = B.NS, B.NS.MatsBar
    MB.SetLayout("grid")
    B.holdingsChanged()   -- the source change's own bump settles
    MB.Refresh()
    assertTrue(B.slotFor(H2) ~= nil, "the alt's mat is on the grid")
    held[H2].Alt.bank = 4
    local recounts
    assertEqual(lays(NS, "MatsBarGrid", function()
        recounts = lays(NS, "MatsBarGrid", function() B.holdingsChanged() end, "Recount")
    end), 0, "a new total, same shape: no lay")
    assertEqual(recounts, 1, "a new total, same shape: the slots recounted in place")
    assertEqual(itemOf(B, "Herb", H2).total, 4, "the model took the new total")
    held[H3] = { Alt = { mail = 1 } }
    assertEqual(lays(NS, "MatsBarGrid", function() B.holdingsChanged() end), 1, "a new mat lays the grid again")
    assertTrue(B.slotFor(H3) ~= nil, "the alt's mailed mat is on the grid")
end)
