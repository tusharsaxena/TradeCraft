-- tests/wow_mock.lua — Ka0s TradeCraft's WoW-API mock: the kit's shared base
-- (tests/_kit/mock_base.lua) plus the handful of APIs that are this addon's own.
--
-- Returns a builder, so each run gets a fresh, isolated environment.

local base = dofile("tests/_kit/mock_base.lua")
local installBindings = dofile("tests/_kit/mock_bindings.lua")
local installLayers   = dofile("tests/_kit/mock_layers.lua")
local installPaint    = dofile("tests/_kit/mock_paint.lua")

return function()
    local M = base()
    M.STANDARD_TEXT_FONT = "Fonts\\FRIZQT__.TTF"
    M.UISpecialFrames = {}
    -- The combat state a case sets (`m.inCombat = true`, or the factory's `inCombat` opt).
    M.inCombat = false
    M.InCombatLockdown = function() return M.inCombat == true end
    -- The kit's __fireEvent reaches AceEvent registrations only. LibKa0s-ForeverDB-1.0's load
    -- scheduler and LibKa0s-Stepper-1.0's idle queue hear PLAYER_ENTERING_WORLD and
    -- PLAYER_REGEN_ENABLED on raw frames of their own, so a case's fired event reaches those frames
    -- too, when they are registered for it, after the addon's handlers (PL-R-TradeCraft SCHED).
    local fireAce = M.__fireEvent
    M.__fireEvent = function(event, ...)
        local ran = fireAce(event, ...)
        local fdb = M.LibStub and M.LibStub("LibKa0s-ForeverDB-1.0", true)
        local st = M.LibStub and M.LibStub("LibKa0s-Stepper-1.0", true)
        for _, f in ipairs({ fdb and fdb.__loadFrame, st and st.__idleFrame, st and st.__combatFrame }) do
            if f and f.IsEventRegistered and f:IsEventRegistered(event) then f:__fire("OnEvent", event, ...) end
        end
        return ran
    end
    M.YES, M.NO = "Yes", "No"
    M.StaticPopupDialogs = {}
    M.__popups = {}
    M.StaticPopup_Show = function(name) M.__popups[#M.__popups + 1] = name end
    -- The TOC fields the addon reads through NS.Meta.
    M.__metadata = {
        Version = "2.1.0",
        Notes   = "Recipe mats, sources and a mats bar for WoW Forever's Professions window",
    }
    M.C_AddOns = M.C_AddOns or {}
    M.C_AddOns.GetAddOnMetadata = function(_, field) return M.__metadata[field] end
    -- The launcher's two libraries, as fakes that record what the addon hands them.
    M.__ldbObjects = {}
    M.__libs["LibDataBroker-1.1"] = {
        NewDataObject = function(_, name, tbl)
            if M.__ldbObjects[name] then return nil end
            M.__ldbObjects[name] = tbl
            return tbl
        end,
        GetDataObjectByName = function(_, name) return M.__ldbObjects[name] end,
    }
    M.__minimapButtons = {}
    M.__libs["LibDBIcon-1.0"] = {
        Register = function(_, name, object, db)
            M.__minimapButtons[name] = { object = object, db = db, shown = not (db and db.hide) }
        end,
        IsRegistered = function(_, name) return M.__minimapButtons[name] ~= nil end,
        Show = function(_, name) local b = M.__minimapButtons[name] if b then b.shown = true end end,
        Hide = function(_, name) local b = M.__minimapButtons[name] if b then b.shown = false end end,
        GetMinimapButton = function(_, name) return M.__minimapButtons[name] end,
    }
    installBindings(M)
    -- Frames answer strata and level (frame-layering-§5): the window sets both.
    installLayers(M)
    -- Distinct, recording regions: the window's title and the test strip's line are read back.
    installPaint(M)
    return M
end
