-- tests/test_skinsetup.lua — the skin owner (skinning): registration, the stored choice, the verb.
local T = _G.TC_TEST
local NS, M = T.NS, T.mocks
local test, assertEqual, assertTrue = T.test, T.assertEqual, T.assertTrue

test("skin: this addon is a registered owner wearing its stored choice", function()
    local lib = M.LibStub("LibKa0s-Skin-1.0")
    assertTrue(lib:IsOwner("TradeCraft"), "RegisterOwner ran at load")
    local source, skin = lib:GetChoice("TradeCraft")
    local s2, k2 = NS.SkinChoice()
    assertEqual(source .. ":" .. skin, s2 .. ":" .. k2)
end)

test("skin: writing the skin row applies it through the owner", function()
    NS.SetByPath("skin.skin", "ka0s")
    local _, skin = M.LibStub("LibKa0s-Skin-1.0"):GetChoice("TradeCraft")
    assertEqual(skin, "ka0s")
    NS.SetByPath("skin.skin", NS.DEFAULT_SKIN)
end)

test("skin: the picker's preview is the test mode (skinning-§10)", function()
    local spec = NS.SkinPickerSpec()
    assertEqual(spec.preview.mode, "test")
    spec.preview.enter()
    assertTrue(NS.IsTestMode(), "enter turns test mode on")
    spec.preview.exit()
    assertTrue(not NS.IsTestMode(), "exit turns it off")
end)

test("skin: /tc skin opens the library's picker", function()
    local real, seen = NS.Helpers.SkinVerb, nil
    NS.Helpers.SkinVerb = function(spec) seen = spec return {}, nil end
    NS.Slash:OnSlash("skin")
    NS.Helpers.SkinVerb = real
    assertTrue(seen ~= nil and seen.owner == "TradeCraft", "the verb handed the library this owner's spec")
end)

-- skinning-§3 (owner ruling of 2026-10-30): the Scope's *Ignore settings panel* defaults to on in
-- every profile, so the settings panel keeps the client's look until the player clears it.
test("skin: Ignore settings panel defaults to on, Ignore fonts to off (skinning-§3)", function()
    assertEqual(NS.defaults.profile.skin.ignorePanel, true, "defaults: ignorePanel")
    assertEqual(NS.defaults.profile.skin.ignoreFonts, false, "defaults: ignoreFonts")
end)

test("skin setup: the round 3 tokens follow their library tokens, and the gloss tokens follow none", function()
    -- red under: a token missing from the owner table, one that keeps Ka0s Default's color under every
    -- skin, or a gloss that turns into a skin's color (it is a light and a shade, not a hue)
    -- round 4 retired tc.barNeedleGlow (the needle's glow) and tc.markGlow (the row ↗ mark's) with what
    -- they painted, and added the tree rows' hover and selection
    local follows = { ["tc.barOuter"] = "win.border", ["tc.rowHover"] = "list.hover", ["tc.rowSel"] = "list.sel",
                      ["tc.rowSelEdge"] = "tab.onLine" }
    for _, gone in ipairs({ "tc.barNeedleGlow", "tc.markGlow", "tc.paneBg" }) do
        assertEqual(NS.SKIN_TOKENS[gone], nil, gone .. " is retired")
    end
    local function rgba(r, g, b, a) return ("%.3f,%.3f,%.3f,%.3f"):format(r or -1, g or -1, b or -1, a or 1) end
    for token, lib in pairs(follows) do
        assertEqual(NS.SKIN_TOKENS[token] and NS.SKIN_TOKENS[token].follow, lib, token .. " follows " .. lib)
    end
    for _, token in ipairs({ "tc.barGlossHi", "tc.barGlossLo" }) do
        assertTrue(NS.SKIN_TOKENS[token] ~= nil, token .. " is an owner token")
        assertEqual(NS.SKIN_TOKENS[token].follow, nil, token .. " follows none")
    end
    assertEqual(rgba(unpack(NS.SKIN_TOKENS["tc.barOuter"].default)), rgba(0.290, 0.247, 0.173, 1), "the mockup's #4a3f2c")
    NS.SetByPath("skin.skin", "wow")
    for token, lib in pairs(follows) do
        assertEqual(rgba(NS.Skin.Color(token)), rgba(NS.Skin.Color(lib)), token .. " under a second skin")
    end
    assertEqual(rgba(NS.Skin.Color("tc.barGlossHi")), rgba(1, 1, 1, 0.28), "the light keeps its default")
    assertEqual(rgba(NS.Skin.Color("tc.barGlossLo")), rgba(0, 0, 0, 0.35), "the shade keeps its default")
    NS.SetByPath("skin.skin", NS.DEFAULT_SKIN)
end)
