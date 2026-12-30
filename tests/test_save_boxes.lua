-- tests/test_save_boxes.lua — the one text box this addon makes whose text is stored, the Items tab's New
-- category name (settings/PageMatsBarItems.lua), is a save box of the library's: an add box (options-ui-§36,
-- standalone-windows "Typed text is saved on Enter or Save, and the box shows whether it is";
-- Ka0sAddonsCommonTasks docs/2026-12-31-SAVE_BOXES). Every case drives the real page on
-- tests/matsbar_env.lua's fake bag through tests/save_box_bench.lua, whose edit boxes behave as the client's.
local T = _G.TC_TEST
local test, assertEqual, assertTrue, assertFalse = T.test, T.assertEqual, T.assertTrue, T.assertFalse
local E = dofile("tests/matsbar_env.lua")

local NAME = "Alchemy supplies"

--- Run `body(c)` on the Mats bar page's Items tab of a fresh addon. `c.box()` is the name box on screen now,
--- `c.state()` its state, `c.names()` the stored categories joined, `c.draw(tab)` draws the page again and
--- `c.said(fn)` the chat lines `fn` printed.
local function onItems(body)
    local B = E.bags(E.HELD)
    local NS, L = B.NS, B.NS.L
    local bench = dofile("tests/save_box_bench.lua")(B.m)
    local c = { B = B, NS = NS, L = L, bench = bench }
    function c.box()
        local made = B.m.LibStub("AceGUI-3.0", true).__created
        for i = #made, 1, -1 do
            local w = made[i]
            if w.type == "EditBox" and w.labelText == L["New category name"] and not w.__released then return w end
        end
        error("no name box on screen", 2)
    end
    function c.state() return NS.Helpers.SaveBoxState(c.box()) end
    function c.names()
        local out = {}
        for i, e in ipairs(NS.GetSetting("bar.custom")) do out[i] = e.name end
        return table.concat(out, ",")
    end
    function c.draw(tab) return E.renderTab(B, tab or L["Items"]) end
    function c.said(fn)
        local lines, print_ = {}, NS.Print
        NS.Print = function(line) lines[#lines + 1] = line end
        local ok, err = pcall(fn)
        NS.Print = print_
        if not ok then error(err, 0) end
        return lines
    end
    bench.run(function()
        c.draw()
        body(c)
    end)
end

test("save box: New category name starts empty with a muted Add inside it, and no Add button stands beside it", function()
    -- red under: the separate Add button kept, or the library's Save where the page's word is Add
    onItems(function(c)
        assertEqual(c.state(), "empty")
        assertEqual(c.bench.word(c.box()), c.L["Add"])
        assertFalse(c.bench.edge(c.box()))
        local n = 0
        for _, w in ipairs(c.draw().made) do
            if w.type == "Button" and w.text == c.L["Add"] then n = n + 1 end
        end
        assertEqual(n, 3, "only the three id lists have an Add button of their own")
    end)
end)

test("save box: a typed category name is not stored by leaving the box, a refresh, a redraw or the page closing", function()
    -- red under: a box that stores on losing focus, or a redraw that loses the text (no draftKey)
    onItems(function(c)
        local w = c.box()
        c.bench.type(w, NAME)
        assertEqual(c.state(), "unsaved"); assertTrue(c.bench.edge(w)); assertEqual(c.bench.word(w), c.L["Add"])
        c.bench.leave(w)
        assertEqual(c.state(), "unsaved"); assertEqual(w:GetText(), NAME)
        c.NS.Helpers.RefreshScalars()
        assertEqual(c.box():GetText(), NAME)
        c.draw()
        assertTrue(c.box() ~= w, "the redraw kept the widget, so the case proves nothing")
        assertEqual(c.box():GetText(), NAME); assertEqual(c.state(), "unsaved")
        c.draw(c.L["Order"])
        c.draw()
        assertEqual(c.box():GetText(), NAME, "a tab away and back"); assertEqual(c.state(), "unsaved")
        -- the page closes, is owed a redraw meanwhile, and opens again
        local ctx = c.NS.Helpers.__panelFor("bar")
        ctx.panel.IsShown = function() return false end
        w = c.box()
        c.bench.leave(w)
        c.NS.Helpers.RefreshAllPanels()
        ctx.panel.IsShown = function() return true end
        ctx.panel:GetScript("OnShow")(ctx.panel)
        assertTrue(c.box() ~= w, "the page was not drawn again")
        assertEqual(c.box():GetText(), NAME); assertEqual(c.state(), "unsaved")
        assertEqual(c.names(), "", "and nothing was stored")
    end)
end)

test("save box: Enter adds the category, and so does the Add inside the box; each empties it after a green Saved", function()
    -- red under: a box that keeps the added name, a green look lost to the page's own redraw, or a dead button
    onItems(function(c)
        c.bench.type(c.box(), "  " .. NAME .. " ")
        c.bench.press(c.box(), "Enter")
        assertEqual(c.names(), NAME, "stored trimmed")
        assertEqual(c.box():GetText(), ""); assertEqual(c.state(), "justSaved")
        assertEqual(c.bench.word(c.box()), c.L["Saved"]); assertTrue(c.bench.edge(c.box()))
        c.bench.wait()
        assertEqual(c.state(), "empty"); assertEqual(c.bench.word(c.box()), c.L["Add"])
        assertFalse(c.bench.edge(c.box()))
        c.bench.type(c.box(), "Smithing supplies")
        c.bench.click(c.box())
        assertEqual(c.names(), NAME .. ",Smithing supplies"); assertEqual(c.state(), "justSaved")
        c.draw()
        assertEqual(c.box():GetText(), "", "an added name does not come back with a redraw")
    end)
end)

test("save box: Escape empties the name box and lets go of the keys, for good", function()
    onItems(function(c)
        local w = c.box()
        c.bench.type(w, NAME)
        c.bench.press(w, "Escape")
        assertEqual(w:GetText(), ""); assertEqual(c.state(), "empty"); assertFalse(w.editbox:HasFocus())
        c.draw()
        assertEqual(c.box():GetText(), ""); assertEqual(c.names(), "")
    end)
end)

test("save box: a refused category name stays in the box, not saved, with one line saying why", function()
    -- red under: onSave answering nothing (an add box takes that for a yes and empties itself)
    onItems(function(c)
        assertTrue(c.NS.MatsBarItems.AddCategory(NAME) ~= nil)
        c.draw()
        for _, taken in ipairs({ NAME:upper(), c.L["Herb"] }) do
            c.bench.type(c.box(), taken)
            local lines = c.said(function() c.bench.press(c.box(), "Enter") end)
            assertEqual(#lines, 1)
            assertEqual(lines[1], c.L["There is already a category named %s."]:format(taken))
            assertEqual(c.box():GetText(), taken); assertEqual(c.state(), "unsaved")
        end
        assertEqual(c.names(), NAME)
        c.bench.type(c.box(), "   ")
        assertEqual(#c.said(function() c.bench.press(c.box(), "Enter") end), 0, "spaces alone are nothing to add")
        assertEqual(c.state(), "empty"); assertEqual(c.names(), NAME)
    end)
end)

test("save box: a category name saved in combat is refused and stays; it adds after the fight", function()
    onItems(function(c)
        c.bench.type(c.box(), NAME)
        c.B.m.inCombat = true
        c.bench.press(c.box(), "Enter")
        c.bench.click(c.box())
        c.B.m.inCombat = false
        assertEqual(c.names(), ""); assertEqual(c.box():GetText(), NAME); assertEqual(c.state(), "unsaved")
        c.bench.click(c.box())
        assertEqual(c.names(), NAME)
    end)
end)

test("save box: a profile switch drops an unsaved category name, there and back", function()
    -- red under: a draft kept across profiles, offered to another profile's list
    onItems(function(c)
        c.bench.type(c.box(), NAME)
        c.NS.db:SetProfile("Other")
        assertEqual(c.box():GetText(), ""); assertEqual(c.state(), "empty")
        c.NS.db:SetProfile("Default")
        assertEqual(c.box():GetText(), ""); assertEqual(c.names(), "")
    end)
end)

test("save box: with the bar off the name box is dimmed and its Add does nothing; the text is kept", function()
    onItems(function(c)
        c.bench.type(c.box(), NAME)
        c.NS.SetByPath("bar.enabled", false)
        c.draw()
        assertTrue(c.box().disabled == true)
        c.bench.click(c.box())
        assertEqual(c.names(), ""); assertEqual(c.box():GetText(), NAME)
        c.NS.SetByPath("bar.enabled", true)
        c.draw()
        c.bench.click(c.box())
        assertEqual(c.names(), NAME)
    end)
end)
