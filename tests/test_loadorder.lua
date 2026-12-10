-- tests/test_loadorder.lua — the load lists, the load-bearing positions and the TOC's Forever shape.
local T = _G.TC_TEST
local NS = T.NS
local test, assertEqual, assertTrue = T.test, T.assertEqual, T.assertTrue
local Loader = dofile("tests/_kit/loader.lua")

local function read(path)
    local f = assert(io.open(path, "rb"))
    local s = f:read("*a")
    f:close()
    return (s:gsub("\r\n", "\n"))
end

test("loadorder: the runner loads exactly the TOC's files and the library XML's files", function()
    assertEqual(table.concat(T.loadedAddonFiles, ","), table.concat(Loader.tocFiles("TradeCraft.toc"), ","))
    assertEqual(table.concat(T.loadedLibFiles, ","), table.concat(Loader.xmlFiles("libs/LibKa0s/LibKa0s.xml"), ","))
end)

test("loadorder: the binding's button and NS.BINDINGS load before the General page that reads them", function()
    local at = {}
    for i, path in ipairs(Loader.tocFiles("TradeCraft.toc")) do at[path] = i end
    local tree, general = at["modules/RecipeTree.lua"], at["settings/General.lua"]
    assertTrue(tree ~= nil and general ~= nil, "both in the TOC")
    -- red under: General first, its Keybindings tab handed a nil NS.BINDINGS
    assertTrue(tree < general, "modules/RecipeTree.lua before settings/General.lua")
    assertTrue(at["core/TradeCraft.lua"] < at["modules/MatsBar.lua"], "and NS.addon before the bar's handler")
end)

test("loadorder: FONT_MONO resolved from the Media seam, not the fallback (MediaSetup before Constants)", function()
    assertTrue(NS.Constants.FONT_MONO ~= NS.Constants.FALLBACK_FONT, "FONT_MONO fell back: " .. NS.Constants.FONT_MONO)
    assertTrue(NS.Constants.FONT_MONO:find("JetBrainsMono", 1, true) ~= nil, NS.Constants.FONT_MONO)
end)

test("loadorder: NS.Print is reclaimed from AceConsole and is the same object as NS.Util.print", function()
    assertTrue(NS.Print == NS.Util.print, "NS.Print and NS.Util.print diverged (architecture-§2)")
end)

test("toc: the Forever-only shape (clients-§9): one 16001 number and both gating lines, in order", function()
    local toc = read("TradeCraft.toc")
    local lines = {}
    for line in toc:gmatch("[^\n]+") do lines[#lines + 1] = line end
    assertEqual(lines[1], "## Interface: 16001")
    assertEqual(lines[2], "## AllowLoadGameType: camelot")
    assertEqual(lines[3], "## ExcludeLoadGameType: standard")
    assertEqual(lines[4], "## Title: Ka0s TradeCraft")
    assertTrue(toc:find("## SavedVariables: TradeCraftDB, TradeCraftPerfDB\n", 1, true) ~= nil, "SavedVariables")
    assertTrue(toc:find("## IconTexture: Interface\\AddOns\\TradeCraft\\media\\logos\\tradecraft.logo.128.tga\n",
        1, true) ~= nil, "IconTexture is the addon's own 128 px logo")
    assertTrue(toc:find("\n## X-Curse-Project-ID: 1864888\n", 1, true) ~= nil, "the CurseForge project's id (toc-file-§1)")
end)

test("toc: one version everywhere: the TOC, NS.version, the suite's metadata and the README's newest Version History row", function()
    -- red under: a bump that moves the TOC but leaves the fallback, the mock or the README's history behind
    local toc = read("TradeCraft.toc"):match("\n## Version: ([%d%.]+)\n")
    assertTrue(toc ~= nil, "the TOC carries ## Version")
    assertEqual(NS.version, toc, "core/Namespace.lua's fallback")
    assertEqual(NS.Meta("Version"), toc, "tests/wow_mock.lua's metadata, read through NS.Meta")
    local readme = read("README.md")
    local history = readme:find("\n## Version History\n", 1, true)
    assertTrue(history ~= nil, "the README has a Version History")
    local top = readme:match("\n| (%d+%.%d+%.%d+) |", history)
    assertEqual(top, toc, "the README's newest Version History row")
end)

test("clients-§9: no Retail branch, no client read and no retail declaration in the addon's source", function()
    -- red under: any `IsRetail(` call, a WOW_PROJECT_* read or a clients = { "retail" } row.
    local hits = {}
    for _, path in ipairs(Loader.tocFiles("TradeCraft.toc")) do
        local src = read(path):gsub("%-%-[^\n]*", "")
        for _, needle in ipairs({ "IsRetail", "WOW_PROJECT_", "ClientKey", '"retail"' }) do
            if src:find(needle, 1, true) then hits[#hits + 1] = path .. ": " .. needle end
        end
    end
    assertEqual(#hits, 0, table.concat(hits, "; "))
end)

test("loadorder: the one MakeCloseButton wrapper is the only caller of the library factory", function()
    for _, path in ipairs(Loader.tocFiles("TradeCraft.toc")) do
        local src = read(path):gsub("%-%-[^\n]*", "")
        for call in src:gmatch("[%w_%.:]*MakeCloseButton%(") do
            assertTrue(call == "NS.MakeCloseButton(" or call == "lib.MakeCloseButton(",
                path .. " calls " .. call .. " (standalone-windows: build every close control through the wrapper)")
        end
    end
end)

test("hygiene: no Drop Watcher-era dw-prefixed private field in the shipped files (TradeCraft#3)", function()
    -- red under: a `.dwHot` / `"dw.x"` left behind; private fields take LibKa0s's `_` prefix (`._hot`)
    for _, path in ipairs(Loader.tocFiles("TradeCraft.toc")) do
        if path:find("%.lua$") then
            local s = read(path)
            local at = s:find("%.dw%u") or s:find("\"dw%.%a")
            assertTrue(at == nil, path .. ": a dw-prefixed field near " .. tostring(at and s:sub(at, at + 20)))
        end
    end
end)
