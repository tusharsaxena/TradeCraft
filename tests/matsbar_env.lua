-- tests/matsbar_env.lua — the mats bar suites' shared fixture (tests/test_matsbar.lua, the switch,
-- the model, the clicks, the tooltip and the settings page; tests/test_matsbar_layout.lua, the bar,
-- the grid and the flyout; tests/test_matsbar_look.lua, the slot, the backdrop and the strip;
-- tests/test_matsbar_items.lua, Always show, Never show, the categories and the slot menu): the
-- invented items, a fresh enabled addon over a fake bag and the game tooltip as the client fills it.
--
-- The bags are a fake C_Container on the fresh mock (bag 0 only), and each item's class answers
-- through C_Item.GetItemInfoInstant, so the category comes from the seed's subclass map. Every id
-- is invented (990000+).
--
--   local E = dofile("tests/matsbar_env.lua")
--   local B = E.bags(E.HELD)   -- E.HERB_A, E.HERB_B, E.CLOTH, E.STONE, E.SWORD, E.HERBS, E.keys
--   local view = E.renderTab(B, B.NS.L["Items"])   -- the Mats bar page on one tab, every widget made
--   E.lootHistory(B, byItem)   -- a Loot History over B's mock (the account-wide bar), B.holdingsChanged()
local T = _G.TC_TEST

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
    -- a right-click's menu opens at the pointer (LibKa0s-Widgets' ContextMenu `cursor`)
    m.GetCursorPosition = function() return 0, 0 end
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

-- Render the Mats bar page on its tab `tab` (default Order), recording every AceGUI widget made.
local function renderTab(B, tab)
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
    ctx.activeTab = tab or B.NS.L["Order"]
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
            if w.labelText == text then return true end
        end
        return false
    end
    -- The widget labeled `text` (a slider, a checkbox, a dropdown).
    function view.labeled(text)
        for _, w in ipairs(made) do if w.labelText == text then return w end end
    end
    -- Every widget of AceGUI type `kind` labeled `text` (an id list's add box, a dropdown).
    function view.all(kind, text)
        local out = {}
        for _, w in ipairs(made) do
            if w.type == kind and (text == nil or w.labelText == text) then out[#out + 1] = w end
        end
        return out
    end
    return view
end

-- Ka0s Loot History's API v1 on B's mock (MA-03's account-wide bar): `byItem` is
-- { [itemID] = { [holder] = { [container] = n } } }, "Me" the current character and "Alt" another.
-- The table stays live: change it, then B.holdingsChanged() runs Loot History's HoldingsChanged and
-- the debounce (NS.Holdings bumps and sends HOLDINGS_CHANGED).
local function lootHistory(B, byItem)
    local cbs = {}
    B.m.LootHistory = { API = { v1 = {
        Version = function() return 1 end,
        IsAvailable = function() return true end,
        ItemCount = function() return 0, {} end,
        Holders = function() return { "Alt", "Me" } end,
        HolderInfo = function(h) return { name = h, isCurrent = h == "Me", isWarband = false } end,
        Holdings = function(h)
            local items = {}
            for id, per in pairs(byItem) do
                if per[h] then
                    local row = {}
                    for k, n in pairs(per[h]) do row[k] = n end
                    items[id] = row
                end
            end
            return { items = items, meta = {} }
        end,
        RegisterCallback = function(owner, event, fn) cbs[event] = { owner = owner, fn = fn } return true end,
        UnregisterCallback = function(owner, event)
            if cbs[event] and cbs[event].owner == owner then cbs[event] = nil end
        end,
    } } }
    function B.holdingsChanged()
        B.NS.Holdings:Changed()
        B.m.__fireTimers()
    end
    return byItem
end

local HELD = { { HERB_A, 10 }, { HERB_B, 30 }, { CLOTH, 8 }, { HERB_A, 5 }, { SWORD, 1 } }

local function keys(model)
    local out = {}
    for _, c in ipairs(model) do out[#out + 1] = c.key end
    return table.concat(out, ",")
end

return {
    bags = bags, keys = keys, renderTab = renderTab, lootHistory = lootHistory, HELD = HELD, HERBS = HERBS, NAMES = NAMES, CLASSES = CLASSES,
    HERB_A = HERB_A, HERB_B = HERB_B, CLOTH = CLOTH, STONE = STONE, SWORD = SWORD,
}
