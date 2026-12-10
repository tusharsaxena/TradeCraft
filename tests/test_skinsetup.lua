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

-- The owner's first-run ruling of 2026-12-10 (PF-LK-04, taken at the LibKa0s v1.131.0 re-vendor): a new
-- profile whose picker is just closed still wears the client's default skin. This addon is Forever-only
-- (tests/client_pin.lua), so that is WoW Forever. Its get answers NS.DEFAULT_SKIN (DefaultSkin()) when
-- nothing is stored, so the library's settle leaves the store alone and the close keeps the default.
test("skin: a new profile's picker closed with no choice leaves WoW Forever worn (PF-RV-TC)", function()
    -- red under: a default that is not the client's (Ka0s Default on Forever), or a close that leaves
    -- another skin worn or the picker unmarked
    local lib = M.LibStub("LibKa0s-Skin-1.0")
    local skinDb = NS.db.profile.skin
    local savedSkin, savedSeen = skinDb.skin, skinDb.pickerSeen
    assertEqual(lib:DefaultSkin(), "forever", "the Forever client's default")
    assertEqual(NS.DEFAULT_SKIN, "forever", "the owner's default reads it")
    skinDb.skin, skinDb.pickerSeen = nil, false
    local f = NS.MaybeShowSkinPicker()
    assertTrue(f ~= nil and f.close ~= nil, "a new profile shows the picker")
    f.close:__fire("OnClick")
    local _, worn = lib:GetChoice("TradeCraft")
    local _, stored = NS.SkinChoice()
    assertEqual(worn, "forever", "the default is worn after the close")
    assertEqual(stored, "forever", "and the choice reads it")
    assertEqual(skinDb.pickerSeen, true, "the close marks the picker seen")
    skinDb.skin, skinDb.pickerSeen = savedSkin, savedSeen
    NS.HideSkinPicker()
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

test("skin setup: the orange skill band draws the game's difficulty orange under every Ka0s skin", function()
    -- red under: the band taking a skin's `sem.danger`, a red (round 5b, the owner: "make the red part
    -- of this bar more orange", as SkillUp Forever draws it), on the bar and on the recipe name
    local function rgb(r, g, b) return ("%.2f,%.2f,%.2f"):format(r or -1, g or -1, b or -1) end
    local orange = rgb(1, 0.5, 0.25)
    for _, key in ipairs({ NS.DEFAULT_SKIN, "obsidian", "azeroth", "glass", "contrast", "ember", "wow",
                           "midnight", "forever" }) do
        NS.SetByPath("skin.skin", key)
        assertEqual(rgb(NS.Skin.Color("tc.diffOrange")), orange, "orange under " .. key)
    end
    assertEqual(NS.SKIN_TOKENS["tc.diffOrange"].follow, "sem.danger", "still a follow (skinning-§1), for EllesmereUI")
    NS.SetByPath("skin.skin", NS.DEFAULT_SKIN)
end)

test("skin setup: the Gathered and Vendor source colors stand apart from the Have column's green and gold under every Ka0s skin", function()
    -- red under: Gathered drawn in the Have column's green or Vendor in its gold (round 5c, the owner:
    -- "change the color of Gathered and Vendor so it doesn't overlap the color of the Have column")
    local function far(a, b)
        local d = 0
        for i = 1, 3 do d = d + (a[i] - b[i]) ^ 2 end
        return math.sqrt(d) >= 0.25
    end
    local function col(token) return { NS.Skin.Color(token) } end
    for _, key in ipairs({ NS.DEFAULT_SKIN, "obsidian", "azeroth", "glass", "contrast", "ember", "wow",
                           "midnight", "forever" }) do
        NS.SetByPath("skin.skin", key)
        for _, src in ipairs({ "tc.badgeGathered", "tc.badgeVendor" }) do
            for _, other in ipairs({ "tc.pipFull", "tc.pipPartial", "tc.badgeCrafted", "tc.diffOrange" }) do
                assertTrue(far(col(src), col(other)), src .. " against " .. other .. " under " .. key)
            end
        end
        assertTrue(far(col("tc.badgeGathered"), col("tc.badgeVendor")), "apart from each other under " .. key)
    end
    NS.SetByPath("skin.skin", NS.DEFAULT_SKIN)
end)

test("skin setup: NS.SkinEscape wraps text in a token's color, clamped and rounded, and passes it through untinted", function()
    -- red under: no shared escape builder (three hand-rolled ones, the tree chip's truncating r * 255
    -- with no clamp; review 2026-12-07 C12)
    assertEqual(type(NS.SkinEscape), "function", "core/SkinSetup.lua publishes NS.SkinEscape")
    -- the library-absent stub's own body (TC-35): the facade without Escape, as under a pre-v1.129.0 Skin
    local real, realEscape = NS.Skin.Color, rawget(NS.Skin, "Escape")
    NS.Skin.Escape = nil
    local colors = { hot = { 1.5, -0.2, 0.784 }, half = { 0.5, 0.5, 0.5, 0.4 } }
    NS.Skin.Color = function(name) local c = colors[name] if c then return unpack(c) end end
    local ok, err = pcall(function()
        assertEqual(NS.SkinEscape("hot", "x"), "|cffff00c8x|r", "a channel past 1 is ff, below 0 is 00, 0.784 rounds to c8")
        assertEqual(NS.SkinEscape("half", 3), "|cff8080803|r", "alpha dropped; a number is written as text")
        assertEqual(NS.SkinEscape("nothing", 7), "7", "a token the skin leaves alone: the text as it is")
    end)
    NS.Skin.Color, NS.Skin.Escape = real, realEscape
    assertTrue(ok, tostring(err))
end)

test("skin setup: NS.SkinEscape answers the same bytes for every TradeCraft token, under every skin (TC-35)", function()
    -- characterization: the escape a chip, a tooltip line and the tree card bake in, per token and per
    -- skin, against the body TradeCraft built before the library carried one
    local function hex(x) return math.floor(math.max(0, math.min(1, x)) * 255 + 0.5) end
    local function expected(token, text)
        local r, g, b = NS.SkinColor(token)
        if not r then return tostring(text) end
        return ("|cff%02x%02x%02x%s|r"):format(hex(r), hex(g), hex(b), tostring(text))
    end
    local n = 0
    for _, key in ipairs({ NS.DEFAULT_SKIN, "ka0s" }) do
        NS.SetByPath("skin.skin", key)
        for token in pairs(NS.SKIN_TOKENS) do
            assertEqual(NS.SkinEscape(token, "x"), expected(token, "x"), token .. " under " .. key)
            n = n + 1
        end
        assertEqual(NS.SkinEscape("tc.noSuchToken", 7), "7", "an unknown token under " .. key)
    end
    NS.SetByPath("skin.skin", NS.DEFAULT_SKIN)
    assertTrue(n > 20, "every token was read")
end)

test("skin setup: NS.SkinEscape is the library's Skin.Escape when the facade carries it (TC-35)", function()
    -- red under: NS.SkinEscape building its own escape beside LibKa0s-Skin-1.0 minor 19's Escape
    local realEscape = rawget(NS.Skin, "Escape")
    assertEqual(type(realEscape), "function", "the v1.129.0 facade carries S.Escape")
    local calls = {}
    NS.Skin.Escape = function(token, text) calls[#calls + 1] = { token, text } return "LIB" end
    local ok, err = pcall(function()
        assertEqual(NS.SkinEscape("tc.elsewhere", "3"), "LIB", "the library's answer is the answer")
        assertEqual(#calls, 1, "one call through the facade")
        assertEqual(calls[1][1] .. "|" .. calls[1][2], "tc.elsewhere|3", "token and text passed through")
    end)
    NS.Skin.Escape = realEscape
    assertTrue(ok, tostring(err))
end)
