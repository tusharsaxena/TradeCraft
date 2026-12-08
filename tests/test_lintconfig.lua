-- tests/test_lintconfig.lua — no blanket suppression in .luacheckrc (lint, v2.127.0): `luacheck .`
-- at 0/0 is a statement about the code, not the config. The config is loaded as Lua in a sandbox,
-- so what this reads is what luacheck obeys: no top-level `ignore`, no warning class switched off
-- wholesale, and every `ignore` in a `files[...]` stanza naming one `.lua` file with a reason.
local T = _G.TC_TEST
local test, assertEqual, assertTrue = T.test, T.assertEqual, T.assertTrue

-- The config as luacheck builds it: `files` auto-created on first index, as its loader does.
local function loadConfig(text)
    local env = setmetatable({}, { __index = function(t, k)
        if k == "files" then
            local files = {}
            rawset(t, k, files)
            return files
        end
        return nil
    end })
    local chunk = assert(loadstring(text, "=.luacheckrc"))   -- Lua 5.1 (std = "lua51")
    setfenv(chunk, env)
    chunk()
    return env
end

local function readConfig()
    local f = assert(io.open(".luacheckrc", "rb"), "no .luacheckrc")
    local s = f:read("*a")
    f:close()
    return s
end

-- What fails: a top-level ignore, a class switched off, an ignore stanza on a directory.
local function problems(cfg)
    local out = {}
    if cfg.ignore ~= nil then out[#out + 1] = "a top-level ignore" end
    for _, class in ipairs({ "unused", "unused_args", "self", "unused_secondaries", "redefined", "allow_defined" }) do
        if cfg[class] ~= nil and cfg[class] ~= true then out[#out + 1] = "the " .. class .. " class switched" end
    end
    for key, stanza in pairs(cfg.files or {}) do
        if type(stanza) == "table" and stanza.ignore ~= nil and not tostring(key):match("%.lua$") then
            out[#out + 1] = "an ignore on " .. tostring(key) .. ", not one file"
        end
    end
    table.sort(out)
    return out
end

test("lintconfig: .luacheckrc carries no top-level ignore and no ignore wider than one file", function()
    -- red under: `ignore = { "212/self", "212/event" }` at the top level of .luacheckrc (lint,
    -- v2.127.0: a top-level ignore is a blanket whatever codes it names)
    assertEqual(table.concat(problems(loadConfig(readConfig())), "; "), "")
end)

test("lintconfig: the check is falsifiable, a planted top-level ignore or directory stanza fails", function()
    -- red under: a problems() that passes everything
    local planted = loadConfig('ignore = { "212/self" }\nfiles["modules/"] = { ignore = { "212/self" } }\n'
        .. 'files["core/X.lua"] = { ignore = { "212/self" } }\n')
    assertEqual(table.concat(problems(planted), "; "), "a top-level ignore; an ignore on modules/, not one file")
    assertTrue(#problems(loadConfig('files["core/X.lua"] = { ignore = { "212/self" } }\n')) == 0, "one file passes")
end)
