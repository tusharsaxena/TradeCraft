-- tests/test_matsbar_header.lua — the mats bar's header (modules/MatsBarHeader.lua, MH-01, TradeCraft#7):
-- the strip over both layouts, the Character | Account switch over bar.account, and its settings row.
-- The fixture is tests/matsbar_env.lua's. Every id is invented (990000+).
--
-- The kit's strings measure 0 px, so `measured` gives each one 6 px a letter through NS.Compat.TextWidth.
local T = _G.TC_TEST
local test, assertEqual, assertTrue, assertFalse = T.test, T.assertEqual, T.assertTrue, T.assertFalse
local E = dofile("tests/matsbar_env.lua")
local HERB_A, HERB_B, CLOTH = E.HERB_A, E.HERB_B, E.CLOTH
local H = 24   -- the approved height

local function HELD()
    local out = {}
    for i, s in ipairs(E.HELD) do out[i] = { s[1], s[2] } end
    return out
end

-- The kit's frames answer no geometry: this one records what it is given and answers it.
local function live(f)
    if rawget(f, "__live") then return f end
    rawset(f, "__live", true)
    rawset(f, "SetSize", function(self, w, h) self.__lw, self.__lh = w, h end)
    rawset(f, "GetWidth", function(self) return self.__lw or 0 end)
    rawset(f, "GetHeight", function(self) return self.__lh or 0 end)
    rawset(f, "ClearAllPoints", function(self) self.__pts = {} end)
    rawset(f, "SetPoint", function(self, ...) self.__pts = self.__pts or {}; table.insert(self.__pts, { ... }) end)
    rawset(f, "GetPoint", function(self, i) return unpack((self.__pts or {})[i or 1] or {}) end)
    return f
end

-- The fixture with the bar, its header and the header's sides answering their geometry.
local function bags(slots, opts)
    local B = E.bags(slots or HELD(), opts)
    local MH = B.NS.MatsBarHeader
    live(B.NS.MatsBar.Frame())
    if MH.Frame() then live(MH.Frame()); live(MH.Side("character")); live(MH.Side("account")) end
    B.NS.MatsBar.Refresh()
    return B
end

local function measured(B)
    B.NS.Compat.TextWidth = function(fs) return 6 * #(fs:GetText() or "") end
    B.NS.MatsBar.Refresh()
    return B
end

-- The bags' mats at home and some more elsewhere, with a Loot History that answers.
local function withSource(slots, opts)
    local B = bags(slots, opts)
    E.lootHistory(B, { [HERB_A] = { Me = { bank = 5 }, Alt = { bags = 100 } }, [CLOTH] = { Alt = { bank = 7 } } })
    B.holdingsChanged()
    return B
end

-- The data addon is gone: its global answers nothing, and the bags' own bump finds out.
local function dropSource(B)
    B.m.LootHistory = nil
    B.holdingsChanged()
end

-- Runs `fn` counting the writes that reach bar.account.
local function writes(B, fn)
    local NS, n, real = B.NS, 0, B.NS.SetByPath
    NS.SetByPath = function(path, ...)
        if path == "bar.account" then n = n + 1 end
        return real(path, ...)
    end
    fn()
    NS.SetByPath = real
    return n
end

local function lit(MH)
    return (MH.Side("character").lit and "character" or "") .. (MH.Side("account").lit and "account" or "")
end

local function setLayout(B, layout)
    B.NS.MatsBar.SetLayout(layout)
    local at = layout == "grid" and B.NS.MatsBar.Slots() or B.NS.MatsBar.Icons()
    live(at[1])
    B.NS.MatsBar.Refresh()   -- the pool hands the same slot back
    at = layout == "grid" and B.NS.MatsBar.Slots() or B.NS.MatsBar.Icons()
    return live(at[1]).__pts and at or error("the first slot was not laid")
end

test("mats bar header: on, the slots sit 24 px lower and the bar is 24 px taller; off, sizes and places are the old ones, in both layouts", function()
    -- red under: a header drawn over the first row, one layout left out, or a trace of it once off
    local B = bags(HELD())
    local NS, MB, MH = B.NS, B.NS.MatsBar, B.NS.MatsBarHeader
    for _, layout in ipairs({ "bar", "grid" }) do
        for _, grow in ipairs({ "right", "left", "down", "up" }) do
            NS.SetByPath("bar.grow", grow)
            NS.SetByPath("bar.header", false)
            assertEqual(MH.Height(), 0)
            local at = setLayout(B, layout)
            local x0, y0 = MB.PlaceOf(at[1])
            local _, _, _, _, off0 = at[1]:GetPoint(1)
            local w0, h0 = MB.Frame():GetWidth(), MB.Frame():GetHeight()
            assertFalse(MH.Frame() ~= nil and MH.Frame():IsShown(), "off: nothing drawn")
            NS.SetByPath("bar.header", true)
            assertEqual(MH.Height(), H)
            at = setLayout(B, layout)
            local x1, y1 = MB.PlaceOf(at[1])
            local _, _, _, _, off1 = at[1]:GetPoint(1)
            local what = layout .. " growing " .. grow
            assertEqual(x1, x0, what .. ": the same column")
            assertEqual(y1, y0 + H, what .. ": 24 px lower")
            assertEqual(off1, off0 - H, what .. ": on the frame too")
            assertEqual(MB.Frame():GetHeight(), h0 + H, what .. ": 24 px taller")
            assertEqual(MB.Frame():GetWidth(), math.max(w0, MH.MinWidth()), what .. ": as wide")
            assertTrue(MH.Frame():IsShown())
            local point, _, rel, _, y = MH.Frame():GetPoint(1)
            assertEqual(point .. rel, "TOPLEFTTOPLEFT", what .. ": the header is on top")
            assertTrue(y <= 0 and y > -H, "inside the bar's edge")
        end
    end
end)

test("mats bar header: the header off, the bar never narrower than its own layout", function()
    local B = bags({ { HERB_A, 1 } })
    B.NS.SetByPath("bar.iconSize", 24)
    B.NS.SetByPath("bar.header", false)
    assertEqual(B.NS.MatsBar.Frame():GetWidth(), 24 + 2 * 4, "one 24 px icon and the padding")
end)

test("mats bar header: a pick writes bar.account through the seam and the lit side follows; the lit side writes nothing", function()
    -- red under: a switch with a state of its own, one that skips the seam, or a click on the lit side
    -- rebuilding the bar
    local B = withSource()
    local NS, MH = B.NS, B.NS.MatsBarHeader
    assertEqual(table.concat({ MH.State(), tostring(select(2, MH.State())) }, ","), "account,true")
    assertEqual(lit(MH), "account")
    assertEqual(writes(B, function() assertFalse(MH.Pick("account")) end), 0, "already lit")
    assertEqual(writes(B, function() MH.Side("character"):__fire("OnClick", "LeftButton") end), 1)
    assertEqual(NS.GetSetting("bar.account"), false)
    assertEqual(lit(MH), "character")
    assertEqual(B.cat("Herb").account, nil, "the bar counts the bags alone")
    assertEqual(writes(B, function() assertFalse(MH.Pick("character")) end), 0)
    assertTrue(MH.Pick("account"))
    assertEqual(NS.GetSetting("bar.account"), true)
    assertEqual(lit(MH), "account")
    assertEqual(B.cat("Herb").account, 150, "and the whole account again")
    assertFalse(MH.Pick("nonsense"))
end)

test("mats bar header: with no data addon Account is disabled, writes nothing and names the two addons", function()
    local B = bags(HELD())
    local NS, MH = B.NS, B.NS.MatsBarHeader
    local side, available = MH.State()
    assertEqual(side, "character")
    assertEqual(available, false)
    local acct = MH.Side("account")
    assertFalse(acct:IsEnabled(), "Account is disabled")
    assertTrue(MH.Side("character"):IsEnabled())
    assertEqual(writes(B, function()
        assertFalse(MH.Pick("account"))
        assertFalse(MH.Pick("character"), "lit already, whatever is stored")
    end), 0)
    acct:__fire("OnEnter")
    assertEqual(B.m.GameTooltip.lines[1], NS.L["Account"], "its word is the tooltip's title")
    assertEqual(B.m.GameTooltip.lines[2], "Needs Ka0s Loot History or Syndicator to count your bank and alts.")
    acct:__fire("OnLeave")
    assertFalse(B.m.GameTooltip:IsShown(), "the tooltip leaves with the pointer")
end)

test("mats bar header: a data addon that goes away lights Character and dims Account, the saved setting untouched (Review Focus 2)", function()
    -- red under: a switch lit from the stored setting, a recount in place that leaves the header as it
    -- was (the bags' mats did not change, so nothing is laid), or a write to bar.account on the way
    local B = bags(HELD())
    E.lootHistory(B, {})   -- the account holds nothing more: the shape is the same with and without it
    B.holdingsChanged()
    local NS, MH = B.NS, B.NS.MatsBarHeader
    assertEqual(lit(MH), "account")
    assertEqual(writes(B, function() dropSource(B) end), 0)
    assertEqual(lit(MH), "character", "Character lights")
    assertFalse(MH.Side("account"):IsEnabled(), "Account dims")
    assertEqual(NS.GetSetting("bar.account"), true, "the setting stays")
    E.lootHistory(B, {})
    B.holdingsChanged()
    assertEqual(lit(MH), "account", "and the mode comes back with the addon")
    assertTrue(MH.Side("account"):IsEnabled())
end)

test("mats bar header: in character mode a data addon that comes or goes relights the switch with no walk of the account", function()
    -- red under: OnHoldingsChanged's early return leaving the switch dimmed, or availability asked by
    -- walking the account (NS.Holdings:AccountItems)
    local B = bags(HELD())
    local NS, MH = B.NS, B.NS.MatsBarHeader
    NS.SetByPath("bar.account", false)
    local walks, real = 0, NS.Holdings.AccountItems
    NS.Holdings.AccountItems = function(...) walks = walks + 1 return real(...) end
    assertFalse(MH.Side("account"):IsEnabled())
    E.lootHistory(B, {})
    B.holdingsChanged()
    assertTrue(MH.Side("account"):IsEnabled(), "it came")
    assertEqual(lit(MH), "character")
    B.bump()
    NS.MatsBar.Refresh()
    dropSource(B)
    assertFalse(MH.Side("account"):IsEnabled(), "it went")
    assertEqual(walks, 0, "the account was never walked")
end)

test("mats bar header: a source that cannot list the account leaves Character lit", function()
    -- red under: Account lit over a bar that counts the bags (an older Syndicator, no enumeration)
    local B = withSource()
    B.m.LootHistory.API.v1.Holders = nil
    B.holdingsChanged()
    local side, available = B.NS.MatsBarHeader.State()
    assertEqual(side, "character")
    assertEqual(available, false)
end)

test("mats bar header: the switch is two icons at the right at every width, the title goes when it does not fit, and both sides still take a click (Review Focus 1)", function()
    -- red under: words in the switch, icons that leave the right end, a title under the switch, a bar
    -- narrower than the two icons, or sides of no width
    local B = measured(withSource({ { HERB_A, 1 }, { CLOTH, 1 }, { E.STONE, 1 } }))
    local NS, MB, MH = B.NS, B.NS.MatsBar, B.NS.MatsBarHeader
    -- "Mats" 24: the title and the icons take 7 + 24 + 8 + 40 + 2 = 81
    local function atRight(what)
        local c, a = MH.Side("character"), MH.Side("account")
        local p, to, rel = a:GetPoint(1)
        assertTrue(p == "RIGHT" and to == MH.Frame() and rel == "RIGHT", what .. ": Account at the right end")
        p, to, rel = c:GetPoint(1)
        assertTrue(p == "RIGHT" and to == a and rel == "LEFT", what .. ": Character beside it")
        assertTrue(c.art:IsShown() and a.art:IsShown() and c.text == nil and a.text == nil, what .. ": icons, no words")
    end
    NS.SetByPath("bar.iconSize", 64)
    local _, mode = MH.Side("character")
    assertEqual(mode, "title", "208 px")
    assertTrue(MH.Frame().label:IsShown())
    atRight("208 px")
    NS.SetByPath("bar.grow", "down")
    NS.SetByPath("bar.iconSize", 24)
    for _, padding in ipairs({ 4, 2, 0 }) do
        NS.SetByPath("bar.padding", padding)
        assertEqual(select(2, MH.Side("character")), "icons", "one icon wide")
        local c, a = MH.Side("character"), MH.Side("account")
        assertEqual(MB.Frame():GetWidth(), MH.MinWidth(), "never narrower than the two icons")
        assertTrue(c:GetWidth() + a:GetWidth() <= MH.Frame():GetWidth(), "both sides are inside the strip")
        assertTrue(c:GetWidth() >= 16 and a:GetWidth() >= 16 and c:GetHeight() >= 12, "and big enough to click")
        assertFalse(MH.Frame().label:IsShown(), "no room for the title")
        atRight("one icon wide")
    end
    assertTrue(tostring(MH.Side("character").art:GetTexture()):find("person", 1, true) ~= nil)
    assertTrue(tostring(MH.Side("account").art:GetTexture()):find("people", 1, true) ~= nil)
    MH.Side("character"):__fire("OnClick", "LeftButton")
    assertEqual(NS.GetSetting("bar.account"), false, "Character clicks")
    MH.Side("account"):__fire("OnClick", "LeftButton")
    assertEqual(NS.GetSetting("bar.account"), true, "and so does Account")
    MH.Side("account"):__fire("OnEnter")
    assertEqual(B.m.GameTooltip.lines[1], NS.L["Account"], "an icon's tooltip is titled with its word")
end)

test("mats bar header: the empty list's hint line and an empty unlocked bar clear the header", function()
    local B = bags({})
    local NS, MB, MH = B.NS, B.NS.MatsBar, B.NS.MatsBarHeader
    local function height(on)
        NS.SetByPath("bar.header", on)
        return MB.Frame():GetHeight()
    end
    NS.SetByPath("locked", false)
    assertEqual(height(true) - height(false), H, "an empty unlocked bar")
    NS.SetByPath("locked", true)
    NS.SetByPath("bar.mode", "always")
    height(false)
    assertTrue(MB.Frame().hint:IsShown())
    local _, _, _, _, y0 = MB.Frame().hint:GetPoint(1)
    assertEqual(y0, 0, "off: centered as before")
    assertEqual(height(true) - height(false), H, "the hint's bar")
    height(true)
    local _, _, _, _, y = MB.Frame().hint:GetPoint(1)
    assertEqual(y, -H / 2, "the hint is centered in what the header leaves")
    assertEqual(MB.Frame().hint:GetNumPoints(), 1, "one anchor, however often it is laid")
    assertTrue(MH.Frame():IsShown())
end)

test("mats bar header: picking Character with empty bags keeps the header up, so the switch can go back", function()
    -- red under: the bar hiding with its last mat, taking the only switch back with it
    local B = withSource({})
    local NS, MB, MH = B.NS, B.NS.MatsBar, B.NS.MatsBarHeader
    assertTrue(MB.IsShown(), "the account's mats")
    assertTrue(MH.Pick("character"))
    assertEqual(#B.model(), 0)
    assertTrue(MB.IsShown(), "no mats, but the switch stays")
    assertEqual(MB.Frame():GetHeight(), H + 2 * 4, "the header and its padding, no empty row")
    assertTrue(MH.Pick("account"))
    assertTrue(#MB.Icons() > 0)
    MH.Pick("character")
    dropSource(B)
    assertFalse(MB.IsShown(), "nothing to switch to: an empty locked bar hides as it always has")
    E.lootHistory(B, {})
    B.holdingsChanged()
    assertTrue(MB.IsShown(), "and is back with the data addon")
    NS.SetByPath("bar.header", false)
    assertFalse(MB.IsShown(), "header off: hidden as before")
end)

test("mats bar header: it draws under every skin, its colors the skin's, and a skin switch repaints it", function()
    local B = withSource()
    local NS, MH = B.NS, B.NS.MatsBarHeader
    local function rgb(r, g, b) return ("%.3f,%.3f,%.3f"):format(r or -1, g or -1, b or -1) end
    for _, opt in ipairs(NS.SKIN_OPTIONS) do
        NS.SetByPath("skin.skin", opt.value)
        NS.MatsBar.Refresh()
        assertTrue(MH.Frame():IsShown(), opt.value)
        assertEqual(rgb(MH.Frame().label:GetTextColor()), rgb(NS.Skin.Color("title.text")), opt.value .. ": the title")
        assertEqual(rgb(MH.Side("account").art:GetVertexColor()), rgb(NS.Skin.Color("btnPrimary.text")), opt.value .. ": the lit side")
        assertEqual(rgb(MH.Side("character").art:GetVertexColor()), rgb(NS.Skin.Color("btn.icon")), opt.value .. ": the other")
        assertEqual(lit(MH), "account", opt.value)
    end
    NS.SetByPath("skin.skin", NS.DEFAULT_SKIN)
end)

test("mats bar header: its title takes the HUD face, so Ignore fonts covers it, and a plain repaint sets none", function()
    local B = withSource()
    local NS, MH = B.NS, B.NS.MatsBarHeader
    local strings, real = {}, NS.Skin.HudFont
    NS.Skin.HudFont = function(fs, ...) strings[fs] = (strings[fs] or 0) + 1 return real(fs, ...) end
    local title = MH.Frame().label
    NS.MatsBar.Refresh()
    assertEqual(strings[title] or 0, 0, "a repaint sets no face")
    NS.SetByPath("skin.ignoreFonts", true)
    assertTrue((strings[title] or 0) > 0, "Ignore fonts repaints it")
end)

test("mats bar header: test mode's switch flips the sample, with no data addon", function()
    local B = bags(HELD())
    local NS, MH = B.NS, B.NS.MatsBarHeader
    NS.ToggleTestMode()
    assertEqual(MH.State(), "account", "the sample counts an account")
    assertEqual(lit(MH), "account")
    assertTrue(NS.MatsBar.Model()[1].account ~= nil)
    assertTrue(MH.Pick("character"))
    assertEqual(NS.MatsBar.Model()[1].account, nil, "the bags-only sample")
    assertEqual(lit(MH), "character")
    assertTrue(MH.Pick("account"))
    NS.ToggleTestMode()
    assertEqual(lit(MH), "character", "back to the live bar: no data addon")
    assertFalse(MH.Side("account"):IsEnabled())
end)

test("mats bar header: a recount in place leaves it alone, and it is one frame for good", function()
    local B = withSource()
    local NS, MB, MH = B.NS, B.NS.MatsBar, B.NS.MatsBarHeader
    local strip, side = MH.Frame(), MH.Side("account")
    local paints, real = 0, MH.Paint
    MH.Paint = function(...) paints = paints + 1 return real(...) end
    B.slots[1][2] = 12
    B.bump()
    B.m.__fireTimers()
    assertEqual(paints, 0, "new counts, same shape: the header is not laid again")
    MH.Paint = real
    local made = #B.made
    MB.Refresh()
    NS.SetByPath("bar.header", false)
    NS.SetByPath("bar.header", true)
    assertEqual(#B.made, made, "no frame is made twice")
    assertTrue(MH.Frame() == strip and MH.Side("account") == side)
end)

test("mats bar header: stood down, a pick writes nothing", function()
    local B = withSource()
    local NS, MH = B.NS, B.NS.MatsBarHeader
    NS.SetByPath("enabled", false)
    assertEqual(writes(B, function()
        assertFalse(MH.Pick("character"))
        MH.Side("character"):__fire("OnClick", "LeftButton")
    end), 0)
    assertEqual(NS.GetSetting("bar.account"), true)
end)

test("mats bar header: a click on the switch in combat with a flyout open raises nothing, and the flyout follows the new counts (Review Focus 3)", function()
    -- red under: the press closing a clicked-open flyout before the click lands (GLOBAL_MOUSE_DOWN
    -- outside it), a protected call, or a flyout left on the other side's stacks
    for _, how in ipairs({ "click", "hover" }) do
        local B = withSource()
        local NS, MB, BL, MH = B.NS, B.NS.MatsBar, B.NS.MatsBarBar, B.NS.MatsBarHeader
        NS.SetByPath("bar.flyout", how)
        local herb = MB.Icons()[1]
        if how == "click" then herb:__fire("OnClick", "LeftButton") else herb:__fire("OnEnter") end
        assertEqual(BL.OpenKey(), "Herb", how .. ": open")
        assertEqual(B.slotFor(HERB_A).total:GetText(), "/120", "15 in the bags, 5 and 100 elsewhere")
        B.m.inCombat = true
        B.m.__fireEvent("PLAYER_REGEN_DISABLED")
        local char = MH.Side("character")
        rawset(char, "IsMouseOver", function() return true end)
        rawset(BL.Flyout(), "IsMouseOver", function() return false end)
        for _, b in ipairs(MB.Icons()) do rawset(b, "IsMouseOver", function() return false end) end
        if how == "hover" then herb:__fire("OnLeave") end
        BL.Flyout():__fire("OnEvent", "GLOBAL_MOUSE_DOWN", "LeftButton")
        assertEqual(BL.OpenKey(), "Herb", how .. ": the press on the switch leaves it open")
        char:__fire("OnClick", "LeftButton")
        assertEqual(NS.GetSetting("bar.account"), false, how)
        assertEqual(BL.OpenKey(), "Herb", how .. ": still open")
        assertEqual(B.slotFor(HERB_A).total:GetText() or "", "", how .. ": on the bags alone")
        assertEqual(B.slotFor(HERB_B).count:GetText(), "30")
        B.m.__fireTimers()
        assertEqual(BL.OpenKey(), how == "click" and "Herb" or nil, how .. ": a hovered flyout still closes after its grace")
        for _, e in ipairs(B.made) do
            assertFalse(tostring(e.template or ""):find("Secure", 1, true) ~= nil, "no secure template")
        end
    end
end)

test("mats bar header: the strip takes no mouse, and a side under the pointer holds the bar's fade", function()
    -- red under: a strip that eats the bar's drag, or a bar that fades while the switch is pointed at
    local B = withSource()
    local NS, MB, MH = B.NS, B.NS.MatsBar, B.NS.MatsBarHeader
    for _, script in ipairs({ "OnMouseDown", "OnMouseUp", "OnEnter", "OnDragStart" }) do
        assertEqual(MH.Frame():GetScript(script), nil, "a drag on the header moves the bar: no " .. script)
    end
    NS.SetByPath("bar.fadeAlpha", 0.4)
    local over = false
    rawset(MB.Frame(), "IsMouseOver", function() return over end)
    MB.UpdateFade()
    assertEqual(MB.Frame():GetAlpha(), 0.4)
    over = true
    MH.Side("account"):__fire("OnEnter")
    assertEqual(MB.Frame():GetAlpha(), 1, "seen while the switch is pointed at")
    over = false
    MH.Side("account"):__fire("OnLeave")
    assertEqual(MB.Frame():GetAlpha(), 0.4)
end)

test("mats bar header: the bar's edge sets how far in it sits", function()
    local B = bags(HELD())
    local NS, MH = B.NS, B.NS.MatsBarHeader
    NS.SetByPath("bar.border", true)
    NS.SetByPath("bar.borderSize", 3)
    local _, _, _, x, y = MH.Frame():GetPoint(1)
    assertTrue(x > 0 and y == -x, "inside a 3 px edge")
    assertEqual(MH.Frame():GetHeight(), H - x, "and the slots still start 24 px down")
    NS.SetByPath("bar.border", false)
    if not NS.MatsBarSlot.SkinBorderWins() then
        assertEqual(select(4, MH.Frame():GetPoint(1)), 0, "flush with no edge")
    end
end)

test("mats bar settings: Show header closes Look > Backdrop and border, on by default, dimmed while the bar is off, and reaches the bar at once", function()
    local B = bags(HELD())
    local NS, L = B.NS, B.NS.L
    local row = NS.FindSchemaRow("bar.header")
    assertTrue(row ~= nil, "a schema row, so the CLI and the resets reach it")
    assertEqual(row.default, true)
    assertEqual(NS.defaults.profile.bar.header, true)
    assertEqual(row.group, L["Look"])
    assertEqual(row.subgroup, L["Backdrop and border"])
    assertFalse(row.disabledIf(row) == true)
    local view = E.renderTab(B, L["Look"])
    local box = view.labeled(L["Show header"])
    assertTrue(box ~= nil, "drawn on the Look tab")
    box:__fire("OnValueChanged", false)
    assertEqual(NS.GetSetting("bar.header"), false)
    assertFalse(NS.MatsBarHeader.Frame():IsShown(), "the header went at once")
    NS.SetByPath("bar.enabled", false)
    assertTrue(row.disabledIf(row) == true, "dimmed while the bar is off")
end)

-- The bar layout with every category open()ed: where the flyout was anchored on its button, and the way.
local function flyoutAt(B, i)
    local BL, btn, y = B.NS.MatsBarBar, B.NS.MatsBar.Icons()[i], nil
    BL.Close()
    BL.Open(btn, B.model()[i])
    rawset(BL.Flyout(), "SetPoint", function(_, _, _, _, _, dy) y = dy end)
    BL.Open(btn, B.model()[i])
    rawset(BL.Flyout(), "SetPoint", nil)
    return y, BL.Direction()
end

test("mats bar header: a flyout opening up from the top row clears the header, so the switch stays in reach (REV-FIX)", function()
    -- red under: a flyout bar.flyGap over its button, on the strata above the switch it then covers
    local B = withSource()
    local NS, MB = B.NS, B.NS.MatsBar
    local gap, pad = NS.GetSetting("bar.flyGap"), MB.Look().pad
    NS.SetByPath("bar.flyGrow", "up")
    for _, labels in ipairs({ "none", "below", "above" }) do
        NS.SetByPath("bar.labels", labels ~= "none")
        if labels ~= "none" then NS.SetByPath("bar.labelPoint", labels) end
        local over = labels == "above" and MB.Look().labelH or 0
        NS.SetByPath("bar.header", true)
        for i = 1, #MB.Icons() do
            local y, dir = flyoutAt(B, i)
            assertEqual(dir, "up")
            assertEqual(y, gap + H + pad + over, labels .. ": over the bar's top edge")
        end
        NS.SetByPath("bar.header", false)
        assertEqual(flyoutAt(B, 1), gap + over, labels .. ": header off, on its button as before")
    end
    NS.SetByPath("bar.labels", false)
    NS.SetByPath("bar.header", true)
    NS.SetByPath("bar.flyScale", 2)
    assertEqual(flyoutAt(B, 1), (gap + H + pad) / 2, "in the bar's pixels at any flyout scale")
    NS.SetByPath("bar.flyScale", 1)
    NS.SetByPath("bar.flyGrow", "down")
    assertEqual(flyoutAt(B, 1), -gap, "opening down it never met the header")
    NS.SetByPath("bar.flyGrow", "up")
    NS.SetByPath("bar.wrapAfter", 1)
    assertEqual(flyoutAt(B, 1), gap + H + pad, "the first row")
    assertEqual(flyoutAt(B, 2), gap, "a lower row's stays by its button: the row above is between them")
end)

test("mats bar header: the hover close waits long enough to cross the header, whatever the delay is set to (REV-FIX)", function()
    -- red under: Close after leaving at 0 shutting an upward flyout before the pointer is over the header
    local B = withSource()
    local NS, MB = B.NS, B.NS.MatsBar
    local delay
    local function leave(dir, set)
        NS.SetByPath("bar.flyGrow", dir)
        NS.SetByPath("bar.flyCloseDelay", set)
        flyoutAt(B, 1)
        local real = NS.addon.ScheduleTimer
        NS.addon.ScheduleTimer = function(self, fn, d) delay = d return real(self, fn, d) end
        MB.Icons()[1]:__fire("OnLeave")
        NS.addon.ScheduleTimer = real
        return delay
    end
    assertEqual(leave("up", 0), NS.Constants.MATS_BAR.FLY_GRACE)
    assertEqual(leave("up", 1.2), 1.2, "a longer one stands")
    assertEqual(leave("down", 0), 0, "nothing to cross")
    NS.SetByPath("bar.header", false)
    assertEqual(leave("up", 0), 0)
end)

test("mats bar header: a data addon that cannot list the account leaves Account disabled in character mode too (REV-FIX)", function()
    -- red under: Account offered because a source answers at all, and a pick that lights Character,
    -- drops the empty bar and cannot be taken back
    local B = bags({})
    B.m.Syndicator = {
        API = {
            IsReady = function() return true end,
            GetCurrentCharacter = function() return "Me-Realm" end,
            GetInventoryInfoByItemID = function() return { characters = {}, guilds = {}, warband = { 0 } } end,
        },
        CallbackRegistry = { RegisterCallback = function() end, UnregisterCallback = function() end },
    }
    local NS, MB, MH = B.NS, B.NS.MatsBar, B.NS.MatsBarHeader
    NS.SetByPath("bar.account", false)
    B.bump()
    B.m.__fireTimers()
    assertEqual(NS.Holdings:Source(), "syndicator", "precondition: it answers")
    local side, available = MH.State()
    assertEqual(side, "character")
    assertEqual(available, false)
    assertEqual(writes(B, function() assertFalse(MH.Pick("account")) end), 0)
    assertFalse(MB.IsShown(), "no empty bar held up for a switch with one side")
    local walks = 0
    B.m.Syndicator.API.GetAllCharacters = function() walks = walks + 1 return { "Me-Realm" } end
    B.m.Syndicator.API.GetByCharacterFullName = function() walks = walks + 1 return {} end
    assertEqual(select(2, MH.State()), true, "one that can is offered")
    assertEqual(walks, 0, "without a walk")
end)

test("mats bar header: a side's tooltip opens centered above its icon, not beside the bar (TC-32)", function()
    -- red under: the body placement (Tip.ShowLines' "body" with the bar as its group) on the header, which
    -- is the bar's title bar: standalone-windows, Tooltip placement, the chrome rule
    local B = withSource()
    local scr = dofile("tests/_kit/mock_screen.lua")(B.m, { width = 1920, height = 1080, scale = 1 })
    local function at(f, left, bottom, w, h)
        for name, v in pairs({ GetLeft = left, GetBottom = bottom, GetRight = left + w, GetTop = bottom + h,
                               GetWidth = w, GetHeight = h, GetEffectiveScale = 1 }) do
            rawset(f, name, function() return v end)
        end
    end
    local tip = scr.tooltip{ width = 200, height = 60 }
    B.m.GameTooltip = tip
    local MH = B.NS.MatsBarHeader
    at(B.NS.MatsBar.Frame(), 800, 400, 300, 80)
    for side, x in pairs({ character = 1050, account = 1070 }) do
        local b = MH.Side(side)
        at(b, x, 460, 20, 18)
        b:__fire("OnEnter")
        local l, bottom, r = scr.rectOf(tip)
        assertTrue(l ~= nil, side .. ": placed")
        assertEqual((l + r) / 2, x + 10, side .. ": centered on its icon")
        assertTrue(bottom >= 478, side .. ": above it")
        b:__fire("OnLeave")
    end
    scr.restore()
end)
