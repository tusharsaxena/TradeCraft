-- tests/test_icon_crop.lua — game icon art cropped 0.08 a side through the library (IR-R-TradeCraft;
-- LibKa0s v1.138.0's icon API, the owner's R10/R11 of 2026-12-21; skinning-§11, anti-pattern #140):
-- the seam core/CoreSetup.lua publishes on both arms, every surface that draws an item or profession
-- icon, the inline bank and alt marks, the mats bar's zoom floored at the crop at draw time, and a
-- source scan for a hand-written crop. Every id is invented (990000+).
local T = _G.TC_TEST
local test, assertEqual, assertTrue, assertFalse = T.test, T.assertEqual, T.assertTrue, T.assertFalse
local loadDegraded = dofile("tests/degraded_env.lua")

local function coords(tex)
    local c = { tex:GetTexCoord() }   -- UL, LL, UR, LR as the client answers
    return ("%.2f,%.2f,%.2f,%.2f"):format(c[1], c[7], c[2], c[8])
end
local CROPPED, WHOLE = "0.08,0.92,0.08,0.92", "0.00,1.00,0.00,1.00"

local function texture(m)
    local f = m.CreateFrame("Frame")
    return f:CreateTexture(nil, "ARTWORK")
end

test("icon crop: the seam publishes the library's crop, its floor, CropIcon, SetIcon and IconText", function()
    -- red under: no seam (each site typing its own 0.08), or a floor that rewrites a looser zoom
    local NS, _, m = T.enableAddon{}
    assertEqual(NS.ICON_CROP, 0.08, "the library's ICON_CROP")
    assertEqual(NS.IconFloor(0.07), 0.08, "a stored 0.07 draws at 0.08")
    assertEqual(NS.IconFloor(0), 0.08, "0 draws at 0.08")
    assertEqual(NS.IconFloor(nil), 0.08, "no value draws at 0.08")
    assertEqual(NS.IconFloor(0.1), 0.1, "0.10 stands")
    local tex = texture(m)
    NS.CropIcon(tex)
    assertEqual(coords(tex), CROPPED, "CropIcon: 0.08 a side by default")
    NS.CropIcon(tex, 0.1)
    assertEqual(coords(tex), "0.10,0.90,0.10,0.90", "CropIcon: a given zoom")
    NS.SetIcon(tex, 134400)
    assertEqual(coords(tex), CROPPED, "SetIcon: a fileID is icon art, cropped")
    NS.SetIcon(tex, "Interface\\RaidFrame\\ReadyCheck-Ready")
    assertEqual(coords(tex), WHOLE, "SetIcon: not icon art, drawn whole")
    NS.SetIcon(tex, "Interface\\Icons\\INV_Box_02")
    assertEqual(coords(tex), CROPPED, "SetIcon: an Interface\\Icons\\ path is cropped")
    local text = NS.IconText("Interface\\Icons\\INV_Box_02", 12)
    assertTrue(text:find(":0:0:100:100:8:92:8:92|t", 1, true) ~= nil, "IconText: exactly 8..92 of 100: " .. text)
end)

test("icon crop: the library-absent arm crops the same 0.08 (feature-detected fallback)", function()
    -- red under: a degraded load without the seam (an error at the first icon), or another crop
    local NS2, m2 = loadDegraded()
    assertEqual(NS2.ICON_CROP, 0.08, "the documented fallback crop")
    assertEqual(NS2.IconFloor(0.05), 0.08, "floored")
    assertEqual(NS2.IconFloor(0.12), 0.12, "a looser zoom stands")
    local tex = texture(m2)
    NS2.SetIcon(tex, 134400)
    assertEqual(coords(tex), CROPPED, "a fileID cropped")
    NS2.SetIcon(tex, "Interface\\Buttons\\WHITE8X8")
    assertEqual(coords(tex), WHOLE, "a swatch drawn whole")
    assertTrue(NS2.IconText(134400, 12):find(":0:0:100:100:8:92:8:92|t", 1, true) ~= nil, "the same markup")
end)

test("icon crop: the bank and alt marks are inline markup cropped 8..92 of 100, not 5..59 of 64", function()
    -- red under: the private HOLDINGS.TRIM (5 of 64, 0.078)
    local NS = T.enableAddon{}
    for _, kind in ipairs({ "bank", "alts" }) do
        local mark = NS.Holdings.Mark(kind)
        assertTrue(mark:find(":12:12:0:0:100:100:8:92:8:92|t", 1, true) ~= nil, kind .. ": " .. mark)
    end
    assertEqual(NS.Constants.HOLDINGS.TRIM, nil, "no private trim constant")
end)

test("icon crop: the mats bar's zoom defaults to 8% and draws floored at the crop; nothing saved moves", function()
    -- red under: the old 7% default, or a zoom of 0 that draws the whole art
    local NS = T.enableAddon{}
    assertEqual(NS.Constants.MATS_BAR.ZOOM, 8, "the default rises to 8%")
    assertEqual(NS.defaults.profile.bar.iconZoom, 8, "the profile default")
    local src = assert(io.open("settings/PageMatsBar.lua", "rb")):read("*a")
    assertTrue(src:find('M.slider("bar.iconZoom", P.bar.iconZoom, 8, 25', 1, true) ~= nil,
        "the slider starts at 8%")
end)

-- The files whose game icon art used to be drawn uncropped or by a typed crop, and the call each
-- now makes. A behavior test pins the shopping, tree and toast rows; this pins the rest by source.
local SITES = {
    { "modules/ProfessionChooser.lua", "NS.CropIcon(icon)" },
    { "modules/TreeReopen.lua", "NS.SetIcon(b.art, WIN.SIDE_ICON)" },
    { "modules/TreeReopen.lua", "NS.SetIcon(b.Icon, WIN.SIDE_ICON)" },
    { "modules/TreeCardList.lua", "NS.SetIcon(b.icon, item.used.icon or NS.TreeModel.PLACEHOLDER_ICON)" },
    { "modules/TreeRows.lua", "NS.SetIcon(row.icon, node.icon or NS.TreeModel.PLACEHOLDER_ICON)" },
    { "modules/ShoppingWindow.lua", "NS.SetIcon(r.icon," },
    { "modules/TrackerToast.lua", "NS.SetIcon(f.icon," },
    { "modules/MatsBarSlot.lua", "NS.CropIcon(b.icon, NS.IconFloor(look.zoom))" },
}

test("icon crop: every icon-art site calls the seam; no hand-written crop is left (anti-pattern #140)", function()
    -- red under: a SetTexCoord with typed numbers, a 64-grid |T crop, or a site drawn uncropped
    for _, s in ipairs(SITES) do
        local src = assert(io.open(s[1], "rb")):read("*a")
        assertTrue(src:find(s[2], 1, true) ~= nil, s[1] .. " calls " .. s[2])
    end
    -- exempt: TreeChrome's title-bar mark is an ink-box piece of a Ka0s glyph (03_SPEC 1.2)
    local exempt = { ["modules/TreeChrome.lua"] = true, ["core/CoreSetup.lua"] = true }   -- and the seam's fallback
    local files = {}
    for _, dir in ipairs({ "core", "modules", "settings" }) do
        local p = io.popen('ls "' .. dir .. '"')
        for name in p:lines() do
            if name:match("%.lua$") then files[#files + 1] = dir .. "/" .. name end
        end
        p:close()
    end
    assertTrue(#files > 50, "the scan found the addon's files")
    for _, path in ipairs(files) do
        local src = assert(io.open(path, "rb")):read("*a")
        if not exempt[path] then
            assertFalse(src:find(":SetTexCoord%(") ~= nil, path .. " crops by hand (SetTexCoord)")
        end
        assertFalse(src:find(":64:64:", 1, true) ~= nil, path .. " writes a 64-grid |T crop")
    end
end)

test("icon crop: the tracker toast's item icon is cropped", function()
    -- red under: the toast's icon drawn whole
    local Core = dofile("tests/datacore_env.lua")
    local c = Core.new(T, { mock = function(m)
        m.C_Item = m.C_Item or {}
        m.C_Item.GetItemIconByID = function() return 134584 end
    end })
    local f = c.m.CreateFrame("Frame")
    c.NS.TrackerToast.Build(f, { recipeID = Core.IDS.dagger, qty = 1 })
    assertEqual(coords(f.icon), CROPPED, "the made item's icon")
    c.fake.restore()
end)
