local addonName, NS = ...
-- core/CoreSetup.lua — NS.Print from LibKa0s-Core-1.0, the SafeRegister* family, the shared window
-- chrome and the one MakeCloseButton wrapper.
--
-- LOAD-BEARING: after core/Namespace.lua (NS.PREFIX) and before everything that prints.
NS.Util = NS.Util or {}

-- The host owns the rejected-event list (events-frames-taint-§1); the [Init] summary and the
-- diagnostics report surface it.
NS.rejectedEvents = NS.rejectedEvents or {}

local lib = LibStub and LibStub("LibKa0s-Core-1.0", true)

-- THE ICON CROP SEAM (IR-R-TradeCraft; LibKa0s Core 22.3.1 CoreIcon and Widgets IconText, the owner's
-- R10 and R11 of 2026-12-21; skinning-§11, anti-pattern #140). Game icon art -- an item or profession
-- icon by fileID or an Interface\Icons\ path -- is cropped by the library's ICON_CROP (0.08) through
-- these names, never through a constant typed here or at a call site. Defined ABOVE the branch, so
-- both arms publish them (tests/test_surface_parity.lua compares the namespace). Widgets is read at
-- CALL time (it loads after Core). With no Core, or one older than v1.138.0, the fallback is the
-- documented one: feature-detect and crop 0.08 (LibKa0s docs/api/README.md, "Icon art: the rule").
--
--   NS.ICON_CROP              the crop, 0.08.
--   NS.CropIcon(tex[, z])     SetTexCoord inset z a side (ICON_CROP by default).
--   NS.SetIcon(tex, icon)     SetTexture, cropped when the icon is game icon art, else drawn whole.
--   NS.IconFloor(z)           a player's zoom floored at ICON_CROP at draw time; nothing saved moves.
--   NS.IconText(icon, size)   inline |T markup cropped exactly 8..92 of 100 (W.IconText).
local hasIconApi = lib and type(lib.ICON_CROP) == "number" and type(lib.CropIcon) == "function"
    and type(lib.SetIcon) == "function" and type(lib.IconFloor) == "function"
NS.ICON_CROP = hasIconApi and lib.ICON_CROP or 0.08

local function isIconArt(v)
    if type(v) == "number" then return true end
    return type(v) == "string" and v:lower():gsub("/", "\\"):find("^interface\\icons\\") ~= nil
end

function NS.IconFloor(z)
    if hasIconApi then return lib.IconFloor(z) end
    if type(z) ~= "number" or z ~= z then return NS.ICON_CROP end
    return math.max(z, NS.ICON_CROP)
end

function NS.CropIcon(tex, z)
    if hasIconApi then return lib.CropIcon(tex, z) end
    if type(tex) ~= "table" or type(tex.SetTexCoord) ~= "function" then return false end
    z = type(z) == "number" and z or NS.ICON_CROP
    tex:SetTexCoord(z, 1 - z, z, 1 - z)
    return true
end

function NS.SetIcon(tex, icon)
    if hasIconApi then return lib.SetIcon(tex, icon) end
    if type(tex) ~= "table" or type(tex.SetTexture) ~= "function" then return false end
    tex:SetTexture(icon)
    if isIconArt(icon) then return NS.CropIcon(tex) end
    tex:SetTexCoord(0, 1, 0, 1)
    return true
end

function NS.IconText(icon, size)
    local W = LibStub and LibStub("LibKa0s-Widgets-1.0", true)
    if W and type(W.IconText) == "function" then return W.IconText(icon, size) end
    if icon == nil then return "" end
    size = tonumber(size) or 0
    local lo = math.floor(NS.ICON_CROP * 100 + 0.5)
    return ("|T%s:%d:%d:0:0:100:100:%d:%d:%d:%d|t"):format(tostring(icon), size, size, lo, 100 - lo, lo, 100 - lo)
end

if not lib then
    -- Degrade, never error. The same names the live seam publishes, with honest small bodies:
    -- the chrome degrades to nothing (Core.SKIN's values are the contract), the printer says
    -- "not installed" once, and the SafeRegister* family is one-rung pcall bodies.
    local function probeConcat(v) return table.concat({ v }) end
    NS.IsConcatSafe = function(v) return (pcall(probeConcat, v)) end
    NS.SafeToString = function(v)
        if v == nil then return "nil" end
        if type(v) == "boolean" then return tostring(v) end
        if NS.IsConcatSafe(v) then return tostring(v) end
        return "<secret>"
    end

    NS.SKIN            = {}
    NS.ApplySkin       = function() end
    -- No class or skin rung without the library: the stored swatch, as it is (options-ui-§17's
    -- last rung).
    NS.FollowColor     = function(stored)
        local c = type(stored) == "table" and stored or {}
        return c.r or c[1] or 1, c.g or c[2] or 1, c.b or c[3] or 1, c.a or c[4] or 1, "stored"
    end
    NS.MakeCloseButton = function() return nil end

    local function reject(rejected, event)
        if type(rejected) ~= "table" then return end
        for i = 1, #rejected do if rejected[i] == event then return end end
        rejected[#rejected + 1] = event
    end
    NS.SafeRegisterEvent = function(target, event, handler, rejected)
        local ok = pcall(target.RegisterEvent, target, event, handler)
        if not ok then reject(rejected, event) end
        return ok
    end
    NS.SafeRegisterUnitEvent = function(frame, event, rejected, unit1, unit2)
        local ok = pcall(frame.RegisterUnitEvent, frame, event, unit1, unit2)
        if not ok then reject(rejected, event) end
        return ok
    end
    NS.SafeRegisterEvents = function(target, events, handler, rejected)
        local n = 0
        for _, event in ipairs(events) do
            if NS.SafeRegisterEvent(target, event, handler, rejected) then n = n + 1 end
        end
        return n
    end

    local announced = false
    NS.Print = function(...)
        if not announced then
            announced = true
            print(NS.PREFIX, NS.L["%s; running on reduced built-in fallbacks."]:format(NS.LIBKA0S_MISSING))
        end
        local parts = {}
        for i = 1, select("#", ...) do parts[i] = NS.SafeToString((select(i, ...))) end
        print(NS.PREFIX, table.concat(parts, " "))
    end
    NS.Util.print = NS.Print
    return
end

NS.IsConcatSafe = lib.IsConcatSafe
NS.SafeToString = lib.SafeToString

NS.SafeRegisterEvent     = lib.SafeRegisterEvent
NS.SafeRegisterUnitEvent = lib.SafeRegisterUnitEvent
NS.SafeRegisterEvents    = lib.SafeRegisterEvents

-- One color as it draws (options-ui-§17): a resolved class color, else the skin's, else the stored
-- swatch, the stored alpha kept. The library's one resolver; the pip colors read it.
NS.FollowColor = lib.FollowColor

-- The shared window edge (standalone-windows), published flat.
NS.SKIN      = lib.SKIN
NS.ApplySkin = lib.ApplySkin

-- WRAPPED, and that is a MUST (standalone-windows, anti-patterns #64/#65): the third argument is the
-- folder the close mark is drawn from, which a vendored library cannot infer. Every close control
-- in the addon is built through this wrapper, so
--   grep -rn 'MakeCloseButton(' --include='*.lua' | grep -v '/libs/'
-- returns this definition and NS.MakeCloseButton calls only.
NS.MakeCloseButton = function(parent, onClick)
    return lib.MakeCloseButton(parent, onClick, addonName)
end

-- The prefix as a FUNCTION, so a later change to NS.PREFIX is not frozen in at load.
local printer = lib:New({ prefix = function() return NS.PREFIX end })

-- NS.Print and NS.Util.print are ONE function object: AceAddon's AceConsole embed stamps its own
-- :Print over NS.Print, and core/TradeCraft.lua reclaims it from NS.Util.print (architecture-§2).
NS.Print = printer.Print
NS.Util.print = NS.Print
