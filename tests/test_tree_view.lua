-- tests/test_tree_view.lua — the Recipe tree's view (the plan's M5): NS.TreeView (modules/TreeView.lua:
-- the node rows, the selected node's sources, the action bar and the ForeverDB loads), opened through the
-- Recipe tree window (modules/RecipeTree.lua), and the item link's Alt+click. Review Focus 3's "no Full
-- load in combat" and Review Focus 5's "missing preset" are here. The window's two placements, its
-- follower on the Professions window and its openers are tests/test_recipe_tree.lua's.
--
-- The fixture (the fake Professions window, the ForeverDB fixture, the frame fidelity) is
-- tests/tree_env.lua's. Every id is invented (990000+).
local T = _G.TC_TEST
local test, assertEqual, assertTrue, assertFalse = T.test, T.assertEqual, T.assertTrue, T.assertFalse
local Core = dofile("tests/datacore_env.lua")
local Env = dofile("tests/tree_env.lua")
local MR = dofile("tests/_kit/mock_recipes.lua")
local FDBK = dofile("tests/_kit/mock_foreverdb.lua")
local I, F = Core.IDS, FDBK.IDS

local function setup(opts) return Env.setup(T, opts) end
local rowFor, texts = Env.rowFor, Env.texts

-- ── the view ────────────────────────────────────────────────────────────────────────────────

test("tree view: satisfied child collapsed by default", function()
    -- red under: every node open (a held reagent's sub-recipe listed as if it were needed)
    local c = setup()
    c.learn(I.smelt)
    c.bags[I.bar] = 10
    local TW = c.NS.RecipeTree
    TW.ShowRecipe(I.dagger)
    local view = TW.View()
    local bar = rowFor(view, I.bar)
    assertTrue(bar ~= nil, "the bar has a row")
    assertTrue(bar.node.satisfied, "held: 10 of 2")
    assertTrue(#bar.node.children > 0, "it has a sub-recipe to show")
    assertFalse(view:IsExpanded(bar.node.key), "collapsed by default")
    assertTrue(rowFor(view, I.ore) == nil, "its ore is not listed")
    view:Toggle(bar.node.key)
    assertTrue(rowFor(view, I.ore) ~= nil, "opened on a toggle")
    c.bags[I.bar] = 0
    c.bump()
    TW.ShowRecipe(I.potion)
    TW.ShowRecipe(I.dagger)
    assertTrue(view:IsExpanded(rowFor(view, I.bar).node.key), "a short crafted reagent opens by default")
    c.done()
end)

test("tree view: a node row holds a toggle and a separate select button, never one inside the other", function()
    -- red under: a clickable row with a nested button (one click target hiding another)
    local c = setup()
    c.NS.RecipeTree.ShowRecipe(I.dagger)
    local row = rowFor(c.NS.RecipeTree.View(), I.bar)
    assertTrue(row.toggle ~= nil and row.select ~= nil, "both buttons")
    assertTrue(row.toggle ~= row.select, "two buttons")
    assertTrue(row.select:GetParent() ~= row.toggle and row.toggle:GetParent() ~= row.select, "siblings")
    assertTrue(row.frame:GetScript("OnClick") == nil and row.frame:GetScript("OnMouseDown") == nil,
        "the row itself takes no click")
    c.done()
end)

test("tree view: select lists the node's sources, grouped by kind, best first", function()
    -- red under: sources in database order, kinds interleaved, or a dearer vendor first
    local recipes = MR.fixture()
    recipes[990950] = { skillLine = 164, made = 990960, madeMin = 1, madeMax = 1, name = "Fixture Kit",
        reagents = { [F.blade] = 1 } }
    local c = setup({ recipes = recipes })
    local NS, L = c.NS, c.NS.L
    NS.ForeverDB.Available()
    NS.RecipeTree.ShowRecipe(990950)
    local view = NS.RecipeTree.View()
    local row = rowFor(view, F.blade)
    row.select:__fire("OnClick")
    assertEqual(view:Selected(), row.node.key)
    local lines = {}   -- the source list's lines (round 3 R3: the Recipe tree's card lists them in tabs)
    for _, l in ipairs(NS.TreeView.SourcesFor(row.node)) do lines[#lines + 1] = l.text end
    local text = texts(lines)
    local vendors = text:find(L["Vendors"], 1, true)
    local drops = text:find(L["Drops"], 1, true)
    assertTrue(vendors and drops and vendors < drops, "vendors, then drops:\n" .. text)
    local trainer = text:find("Fixture Trainer", 1, true)
    local vendor = text:find("Fixture Vendor", 1, true)
    assertTrue(trainer and vendor and trainer < vendor, "the cheaper vendor first:\n" .. text)
    local gnoll = text:find("Fixture Gnoll", 1, true)
    local kobold = text:find("Fixture Kobold", 1, true)
    assertTrue(gnoll and kobold and gnoll < kobold, "the likelier drop first:\n" .. text)
    c.done()
end)

test("tree view: missing preset shows needs-ForeverDB note", function()
    -- red under: an empty source list, a Lua error, or a ForeverDB load attempted with nothing there
    for _, preset in ipairs({ "missing", "loadfails", "reshaped" }) do
        local c = setup({ preset = preset })
        local NS, L = c.NS, c.NS.L
        assertTrue(pcall(NS.RecipeTree.ShowRecipe, I.dagger), preset .. ": opens")
        c.m.__fireTimers()   -- a load asked for and failed: FDB_LOADED(false) redraws the tree
        c.m.__fireTimers()
        local view = NS.RecipeTree.View()
        local herb = rowFor(view, I.herb)
        assertEqual(herb.node.note, L["Source needs ForeverDB"], preset .. ": the herb's note")
        herb.select:__fire("OnClick")
        local shown = NS.TreeCardList.Rows(view.cardList)   -- round 3 R3: the card's Sources list
        assertTrue(#shown == 1 and shown[1].text == L["Source needs ForeverDB"], preset .. ": the Sources list says so")
        assertEqual(rowFor(view, I.bar).node.kind, "crafted", preset .. ": crafted still works from the recipe table")
        c.done()
    end
end)

-- ── ForeverDB ───────────────────────────────────────────────────────────────────────────────

-- PL-R-TradeCraft SCHED (performance-§14): the first open asks; LibKa0s-ForeverDB-1.0's scheduler
-- loads the base and ForeverDB_Full on later frames, each in a frame of its own, never in the open's.

test("tree view: no load in combat; the base and Full load on frames after the fight ends", function()
    -- red under: LoadFull called in combat, a load in the PLAYER_REGEN_ENABLED frame, no retry when
    -- the fight ends, or no FDB_LOADED after it
    local c = setup({ full = "present" })
    local NS, m = c.NS, c.m
    m.inCombat = true
    NS.RecipeTree.ShowRecipe(I.dagger)
    m.__fireTimers()
    assertEqual(c.fdb.fullLoads, 0, "nothing loads in combat")
    assertEqual(c.fdb.loads, 0, "not even the base")
    assertTrue(c.got.FDB_LOADED == nil, "no FDB_LOADED yet")
    m.inCombat = false
    m.__fireEvent("PLAYER_REGEN_ENABLED")
    assertEqual(c.fdb.loads + c.fdb.fullLoads, 0, "nothing in the event's own frame")
    for _ = 1, 4 do m.__now = m.__now + 0.05; m.__fireTimers() end
    assertEqual(c.fdb.loads, 1, "the base, a frame after the fight")
    assertEqual(c.fdb.fullLoads, 1, "then Full, once")
    assertTrue(c.got.FDB_LOADED ~= nil and c.got.FDB_LOADED[1][1] == true, "FDB_LOADED(true)")
    NS.RecipeTree.Hide()
    NS.RecipeTree.ShowRecipe(I.potion)
    m.__fireTimers()
    assertEqual(c.fdb.fullLoads, 1, "once a session")
    c.done()
end)

-- PL-R-TradeCraft review: a Full load that failed is asked for once a session, so an open tree does
-- not rebuild every second frame; loadPending covers a Full load waiting for the fight's end.
test("tree view: a failed ForeverDB_Full load is not asked for again by the open tree", function()
    -- red under: FDB_LOADED(false) redrawing the tree, the redraw asking for Full again, forever
    local c = setup({ full = "reshaped" })
    local m = c.m
    c.NS.RecipeTree.ShowRecipe(I.dagger)
    for _ = 1, 12 do m.__now = m.__now + 0.05; m.__fireTimers() end
    local fulls = 0
    for _, p in ipairs(c.got.FDB_LOADED or {}) do if p[3] == "full" then fulls = fulls + 1 end end
    assertEqual(fulls, 1, "one FDB_LOADED for Full, then no more asks")
    c.done()
end)

test("tree view: loadPending is true while a Full load waits for the fight's end", function()
    -- red under: TV.LoadPending reading only the base request
    local c = setup({ full = "present" })
    local m = c.m
    c.NS.ForeverDB.Available()
    m.inCombat = true
    c.NS.RecipeTree.ShowRecipe(I.dagger)
    m.__fireTimers()
    assertEqual(c.fdb.fullLoads, 0, "nothing in combat")
    assertTrue(c.NS.TreeView.LoadPending(), "Full is on its way")
    c.done()
end)

test("tree view: the first open loads nothing in its frame, then the base and Full in frames of their own; fullDB never asks only for the base", function()
    -- red under: a load in the open's frame (the audit's stacked 0.5-1.5 s first open), the base and
    -- Full sharing a frame, or Full loaded against the player's setting
    local c = setup({ full = "present", noLoad = true })
    local m = c.m
    assertEqual(c.fdb.fullLoads, 0, "nothing at login")
    c.NS.RecipeTree.ShowRecipe(I.dagger)
    assertEqual(c.fdb.loads + c.fdb.fullLoads, 0, "nothing in the open's frame")
    assertEqual(rowFor(c.NS.RecipeTree.View(), I.herb).node.note, c.NS.L["Loading sources…"], "the herb reads Loading sources…")
    for i = 1, 4 do
        local before = c.fdb.loads + c.fdb.fullLoads
        m.__now = m.__now + 0.05
        m.__fireTimers()
        assertTrue(c.fdb.loads + c.fdb.fullLoads - before <= 1, "one load a frame at most (frame " .. i .. ")")
    end
    assertEqual(c.fdb.loads, 1, "the base")
    assertEqual(c.fdb.fullLoads, 1, "and Full")
    assertTrue(rowFor(c.NS.RecipeTree.View(), I.herb).node.note ~= c.NS.L["Loading sources…"], "and the tree is redrawn")
    c.done()
    local c2 = setup({ full = "present" })
    c2.NS.SetByPath("tree.fullDB", "never")
    c2.NS.RecipeTree.ShowRecipe(I.dagger)
    for _ = 1, 4 do c2.m.__now = c2.m.__now + 0.05; c2.m.__fireTimers() end
    assertEqual(c2.fdb.fullLoads, 0, "never: Full stays unloaded")
    assertEqual(c2.fdb.loads, 1, "the base still loads for sources")
    c2.done()
end)

test("tree view: an open window that was never given a root loads nothing", function()
    -- red under: /tc toggle loading ForeverDB with nothing to show
    local c = setup({ full = "present" })
    c.NS.RecipeTree.Show()
    assertEqual(c.fdb.loads + c.fdb.fullLoads, 0)
    c.done()
end)

-- ── Alt+click on an item link ───────────────────────────────────────────────────────────────

test("tree window: Alt+click on an item link opens the tree on it, Shift (chat insert) never does", function()
    -- red under: a replaced HandleModifiedItemClick, a Shift-click (chat link) opening the window,
    -- or tree.altClick off ignored
    local c = setup()
    local NS, m, P = c.NS, c.m, c.P
    local link = "|cffffffff|Hitem:" .. I.herb .. "::::::::|h[Fixture Herb]|h|r"
    local orig = m.HandleModifiedItemClick
    assertTrue(m.HandleModifiedItemClick ~= nil, "the client's function is still there")
    P.shift, P.alt = true, false
    m.HandleModifiedItemClick(link)
    assertFalse(NS.RecipeTree.IsShown(), "Shift inserts a chat link: nothing opens")
    P.shift, P.alt = true, true
    m.HandleModifiedItemClick(link)
    assertFalse(NS.RecipeTree.IsShown(), "Shift+Alt is still a chat insert")
    P.shift = false
    m.HandleModifiedItemClick(link)
    assertTrue(NS.RecipeTree.IsShown(), "Alt alone opens")
    assertEqual(NS.RecipeTree.ShownItem(), I.herb)
    NS.RecipeTree.Hide()
    NS.SetByPath("tree.altClick", false)
    m.HandleModifiedItemClick(link)
    assertFalse(NS.RecipeTree.IsShown(), "the setting off")
    assertTrue(orig ~= nil, "post-hooked, not replaced by a copy of ours")
    c.done()
end)

-- ── review fixes (M5) ───────────────────────────────────────────────────────────────────────

test("tree view: fullDB never, the base load deferred by combat redraws the tree", function()
    -- red under: the base loaded after the fight with nothing told to repaint
    local c = setup({ full = "present" })
    local NS, m, L = c.NS, c.m, c.NS.L
    NS.SetByPath("tree.fullDB", "never")
    m.inCombat = true
    NS.RecipeTree.ShowRecipe(I.dagger)
    local view = NS.RecipeTree.View()
    assertEqual(rowFor(view, I.herb).node.note, L["Loading sources…"], "nothing loaded yet: on its way")
    m.inCombat = false
    m.__fireEvent("PLAYER_REGEN_ENABLED")
    m.__fireTimers()
    assertEqual(c.fdb.loads, 1, "the base loads a frame after the fight ends")
    m.__fireTimers()
    assertTrue(rowFor(view, I.herb).node.note ~= L["Loading sources…"], "and the tree is redrawn")
    c.done()
end)

test("tree view: a view opened in combat and closed before it ends still gets its load", function()
    -- red under: the ask dropped because no view was open when the fight ended
    local c = setup({ full = "present" })
    local NS, m = c.NS, c.m
    m.inCombat = true
    NS.RecipeTree.ShowRecipe(I.dagger)
    NS.RecipeTree.Hide()
    m.inCombat = false
    m.__fireEvent("PLAYER_REGEN_ENABLED")
    m.__fireTimers()
    assertEqual(c.fdb.loads, 1, "the base the open asked for loads after the fight")
    NS.RecipeTree.Show()
    for _ = 1, 3 do m.__now = m.__now + 0.05; m.__fireTimers() end
    assertEqual(c.fdb.fullLoads, 1, "and the reopen asks for Full")
    c.done()
end)

test("tree view: an item root's action bar sends crafts of its maker, and refuses an unlearned maker", function()
    -- red under: a qty of items sent as crafts (Track x10 for a recipe making two a craft)
    local c = setup()
    local NS = c.NS
    NS.RecipeTree.ShowItem(I.potionItem)
    local view = NS.RecipeTree.View()
    local foot = view:Actions()
    assertFalse(foot.track:IsEnabled(), "the maker is not learned: no Track")
    assertFalse(foot.shop:IsEnabled(), "and no shopping list")
    c.learn(I.potion)
    view:SetQty(5)
    assertTrue(foot.track:IsEnabled(), "learned")
    assertEqual(foot.track.Text:GetText(), NS.L["Add to tracker ×%d"]:format(3), "5 potions at 2 a craft: 3 crafts")
    foot.track:__fire("OnClick")
    assertEqual(c.got.TRACK_ADD[1][1], I.potion, "the maker")
    assertEqual(c.got.TRACK_ADD[1][2], 3, "in crafts")
    c.done()
end)

test("tree view: every Add to button's longest face fits its width at 6 px a character plus 16 (R9-TC2)", function()
    -- red under: a renamed label grown past its button (the text cut by the button's edge)
    local c = setup()
    local NS, L = c.NS, c.NS.L
    local TREE, B = NS.Constants.TREE, NS.Constants.BADGES
    local function fits(label, width, what)
        local n = select(2, label:gsub("[^\128-\191]", ""))   -- characters, not bytes (the × is two)
        assertTrue(n * 6 + 16 <= width, what .. ": " .. label .. " in " .. width .. " px")
    end
    fits(L["Add to tracker ×%d"]:format(TREE.QTY_MAX), TREE.TRACK_W, "the tracker button")
    fits(L["Add to shopping list"], TREE.SHOP_W, "the shopping button")
    fits(L["Add to list"], TREE.SHOP_W_FOLDED, "the folded shopping button")
    fits(L["Add to shopping list"], B.SHOP_W, "the schematic's shopping button")
    c.done()
end)

test("tree view: a vendor's price is drawn in coins in the row's note, the source lines and the footer (SIM TS-6)", function()
    -- red under: NS.Format.Money ("60c") in NS.TreeModel's note, NS.TreeView's vendor lines or its roll-up
    local recipes = MR.fixture()
    recipes[990950] = { skillLine = 164, made = 990960, madeMin = 1, madeMax = 1, name = "Fixture Kit",
        reagents = { [F.ore] = 3 } }
    local c = setup({ recipes = recipes })
    c.m.C_CurrencyInfo = { GetCoinTextureString = function(n) return "<coins " .. n .. ">" end }
    local NS, L = c.NS, c.NS.L
    NS.ForeverDB.Available()
    NS.RecipeTree.ShowRecipe(990950)
    local view = NS.RecipeTree.View()
    local node = rowFor(view, F.ore).node
    assertEqual(node.note, L["Vendor · %s"]:format("<coins 60>"), "the row's note")
    local out = {}
    for _, l in ipairs(NS.TreeView.SourcesFor(node)) do out[#out + 1] = l.text end
    assertTrue(texts(out):find("Fixture Vendor · <coins 60>", 1, true) ~= nil, texts(out))
    assertTrue(view:Status():find(L["To buy: %d (%s)"]:format(3, "<coins 180>"), 1, true) ~= nil, view:Status())
    c.done()
end)

test("tree view: a limited vendor line carries its stock", function()
    -- red under: the design's "vendors with price and stock" drawn without the stock
    local c = setup()
    local NS = c.NS
    NS.Classify.Sources = function()
        return { { kind = "vendor", id = 990002, name = "Fixture Seller", price = 10, limited = true, stock = 3 } }
    end
    local text = texts((function()
        local out = {}
        for _, l in ipairs(NS.TreeView.SourcesFor({ itemID = I.herb, kind = "vendor" })) do out[#out + 1] = l.text end
        return out
    end)())
    assertTrue(text:find(NS.L["%d in stock"]:format(3), 1, true) ~= nil, text)
    c.done()
end)

test("tree view: the mat view's root stands alone, counts the recipes using the item, and acts on nothing", function()
    -- red under: the mat view opened on the item's crafting tree, Track enabled on a mat root, or the
    -- status line not counting its users (round 3 R4: the Mats tree's used-in window is the mat view)
    local c = setup()
    local NS = c.NS
    c.learn(I.dagger)
    NS.RecipeTree.ShowUsedIn(I.herb)
    local view = NS.RecipeTree.View()
    assertTrue(view:Root().mat, "the mat root")
    assertEqual(#view:Rows(), 1, "the item alone")
    assertFalse(view:Actions().track:IsEnabled(), "nothing to track from a mat root")
    assertTrue(view:Status():find(NS.L["Used in %d recipes · %d known"]:format(2, 1), 1, true) ~= nil,
        "the status line counts the recipes")
    NS.RecipeTree.ShowItem(I.herb)
    assertFalse(NS.RecipeTree.View():Root().mat == true, "the Recipe tree's ShowItem is the crafting tree")
    c.done()
end)

test("tree view: a recipe root's craft counts lead its card, not the one-line status", function()
    -- red under: the craft counts dropped with the two-line footer (M3), kept in the status line, or
    -- not under the recipe card's name (v0.2.0's M5)
    local c = setup()
    local NS, L = c.NS, c.NS.L
    c.learn(I.dagger)   -- one not learned says so first (tests/test_recipe_card_taught.lua)
    NS.RecipeTree.ShowRecipe(I.dagger)
    local view = NS.RecipeTree.View()
    -- round 3 R1: the name and the craft counts are the card's icon header, over its line list
    local head = NS.TreeCard.HeadLines(view)
    assertEqual(head[1], "Fixture Dagger", "the card's name first")
    local first = head[2] or ""
    assertTrue(first:find(L["Craft now: %d · after sub-crafts: +%d"]:sub(1, 10), 1, true) == 1, first)
    assertTrue((view:SourceLines()[1] or ""):find(L["Craft now: %d · after sub-crafts: +%d"]:sub(1, 10), 1, true) == nil,
        "not repeated in the line list")
    assertTrue(view:Status():find(L["Craft now: %d · after sub-crafts: +%d"]:sub(1, 10), 1, true) == nil,
        "not in the status line")
    rowFor(view, I.herb).select:__fire("OnClick")
    first = table.concat(NS.TreeCard.Lines(view), "\n")
    assertTrue(first:find(L["Craft now: %d · after sub-crafts: +%d"]:sub(1, 10), 1, true) == nil,
        "a selected reagent lists its own sources")
    c.done()
end)

test("tree view: scrolled to the end, a line list whose lines carry a gap fills the pane to its last line", function()
    -- red under: the scroll clamp counting the first visible line's gap, which the paint never draws,
    -- so the list stops one line early with an empty band under it
    local c = setup()
    local NS = c.NS
    NS.RecipeTree.ShowRecipe(I.dagger)
    local view = NS.RecipeTree.View()
    view.srcPane:__setGeom(390, 295)
    local lines = {}
    for i = 1, 20 do lines[i] = { text = "line " .. i, h = 20, gap = 10 } end
    view.srcOffset = 99
    NS.TreeView.PaintLines(view, lines)
    -- 10 lines take 20 + 9 * 30 = 290 px with no gap above the first: they fit the 295 px pane
    assertEqual(view.srcOffset, 10, "the clamp leaves the last ten lines in view")
    local last
    for _, b in ipairs(view.lines) do if b:IsShown() then last = b end end
    assertTrue(last ~= nil and last.entry == lines[20], "the last line is painted")
    c.done()
end)

test("tree view: the Have cell of a short node carries the bank and alts chip; the footer counts what to fetch", function()
    -- red under: no chip where the bank or an alt holds a short reagent (TradeCraft #1, #3, option A),
    -- a chip on a node the bags cover, or no Fetch part in the footer
    local c = setup()
    local NS, L = c.NS, c.NS.L
    c.m.LootHistory = { API = { v1 = {
        IsAvailable = function() return true end,
        HolderInfo = function(h) return { name = h, isCurrent = h == "Me" } end,
        ItemCount = function(id) return 0, id == I.herb and { Me = { bank = 3 } } or {} end,
    } } }
    local function haveWidth()
        for _, col in ipairs(NS.TreeRows.RecipeColumns()) do if col.key == "have" then return col.width end end
    end
    assertEqual(haveWidth(), NS.Constants.TREE.COL_HAVE_WIDE, "room for the chip")
    local herb = { itemID = I.herb, have = 0, need = 2, bank = 3, alts = 0 }
    local text = NS.TreeRows.CountText(herb)
    assertTrue(text:find(NS.Holdings.Mark("bank"), 1, true) ~= nil, "the bank chip: " .. text)
    assertTrue(text:find("0/2", 1, true) ~= nil, "then held/needed: " .. text)
    -- red under: the chip's truncating r * 255 (|cffa9c7e6), a step off the tooltip's rounded
    -- tc.elsewhere for the same token (review 2026-12-07 C12)
    assertTrue(text:find(NS.SkinEscape("tc.elsewhere", NS.Holdings.Mark("bank") .. " 3"), 1, true) ~= nil,
        "the chip is NS.SkinEscape's tc.elsewhere: " .. text)
    -- the token's own default (0.663, 0.784, 0.902), as a skin that draws it unchanged would answer it
    -- (read through LibKa0s-Skin-1.0's own Color: NS.SkinEscape is the library's Escape, TC-35)
    local skinLib = c.m.LibStub("LibKa0s-Skin-1.0")
    local libColor = skinLib.Color
    skinLib.Color = function(self, owner, name)
        if name == "tc.elsewhere" then return unpack(NS.SKIN_TOKENS["tc.elsewhere"].default) end
        return libColor(self, owner, name)
    end
    local ok, atDefault = pcall(NS.TreeRows.CountText, herb)
    skinLib.Color = libColor
    assertTrue(ok, tostring(atDefault))
    assertTrue(atDefault:find("|cffa9c8e6", 1, true) ~= nil, "tc.elsewhere rounded at its default: " .. atDefault)
    assertEqual(NS.TreeRows.CountText({ itemID = I.herb, have = 2, need = 2, bank = 3, alts = 0 }), "2/2",
        "the bags cover it: no chip")
    c.learn(I.potion)
    NS.RecipeTree.ShowRecipe(I.potion)
    local status = NS.RecipeTree.View():Status()
    assertTrue(status:find(L["Fetch: %d"]:format(2), 1, true) ~= nil, "2 herbs to fetch from the bank: " .. status)
    c.m.LootHistory = nil
    c.done()
end)

test("tree view: the Have cell reads every node shape, the chip's marks bank first, absent counts as 0", function()
    -- red under: a refactor of TR.CountText (review 2026-12-07 C05) that reads a node shape another
    -- way: an item root or mat not `Held: N`, an unknown need not `N/?`, the recipe root not blank,
    -- an absent have, need, bank or alts not read as 0, or the chip's marks in another order or count
    local c = setup()
    local NS, L = c.NS, c.NS.L
    local CT, Mark = NS.TreeRows.CountText, NS.Holdings.Mark
    local function chip(mark, n) return NS.SkinEscape("tc.elsewhere", L["%s %s"]:format(mark, n)) end
    assertEqual(CT({ usedIn = true, have = 4 }), L["Held: %d"]:format(4), "an item root holds")
    assertEqual(CT({ mat = true }), L["Held: %d"]:format(0), "a mat with no have holds 0")
    assertEqual(CT({ unknownNeed = true, have = 2, need = 9 }), L["%d/?"]:format(2), "an unknown need")
    assertEqual(CT({ unknownNeed = true }), L["%d/?"]:format(0), "an unknown need with no have")
    assertEqual(CT({ root = true, depth = -1, have = 1, need = 1 }), "", "the recipe root")
    assertEqual(CT({}), "0/0", "nothing known: 0/0")
    assertEqual(CT({ have = 1 }), "1/0", "no need: covered, no chip")
    assertEqual(CT({ need = 3 }), "0/3", "no have and nothing elsewhere: no chip")
    assertEqual(CT({ have = 1, need = 3, bank = 0, alts = 0 }), "1/3", "short, nothing elsewhere: no chip")
    assertEqual(CT({ need = 3, alts = 2 }), L["%s %s"]:format(chip(Mark("alts"), 2), "0/3"), "the alts alone")
    assertEqual(CT({ have = 1, need = 3, bank = 2 }), L["%s %s"]:format(chip(Mark("bank"), 2), "1/3"), "the bank alone")
    assertEqual(CT({ have = 1, need = 3, bank = 2, alts = 5 }),
        L["%s %s"]:format(chip(Mark("bank") .. Mark("alts"), 7), "1/3"), "both: bank then alts, the sum")
    assertEqual(CT({ have = 3, need = 3, bank = 2, alts = 5 }), "3/3", "covered: no chip")
    c.done()
end)

test("tree view: a node row's item icon is game icon art, cropped 0.08 a side (skinning-§11)", function()
    -- red under: the row's icon drawn whole (IR-R-TradeCraft, the owner's R10)
    local c = setup()
    c.NS.RecipeTree.ShowRecipe(I.dagger)
    local row = rowFor(c.NS.RecipeTree.View(), I.bar)
    local tc = { row.icon:GetTexCoord() }   -- UL, LL, UR, LR
    assertEqual(("%.2f,%.2f,%.2f,%.2f"):format(tc[1], tc[7], tc[2], tc[8]), "0.08,0.92,0.08,0.92", "cropped")
    c.done()
end)
