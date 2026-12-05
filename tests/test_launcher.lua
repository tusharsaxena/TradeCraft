-- tests/test_launcher.lua — one LDB object, registered on enable, its menu onto the verbs' handlers.
local T = _G.TC_TEST
local NS, M = T.NS, T.mocks
local test, assertEqual, assertTrue = T.test, T.assertEqual, T.assertTrue

test("launcher: the object is the brand, the 128 px logo, registered once OnEnable runs", function()
    NS.db.profile.skin.pickerSeen = true
    NS.addon:OnEnable()
    assertTrue(NS.Launcher:IsRegistered(), "registered")
    local obj = NS.Launcher:Object()
    assertEqual(obj.label, "Ka0s TradeCraft")
    assertEqual(obj.icon, NS.Constants.LOGO_ICON_PATH)
    assertEqual(obj.type, "launcher")
end)

test("launcher: left-click opens the settings panel through the same opener as /tc config", function()
    local real, opened = NS.OpenOptionsPanel, 0
    NS.OpenOptionsPanel = function() opened = opened + 1 end
    NS.Launcher:Object().OnClick(nil, "LeftButton")
    NS.OpenOptionsPanel = real
    assertEqual(opened, 1)
end)

--- A headless MenuUtil whose rows keep their callbacks: CreateContextMenu runs the generator.
local function openMenu()
    local root = { rows = {} }
    local function row(kind, label, a, b)
        local e = { kind = kind, label = label, enabled = true }
        if kind == "checkbox" then e.isSelected, e.onSelect = a, b else e.onSelect = a end
        function e.SetEnabled(_, on) e.enabled = on and true or false end
        root.rows[#root.rows + 1] = e
        return e
    end
    function root.CreateTitle(_, label) return row("title", label) end
    function root.CreateCheckbox(_, label, isSelected, onSelect) return row("checkbox", label, isSelected, onSelect) end
    function root.CreateButton(_, label, onClick) return row("button", label, onClick) end
    local realMU = M.MenuUtil
    M.MenuUtil = { CreateContextMenu = function(owner, gen) gen(owner, root) end }
    NS.Launcher:Object().OnClick(nil, "RightButton")
    M.MenuUtil = realMU
    return root.rows
end

local function entry(rows, label)
    for _, r in ipairs(rows) do if r.label == label then return r end end
end

test("launcher: the menu is Enabled, Locked, Test mode, Show window, Mats bar in that order (launcher-§2)", function()
    NS.db.profile.skin.pickerSeen = true
    NS.addon:OnEnable()
    local out = {}
    for _, r in ipairs(openMenu()) do if r.kind == "checkbox" then out[#out + 1] = r.label end end
    assertEqual(table.concat(out, "|"), "Enabled|Locked|Test mode|Show window|Mats bar")
end)

test("launcher: each entry runs the verb's own handler and reads its state", function()
    NS.db.profile.skin.pickerSeen = true
    NS.addon:OnEnable()
    NS.RecipeTree.Hide()
    local show = entry(openMenu(), "Show window")
    assertTrue(not show.isSelected(), "unticked while the window is closed")
    show.onSelect()
    assertTrue(NS.RecipeTree.IsShown(), "Show window opens the window")
    entry(openMenu(), "Show window").onSelect()
    assertTrue(not NS.RecipeTree.IsShown(), "a second click closes it")
    local was = NS.GetSetting("locked") == true
    entry(openMenu(), "Locked").onSelect()
    assertTrue((NS.GetSetting("locked") == true) == not was, "Locked flips the lock")
    entry(openMenu(), "Locked").onSelect()
    assertTrue((NS.GetSetting("locked") == true) == was, "and flips it back")
    local bar = entry(openMenu(), "Mats bar")
    assertTrue(bar.isSelected(), "Mats bar ticked while bar.enabled is on")
    bar.onSelect()
    assertTrue(NS.GetSetting("bar.enabled") == false, "Mats bar runs the `bar` verb")
    entry(openMenu(), "Mats bar").onSelect()
    assertTrue(NS.GetSetting("bar.enabled") == true, "and back on")
    entry(openMenu(), "Test mode").onSelect()
    assertTrue(NS.IsTestMode(), "Test mode turns test mode on")
    entry(openMenu(), "Test mode").onSelect()
    assertTrue(not NS.IsTestMode(), "and off")
end)

test("slash and launcher: no verb or launcher entry was the Mats tree's; /tc help lists none", function()
    -- red under: a verb or a launcher entry added for the retired Mats tree, or help still naming it
    -- (round 3 R4's builder decision: none opened it, so nothing is aliased and nothing is added)
    assertTrue(NS.MatsTree == nil, "no Mats tree to open")
    for _, e in ipairs(NS.COMMANDS) do
        local text = (e[1] .. " " .. e[2]):lower()
        assertTrue(text:find("mats tree", 1, true) == nil and text:find("matstree", 1, true) == nil,
            "verb " .. e[1] .. ": " .. e[2])
    end
    NS.db.profile.skin.pickerSeen = true
    NS.addon:OnEnable()
    for _, r in ipairs(openMenu()) do
        assertTrue(tostring(r.label):lower():find("mats tree", 1, true) == nil, "launcher entry " .. tostring(r.label))
    end
    M.__resetPrinted()
    NS.Slash:OnSlash("help")
    local out = table.concat(M.__printed(), "\n"):lower()
    assertTrue(out:find("mats tree", 1, true) == nil, "help lists no Mats tree:\n" .. out)
end)
