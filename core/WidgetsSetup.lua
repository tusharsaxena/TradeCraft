local addonName, NS = ...
-- core/WidgetsSetup.lua — NS.Widgets from LibKa0s-Widgets-1.0: the widgets the surfaces use,
-- TestStrip (the Recipe tree's `dock = "title"` strip and the mats bar's `dock = "anchor"`
-- strip), HeaderButtons with HEADER (the window's title-bar marks), DragHandle (the unlocked mats
-- bar's strip), ContextMenu and CloseMenu (a tree row's right-click menu and its close,
-- modules/TreeNav.lua) and Footer with FOOTER (the shopping window's footer and the Footer of
-- NS.TreeChrome's windows, through NS.MakeFooter) and Fold (a titled window's minimize fold, MIN-TC),
-- with honest degraded answers when the library is absent.

local W = LibStub and LibStub("LibKa0s-Widgets-1.0", true)

-- Degrade, never error: no strip and no marks. A tree window keeps a plain close control
-- (modules/TreeChrome.lua) and draws no test strip; the mats bar draws no drag strip, and its body
-- still moves it while unlocked (modules/MatsBar.lua).
NS.Widgets = W or {
    TestStrip     = function() return nil end,
    HeaderButtons = function() return nil end,
    DragHandle    = function() return nil end,
    Footer        = function() return nil end,
    ContextMenu   = function() return nil end,   -- every caller checks the answer (a right-click does nothing)
    CloseMenu     = function() end,              -- no menu ever opened
    Fold          = function() return nil end,   -- no fold: the window builds no minimize mark either
    HEADER        = { PAD = 6, GAP = 6, SIZE = 18 },
    FOOTER        = { HEIGHT = 24, PAD = 8 },
}

-- ── the fade (FF-2, LibKa0s#98) ─────────────────────────────────────────────────────────────
-- TradeCraft's own windows and HUD displays (the shopping list, the tracker, the Recipe tree and the
-- mats bar) show and hide through the library's fader (WidgetsFade): a fade-in on show, a fade-out
-- before the real Hide, a press during a fade-out reverses it. The owner is this addon's folder; its
-- config is the profile's General > Window tab (`general`, defaults/Profile.lua), read at every show
-- and hide, so a write or a profile switch needs nothing else. With no library the plain Show and Hide.

local function fader() return W and type(W.FadeShow) == "function" and W or nil end

--- Register this addon's fade config with the library (OnInitialize): the library's own windows (the
--- debug console, the copy window, the perf panel, the waypoint arrow) follow it too.
function NS.RegisterFadeConfig()
    local F = fader()
    if not F then return end
    F.RegisterFade(addonName, function()
        local p = NS.db and NS.db.profile
        return p and p.general or nil
    end)
end

--- Attach the fader to `frame` for this addon, `alpha` its resting alpha (a number or fn: a display
--- opacity setting). Answers the fader, or nil with no library.
function NS.Fader(frame, alpha)
    local F = fader()
    if not (F and type(F.Fader) == "function") then return nil end
    return F.Fader(frame, { owner = addonName, alpha = alpha })
end

--- Show `frame` with a fade (a fade-out under way reverses).
function NS.FadeShow(frame)
    local F = fader()
    if F then return F.FadeShow(frame, addonName) end
    frame:Show()
    return true
end

--- Hide `frame` after a fade-out.
function NS.FadeHide(frame)
    local F = fader()
    if F then return F.FadeHide(frame, addonName) end
    frame:Hide()
    return true
end

--- Show or hide `frame` with a fade.
function NS.FadeSetShown(frame, on)
    if on then return NS.FadeShow(frame) end
    return NS.FadeHide(frame)
end

--- Hide `frame` at once: a fade under way completes first (its real Hide, inside the caller's own
--- bracket), then the plain Hide. For a hide that must land now (the Recipe tree's quiet ones).
function NS.HideNow(frame)
    local F = fader()
    local fd = F and type(F.FaderOf) == "function" and F.FaderOf(frame)
    if fd then fd:Finish() end
    frame:Hide()
end

--- Whether `frame` is LOGICALLY shown: false from the start of a fade-out (C5).
function NS.FadeShown(frame)
    local F = fader()
    if F then return F.FadeShown(frame) == true end
    return frame:IsShown() == true
end

--- "in" or "out" while `frame` fades, else nil.
function NS.FadeIsFading(frame)
    local F = fader()
    if F and type(F.FadeIsFading) == "function" then return F.FadeIsFading(frame) end
    return nil
end

--- A window's footer along `parent`'s bottom edge (standalone-windows, The footer): the library's
--- Footer, owned by this addon's skin, with its status line (`foot.left`, `foot:SetLeft`) and the
--- optional right line (`foot.right`, `foot:SetRight`). Without the library, a bare FOOTER.HEIGHT
--- frame with the same two lines and setters, so a host reads one shape either way. `parent` is
--- always one of our own windows, registered as the Footer's pixel stop (`pixelStopAt`, LibKa0s#132,
--- CorePixel 3): the hairline's watch walks the window and ends there, never above it.
--- @param parent table
--- @return table
function NS.MakeFooter(parent)
    local foot = NS.Widgets.Footer(parent, { owner = addonName, pixelStopAt = parent })
    if foot then return foot end
    local pad = NS.Widgets.FOOTER.PAD
    foot = CreateFrame("Frame", nil, parent)
    foot:SetHeight(NS.Widgets.FOOTER.HEIGHT)
    foot:SetPoint("BOTTOMLEFT", parent, "BOTTOMLEFT", 0, 0)
    foot:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", 0, 0)
    foot.left = foot:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    foot.left:SetPoint("LEFT", foot, "LEFT", pad, 0)
    foot.right = foot:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    foot.right:SetPoint("RIGHT", foot, "RIGHT", -pad, 0)
    function foot.SetLeft(self, text) self.left:SetText(text or "") end
    function foot.SetRight(self, text) self.right:SetText(text or "") end
    return foot
end

-- NS.Pool, LibKa0s-Pool-1.0's free/active pool (the mats bar's buttons, slots and labels), or,
-- used only when LibKa0s is absent, a local copy of the library's array half (New, Acquire,
-- ReleaseAll parking backward so the order survives a release, Counts) on the same plain
-- `{ free, active }` table (libs/LibKa0s/Pool.lua).
NS.Pool = (LibStub and LibStub("LibKa0s-Pool-1.0", true)) or {
    New = function() return { free = {}, active = {} } end,
    Acquire = function(pool, factory)
        local obj = table.remove(pool.free) or factory()
        pool.active[#pool.active + 1] = obj
        obj:Show()
        return obj
    end,
    ReleaseAll = function(pool)
        for i = #pool.active, 1, -1 do
            pool.active[i]:Hide()
            pool.free[#pool.free + 1] = pool.active[i]
            pool.active[i] = nil
        end
    end,
    Counts = function(pool) return #pool.free, #pool.active end,
}
