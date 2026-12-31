-- tests/test_test_mode.lua — test mode (preview-mode; modules/TestMode.lua, core/TradeCraft.lua):
-- session-only, on until turned off, refused in combat, ended by combat. On, the Recipe tree window
-- opens on its sample recipe under its test strip and the mats bar shows its sample mats under its
-- own; off, the window goes back to how the player left it. Nothing is stored.
local T = _G.TC_TEST
local test, assertEqual, assertTrue, assertFalse = T.test, T.assertEqual, T.assertTrue, T.assertFalse

test("test mode: on opens the tree window and the bar on the samples, each with its strip", function()
    local NS = T.enableAddon()
    assertTrue(NS.ToggleTestMode(), "on")
    local W, B = NS.RecipeTree.Frame(), NS.MatsBar.Frame()
    assertTrue(NS.RecipeTree.IsShown(), "the window opened")
    assertTrue(W.strip == nil or W.strip:IsShown(), "the window's strip shows")
    local first = NS.RecipeTree.View():Rows()[1]
    assertTrue(first and first.name:GetText():find("Bronze Tube", 1, true) ~= nil, "the sample recipe")
    assertTrue(#NS.RecipeTree.View():Rows() > 1, "and its reagents under it")
    local left = NS.RecipeTree.Chrome().footer.left:GetText()
    assertTrue(type(left) == "string" and left ~= "", "the Footer previews a sample status line")
    assertEqual(left, NS.TestMode.TreeStatus())
    assertTrue(NS.MatsBar.IsShown(), "the bar shows")
    assertTrue(B.strip == nil or B.strip:IsShown(), "the bar's strip shows")
    assertEqual(#NS.MatsBar.Icons(), #NS.TestMode.BarModel(), "one icon per sample category")
end)

test("test mode: off takes down the window it opened and leaves one the player opened", function()
    local NS = T.enableAddon()
    NS.ToggleTestMode()
    assertFalse(NS.ToggleTestMode(), "off")
    assertFalse(NS.RecipeTree.IsShown(), "the window test mode opened is down")
    NS.RecipeTree.Show()
    NS.ToggleTestMode()
    NS.ToggleTestMode()
    assertTrue(NS.RecipeTree.IsShown(), "the player's window stays")
end)

test("test mode: refused in combat, and combat ends it", function()
    local NS, _, m = T.enableAddon()
    m.inCombat = true
    assertFalse(NS.ToggleTestMode(), "refused in combat")
    assertFalse(NS.IsTestMode())
    m.inCombat = false
    NS.ToggleTestMode()
    assertTrue(NS.Tracker.IsShown(), "precondition: the tracker shows its sample")
    m.inCombat = true
    NS.addon:OnEnterCombat()
    assertFalse(NS.IsTestMode(), "combat ended it")
    assertFalse(NS.RecipeTree.IsShown(), "and took the window it opened down")
    assertFalse(NS.Tracker.IsShown(), "and the tracker's sample")
    assertFalse(NS.MatsBar.IsShown() and NS.MatsBar.Model()[1] and NS.MatsBar.Model()[1].key == "Herb"
        and #NS.MatsBar.Model() == #NS.TestMode.BarModel(), "and the bar's sample")
end)

test("test mode: the bar sample is real ids with invented counts, its totals and tops worked out", function()
    local NS = T.newAddon()
    for _, cat in ipairs(NS.TestMode.BarModel()) do
        local sum, best = 0, 0
        for _, it in ipairs(cat.items) do
            sum = sum + it.n
            if it.n > best then best = it.n end
        end
        assertEqual(cat.total, sum, cat.key .. " total")
        assertEqual(cat.top.n, best, cat.key .. " top")
    end
end)

test("test mode: nothing is stored", function()
    local NS = T.enableAddon()
    NS.ToggleTestMode()
    assertEqual(NS.db.profile.testMode, nil)
    assertEqual(NS.db.global.testMode, nil)
end)

-- The mockup (the design's boards: Mats bar, Docked mats tree, Extras), its sample values.
test("test mode: the bar sample is the mockup's mats, in the default category order under the default setting", function()
    -- red under: the scaffold's six-category sample, or categories out of C.CATEGORIES' order
    local NS = T.newAddon()
    local model, keys, totals = NS.TestMode.BarModel(), {}, {}
    for i, cat in ipairs(model) do
        keys[i] = cat.key
        totals[cat.key] = cat.total
    end
    assertEqual(table.concat(keys, ","),
        "Herb,Ore,Bar,Stone,Cloth,Leather,Meat,Fish,Egg,Spice,Elemental,Enchant,Parts")
    assertEqual(totals.Herb, 45, "Peacebloom 14, Silverleaf 11, Earthroot 6, Bruiseweed 5, Briarthorn 4, Mageroyal 3, Swiftthistle 2, Stranglekelp 0")
    assertEqual(totals.Cloth, 1216, "Linen 1208, Wool 8")
    assertEqual(totals.Meat, 10)
    assertEqual(model[1].top.itemID, 2447, "Peacebloom tops Herb")
    -- every sample item is a mat the seed files under the category it is shown in
    for _, cat in ipairs(model) do
        for _, it in ipairs(cat.items) do
            assertEqual(NS.MAT_CATEGORIES[it.itemID], cat.key, "item " .. it.itemID .. " in " .. cat.key)
        end
    end
end)

-- Every node of a tree, by item id.
local function nodes(root, out)
    out = out or {}
    out[root.itemID] = root
    for _, ch in ipairs(root.children or {}) do nodes(ch, out) end
    return out
end

test("test mode: the tree sample is the mockup's Bronze Tube x3", function()
    -- red under: the scaffold's one-reagent bandage, or a sample missing the mockup's sub-crafts
    local NS = T.newAddon()
    local root = NS.TestMode.TreeRoot()
    assertEqual(root.itemID, 4371, "Bronze Tube")
    assertEqual(root.need, 3, "x3")
    local n = nodes(root)
    assertEqual(n[2841].have .. "/" .. n[2841].need, "2/6", "Bronze Bar")
    assertEqual(n[2841].kind, "crafted")
    assertEqual(n[2880].have .. "/" .. n[2880].need, "0/3", "Weak Flux")
    assertEqual(n[2880].kind, "vendor")
    assertTrue(n[2840].satisfied, "Copper Bar is covered by the bags")
    assertEqual(n[3576].have .. "/" .. n[3576].need, "0/2", "Tin Bar")
    assertEqual(n[2771].have .. "/" .. n[2771].need, "1/2", "Tin Ore")
    assertEqual(n[2771].sub, "mining")
    assertEqual(n[2770].kind, "gathered", "Copper Ore")
    for id, node in pairs(n) do
        assertTrue(type(node.note) == "string" and node.note ~= "", "item " .. id .. " carries a note")
        assertTrue(node.icon ~= nil, "item " .. id .. " carries an icon")
    end
end)

test("test mode: the recipe card shows the sample card, with its bar", function()
    -- red under: the card reading live data (prices, skill, ForeverDB) in test mode, or no card
    local NS = T.enableAddon()
    local s = NS.TestMode.CardSample()
    assertEqual(s.recipeID, 3938, "the tree sample's recipe")
    assertTrue(s.thresholds and s.skill and s.chance, "thresholds, a skill and its chance")
    assertTrue(#s.costs.rows >= 2 and s.costs.total > 0, "a cost table")
    local itemName = NS.Compat.ItemName
    NS.Compat.ItemName = function(id) if id == 4371 then return "Fixture Localized Tube" end return itemName(id) end
    assertEqual(NS.TestMode.CardSample().name, "Fixture Localized Tube", "the header is the client's item name")
    NS.Compat.ItemName = function() return nil end
    assertEqual(NS.TestMode.CardSample().name, "Bronze Tube", "English until the item is cached")
    NS.Compat.ItemName = itemName
    NS.ToggleTestMode()
    local view = NS.RecipeTree.View()
    local lines = NS.TreeCard.Lines(view)
    assertEqual(lines[1], s.name, "the sample card's name")
    local bar = NS.TreeCard.Bar(view)
    assertTrue(bar ~= nil and bar:IsShown(), "the sample's bar")
    NS.ToggleTestMode()
end)

test("test mode: the sample card names real trainers, read from no live source and with no waypoint", function()
    -- red under: the sample's Taught by from the live model, or a row that sets a waypoint
    local NS = T.enableAddon()
    local L = NS.L
    NS.RecipeTaught.Get = function() error("a live read in test mode") end
    NS.ToggleTestMode()
    local view = NS.RecipeTree.View()
    local es = NS.TreeCard.Entries(view)
    assertEqual(es[1].text, L["Taught by"])
    assertEqual(es[2].text, "Lilliam Sparkspindle")
    assertEqual(es[2].right, "Stormwind City \194\183 +2 more")
    assertEqual(es[2].src, nil, "not a waypoint")
    assertEqual(es[2].tip.lines[1], "Engineering 105")
    assertEqual(es[2].tip.lines[3].left, "Springspindle Fizzlegear")
    assertEqual(es[2].tip.lines[4].left, "Buzzek Bracketswing")
    assertEqual(NS.TreeCard.HeadLines(view)[2]:find(L["Not learned"], 1, true), 1)
    NS.ToggleTestMode()
end)

test("test mode: the tracker shows the mockup's sample under its strip, and off takes it down", function()
    -- red under: a tracker with nothing tracked staying hidden in test mode (preview-mode: every
    -- positionable display), no strip, or the sample left up after test mode ends
    local NS = T.enableAddon()
    assertFalse(NS.Tracker.IsShown(), "nothing tracked: no tracker")
    NS.ToggleTestMode()
    assertTrue(NS.Tracker.IsShown(), "the sample tracker")
    local F = NS.Tracker.Frame()
    assertTrue(F.strip ~= nil, "the test strip is built (LibKa0s-Widgets loads headlessly)")
    assertTrue(F.strip:IsShown(), "its test strip shows")
    local heads, leaves = {}, {}
    for _, ln in ipairs(NS.Tracker.Rows()) do
        local info = NS.Tracker.Info(ln)
        if info.kind == "header" then heads[#heads + 1] = info.recipeID
        else leaves[info.itemID] = info end
    end
    assertEqual(table.concat(heads, ","), "3938", "Bronze Tube")
    assertEqual(leaves[2771].have .. "/" .. leaves[2771].need, "1/2", "Tin Ore")
    assertEqual(leaves[2771].leafKind, "gathered")
    assertEqual(leaves[2880].have .. "/" .. leaves[2880].need, "0/3", "Weak Flux")
    assertEqual(leaves[2880].leafKind, "vendor")
    assertTrue(leaves[2770].have >= leaves[2770].need, "Copper Ore done")
    assertEqual(#NS.Tracker:List(), 0, "nothing is tracked for real")
    NS.ToggleTestMode()
    assertFalse(NS.Tracker.IsShown(), "test mode off: the sample is gone")
    NS.db.char = NS.db.char or { tracked = {} }   -- the kit's AceDB fake has no char (datacore_env.lua)
    NS.Tracker:Add(3938, 1)            -- something tracked for real keeps the frame up
    assertTrue(NS.Tracker.IsShown(), "a real entry shows the tracker")
    assertFalse(F.strip:IsShown(), "the test strip hides once test mode ends")
end)

test("test mode: the tracker's close mark and /tc track leave the sample alone", function()
    -- red under: a Toggle that sets hiddenByPlayer while the sample is drawn (the close mark did
    -- nothing visible, the next /tc track printed "Nothing is tracked" over the sample, and a real
    -- tracker stayed hidden after test mode ended)
    local NS = T.enableAddon()
    NS.db.char = NS.db.char or { tracked = {} }   -- the kit's AceDB fake has no char (datacore_env.lua)
    NS.Tracker:Add(3938, 1)
    NS.ToggleTestMode()
    NS.Tracker.Toggle(false)
    assertTrue(NS.Tracker.IsShown(), "the sample stays up")
    NS.ToggleTestMode()
    assertTrue(NS.Tracker.IsShown(), "the real tracker is still up after test mode")
    -- nothing tracked: the close mark then /tc track would print "Nothing is tracked" over the sample
    local NS2, _, m = T.enableAddon()
    NS2.ToggleTestMode()
    local before = #m.__printed()
    NS2.Tracker.Toggle(false)
    NS2.Tracker.Toggle()
    assertEqual(#m.__printed(), before, "no chat line while the sample is drawn")
    assertTrue(NS2.Tracker.IsShown(), "and the sample is still up")
end)

test("test mode: a sample item's tooltip block reads the mockup's lines", function()
    -- red under: a tooltip that reads the bags and recipes of a character with no profession (no
    -- block at all), sample lines that outlive test mode, or the v0.2.0 sample (the brand, Hold Shift,
    -- recipe names and Held) after the window redo's R3 cut the block to two lines
    local NS = T.enableAddon()
    NS.ToggleTestMode()
    local lines = NS.Tooltip.Lines(2678, {})
    assertTrue(lines ~= nil, "Mild Spices gets a block")
    local text = {}
    for i, l in ipairs(lines) do text[i] = l.text end
    local all = table.concat(text, "\n")
    assertEqual(text[1], NS.L["Test mode: sample data"], "the test marker first (preview-mode)")
    assertEqual(text[2], "Vendor · 9c · 85 sellers · Nearest: Tharynn Bouden, Goldshire", "the source and best spot")
    assertEqual(text[3], "Used in 7 of your recipes", "then the known recipes")
    assertEqual(#text, 3, "the marker and the two lines, nothing more:\n" .. all)
    for _, gone in ipairs({ "TradeCraft", "Herb Baked Egg", "Held:", "Hold Shift" }) do
        assertTrue(all:find(gone, 1, true) == nil, "no '" .. gone .. "' in:\n" .. all)
    end
    NS.ToggleTestMode()
    local after = NS.Tooltip.Lines(2678, {})
    local again = after and table.concat((function() local t = {} for i, l in ipairs(after) do t[i] = l.text end return t end)(), "\n") or ""
    assertTrue(again:find("Tharynn", 1, true) == nil, "the sample is gone once test mode ends")
    assertTrue(again:find(NS.L["Test mode: sample data"], 1, true) == nil, "and so is its marker")
end)

test("test mode: a folded tree shows the sample unfolded, and the fold mark moves no state", function()
    -- red under: the skin picker's preview with no card (the player's fold applied to the sample), or
    -- a fold click in test mode writing the player's char.treeFolded
    local NS = T.enableAddon()
    local RT = NS.RecipeTree
    NS.db.char = NS.db.char or {}   -- the kit's AceDB fake models no `char` table
    NS.SetByPath("char.treeFolded", true)
    assertTrue(NS.GetSetting("char.treeFolded"), "the player folded the tree")
    NS.ToggleTestMode()
    assertEqual(RT.Width(), 820, "the sample is laid out whole")
    assertTrue(RT.View():DetailShown(), "with its card pane")
    RT.Chrome().hb.extras.fold:__fire("OnClick", "LeftButton")
    assertTrue(NS.GetSetting("char.treeFolded"), "the click left the player's fold alone")
    assertEqual(RT.Width(), 820, "and the sample whole")
    NS.ToggleTestMode()
    RT.Show()
    assertEqual(RT.Width(), 342, "the player's own window is folded again")
    RT.Hide()
end)

-- The sample tree's row for `itemID` in the open view, its parent row unfolded first if need be (a
-- covered sub-craft, Copper Bar, draws folded, as the live tree does).
local function rowOf(view, itemID)
    for _ = 1, 2 do
        for _, r in ipairs(view:Rows()) do
            if r.node and r.node.itemID == itemID then return r end
        end
        for _, r in ipairs(view:Rows()) do
            local kids = r.node and r.node.children or {}
            for _, ch in ipairs(kids) do
                if ch.itemID == itemID and not view:IsExpanded(r.node.key) then view:Toggle(r.node.key) end
            end
        end
    end
end

test("test mode: the reagent card shows the header, both tabs and the sample lists; a row's click and Shift-click do nothing", function()
    -- red under: the sample reagent card reading live sources or recipes, no tabs, or a sample row
    -- that sets a waypoint, links or opens a recipe
    local NS = T.enableAddon()
    local L = NS.L
    local s = NS.TestMode.ReagentLists(2770)
    assertEqual(s.sources.count, 3, "three source rows")
    assertEqual(#s.sources.bands, 2, "in two bands")
    assertEqual(s.usedIn.count, 1, "one Used in row: Smelt Copper")
    local to, links, pins = 0, 0, 0
    NS.Waypoint.To = function() to = to + 1 return true end
    NS.TreeNav.LinkItem = function() links = links + 1 return true end
    local pin = NS.RecipeTree.PinRecipe
    NS.RecipeTree.PinRecipe = function(...) pins = pins + 1 return pin(...) end
    NS.ToggleTestMode()
    local view = NS.RecipeTree.View()
    view:Select(rowOf(view, 2770).node.key)
    assertTrue(NS.TreeCard.Head(view):IsShown(), "the header")
    -- R8-TC2: the header's source line is the sample's (Copper Ore, gathered: AH and the sample price),
    -- never a live Auctionator read; then held and needed
    local function plain(t) return (t:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
    local headLines = NS.TreeCard.HeadLines(view)
    assertEqual(plain(headLines[2]), (NS.Prices.SourceText("gathered", "mining", 2770, { sample = true })),
        "the sample's source and AH price")
    assertTrue(headLines[2]:find(L["AH %s"]:format(""), 1, true) ~= nil, "marked AH")
    assertEqual(plain(headLines[3]), L["held %s · needed %s"]:format(7, 2), "the sample's held and needed")
    local list = view.cardList
    local tabs = NS.TreeCardList.Tabs(list)
    assertEqual(tabs.sources.count:GetText(), "3")
    assertEqual(tabs.usedIn.count:GetText(), "1")
    local rows = NS.TreeCardList.Rows(list)
    assertEqual(rows[1].text, L["Drops"], "the sample's first band")
    local function poke()
        for _, r in ipairs(NS.TreeCardList.Rows(list)) do
            if not r.band then
                r.button:__fire("OnClick", "LeftButton")
                NS.Compat.Modifiers = function() return false, true, false end
                r.button:__fire("OnClick", "LeftButton")
                NS.Compat.Modifiers = function() return false, false, false end
            end
        end
    end
    poke()
    tabs.usedIn:__fire("OnClick")
    assertEqual(#NS.TreeCardList.Rows(list), 1, "Copper Ore's one sample recipe")
    poke()
    assertEqual(to + links + pins, 0, "nothing acted on")
    assertEqual(list.foot:GetText(), "", "no hint")
    NS.ToggleTestMode()
end)

test("test mode: the samples draw a vendor's price in coins, as the live surfaces do (SIM TS-6)", function()
    -- red under: NS.Format.Money ("2c") left in the sample's tree note, its status line or its tooltip line
    local NS, _, m = T.enableAddon()
    m.C_CurrencyInfo = { GetCoinTextureString = function(n) return "<coins " .. n .. ">" end }
    local L = NS.L
    NS.ToggleTestMode()
    assertEqual(rowOf(NS.RecipeTree.View(), 2880).node.note, L["Vendor · %s"]:format("<coins 2>"), "Weak Flux's note")
    assertTrue(NS.TestMode.TreeStatus():find(L["To buy: %d (%s)"]:format(3, "<coins 6>"), 1, true) ~= nil,
        NS.TestMode.TreeStatus())
    assertTrue(NS.Tooltip.Lines(2678, {})[2].text:find(L["Vendor · %s"]:format("<coins 9>"), 1, true) == 1,
        NS.Tooltip.Lines(2678, {})[2].text)
    NS.ToggleTestMode()
end)

test("test mode: a vendor reagent's header prices it as its sample row does (Weak Flux, Vendor · 2c), not at the badges' sample price", function()
    -- red under: the header pricing a sample node with NS.TestMode.BadgePrice("vendor") (2s 50c) beside
    -- a row and a Footer that read 2c (the 2026-12-16 test-sim re-look's TS-2; R8-TC2)
    local NS = T.enableAddon()
    local L = NS.L
    NS.ToggleTestMode()
    local view = NS.RecipeTree.View()
    local row = rowOf(view, 2880)
    assertEqual(row.node.price, 2, "the sample's Weak Flux carries its own price")
    view:Select(row.node.key)
    local function plain(t) return (t:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
    local line = plain(NS.TreeCard.HeadLines(view)[2])
    assertEqual(line, L["Vendor · %s"]:format(NS.Format.Coins(2)), "the row's own price, in coins")
    assertTrue(line:find(NS.Format.Coins(NS.TestMode.BadgePrice("vendor")), 1, true) == nil, "not the badges' sample price")
    NS.ToggleTestMode()
end)

test("test mode: each reagent row's card lists that reagent's own sample sources and recipes", function()
    -- red under: one sample list set handed to every reagent row (TreeCard read ReagentLists() with no
    -- item, so Tin Bar's card listed Copper Ore's Kobold Tunneler and two Copper Veins)
    local NS = T.enableAddon()
    NS.ToggleTestMode()
    local view = NS.RecipeTree.View()
    view:Select(rowOf(view, 3576).node.key)
    local list = view.cardList
    local text = {}
    for _, r in ipairs(NS.TreeCardList.Rows(list)) do text[#text + 1] = r.text end
    local all = table.concat(text, "\n")
    assertTrue(all:find("Copper Vein", 1, true) == nil, "no Copper Vein on Tin Bar's card:\n" .. all)
    assertTrue(all:find("Smelt Tin", 1, true) ~= nil, "Tin Bar is crafted by Smelt Tin:\n" .. all)
    NS.TreeCardList.Tabs(list).usedIn:__fire("OnClick")
    local used = NS.TreeCardList.Rows(list)
    assertEqual(#used, 1, "one Used in row")
    assertEqual(used[1].text, "Smelt Bronze", "Tin Bar goes into Smelt Bronze")
    view:Select(rowOf(view, 2880).node.key)
    NS.TreeCardList.Tabs(list).sources:__fire("OnClick")
    local rows = NS.TreeCardList.Rows(list)
    assertEqual(#rows, 1, "Weak Flux: no source row")
    assertEqual(rows[1].text, NS.L["No source recorded"])
    local none = NS.TestMode.ReagentLists(99999)
    assertEqual(none.sources.count .. "/" .. none.usedIn.count, "0/0", "an item with no sample set: empty lists")
    NS.ToggleTestMode()
end)

-- LibKa0s-Recipes-1.0's Forever table, read as text: recipeID -> { [reagentID] = count }.
local function forever(ids)
    local fh = assert(io.open("libs/LibKa0s/RecipesForever.lua", "rb"))
    local src = fh:read("*a")
    fh:close()
    local out = {}
    for id in pairs(ids) do
        local rest = src:match("r%(" .. id .. ", [^\"]*\"[^\"]*\", ([^)]*)%)")
        assert(rest, "recipe " .. id .. " is in RecipesForever.lua")
        local fields = {}
        for f in rest:gmatch("[^,%s]+") do fields[#fields + 1] = f end
        local reagents = {}
        for i = 2, #fields, 2 do reagents[tonumber(fields[i])] = tonumber(fields[i + 1]) end
        out[id] = reagents
    end
    return out
end

test("test mode: every sample Used in recipe takes the item it is listed under", function()
    -- red under: a Used in row whose recipe does not use the item (Rough Copper Bomb listed under
    -- Copper Ore, where its reagents are Linen Cloth, Copper Bar, Rough Blasting Powder and Handful
    -- of Copper Bolts), or a sample count that is not the recipe's
    local NS = T.newAddon()
    local lists, ids = {}, {}
    for _, item in ipairs({ 2770, 2840, 2771, 3576, 2841, 2880 }) do
        lists[item] = NS.TestMode.ReagentLists(item)
        for _, r in ipairs(lists[item].usedIn.rows) do ids[r.recipeID] = true end
    end
    local recipes = forever(ids)
    for item, l in pairs(lists) do
        assertTrue(l.usedIn.count > 0, "item " .. item .. " goes into a sample recipe")
        for _, r in ipairs(l.usedIn.rows) do
            assertEqual(recipes[r.recipeID][item], r.uses, "recipe " .. r.recipeID .. " takes " .. r.uses .. " of item " .. item)
        end
    end
end)

test("test mode: every sample shopping row is for a recipe that takes its item, by the amount it needs", function()
    -- red under: a sample row listed for a recipe that does not use it, or a need no whole number of crafts makes
    local NS = T.newAddon()
    local rows, ids = NS.TestMode.ShopRows(), {}
    for _, r in ipairs(rows) do ids[r["for"][1]] = true end
    local recipes = forever(ids)
    assertEqual(#rows, 3, "three sample rows")
    for _, r in ipairs(rows) do
        local id = r["for"][1]
        local uses = recipes[id][r.itemID]
        assertTrue(uses ~= nil, "recipe " .. id .. " takes item " .. r.itemID)
        assertEqual(r.n % uses, 0, "item " .. r.itemID .. ": a whole number of crafts")
    end
end)

test("test mode: Used in calls the sample recipe not learned, as its card does", function()
    -- red under: Bronze Tube listed as Known under Bronze Bar and Weak Flux while the sample recipe card,
    -- one click away, reads Not learned and says who teaches it (the 2026-12-30 test-sim re-look's TS-1)
    local NS = T.enableAddon()
    local L = NS.L
    local card = NS.TestMode.CardSample()
    assertTrue(card.taught ~= nil, "the sample recipe is one not learned")
    NS.ToggleTestMode()
    local view = NS.RecipeTree.View()
    for _, item in ipairs({ 2841, 2880 }) do
        view:Select(rowOf(view, item).node.key)
        local list = view.cardList
        NS.TreeCardList.Tabs(list).usedIn:__fire("OnClick")
        local rows = NS.TreeCardList.Rows(list)
        assertEqual(#rows, 1, "item " .. item .. " goes into the sample recipe alone")
        assertEqual(rows[1].text, "Bronze Tube")
        assertEqual(rows[1].cells[2], L["Not learned"], "item " .. item .. "'s Used in row agrees with the card")
        assertEqual(rows[1].cells[3], L["-"], "and counts no crafts")
        assertEqual(NS.TestMode.ReagentLists(item).usedIn.known, 0, "none known")
    end
    NS.ToggleTestMode()
end)

test("test mode: the reagent sample's zones are the client's map names", function()
    -- red under: English zone literals (Elwynn Forest, Dun Morogh) where the client can give its own
    -- map name by uiMapID (localization-§4); the English stays the fallback until the map is read
    local NS = T.newAddon()
    local asked = {}
    local mapName = NS.Compat.MapName
    NS.Compat.MapName = function(id) asked[#asked + 1] = id return "Fixture Map " .. id end
    local s = NS.TestMode.ReagentLists(2770)
    local zones = {}
    for _, b in ipairs(s.sources.bands) do
        for _, r in ipairs(b.rows) do zones[#zones + 1] = r.zone end
    end
    assertEqual(table.concat(zones, ","), "Fixture Map 1429,Fixture Map 1429,Fixture Map 1426",
        "Elwynn Forest, Elwynn Forest, Dun Morogh")
    NS.Compat.MapName = function() return nil end
    assertEqual(NS.TestMode.ReagentLists(2770).sources.bands[1].rows[1].zone, "Elwynn Forest", "English until read")
    NS.Compat.MapName = mapName
    assertTrue(#asked == 3, "each zone asked of the client")
end)

test("test mode: the bar sample follows bar.order", function()
    -- red under: a sample fixed in the default order (MB.Model returned it before MB.Order was read), so
    -- a player who moved a category saw the default order again in test mode
    local NS = T.enableAddon()
    local order = NS.MatsBar.Order()
    local cloth
    for i, key in ipairs(order) do if key == "Cloth" then cloth = i end end
    assertTrue(NS.MatsBar.MoveCategoryTo(cloth, 1), "Cloth moved first")
    assertEqual(NS.TestMode.BarModel()[1].key, "Cloth", "the sample's first category")
    NS.ToggleTestMode()
    assertEqual(NS.MatsBar.Model()[1].key, "Cloth", "and the bar's, in test mode")
    assertEqual(NS.MatsBar.Model()[2].key, "Herb", "the rest keep their order")
    NS.ToggleTestMode()
end)

test("test mode: the Herb flyout overflows into rows and shows a grayed mat at 0", function()
    -- red under: a sample whose categories hold four mats at most (the flyout never passes
    -- flyColumnMax into rows) with none at 0 (the Always show look never drawn)
    local NS = T.enableAddon()
    NS.ToggleTestMode()
    local herb = NS.MatsBar.Icons()[1]
    assertEqual(NS.MatsBarSlot.Info(herb).cat.key, "Herb", "precondition: Herb first")
    herb:__fire("OnEnter")
    local slots = NS.MatsBarBar.FlyoutSlots()
    assertEqual(#slots, 10, "ten Herb mats in the flyout: seven in the bags, two away, one grayed")
    assertTrue(NS.MatsBarBar.FlyoutLayout(#slots).cols > 1, "past flyColumnMax: rows, not one column")
    local zero
    for _, sl in ipairs(slots) do
        local info = NS.MatsBarSlot.Info(sl)
        if info.n == 0 and sl.total:GetText() == "" then zero = info.itemID end
    end
    assertEqual(zero, 3820, "Stranglekelp at 0 with no total, drawn as an Always show mat none of is held")
    local enchant = {}
    for _, cat in ipairs(NS.MatsBar.Model()) do
        if cat.key == "Enchant" then for _, it in ipairs(cat.items) do enchant[it.itemID] = true end end
    end
    assertTrue(enchant[10938] and enchant[10940], "Lesser Magic Essence (uncommon) beside Strange Dust (common)")
    NS.ToggleTestMode()
end)

test("test mode: a four-digit category total reaches the button's count", function()
    -- red under: a sample whose largest total is 40, so the count's fit was never seen in test mode
    local NS = T.enableAddon()
    NS.ToggleTestMode()
    local text
    for _, b in ipairs(NS.MatsBar.Icons()) do
        if NS.MatsBarSlot.Info(b).cat.key == "Cloth" then text = b.count:GetText() end
    end
    assertEqual(text, "1216", "Cloth: Linen 1208 and Wool 8")
    NS.ToggleTestMode()
end)

test("test mode: the Ready to craft toast previews once with a test marker, and off removes it", function()
    -- red under: a toast that shows only on a tracked recipe's edge into craftable (the library's
    -- Toast:Preview never called), a preview line with no test marker, or a preview left up after
    -- test mode ends
    local NS, _, m = T.enableAddon()
    local toast = NS.Tracker:ToastObject()
    assertTrue(toast ~= nil, "the toast is built (LibKa0s-Toast loads headlessly)")
    assertEqual(toast:Current(), nil, "no toast before")
    NS.ToggleTestMode()
    local payload, key = toast:Current()
    assertTrue(payload ~= nil, "the preview shows")
    assertEqual(key, m.LibStub("LibKa0s-Toast-1.0").PREVIEW, "as the library's preview")
    assertEqual(payload.recipeID .. " x" .. payload.qty, "3938 x3", "the tracker sample's Bronze Tube x3")
    local line = NS.Tracker.ToastText(payload)
    assertTrue(line:find(NS.L["Test mode: sample data"], 1, true) == 1, "the line leads with the marker: " .. line)
    NS.ToggleTestMode()
    assertEqual(toast:Current(), nil, "off removes it")
    -- with the toast row off, no preview
    NS.SetByPath("tracker.toast", false)
    NS.ToggleTestMode()
    assertEqual(toast:Current(), nil, "no preview with tracker.toast off")
    NS.ToggleTestMode()
end)

test("test mode: the gathered and crafted sample items' tooltip blocks carry their badge tokens", function()
    -- red under: a tooltip sample for the vendor block alone (Mild Spices), so a player hovering the
    -- bar's Ore and Bar slots never sees the gathered or crafted badge color in test mode
    local NS = T.enableAddon()
    NS.ToggleTestMode()
    local function block(id)
        local lines = NS.Tooltip.Lines(id, {})
        assertTrue(lines ~= nil, "item " .. id .. " gets a sample block")
        assertEqual(lines[1].text, NS.L["Test mode: sample data"], "the marker first")
        return lines
    end
    local ore, bar = block(2770), block(2840)
    assertEqual(ore[2].token, "tc.badgeGathered", "Copper Ore: the gathered badge")
    assertEqual(ore[2].kind, "gathered")
    assertTrue(ore[2].text:find("Elwynn Forest", 1, true) ~= nil, "with its nearest zone: " .. ore[2].text)
    assertEqual(bar[2].token, "tc.badgeCrafted", "Copper Bar: the crafted badge")
    assertEqual(bar[2].text, "Crafted · Made by Smelt Copper")
    assertEqual(#ore .. "," .. #bar, "3,3", "the marker and the two lines each")
    NS.ToggleTestMode()
end)

test("test mode: the gathered tooltip sample carries the AH price as the live line does (R8-TC1), with no Auctionator read", function()
    -- red under: a Copper Ore sample line with no " · AH <coins>" (the 2026-12-16 test-sim re-look's
    -- TS-3), a price other than the badges' and the header's sample, or a sample that reads Auctionator
    local NS = T.enableAddon()
    local L = NS.L
    local auction = NS.Prices.Auction
    NS.Prices.Auction = function() error("a sample read Auctionator") end
    NS.ToggleTestMode()
    local line = NS.Tooltip.Lines(2770, {})[2].text
    local ah = NS.Prices.AHText(NS.TestMode.BadgePrice("gathered"))
    assertTrue(ah ~= nil, "the badges' gathered sample price")
    assertEqual(line:sub(-#(" · " .. ah)), " · " .. ah, "ends with · AH <coins>: " .. line)
    assertTrue(line:find(L["Gathered · %s"]:format(L["Mining node"]), 1, true) == 1, "still the gathered line first")
    assertEqual(#NS.Tooltip.Lines(2840, {}), 3, "the crafted sample unchanged")
    NS.ToggleTestMode()
    NS.Prices.Auction = auction
end)

test("test mode: the composed row declares default = false itself (OptionsComposeMaster 2)", function()
    -- red under: LibKa0s-Options-1.0's OptionsComposeMaster minor 1, whose Test mode row carried no
    -- default, so Reset all settings never reached it (options-ui-§15) and the host had to patch
    -- row.default; or a host patch that diverges from the library's value
    local NS = T.NS
    local rows = NS.Helpers.MasterControls({
        prefix = "", page = "general", addonName = "Fixture", testModePath = "state.testMode",
        onResetAll = function() end,
    })
    local composed
    for _, row in ipairs(rows) do if row.path == "state.testMode" then composed = row end end
    assertTrue(composed ~= nil, "the composer emits the Test mode row")
    assertTrue(composed.sessionOnly == true, "session-only")
    assertEqual(composed.default, false, "the library declares default = false")
    for _, row in ipairs(NS.Schema) do
        if row.path == "state.testMode" then assertEqual(row.default, false, "and the registered row keeps it") end
    end
end)

test("test mode: Reset all settings ends it", function()
    -- red under: a reset that leaves test mode on, its samples drawn (preview-mode: the mode ends by its
    -- switch, combat or Reset all settings). It pins behavior the code already has (testing-§13), so a
    -- first green run is expected.
    local NS = T.enableAddon()
    NS.db.char = NS.db.char or {}   -- the kit's AceDB fake models no `char` table
    NS.ToggleTestMode()
    assertTrue(NS.IsTestMode(), "precondition: on")
    -- the reset re-arms the first-run picker, whose preview is test mode: keep it from opening
    local maybe = NS.MaybeShowSkinPicker
    NS.MaybeShowSkinPicker = function() end
    NS.Helpers.RestoreAllDefaults()
    NS.MaybeShowSkinPicker = maybe
    assertFalse(NS.IsTestMode(), "the reset ended test mode")
    assertFalse(NS.RecipeTree.IsShown(), "the window it opened is down")
    assertFalse(NS.Tracker.IsShown(), "the tracker's sample is gone")
    assertFalse(NS.ShoppingWindow.IsShown(), "and the shopping window's")
end)

-- RV-TC (LibKa0s#138, kit revision 75): test mode stages screenshots, so nothing it draws names the
-- player. TradeCraft's canned set has no player row (modules/TestMode.lua: "No sample names a
-- person"), so there is nothing to swap for Sim.SampleYouAs; this case keeps it that way. The guard is
-- installed on the fresh mock before any source loads, so every frame the addon builds records the
-- strings it is told, and the player's name and realm answer a sentinel. Test mode then turns on (the
-- tree window, the bar, the tracker, the shopping window, the toast), a reagent card and the sample
-- tooltips are drawn, and no recorded string, chat line included, may carry the sentinel.
test("test mode: never draws the player's real name or realm (LibKa0s#138)", function()
    -- red under: a canned row, a strip or a tooltip line naming the player in test mode
    local guard
    local NS, _, m = T.enableAddon({ mock = function(mk) guard = T.guardRealName(mk) end })
    local ok, err = pcall(function()
        assertEqual(m.UnitName("player"), T.REAL_NAME.name, "precondition: the guard answers the sentinel")
        assertTrue(NS.ToggleTestMode(), "on")
        assertTrue(NS.RecipeTree.IsShown() and NS.MatsBar.IsShown() and NS.Tracker.IsShown(),
            "the tree, the bar and the tracker show their samples")
        for _, itemID in ipairs({ 2678, 2770, 2840 }) do
            for _, l in ipairs(NS.Tooltip.Lines(itemID, {}) or {}) do guard:note("tooltip " .. itemID, l.text) end
        end
        local rows = NS.RecipeTree.View():Rows()
        for _, row in ipairs(rows) do
            if row.name and row.name.GetText then guard:note("tree row", row.name:GetText()) end
        end
        guard:note("tree footer", NS.RecipeTree.Chrome().footer.left:GetText())
        NS.ToggleTestMode()
    end)
    local leaks = guard:leaks()
    guard:restore()
    assertTrue(ok, tostring(err))
    local seen = {}
    for _, leak in ipairs(leaks) do seen[#seen + 1] = leak.where .. ": " .. tostring(leak.text) end
    assertEqual(#leaks, 0, "no drawn string names the player:\n" .. table.concat(seen, "\n"))
end)

-- The account-wide mats bar's sample (MA-06, docs/superpowers/specs/2026-12-24-matsbar-account-design.md).
test("test mode: the bar sample carries account totals, each category's account the sum of its items' totals", function()
    -- red under: a sample in the bags-only shape (no item total, no category account), so test mode
    -- never shows the account total or the away look on a character with no data source
    local NS = T.newAddon()
    local last = #NS.Constants.LOCATIONS + 1
    for _, cat in ipairs(NS.TestMode.BarModel()) do
        local sum = 0
        for _, it in ipairs(cat.items) do
            if it.grayed then
                assertEqual(it.total, nil, "a grayed mat carries no total: " .. it.itemID)
                assertEqual(it.rank, last, "and ranks after every location: " .. it.itemID)
            else
                assertTrue(type(it.total) == "number" and it.total >= it.n and it.total > 0,
                    "item " .. it.itemID .. " totals at least its bags count")
                assertTrue(type(it.rank) == "number" and it.rank >= 1 and it.rank < last, "item " .. it.itemID .. " ranked")
                assertEqual(it.away == true, it.n == 0, "away exactly when none is in the bags: " .. it.itemID)
                sum = sum + it.total
            end
        end
        assertEqual(cat.account, sum, cat.key .. " account")
    end
end)

test("test mode: Count the whole account off samples the bags-only bar", function()
    -- red under: a sample that ignores bar.account (the second number and the away mats still drawn
    -- in test mode after the player turned the account mode off, as the live bar never does)
    local NS = T.enableAddon()
    NS.SetByPath("bar.account", false)
    for _, cat in ipairs(NS.TestMode.BarModel()) do
        assertEqual(cat.account, nil, cat.key .. " has no account sum")
        for _, it in ipairs(cat.items) do
            assertEqual(it.total, nil, "no total: " .. it.itemID)
            assertEqual(it.rank, nil, "no rank: " .. it.itemID)
            assertEqual(it.away, nil, "no away mat: " .. it.itemID)
            assertTrue(it.n > 0 or it.grayed, "only bag mats and grayed Always show mats: " .. it.itemID)
        end
    end
    NS.ToggleTestMode()
    local herb = NS.MatsBar.Icons()[1]
    assertEqual(herb.total:GetText(), "", "Herb's button shows no total")
    herb:__fire("OnEnter")
    assertEqual(#NS.MatsBarBar.FlyoutSlots(), 8, "eight Herb mats: the two away mats gone")
    NS.ToggleTestMode()
end)

test("test mode: Linen Cloth's slot and Cloth's button carry a stacked total", function()
    -- red under: no total in the sample (the second number never drawn in test mode)
    local NS = T.enableAddon()
    NS.ToggleTestMode()
    local cloth
    for _, b in ipairs(NS.MatsBar.Icons()) do
        if NS.MatsBarSlot.Info(b).cat.key == "Cloth" then cloth = b end
    end
    assertEqual(cloth.count:GetText(), "1216", "the bags count, as before")
    assertEqual(cloth.total:GetText(), "/1358", "the account total: Linen 1350, Wool 8")
    assertEqual((cloth.total:GetPoint(1)), "BOTTOMRIGHT", "stacked under the default BOTTOMRIGHT count (MS-01)")
    cloth:__fire("OnEnter")
    local linen
    for _, sl in ipairs(NS.MatsBarBar.FlyoutSlots()) do
        if NS.MatsBarSlot.Info(sl).itemID == 2589 then linen = sl end
    end
    assertEqual(linen.count:GetText(), "1208", "Linen's bags count")
    assertEqual(linen.total:GetText(), "/1350", "and its account total")
    NS.ToggleTestMode()
end)

test("test mode: the Herb flyout ranks two away mats after the bag mats, bank before alt", function()
    -- red under: a sample with no away mat (the dimmed look never drawn in test mode) or with no
    -- ranks (an away mat sorted in among the bag mats by count)
    local NS = T.enableAddon()
    NS.ToggleTestMode()
    local herb = NS.MatsBar.Icons()[1]
    herb:__fire("OnEnter")
    local order, away = {}, {}
    for i, sl in ipairs(NS.MatsBarBar.FlyoutSlots()) do
        local info = NS.MatsBarSlot.Info(sl)
        order[i] = info.itemID
        if info.n == 0 and sl.total:GetText() ~= "" then away[#away + 1] = i end
    end
    assertEqual(#away, 2, "two away mats")
    assertEqual(order[8] .. "," .. order[9], "3355,3356", "Wild Steelbloom (the bank) then Kingsblood (an alt's bags)")
    assertEqual(away[1] .. "," .. away[2], "8,9", "after the seven bag mats")
    assertEqual(order[10], 3820, "the grayed Stranglekelp last")
    local shade = NS.Constants.MATS_BAR.AWAY_SHADE
    local slots = NS.MatsBarBar.FlyoutSlots()
    local vr = slots[8].icon:GetVertexColor()
    assertEqual(vr, shade, "an away mat wears the away shade")
    assertEqual(slots[8].total:GetText(), "/6", "Wild Steelbloom: 6 in the bank")
    NS.ToggleTestMode()
end)

-- The sample weighed through the Locations list (docs/test-sim/2026-12-26/ TS-1).
test("test mode: the bar sample weighs each mat's holdings through the Locations list", function()
    -- red under: BarModel totaling from constants, blind to MB.Locations()
    local NS = T.enableAddon()
    local function cat(key)
        for _, c in ipairs(NS.TestMode.BarModel()) do
            if c.key == key then return c end
        end
    end
    local function item(c, id)
        for _, it in ipairs(c.items) do
            if it.itemID == id then return it end
        end
    end
    local function tail(c, n)
        local out = {}
        for i = #c.items - n + 1, #c.items do out[#out + 1] = c.items[i].itemID end
        return table.concat(out, ",")
    end
    -- (a) the defaults reproduce the sample TEST-9 signed off
    local herb = cat("Herb")
    local herbAccount = herb.account
    assertEqual(item(cat("Cloth"), 2589).total, 1350, "Linen's account total")
    assertEqual(item(herb, 2447).total, 20, "Peacebloom: 14 in the bags, 6 in the bank")
    assertEqual(tail(herb, 3), "3355,3356,3820", "Wild Steelbloom, Kingsblood, then the grayed Stranglekelp")
    -- (b) Alts' bags unticked: Kingsblood (held only in an alt's bags) leaves Herb
    assertTrue(NS.SetByPath("bar.where.altBags", false))
    herb = cat("Herb")
    assertEqual(item(herb, 3356), nil, "Kingsblood gone")
    assertEqual(herb.account, herbAccount - 3, "Herb's account total drops by Kingsblood's 3")
    assertTrue(NS.SetByPath("bar.where.altBags", true))
    -- (c) Alts' bags dragged above Bank: Kingsblood ranks before Wild Steelbloom
    assertTrue(NS.SetByPath("bar.whereOrder",
        { "bags", "altBags", "bank", "mail", "auctions", "altBank", "altMail", "altAuctions" }))
    assertEqual(tail(cat("Herb"), 3), "3356,3355,3820", "Kingsblood before Wild Steelbloom")
    assertTrue(NS.SetByPath("bar.whereOrder",
        { "bags", "bank", "mail", "auctions", "altBags", "altBank", "altMail", "altAuctions" }))
    -- (d) Bank unticked: Peacebloom totals its bags alone, Wild Steelbloom (bank only) leaves
    assertTrue(NS.SetByPath("bar.where.bank", false))
    herb = cat("Herb")
    assertEqual(item(herb, 2447).total, 14, "Peacebloom: the bags' 14 only")
    assertEqual(item(herb, 3355), nil, "Wild Steelbloom gone")
end)

-- The Ready to craft preview's sample skill (docs/test-sim/2026-12-26/ TS-2).
test("test mode: the Ready to craft preview draws a difficulty and a skill-up chance on a character without Engineering", function()
    -- red under: the preview card reading the player's own skill
    local NS = T.enableAddon()
    NS.Compat.ProfessionSkill = function() return nil end   -- a character without Engineering
    NS.ToggleTestMode()
    local payload = NS.Tracker:ToastObject():Current()
    assertTrue(payload ~= nil, "the preview shows")
    local m = NS.TrackerToast.Model(payload)
    assertEqual(m.skill, 120, "the sample's skill")
    assertEqual(m.band, "yellow", "Bronze Tube at 120: yellow 105, gray 155 (LibKa0s-Recipes)")
    assertEqual(m.chance, NS.L["%s skill-up"]:format("70%"), "(155 - 120) / (155 - 105)")
    assertTrue(m.detail ~= nil and m.detail:find(NS.L["Yellow"], 1, true) ~= nil, "the detail line holds the band word: "
        .. tostring(m.detail))
    NS.ToggleTestMode()
    local live = NS.TrackerToast.Model({ recipeID = 3938, qty = 1 })
    assertEqual(live.skill, nil, "a live card still reads the player's skill")
    assertEqual(live.band, nil, "and draws no band without one")
end)
