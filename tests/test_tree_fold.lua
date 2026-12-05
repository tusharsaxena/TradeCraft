-- tests/test_tree_fold.lua — the Recipe tree's round 3 window (R2): the separated right pane on its
-- own fill behind a divider and a hairline, the title marks without the swap mark, and the fold mark
-- that folds the right pane away to the tree pane alone (char.treeFolded, remembered per character).
-- Review Focus 2 (the folded window) is here: the title against the marks at 342 px, the left edge
-- floating and docked, the reload, and the profile switch, copy and reset.
--
-- The fixture is tests/tree_env.lua's: a fake ProfessionsFrame, and frames whose Show / Hide fire
-- OnShow / OnHide down the tree and whose anchors are recorded. Every id is invented (990000+).
local T = _G.TC_TEST
local test, assertEqual, assertTrue, assertFalse = T.test, T.assertEqual, T.assertTrue, T.assertFalse
local Core = dofile("tests/datacore_env.lua")
local Env = dofile("tests/tree_env.lua")
local I = Core.IDS

local function setup(opts) return Env.setup(T, opts) end
local rowFor = Env.rowFor

local function marks(RT) return RT.Chrome().hb.extras end

-- Open the Professions window: the follower's OnShow docks the tree (tree.open defaults true).
local function openHost(c, P)
    P.pf:Show()
    c.m.__fireTimers()
end

local function at(f, left, top)
    rawset(f, "GetLeft", function() return left end)
    rawset(f, "GetTop", function() return top end)
end

local function near(a, b) return type(a) == "number" and type(b) == "number" and math.abs(a - b) < 1e-6 end

-- A texture's recorded color against a token's (r, g, b, a).
local function colored(tex, r, g, b, a)
    local got = rawget(tex, "__color")
    return got ~= nil and near(got[1], r) and near(got[2], g) and near(got[3], b) and near(got[4], a or 1)
end

local function clickFold(RT) marks(RT).fold:__fire("OnClick", "LeftButton") end

-- ── the separated right pane ────────────────────────────────────────────────────────────────

test("recipe tree: the right pane sits on tc.paneBg behind a 2 px tc.paneDivider and a 1 px tc.paneHairline", function()
    -- red under: one flat window with nothing between the panes, a literal color, a fill a skin switch
    -- does not reach, or a divider that is not on the right pane's left edge
    local c = setup()
    local NS = c.NS
    local RT, PAD = NS.RecipeTree, NS.Constants.TREE.PAD
    local follows = { ["tc.paneBg"] = "input.bg", ["tc.paneDivider"] = "bar.border", ["tc.paneHairline"] = "win.border" }
    for token, lib in pairs(follows) do
        assertEqual(NS.SKIN_TOKENS[token] and NS.SKIN_TOKENS[token].follow, lib, token .. " follows " .. lib)
    end
    RT.ShowRecipe(I.dagger)
    local view = RT.View()
    local parts = { { view.paneBg, "tc.paneBg" }, { view.paneDivider, "tc.paneDivider" },
                    { view.paneHairline, "tc.paneHairline" } }
    for _, p in ipairs(parts) do
        local tex, token = p[1], p[2]
        assertTrue(tex ~= nil, token .. ": the texture")
        assertTrue(colored(tex, NS.SkinColor(token)), token .. ": painted in its token")
        assertTrue(tex:IsShown(), token .. ": shown beside the card")
        local point, rel, relPoint, x = tex:GetPoint(1)
        assertTrue(rel == view.srcPane, token .. ": anchored on the right pane")
        assertEqual(point .. ">" .. relPoint, "TOPLEFT>TOPLEFT", token .. ": on its left edge")
        assertTrue(x < 0, token .. ": out in the gap between the panes")
    end
    assertEqual(select(4, view.paneDivider:GetPoint(1)), -PAD, "the divider opens the gap")
    assertEqual(select(4, view.paneHairline:GetPoint(1)), -PAD + 2, "the hairline right of the 2 px divider")
    assertEqual(select(4, view.paneBg:GetPoint(1)), -PAD + 3, "the fill right of the hairline")
    local color = NS.Skin.Color
    NS.Skin.Color = function(name, ...)
        if name == "tc.paneBg" then return 0.1, 0.2, 0.3, 1 end
        if name == "tc.paneDivider" then return 0.4, 0.5, 0.6, 1 end
        if name == "tc.paneHairline" then return 0.7, 0.8, 0.9, 1 end
        return color(name, ...)
    end
    NS.SkinRepaint()
    assertTrue(colored(view.paneBg, 0.1, 0.2, 0.3, 1), "a skin switch repaints the fill")
    assertTrue(colored(view.paneDivider, 0.4, 0.5, 0.6, 1), "and the divider")
    assertTrue(colored(view.paneHairline, 0.7, 0.8, 0.9, 1), "and the hairline")
    NS.Skin.Color = color
    c.done()
end)

-- ── the fold mark ───────────────────────────────────────────────────────────────────────────

test("recipe tree: the fold mark folds the right pane away to 342 px and back; a row selected while folded does not unfold it", function()
    -- red under: no fold mark, a fold the window does not take (still 820), a card painted while
    -- folded, a selection that unfolds it, or a fold stored in the profile
    local c, P = setup()
    local NS, L = c.NS, c.NS.L
    local RT, WIN = NS.RecipeTree, NS.Constants.RECIPE_TREE
    assertEqual(WIN.FOLD_W, 342, "the tree pane and its two margins")
    openHost(c, P)
    RT.ShowRecipe(I.dagger)
    local view, fold = RT.View(), marks(RT).fold
    assertTrue(fold ~= nil, "the fold mark")
    assertEqual(fold:GetArt(), "chevron-left", "open: the chevron points the pane away")
    assertEqual(fold.__tip, L["Hide the details pane"])
    assertFalse(RT.IsFolded())
    clickFold(RT)
    assertEqual(RT.Width(), 342, "folded: the tree pane alone")
    assertTrue(RT.IsFolded())
    assertFalse(view:DetailShown(), "the detail pane is off")
    assertFalse(view.srcPane:IsShown(), "the right pane is hidden")
    assertFalse(view.paneBg:IsShown() or view.paneDivider:IsShown() or view.paneHairline:IsShown(),
        "with its fill, divider and hairline")
    assertEqual(view.treeWidth, 340 - 2 * NS.Constants.TREE.PAD, "the tree pane fills the folded body")
    assertEqual(NS.GetSetting("char.treeFolded"), true, "remembered per character")
    assertEqual(NS.db.char.treeFolded, true, "in the char store")
    assertTrue(NS.db.profile.char == nil, "not in the profile")
    assertEqual(fold:GetArt(), "chevron-right", "folded: the chevron points it back")
    assertEqual(fold.__tip, L["Show the details pane"])
    local painted, real = 0, NS.TreeCard.Paint
    NS.TreeCard.Paint = function(...)
        painted = painted + 1
        return real(...)
    end
    rowFor(view, I.herb).select:__fire("OnClick", "LeftButton")
    assertEqual(view:Selected(), rowFor(view, I.herb).node.key, "the row is selected")
    assertTrue(RT.IsFolded(), "and the window stays folded")
    assertEqual(painted, 0, "no card painted while folded")
    clickFold(RT)
    assertEqual(RT.Width(), 820, "unfolded: the whole window")
    assertFalse(RT.IsFolded())
    assertTrue(view:DetailShown() and view.srcPane:IsShown(), "the right pane is back")
    assertTrue(painted > 0, "with the card painted")
    assertEqual(NS.TreeCard.HeadLines(view)[1], rowFor(view, I.herb).node.name, "for the selected row")
    assertEqual(fold:GetArt(), "chevron-left")
    assertEqual(NS.GetSetting("char.treeFolded"), false)
    NS.TreeCard.Paint = real
    c.done()
end)

test("recipe tree: folding a floating window keeps its left edge; docked, the left edge stays on the host", function()
    -- red under: a floating fold that shrinks about the window's center (a CENTER anchor kept), or a
    -- docked fold that moves the window off the host's edge
    local c, P = setup()
    local NS, m = c.NS, c.m
    local RT = NS.RecipeTree
    NS.SetByPath("tree.dock", false)
    RT.Show()
    local f = RT.Frame()
    assertEqual((f:GetPoint(1)), "CENTER", "a fresh floating window starts at the center")
    at(f, 540, 700)
    clickFold(RT)
    local point, rel, relPoint, x, y = f:GetPoint(1)
    assertEqual(point .. ">" .. relPoint, "TOPLEFT>BOTTOMLEFT", "re-anchored on its top left")
    assertTrue(rel == m.UIParent)
    assertTrue(math.abs(x - 540) <= 1, "the left edge kept within 1 px")
    assertEqual(y, 700, "and the top")
    assertEqual(RT.Width(), 342)
    clickFold(RT)
    assertEqual(select(4, f:GetPoint(1)), 540, "unfolding keeps it too")
    NS.SetByPath("tree.dock", true)
    openHost(c, P)
    assertEqual(RT.Placement(), "docked")
    local before = { f:GetPoint(1) }
    clickFold(RT)
    local after = { f:GetPoint(1) }
    assertTrue(after[2] == P.pf, "still anchored to the host")
    assertEqual(after[1] .. ">" .. after[3], "TOPLEFT>TOPRIGHT")
    assertEqual(after[4], before[4], "at the same DockX")
    assertEqual(after[4], RT.DockX())
    assertEqual(RT.Width(), 342, "docked and folded")
    c.done()
end)

test("recipe tree: the fold survives a reload and a profile switch, copy or reset leaves it alone", function()
    -- red under: a fold stored in the profile (a switch or a reset unfolds it), or one read only
    -- from session state (a reload unfolds it)
    local c, P = setup()
    local NS = c.NS
    openHost(c, P)
    clickFold(NS.RecipeTree)
    assertTrue(NS.RecipeTree.IsFolded(), "folded")
    local saved = {}
    for k, v in pairs(NS.db.char) do saved[k] = v end
    c.done()
    -- the same character's saved variables, read by a fresh load
    local c2, P2 = setup()
    c2.NS.db.char = saved
    local RT2 = c2.NS.RecipeTree
    openHost(c2, P2)
    assertTrue(RT2.IsShown(), "the docked tree comes back")
    assertTrue(RT2.IsFolded(), "folded after the reload")
    assertEqual(RT2.Width(), 342, "laid out folded")
    assertFalse(RT2.View():DetailShown())
    local db = c2.NS.db
    db:SetProfile("Other")
    assertEqual(c2.NS.GetSetting("char.treeFolded"), true, "a profile switch leaves it")
    assertEqual(RT2.Width(), 342, "and the window folded")
    db:CopyProfile("Default")
    assertEqual(c2.NS.GetSetting("char.treeFolded"), true, "a profile copy leaves it")
    db:ResetProfile()
    assertEqual(c2.NS.GetSetting("char.treeFolded"), true, "a profile reset leaves it")
    assertEqual(RT2.Width(), 342)
    c2.done()
end)

test("tree chrome: folded at 342 px the title never overlaps the marks", function()
    -- red under: a centered title at 342 px running under the six marks, a reworded title, or a title
    -- a skin switch puts back in the middle while folded
    local c, P = setup()
    local NS, L = c.NS, c.NS.L
    local RT = NS.RecipeTree
    openHost(c, P)
    local chrome = RT.Chrome()
    local title, bar, hb = chrome.title, chrome.titleBar, chrome.hb
    local leftmost = hb.right[#hb.right].frame
    assertTrue(leftmost == hb.extras.shop, "the shop mark is the leftmost")
    local shop = RT.View():Actions().shop
    local widths = {}
    rawset(shop, "SetWidth", function(self, w) widths[#widths + 1] = w return self end)
    clickFold(RT)
    local function checkFolded(when)
        assertEqual(title:GetNumPoints(), 2, when .. ": the title has two anchors")
        local p1, r1, rp1, x1 = title:GetPoint(1)
        assertEqual(p1 .. ">" .. rp1, "LEFT>LEFT", when .. ": left-anchored")
        assertTrue(r1 == bar, when .. ": on the title bar")
        assertEqual(x1, 8, when .. ": 8 px in")
        local p2, r2, rp2, x2 = title:GetPoint(2)
        assertEqual(p2 .. ">" .. rp2, "RIGHT>LEFT", when .. ": its right bound")
        assertTrue(r2 == leftmost, when .. ": at the leftmost mark")
        assertTrue(x2 <= -4, when .. ": 4 px clear of it")
        assertEqual(title:GetJustifyH(), "LEFT", when .. ": the text from the left")
        assertFalse(title:CanWordWrap(), when .. ": one line, cut with an ellipsis")
    end
    checkFolded("folded")
    assertEqual(title:GetText(), "TradeCraft - Recipe Tree", "the same words, truncated by width")
    assertEqual(shop.Text:GetText(), L["+ List"], "the shopping button is short")
    assertEqual(widths[#widths], NS.Constants.TREE.SHOP_W_FOLDED, "at its folded width")
    NS.SkinRepaint()
    checkFolded("after a skin switch")
    clickFold(RT)
    assertEqual(title:GetNumPoints(), 1, "unfolded: one anchor")
    assertEqual((title:GetPoint(1)), "CENTER", "centered again")
    assertEqual(shop.Text:GetText(), L["+ Shopping list"])
    assertEqual(widths[#widths], NS.Constants.TREE.SHOP_W)
    rawset(shop, "SetWidth", nil)
    c.done()
end)

-- ── the review fixes (R2) ───────────────────────────────────────────────────────────────────

test("recipe tree: the Recipe tree page's Defaults puts a folded window back to 820, its left edge kept", function()
    -- red under: a char.treeFolded row with no reaction, so the reset leaves the window folded while
    -- the setting reads false (the next fold click then changes nothing on screen)
    local c = setup()
    local NS = c.NS
    local RT = NS.RecipeTree
    NS.SetByPath("tree.dock", false)
    RT.Show()
    local f = RT.Frame()
    at(f, 540, 700)
    clickFold(RT)
    assertEqual(RT.Width(), 342, "folded")
    local row
    for _, r in ipairs(NS.SchemaForPage("tree")) do if r.path == "char.treeFolded" then row = r end end
    assertTrue(row ~= nil, "the row is on the Recipe tree page")
    NS.ApplyDefault(row)
    assertFalse(NS.GetSetting("char.treeFolded"), "the setting is back to its default")
    assertEqual(RT.Width(), 820, "and the window unfolded with it")
    assertTrue(RT.View():DetailShown(), "the right pane is back")
    assertEqual(marks(RT).fold:GetArt(), "chevron-left", "the mark points the pane away again")
    assertEqual(select(4, f:GetPoint(1)), 540, "a floating window keeps its left edge")
    clickFold(RT)
    assertEqual(RT.Width(), 342, "one click folds it again")
    c.done()
end)

test("recipe tree: the panes are laid out in the body's width, so the folded tree pane has even margins", function()
    -- red under: a layout from the frame's width (the body is 2 px narrower: the title inset and the
    -- body's right inset), which leaves the folded pane PAD px from the left and 4 px from the right
    local c, P = setup()
    local NS = c.NS
    local RT, PAD = NS.RecipeTree, NS.Constants.TREE.PAD
    openHost(c, P)
    local view, chrome = RT.View(), RT.Chrome()
    assertEqual(chrome:BodyWidth(820), 818, "the body is the frame less 1 px each side")
    assertEqual(view.laidWidth, 818, "unfolded: laid out in the body")
    assertEqual(view.treeWidth, 330, "the tree pane keeps its 330")
    clickFold(RT)
    assertEqual(view.laidWidth, 340, "folded: laid out in the body")
    assertEqual(view.treeWidth, 340 - 2 * PAD, "the pane fills it with PAD each side")
    c.done()
end)

test("recipe tree: the split reaches the top of the body; the column header spans the tree pane alone", function()
    -- red under: a header band over both panes, or a pane fill, divider and hairline that start under
    -- it (the owner's board shows the split up to the window's title bar)
    local c, P = setup()
    local NS = c.NS
    local RT, PAD, TREE = NS.RecipeTree, NS.Constants.TREE.PAD, NS.Constants.TREE
    openHost(c, P)
    RT.ShowRecipe(I.dagger)
    local view, chrome = RT.View(), RT.Chrome()
    assertEqual(chrome:HeaderRise(), TREE.HEADER_H + 2, "the header and the body's gap under it")
    for _, key in ipairs({ "paneBg", "paneDivider", "paneHairline" }) do
        assertEqual(select(5, view[key]:GetPoint(1)), chrome:HeaderRise(), key .. " rises through the header band")
    end
    local h = chrome.header
    local spanW
    rawset(h, "SetWidth", function(self, w) spanW = w return self end)
    RT.ApplySettings()
    assertEqual(h:GetNumPoints(), 1, "unfolded: the header hangs from its top left alone")
    assertEqual(spanW, PAD + view.treeWidth, "as wide as the tree pane and its margin")
    clickFold(RT)
    assertEqual(h:GetNumPoints(), 2, "folded: the header spans the window again")
    assertEqual((select(1, h:GetPoint(2))), "TOPRIGHT")
    clickFold(RT)
    assertEqual(h:GetNumPoints(), 1, "and back over the tree pane alone")
    rawset(h, "SetWidth", nil)
    c.done()
end)

test("tree chrome: folded without the library's marks, the title stops at the fallback close button", function()
    -- red under: a narrow title bounded by the bar's edge when hb.right is empty, running under the
    -- close button the chrome made itself (LibKa0s HeaderButtons missing)
    local c, P = setup()
    local NS = c.NS
    local RT = NS.RecipeTree
    openHost(c, P)
    local chrome = RT.Chrome()
    local hb = chrome.hb
    chrome.hb = { close = hb.close, extras = {}, right = {} }
    chrome:SetTitleFit(true)
    local p2, r2, rp2, x2 = chrome.title:GetPoint(2)
    assertEqual(p2 .. ">" .. rp2, "RIGHT>LEFT", "its right bound")
    assertTrue(r2 == hb.close, "at the close button")
    assertTrue(x2 <= -4, "4 px clear of it")
    chrome.hb = hb
    chrome:SetTitleFit(false)
    c.done()
end)
