-- tests/test_matsbar.lua — the mats bar (the plan's M6): NS.MatsBar (modules/MatsBar.lua: the model
-- from a bag scan, the host frame, its switch and verb, the Master controls' visibility, scale,
-- opacity and lock, the reset position, the slot clicks and the hidden list), the bar + flyout
-- layout (modules/MatsBarBar.lua) and the grid layout (modules/MatsBarGrid.lua). Review Focus 2's
-- "uncached item" for the bar is here.
--
-- The bags are a fake C_Container on the fresh mock (bag 0 only), and each item's class answers
-- through C_Item.GetItemInfoInstant, so the category comes from the seed's subclass map. Every id
-- is invented (990000+).
local T = _G.TC_TEST
local test, assertEqual, assertTrue, assertFalse = T.test, T.assertEqual, T.assertTrue, T.assertFalse

-- Invented items: two herbs, a cloth, a stone that is never held and a sword (not a trade good).
local HERB_A, HERB_B, CLOTH, STONE, SWORD = 990501, 990502, 990503, 990505, 990504
local CLASSES = {
    [HERB_A] = { 7, 9 }, [HERB_B] = { 7, 9 }, [CLOTH] = { 7, 5 }, [STONE] = { 7, 7 }, [SWORD] = { 2, 7 },
}
local NAMES = { [HERB_A] = "Bitterleaf", [HERB_B] = "Amberweed", [CLOTH] = "Coarse Cloth", [STONE] = "Grit",
                [SWORD] = "Blade" }
-- Thirty more invented herbs (990600..990629) for the flyout's shapes.
local HERBS = {}
for i = 0, 29 do
    HERBS[i + 1] = 990600 + i
    CLASSES[990600 + i], NAMES[990600 + i] = { 7, 9 }, "Herb " .. i
end

-- The game tooltip as the client fills it (owner ruling 8): SetItemByID clears the lines, writes the
-- item's name and runs every Item post call (TradeCraft's block among them), as TooltipDataProcessor
-- does; AddLine / AddDoubleLine / SetText record into `tip.lines`; Hide fires OnHide (the block's mark
-- clears). `tip.items` keeps every SetItemByID.
local ITEM_TYPE = 0
local function itemTooltip(m, B)
    B.posts = {}
    m.Enum = m.Enum or {}
    m.Enum.TooltipDataType = { Item = ITEM_TYPE, Currency = 5 }
    m.TooltipDataProcessor = {
        AddTooltipPostCall = function(kind, fn)
            B.posts[kind] = B.posts[kind] or {}
            table.insert(B.posts[kind], fn)
        end,
    }
    local tip = m.GameTooltip
    tip.lines, tip.items = {}, {}
    local function add(self, text) self.lines[#self.lines + 1] = tostring(text) end
    rawset(tip, "AddLine", add)
    rawset(tip, "AddDoubleLine", function(self, l, r) add(self, tostring(l) .. " | " .. tostring(r)) end)
    rawset(tip, "SetText", function(self, text)
        self.lines = {}
        add(self, text)
    end)
    rawset(tip, "NumLines", function(self) return #self.lines end)
    rawset(tip, "IsForbidden", function() return false end)
    rawset(tip, "GetName", function() return "GameTooltip" end)
    rawset(tip, "SetOwner", function(self, owner) self.__owner = owner end)
    rawset(tip, "GetOwner", function(self) return self.__owner end)
    rawset(tip, "IsOwned", function(self, owner) return self.__owner == owner end)
    rawset(tip, "ClearLines", function(self)
        self.lines = {}
        self:__fire("OnTooltipCleared")
    end)
    rawset(tip, "Hide", function(self)
        self.__shown = false
        self:__fire("OnHide")
        return self
    end)
    rawset(tip, "SetItemByID", function(self, id)
        self:ClearLines()
        self.items[#self.items + 1] = id
        add(self, B.names[id] or "?")
        for _, fn in ipairs(B.posts[ITEM_TYPE] or {}) do fn(self, { id = id }) end
    end)
end

-- Every frame made, with its template (B.made), and a clamp flag the kit's frames do not keep.
local function recordFrames(m, B)
    B.made = {}
    local create = m.CreateFrame
    m.CreateFrame = function(kind, name, parent, template, ...)
        local f = create(kind, name, parent, template, ...)
        B.made[#B.made + 1] = { frame = f, template = template }
        rawset(f, "SetClampedToScreen", function(self, on) self.__clamped = on == true end)
        rawset(f, "IsClampedToScreen", function(self) return self.__clamped == true end)
        return f
    end
end

-- A fresh enabled addon over a fake bag. `B.slots` is bag 0's slots ({ itemID, stackCount } each),
-- `B.names` / `B.icons` what the client has cached, `B.requested` every item load asked for.
-- `opts.spy(NS, B)` runs before the bags fill (the slots' first build).
local function bags(slots, opts)
    opts = opts or {}
    local B = { names = {}, requested = {}, links = {} }
    local NS, _, m = T.enableAddon{ inCombat = opts.inCombat, mock = function(m)
        itemTooltip(m, B)
        recordFrames(m, B)
    end }
    B.NS, B.m, B.slots, B.icons = NS, m, slots or {}, {}
    for id, name in pairs(NAMES) do B.names[id] = name end
    for id in pairs(CLASSES) do B.icons[id] = 5000 + (id % 1000) end
    m.C_Container = {
        GetContainerNumSlots = function(bag) return bag == 0 and #B.slots or 0 end,
        GetContainerItemInfo = function(bag, slot)
            local s = bag == 0 and B.slots[slot]
            if not s then return nil end
            return { itemID = s[1], stackCount = s[2] }
        end,
    }
    m.C_Item = m.C_Item or {}
    m.C_Item.GetItemInfoInstant = function(id)
        local c = CLASSES[id]
        if c then return id, nil, nil, nil, 134400, c[1], c[2] end
    end
    m.C_Item.GetItemNameByID = function(id) return B.names[id] end
    m.C_Item.GetItemIconByID = function(id) return B.icons[id] end
    m.C_Item.RequestLoadItemDataByID = function(id) B.requested[#B.requested + 1] = id end
    m.C_Item.GetItemInfo = function(id)
        local name = B.names[id]
        if name then return name, "|cffffffff|Hitem:" .. id .. "::::::::|h[" .. name .. "]|h|r" end
    end
    m.ChatEdit_InsertLink = function(link) B.links[#B.links + 1] = link return true end
    m.IsAltKeyDown = function() return B.alt == true end
    m.IsShiftKeyDown = function() return B.shift == true end
    m.IsControlKeyDown = function() return false end
    -- The bags changed: one BAG_UPDATE_DELAYED, the debounce fires, BAGS_CHANGED refreshes the bar.
    function B.bump()
        m.__fireEvent("BAG_UPDATE_DELAYED")
        m.__fireTimers()
    end
    function B.model() return NS.MatsBar.Model() end
    function B.cat(key)
        for _, c in ipairs(B.model()) do if c.key == key then return c end end
    end
    -- A slot of the item `itemID` on screen (the grid's, else the open flyout's).
    function B.slotFor(itemID)
        local list = NS.MatsBar.Slots()
        for _, s in ipairs(NS.MatsBarBar.FlyoutSlots()) do list[#list + 1] = s end
        for _, s in ipairs(list) do
            local info = NS.MatsBarSlot.Info(s)
            if info and info.itemID == itemID then return s end
        end
    end
    function B.tipHas(text)
        for _, l in ipairs(m.GameTooltip.lines) do if l == text then return true end end
        return false
    end
    function B.tipCount(prefix)
        local n = 0
        for _, l in ipairs(m.GameTooltip.lines) do if l:sub(1, #prefix) == prefix then n = n + 1 end end
        return n
    end
    -- Spies a case wants on the slots' first build go in before the bags fill.
    if opts.spy then opts.spy(NS, B) end
    -- The bags were filled after login: the client's BAG_UPDATE_DELAYED says so.
    B.bump()
    return B
end

local HELD = { { HERB_A, 10 }, { HERB_B, 30 }, { CLOTH, 8 }, { HERB_A, 5 }, { SWORD, 1 } }

local function keys(model)
    local out = {}
    for _, c in ipairs(model) do out[#out + 1] = c.key end
    return table.concat(out, ",")
end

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

-- ── the layouts ─────────────────────────────────────────────────────────────────────────────

test("mats bar: bar layout, one button per held category with its top icon, total and label", function()
    local B = bags(HELD)
    B.NS.MatsBar.Refresh()
    assertTrue(B.NS.MatsBar.IsShown(), "a locked bar with mats shows")
    local icons = B.NS.MatsBar.Icons()
    assertEqual(#icons, 2)
    assertEqual(icons[1].icon:GetTexture(), 5000 + (HERB_B % 1000), "the most-held herb's icon")
    assertEqual(icons[1].count:GetText(), "45")
    assertEqual(icons[1].label:GetText(), "Herb")
    B.NS.SetByPath("bar.labels", false)
    B.NS.SetByPath("bar.counts", false)
    icons = B.NS.MatsBar.Icons()
    assertEqual(icons[1].label:GetText(), "")
    assertEqual(icons[1].count:GetText(), "")
end)

test("mats bar: layout switch rebuilds without leaking frames (Pool)", function()
    local B = bags(HELD)
    B.NS.MatsBar.Refresh()
    local MB = B.NS.MatsBar
    MB.SetLayout("grid")
    assertEqual(#MB.Icons(), 0, "no category button is left on screen in the grid")
    assertEqual(#MB.Slots(), 3, "one slot per held item")
    MB.SetLayout("bar")
    local before = MB.PoolSizes()
    for _ = 1, 5 do
        MB.SetLayout("grid")
        MB.SetLayout("bar")
    end
    local after = MB.PoolSizes()
    for name, n in pairs(before) do
        assertEqual(after[name], n, "the " .. name .. " pool made no new frames")
    end
    assertEqual(#MB.Icons(), 2)
    assertEqual(#MB.Slots(), 0, "no grid slot is left on screen on the bar")
end)

test("mats bar: grid layout, one row per category, sorted by count or by name", function()
    local B = bags(HELD)
    B.NS.SetByPath("bar.layout", "grid")
    local rows = B.NS.MatsBar.GridRows()
    assertEqual(#rows, 2)
    assertEqual(rows[1].label:GetText(), "Herb")
    assertEqual(rows[1].items[1], HERB_B, "most held first")
    assertEqual(rows[1].items[2], HERB_A)
    B.NS.SetByPath("bar.gridSort", "name")
    rows = B.NS.MatsBar.GridRows()
    assertEqual(rows[1].items[1], HERB_B, "Amberweed before Bitterleaf")
    B.names[HERB_B] = "Zestroot"
    B.NS.MatsBar.Refresh()
    rows = B.NS.MatsBar.GridRows()
    assertEqual(rows[1].items[1], HERB_A, "by name: Bitterleaf before Zestroot")
end)

test("mats bar: the flyout has no header and no hint line", function()
    -- red under: v0.1.0's flyout, "Herb · 2 items · 45 total" over the slots and the hint under them
    local B = bags(HELD)
    local herb = B.NS.MatsBar.Icons()[1]
    herb:__fire("OnEnter")
    local fly = B.NS.MatsBarBar.Flyout()
    assertTrue(fly ~= nil and fly:IsShown(), "hover opens the flyout")
    assertEqual(fly.header, nil, "no header")
    assertEqual(fly.hint, nil, "no hint line")
    assertEqual(#B.NS.MatsBarBar.FlyoutSlots(), 2, "the category's items")
    herb:__fire("OnLeave")
    B.m.__fireTimers()
    assertFalse(fly:IsShown(), "leaving closes it after the grace delay")
end)

-- Review Focus 5.
test("mats bar: six mats are one column, seven are rows of four, thirty clamp to the screen; the biggest stack is nearest the bar", function()
    -- red under: v0.1.0's five-to-a-row grid, a flyout in bag order, or one that can run off the screen
    local B = bags({ { HERBS[1], 5 }, { HERBS[2], 20 }, { HERBS[3], 10 } })
    local BL = B.NS.MatsBarBar
    local function shape(n)
        local s = BL.FlyoutLayout(n)
        return s.cols .. "x" .. s.rows
    end
    assertEqual(shape(6), "1x6", "six: one column")
    assertEqual(shape(7), "4x2", "seven: rows of four")
    assertEqual(shape(30), "4x8", "thirty: eight rows of four")
    assertEqual(shape(1), "1x1")
    local herb = B.NS.MatsBar.Icons()[1]
    rawset(herb, "GetCenter", function() return 400, 100 end)
    rawset(B.m.UIParent, "GetHeight", function() return 768 end)
    herb:__fire("OnEnter")
    assertEqual(BL.Direction(), "up", "low on the screen it opens upward")
    local nearest, best
    for _, s in ipairs(BL.FlyoutSlots()) do
        local off = BL.SlotOffset(s)
        if best == nil or off < best then nearest, best = s, off end
    end
    assertEqual(B.NS.MatsBarSlot.Info(nearest).itemID, HERBS[2], "the stack of 20 sits next to the button")
    assertEqual(best, 0, "with no offset from it")
    local fly = BL.Flyout()
    assertTrue(fly:IsClampedToScreen(), "the flyout is clamped to the screen")
    -- thirty held herbs: eight rows of four, every one laid, still clamped
    BL.Close()
    local thirty = {}
    for i, id in ipairs(HERBS) do thirty[i] = { id, i } end
    B.slots = thirty
    B.bump()
    herb = B.NS.MatsBar.Icons()[1]
    rawset(herb, "GetCenter", function() return 400, 100 end)
    herb:__fire("OnEnter")
    assertEqual(#BL.FlyoutSlots(), 30)
    nearest, best = nil, nil
    for _, s in ipairs(BL.FlyoutSlots()) do
        local off = BL.SlotOffset(s)
        if best == nil or off < best then nearest, best = s, off end
    end
    assertEqual(B.NS.MatsBarSlot.Info(nearest).n, 30, "the biggest of thirty is in the row by the button")
    assertTrue(BL.Flyout():IsClampedToScreen())
    rawset(B.m.UIParent, "GetHeight", nil)
end)

test("mats bar: a slot is a square icon with a black edge, the count in the HUD face at the bottom right and a label under it", function()
    -- red under: v0.1.0's bare icon (no edge), NumberFontNormal and the body text role, or a window
    -- outline (IconBorder without hud, icon.outline) in place of the HUD's black edge
    local borders, fonts = {}, {}
    local B = bags(HELD, { spy = function(NS)
        local S = NS.Skin
        local realBorder, realFont = S.IconBorder, S.HudFont
        S.IconBorder = function(frame, opts, ...)
            borders[#borders + 1] = { frame = frame, opts = opts or {} }
            return realBorder(frame, opts, ...)
        end
        S.HudFont = function(fs, opts, ...)
            fonts[fs] = opts or {}
            return realFont(fs, opts, ...)
        end
    end })
    local b = B.NS.MatsBar.Icons()[1]
    local edged
    for _, e in ipairs(borders) do if e.frame == b.icon then edged = e end end
    assertTrue(edged ~= nil, "the icon is edged through S.IconBorder")
    assertTrue(edged.opts.hud == true, "as a HUD icon (icon.border: black under Ka0s Default)")
    assertTrue(fonts[b.count] ~= nil, "the count wears the HUD face (S.HudFont)")
    assertTrue(fonts[b.label] ~= nil, "the label wears the HUD face")
    local point, rel, relPoint = b.count:GetPoint(1)
    assertEqual(point, "BOTTOMRIGHT", "the count at the bottom right")
    assertTrue(rel == b and relPoint == "BOTTOMRIGHT", "of the slot")
    point, rel, relPoint = b.label:GetPoint(1)
    assertTrue(point == "TOP" and rel == b and relPoint == "BOTTOM", "the label under the slot")
    -- the count and the label sit on an overlay over the icon's edge (ConsumableMaster's
    -- MacroBarButton), so the edge never cuts the count's outline
    local over = b.count:GetParent()
    assertTrue(over ~= b and over:GetParent() == b, "the count sits on an overlay child of the slot")
    assertTrue(b.label:GetParent() == over, "the label too")
    local others = 0
    for _, child in ipairs({ b:GetChildren() }) do
        if child ~= over then
            others = others + 1
            assertTrue(over:GetFrameLevel() > child:GetFrameLevel(), "the overlay over the icon's edge")
        end
    end
    assertTrue(others >= 1, "the edge's holder is a child of the slot")
    local tr, tg, tb = B.NS.Skin.HudTextColor()
    local cr, cg, cb = b.count:GetTextColor()
    assertEqual(table.concat({ cr, cg, cb }, ","), table.concat({ tr, tg, tb }, ","), "the count in hud.text")
    local lr, lg, lb = B.NS.Skin.HudLabelColor()
    local gr, gg, gb = b.label:GetTextColor()
    assertEqual(table.concat({ gr, gg, gb }, ","), table.concat({ lr, lg, lb }, ","), "the label in hud.label")
    local w, h
    rawset(b, "SetSize", function(_, fw, fh) w, h = fw, fh end)
    B.NS.MatsBar.Refresh()
    rawset(b, "SetSize", nil)
    assertTrue(w ~= nil and w == h, "square: " .. tostring(w) .. " x " .. tostring(h))
end)

test("mats bar: the bar's backdrop paints bar.bg and bar.border", function()
    -- red under: v0.1.0's window panel (S.Panel) on the HUD bar
    local B = bags(HELD)
    local f = B.NS.MatsBar.Frame()
    local function same(a, b, what)
        assertEqual(table.concat(a, ","), table.concat(b, ","), what)
    end
    local r, g, b, a = B.NS.Skin.Color("bar.bg")
    assertTrue(r ~= nil, "bar.bg resolves")
    local br, bg, bb, ba = f:GetBackdropColor()
    same({ br, bg, bb, ba }, { r, g, b, a or 1 }, "the backdrop in bar.bg")
    r, g, b, a = B.NS.Skin.Color("bar.border")
    br, bg, bb, ba = f:GetBackdropBorderColor()
    same({ br, bg, bb, ba }, { r, g, b, a or 1 }, "the edge in bar.border")
    B.NS.MatsBar.Icons()[1]:__fire("OnEnter")
    local fly = B.NS.MatsBarBar.Flyout()
    br, bg, bb, ba = fly:GetBackdropBorderColor()
    same({ br, bg, bb, ba }, { r, g, b, a or 1 }, "the flyout wears the bar's edge too")
end)

test("mats bar: the grid layout draws the same slot", function()
    -- red under: a grid slot built apart from the bar's (no edge, the old fonts)
    local edged = {}
    local B = bags(HELD, { spy = function(NS)
        local real = NS.Skin.IconBorder
        NS.Skin.IconBorder = function(frame, opts, ...)
            if (opts or {}).hud == true then edged[frame] = true end
            return real(frame, opts, ...)
        end
    end })
    B.NS.SetByPath("bar.layout", "grid")
    local slots = B.NS.MatsBar.Slots()
    assertEqual(#slots, 3)
    for i, s in ipairs(slots) do
        assertTrue(edged[s.icon] == true, "grid slot " .. i .. " has the HUD edge")
        assertTrue(s.count ~= nil and s.label ~= nil, "and the count and the label")
        local point = s.count:GetPoint(1)
        assertEqual(point, "BOTTOMRIGHT")
    end
end)

test("mats bar: the drag strip reads TradeCraft - Mats bar while unlocked", function()
    -- red under: v0.1.0's bare "Mats bar" strip, or "Ka0s TradeCraft" over it (owner ruling 1)
    local B = bags(HELD)
    B.NS.SetByPath("locked", false)
    local h = B.NS.MatsBar.Frame().handle
    assertTrue(h ~= nil and h:IsShown(), "the strip shows while unlocked")
    assertEqual(h.label:GetText(), "TradeCraft - Mats bar")
    assertTrue(h.label:GetText():find("Ka0s", 1, true) == nil, "no Ka0s on a HUD strip")
    B.NS.SetByPath("locked", true)
    assertFalse(h:IsShown(), "and goes with the lock")
end)

test("mats bar: the flyout opens on hover out of combat only and builds no secure frame", function()
    -- red under: a hover opening the flyout in combat, or any secure template on the bar
    local B = bags(HELD)
    local herb = B.NS.MatsBar.Icons()[1]
    B.m.inCombat = true
    herb:__fire("OnEnter")
    local fly = B.NS.MatsBarBar.Flyout()
    assertTrue(fly == nil or not fly:IsShown(), "no flyout on a hover in combat")
    herb:__fire("OnLeave")
    B.m.inCombat = false
    herb:__fire("OnEnter")
    fly = B.NS.MatsBarBar.Flyout()
    assertTrue(fly:IsShown(), "out of combat it opens")
    B.NS.SetByPath("bar.layout", "grid")
    assertTrue(#B.made > 0, "frames were recorded")
    for _, e in ipairs(B.made) do
        assertTrue(not tostring(e.template or ""):find("Secure", 1, true), "no secure template: " .. tostring(e.template))
    end
end)

-- ── owner ruling 8: the slot tooltip is the game's item tooltip ─────────────────────────────

test("mats bar: a slot tooltip is the game item tooltip (SetItemByID on GameTooltip, placed beside the bar) with the shopping-list need and the click hints after the TradeCraft block, and no duplicate lines", function()
    -- red under: the v0.1.0 Ka0s line tooltip, the slot's own Held line written under the block's, the
    -- need missing, the hints anywhere but last, or a placement over the neighboring slots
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
    assertTrue(B.tipHas(NS.Constants.BRAND_SHORT), "the TradeCraft block is on it")
    assertTrue(B.tipHas(L["Shopping list: need %d more"]:format(4)), "the shopping-list need")
    assertEqual(B.tipCount("Held:"), 1, "one Held line: the block's, not the slot's again")
    assertEqual(B.tipCount("Used in"), 0, "no used-in line of the slot's own while the block is on")
    local n = #tip.lines
    assertEqual(tip.lines[n - 2], L["Click: Mats tree"], "the click hints last")
    assertEqual(tip.lines[n - 1], L["Shift-click: link"])
    assertEqual(tip.lines[n], L["Alt-click: hide"])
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

test("mats bar: with the TradeCraft block off the slot still adds used in and held", function()
    -- red under: a slot tooltip that loses the held count and the recipes with the block turned off
    local B = bags(HELD)
    local NS, L = B.NS, B.NS.L
    NS.SetByPath("tooltip.enabled", false)
    NS.Recipes.ByReagent = function(id) return id == HERB_B and { 990901, 990902 } or {} end
    NS.Known.IsKnown = function(_, spell) return spell == 990901 end
    NS.SetByPath("bar.layout", "grid")
    B.slotFor(HERB_B):__fire("OnEnter")
    assertFalse(B.tipHas(NS.Constants.BRAND_SHORT), "no block")
    assertTrue(B.tipHas(L["Used in %d recipes, %d known"]:format(2, 1)), "used in, with the known count")
    assertTrue(B.tipHas(L["Held: %d"]:format(30)), "held")
    local tip = B.m.GameTooltip
    assertEqual(tip.lines[#tip.lines], L["Alt-click: hide"], "the hints still last")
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
    assertEqual(tip.lines[#tip.lines], L["Alt-click: hide"], "with its extras")
    slot:__fire("OnLeave")
    B.m.__fireEvent("GET_ITEM_INFO_RECEIVED", HERB_B, true)
    assertEqual(#tip.items, items + 1, "no refill once the pointer left")
end)

test("mats bar: a client refresh of a slot's item tooltip keeps its extras, the hints still last", function()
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
    assertTrue(B.tipHas(NS.Constants.BRAND_SHORT), "the block again")
    assertTrue(B.tipHas(L["Shopping list: need %d more"]:format(4)), "the need again")
    assertEqual(B.tipCount(L["Click: Mats tree"]), 1, "the hints once")
    assertEqual(tip.lines[#tip.lines], L["Alt-click: hide"], "and still last")
    slot:__fire("OnLeave")
    tip:SetItemByID(HERB_B)
    assertEqual(B.tipCount(L["Click: Mats tree"]), 0, "no extras once the slot let the tooltip go")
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
    assertEqual(wraps[L["Click: Mats tree"]], false, "a click hint stays one line")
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

test("mats bar: in combat a hover on another category lets the open flyout close after its grace", function()
    -- red under: the other category's hover canceling the close, so the first category's flyout
    -- stays up under a button it does not belong to
    local B = bags(HELD)
    local icons = B.NS.MatsBar.Icons()
    local herb, cloth = icons[1], icons[2]
    assertTrue(B.NS.MatsBarSlot.Info(herb).cat.key ~= B.NS.MatsBarSlot.Info(cloth).cat.key, "two categories")
    herb:__fire("OnEnter")
    local fly = B.NS.MatsBarBar.Flyout()
    assertTrue(fly:IsShown(), "open out of combat")
    B.m.inCombat = true
    herb:__fire("OnLeave")
    herb:__fire("OnEnter")
    B.m.__fireTimers()
    assertTrue(fly:IsShown(), "back on its own category it stays")
    herb:__fire("OnLeave")
    cloth:__fire("OnEnter")
    B.m.__fireTimers()
    assertFalse(fly:IsShown(), "on another category it closes after the grace")
    B.m.inCombat = false
end)

test("mats bar: the flyout lays its slots from the corner by the button in all four directions, sideways on a vertical bar", function()
    -- red under: a wrong corner or sign in placeSlot (the biggest stack on the far side, slots laid
    -- outside the flyout), or a vertical flyout's width and height left unswapped
    local held = {}
    for i = 1, 7 do held[i] = { HERBS[i], i == 2 and 50 or i } end
    local B = bags(held)
    local NS = B.NS
    local BL = NS.MatsBarBar
    rawset(B.m.UIParent, "GetHeight", function() return 768 end)
    rawset(B.m.UIParent, "GetWidth", function() return 1024 end)
    local function openAt(x, y)
        BL.Close()
        local herb = NS.MatsBar.Icons()[1]
        rawset(herb, "GetCenter", function() return x, y end)
        herb:__fire("OnEnter")
        local fly, w, h = BL.Flyout(), nil, nil
        rawset(fly, "SetSize", function(_, fw, fh) w, h = fw, fh end)
        BL.Close()
        herb:__fire("OnEnter")
        rawset(fly, "SetSize", nil)
        local biggest
        for _, s in ipairs(BL.FlyoutSlots()) do
            if NS.MatsBarSlot.Info(s).n == 50 then biggest = s end
        end
        return BL.Direction(), biggest, w, h
    end
    local cases = {
        { "horizontal", 400, 100, "up", "BOTTOMLEFT", 1, 1 },
        { "horizontal", 400, 700, "down", "TOPLEFT", 1, -1 },
        { "vertical", 100, 400, "right", "TOPLEFT", 1, -1 },
        { "vertical", 900, 400, "left", "TOPRIGHT", -1, -1 },
    }
    for _, c in ipairs(cases) do
        NS.SetByPath("bar.orientation", c[1])
        local dir, biggest, w, h = openAt(c[2], c[3])
        assertEqual(dir, c[4], c[1] .. " at " .. c[2] .. "," .. c[3])
        assertTrue(biggest ~= nil, dir .. ": the stack of 50 is laid")
        local corner, x, y = BL.SlotPlace(biggest)
        assertEqual(corner, c[5], dir .. ": laid from the flyout's corner by the button")
        assertEqual(BL.SlotOffset(biggest), 0, dir .. ": the stack of 50 next to the button")
        assertTrue(x * c[6] > 0 and y * c[7] > 0, dir .. ": inside the flyout, x " .. x .. " y " .. y)
        if dir == "up" or dir == "down" then
            assertTrue(w > h, dir .. ": rows of four run along the bar, " .. w .. " x " .. h)
        else
            assertTrue(h > w, dir .. ": turned sideways, four along the bar and two out, " .. w .. " x " .. h)
        end
    end
    -- six on a vertical bar: one row of six running away from the button
    local six = {}
    for i = 1, 6 do six[i] = { HERBS[i], i } end
    B.slots = six
    B.bump()
    local look = NS.MatsBar.Look()
    local step, pad = look.size + look.gap, NS.Constants.MATS_BAR.FLY_PAD
    local dir, _, w, h = openAt(100, 400)
    assertEqual(dir, "right")
    assertEqual(w, 6 * step - look.gap + 2 * pad, "six steps out")
    assertEqual(h, step - look.gap + 2 * pad, "one step along the bar")
    rawset(B.m.UIParent, "GetHeight", nil)
    rawset(B.m.UIParent, "GetWidth", nil)
end)

test("mats bar: the backdrop's edge follows the skin's bar border, one flat pixel under None", function()
    -- red under: a fixed WHITE8X8 1 px edge whatever bar.borderStyle and bar.borderSize state
    local B = bags(HELD)
    local NS = B.NS
    local f = NS.MatsBar.Frame()
    NS.SetByPath("skin.skin", "ka0s")
    local bd = f:GetBackdrop()
    assertEqual(bd.edgeFile, "Interface\\Buttons\\WHITE8X8", "Ka0s Default's None: the flat edge")
    assertEqual(bd.edgeSize, 1)
    -- LibSharedMedia as the client has it: the border names it registers (the suite loads none)
    local LSM = B.m.LibStub("LibSharedMedia-3.0", true) or B.m.LibStub:NewLibrary("LibSharedMedia-3.0", 1)
    local TOOLTIP_EDGE = "Interface\\Tooltips\\UI-Tooltip-Border"
    rawset(LSM, "Fetch", function(_, kind, key) return kind == "border" and key == "Blizzard Tooltip" and TOOLTIP_EDGE or nil end)
    NS.SetByPath("skin.skin", "wow")
    bd = f:GetBackdrop()
    assertEqual(bd.edgeFile, TOOLTIP_EDGE, "WoW Default's style through LibSharedMedia")
    assertEqual(bd.edgeSize, 2, "at the skin's size")
    NS.MatsBar.Icons()[1]:__fire("OnEnter")
    assertEqual(NS.MatsBarBar.Flyout():GetBackdrop().edgeFile, bd.edgeFile, "the flyout wears it too")
    NS.SetByPath("skin.skin", NS.DEFAULT_SKIN)
end)
test("mats bar: the flyout opens upward low on the screen and downward high on it", function()
    local B = bags(HELD)
    B.NS.MatsBar.Refresh()
    local herb = B.NS.MatsBar.Icons()[1]
    local MBB = B.NS.MatsBarBar
    rawset(herb, "GetCenter", function() return 400, 100 end)
    rawset(B.m.UIParent, "GetHeight", function() return 768 end)
    herb:__fire("OnEnter")
    assertEqual(MBB.Direction(), "up", "a button in the screen's lower half opens upward")
    MBB.Close()
    rawset(herb, "GetCenter", function() return 400, 700 end)
    herb:__fire("OnEnter")
    assertEqual(MBB.Direction(), "down", "a button in the upper half opens downward")
    rawset(B.m.UIParent, "GetHeight", nil)
end)

test("mats bar: with bar.flyout on click, hover does nothing and a click toggles", function()
    local B = bags(HELD)
    B.NS.SetByPath("bar.flyout", "click")
    local herb = B.NS.MatsBar.Icons()[1]
    herb:__fire("OnEnter")
    local fly = B.NS.MatsBarBar.Flyout()
    assertTrue(fly == nil or not fly:IsShown(), "hover opens nothing")
    herb:__fire("OnClick", "LeftButton")
    fly = B.NS.MatsBarBar.Flyout()
    assertTrue(fly:IsShown(), "a click opens it")
    herb:__fire("OnClick", "LeftButton")
    assertFalse(fly:IsShown(), "a second click closes it")
    herb:__fire("OnClick", "LeftButton")
    assertTrue(fly:IsShown())
    B.NS.MatsBar.Frame():__fire("OnMouseDown", "LeftButton")
    assertFalse(fly:IsShown(), "a click on the bar's body closes it")
end)

test("mats bar: the flyout is a popup one strata above the bar (frame-layering-§1)", function()
    -- red under: the flyout drawn at the bar's own HUD strata
    local B = bags(HELD)
    B.NS.MatsBar.Icons()[1]:__fire("OnEnter")
    local fly = B.NS.MatsBarBar.Flyout()
    assertEqual(fly:GetFrameStrata(), B.NS.Constants.LAYERS.STRATA.HUD_POPUP)
    assertEqual(B.NS.Constants.LAYERS.STRATA.HUD_POPUP, "HIGH")
    assertEqual(B.NS.MatsBar.Frame():GetFrameStrata(), B.NS.Constants.LAYERS.STRATA.HUD)
end)

test("mats bar: in click mode a press outside the flyout closes it, a press on it does not", function()
    -- red under: only a re-click or the bar's body closing it (frame-layering-§4), or a listener
    -- held while the flyout is closed
    local B = bags(HELD)
    B.NS.SetByPath("bar.flyout", "click")
    local herb = B.NS.MatsBar.Icons()[1]
    herb:__fire("OnClick", "LeftButton")
    local fly = B.NS.MatsBarBar.Flyout()
    assertTrue(fly:IsShown())
    assertTrue(fly:IsEventRegistered("GLOBAL_MOUSE_DOWN"), "listening while open")
    local overFly, overHerb = true, false
    rawset(fly, "IsMouseOver", function() return overFly end)
    rawset(herb, "IsMouseOver", function() return overHerb end)
    fly:__fire("OnEvent", "GLOBAL_MOUSE_DOWN", "LeftButton")
    assertTrue(fly:IsShown(), "a press on the flyout keeps it open")
    overFly, overHerb = false, true
    fly:__fire("OnEvent", "GLOBAL_MOUSE_DOWN", "LeftButton")
    assertTrue(fly:IsShown(), "a press on its own category button is the toggle's, not a dismissal")
    overHerb = false
    fly:__fire("OnEvent", "GLOBAL_MOUSE_DOWN", "LeftButton")
    assertFalse(fly:IsShown(), "a press anywhere else closes it")
    assertFalse(fly:IsEventRegistered("GLOBAL_MOUSE_DOWN"), "and stops listening")
end)

test("mats bar: a category label is one step wide and one line", function()
    local B = bags(HELD)
    local b = B.NS.MatsBar.Icons()[1]
    local look = B.NS.MatsBar.Look()
    assertEqual(b.label:GetWidth(), look.size + look.gap)
    assertFalse(b.label:CanWordWrap())
end)

-- ── the clicks ──────────────────────────────────────────────────────────────────────────────

test("mats bar: a slot click opens the Mats Tree in used-in mode", function()
    -- red under: the slot opening the Recipe tree (v0.1.0's one window, until v0.2.0's M4)
    local B = bags(HELD)
    B.NS.SetByPath("bar.layout", "grid")
    local slot = B.NS.MatsBar.Slots()[1]
    slot:__fire("OnClick", "LeftButton")
    assertTrue(B.NS.MatsTree.IsShown(), "the Mats tree opened")
    assertFalse(B.NS.RecipeTree.IsShown(), "not the Recipe tree")
    local root = B.NS.MatsTree.View():Root()
    assertEqual(root.itemID, HERB_B)
    assertTrue(root.usedIn == true, "in used-in mode")
end)

test("mats bar: Shift+click links the item, Alt+click hides it", function()
    local B = bags(HELD)
    B.NS.SetByPath("bar.layout", "grid")
    B.shift = true
    B.NS.MatsBar.Slots()[1]:__fire("OnClick", "LeftButton")
    B.shift = false
    assertEqual(#B.links, 1)
    assertTrue(B.links[1]:find("|Hitem:" .. HERB_B, 1, true) ~= nil, "the item's link")
    assertFalse(B.NS.MatsTree.IsShown(), "a link opens nothing")
    B.alt = true
    B.NS.MatsBar.Slots()[1]:__fire("OnClick", "LeftButton")
    B.alt = false
    assertEqual(B.NS.GetSetting("bar.hidden")[HERB_B], true)
    assertEqual(#B.NS.MatsBar.Slots(), 2, "the bar rebuilt without it")
end)

test("mats bar: a right or middle click does nothing", function()
    -- red under: any button acting as a plain left click
    local B = bags(HELD)
    B.NS.SetByPath("bar.layout", "grid")
    B.NS.MatsBar.Slots()[1]:__fire("OnClick", "RightButton")
    B.NS.MatsBar.Slots()[1]:__fire("OnClick", "MiddleButton")
    assertFalse(B.NS.MatsTree.IsShown(), "no tree opened")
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
    assertTrue(B.NS.MatsTree.IsShown())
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


-- ── the settings page's own tab: the category order and the hidden mats ─────────────────────

-- Render the Mats bar page on its "Order and hidden mats" tab, recording every AceGUI widget made.
local function renderListsTab(B)
    local AceGUI = B.m.LibStub("AceGUI-3.0")
    local made, create = {}, AceGUI.Create
    AceGUI.Create = function(self, kind, ...)
        local w = create(self, kind, ...)
        made[#made + 1] = w
        return w
    end
    local H = B.NS.Helpers
    local ctx = H.__panelFor("bar")
    ctx.panel.IsShown = function() return true end
    ctx.activeTab = B.NS.L["Order and hidden mats"]
    H.RefreshPanel(ctx, true)
    AceGUI.Create = create
    local view = { made = made }
    function view.button(text, n)
        local seen = 0
        for _, w in ipairs(made) do
            if w.type == "Button" and w.text == text then
                seen = seen + 1
                if seen == (n or 1) then return w end
            end
        end
    end
    function view.has(text)
        for _, w in ipairs(made) do
            if type(w.text) == "string" and w.text:find(text, 1, true) then return true end
        end
        return false
    end
    return view
end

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

test("mats bar page: the category order is a drag list (options-ui-§18), a drop writes through the seam", function()
    -- red under: paired Move up / Move down buttons (anti-pattern #75), a drop that skips the seam,
    -- or a controller not canceled before the next render (its handles left on recycled widgets)
    local B = bags(HELD)
    local L = B.NS.L
    local W = B.NS.Widgets
    local real, made = W.ReorderList, {}
    W.ReorderList = function(opts)
        local list = real(opts)
        made[#made + 1] = { list = list, opts = opts }
        return list
    end
    local view = renderListsTab(B)
    assertEqual(view.button(L["Move up"], 1), nil, "no up/down buttons")
    assertEqual(#made, 1, "one controller for the render")
    local first = made[1]
    assertEqual(#first.list.rows, #B.NS.Constants.CATEGORIES, "one row per category")
    assertEqual(#first.list.handles, #B.NS.Constants.CATEGORIES, "each with the library's handle")
    first.opts.onMove(5, 4)
    B.m.__fireTimers()
    local order = B.NS.GetSetting("bar.order")
    assertEqual(order[4], "Cloth", "the drop moved Cloth one place up")
    assertEqual(order[5], "Stone")
    renderListsTab(B)
    W.ReorderList = real
    assertTrue(first.list.dead, "the next render canceled the old controller")
    assertEqual(#first.list.handles, 0, "and took its handles back")
end)

test("mats bar page: the Hidden mats list shows each hidden mat and Remove brings it back", function()
    local B = bags(HELD)
    B.NS.MatsBar.HideItem(HERB_B)
    local view = renderListsTab(B)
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
