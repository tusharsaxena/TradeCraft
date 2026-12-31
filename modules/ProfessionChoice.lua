local _, NS = ...
-- modules/ProfessionChoice.lua — NS.ProfessionChoice: who styles the Professions window's recipe rows
-- while EllesmereUI's profession restyle could run too (owner feedback round 9, R9-TC4; it replaces
-- R9-TC3's step-aside as the settled state and keeps it as the interim).
--
-- THE CHOICE is the profile's `profession.owner` (defaults/Profile.lua): "ask", "tradecraft" or
-- "ellesmere". EllesmereUI's own switch is its Profession Tabs option, EllesmereUIDB.professionTabs
-- (EllesmereUI's options: Blizz UI Enhanced > Window Skins > Profession Crafting > Profession Tabs;
-- nil or true on, false off; account-wide; read at EllesmereUI's file scope, so a change waits for a
-- reload). TradeCraft writes only that key (NS.Compat.SetEllesmereTabs), never reskinProfessions.
--
-- WHEN IT IS ASKED. Only while EllesmereUI could restyle the window (Compat.EllesmereProfessionsAvailable:
-- loaded, its card not at Blizz Default, window skins not killed, not the gamepad style; Profession
-- Tabs itself not required, so a profile that chose TradeCraft still knows EllesmereUI is there) and
-- the profile reads "ask". The recipe list's OnShow asks (RL's onListShow), so the first open of the
-- window does, never the login. Never in combat: a show refused there waits for PLAYER_REGEN_ENABLED.
-- Never while stood down. Closing the chooser with × or Escape leaves "ask" and quiets it for the rest
-- of the session (it is asked again at the next login's first open, not on every open). The skin
-- picker (core/SkinSetup.lua) waits behind it: hidden while the chooser shows, offered on its close.
--
-- WHAT A CHOICE DOES (PC.Apply: a pick, the settings row's onChange, and PC.WriteBack at every login,
-- enable and profile change, never while stood down):
--   tradecraft  Profession Tabs written off when it is on, and a reload offered (Later allowed).
--   ellesmere   Profession Tabs written back on (the key cleared) when it is off, and a reload offered.
--   ask         nothing written.
-- Nothing is written while EllesmereUI is not available. The rows follow PC.RowMode() at every list
-- repaint: "tradecraft" (TradeCraft's rows) while EllesmereUI's restyle is not drawing this session
-- (Compat.EllesmereProfessions, read once at login); while it draws, "bare" for a profile that chose
-- EllesmereUI (TradeCraft paints no pip, profit, name color or hint and leaves the client's count) and
-- "aside" otherwise (R9-TC3's step-aside: no row profit, the pip at the row's right), which covers an
-- unanswered profile and a TradeCraft profile whose reload was put off.

NS.ProfessionChoice = NS.ProfessionChoice or {}
local PC = NS.ProfessionChoice
local L, Compat = NS.L, NS.Compat

PC.OWNER_PATH = "profession.owner"
PC.POPUP = "TRADECRAFT_PROFESSION_RELOAD"

local dismissed = false   -- the chooser was closed unanswered this session (or this profile)
local pending = false     -- a show refused in combat waits for PLAYER_REGEN_ENABLED

local function running() return not NS.IsStoodDown() end

StaticPopupDialogs[PC.POPUP] = {
    text         = L["EllesmereUI's Profession Tabs option is now %s, as this profile chose. Reload the interface to apply it."],
    button1      = L["Reload"],
    button2      = L["Later"],
    timeout      = 0,
    whileDead    = true,
    hideOnEscape = true,
    OnAccept     = function() Compat.ReloadUI() end,
}

--- The profile's choice: "ask", "tradecraft" or "ellesmere".
--- @return string
function PC.Owner()
    local v = NS.db and NS.GetSetting(PC.OWNER_PATH)
    if v == "tradecraft" or v == "ellesmere" then return v end
    return "ask"
end

--- How the recipe rows paint now (see the header): "tradecraft", "aside" or "bare".
--- @return string
function PC.RowMode()
    if not Compat.EllesmereProfessions() then return "tradecraft" end
    return PC.Owner() == "ellesmere" and "bare" or "aside"
end

--- Write the choice `owner` through to EllesmereUI's Profession Tabs option and repaint the rows; a
--- reload is offered when the option changed. `owner` defaults to the profile's. True when it wrote.
--- @param owner string|nil
--- @return boolean
function PC.Apply(owner)
    owner = owner or PC.Owner()
    local wrote = false
    if Compat.EllesmereProfessionsAvailable() and owner ~= "ask" then
        local on = owner == "ellesmere"
        wrote = Compat.SetEllesmereTabs(on)
        if wrote then
            NS.DebugAtEnable("List", "EllesmereUI Profession Tabs %s for profession.owner %s", on and "on" or "off", owner)
            StaticPopup_Show(PC.POPUP, on and L["on"] or L["off"])
        end
    end
    if NS.RecipeList and NS.RecipeList.Repaint then NS.RecipeList:Repaint() end
    return wrote
end

--- Write the profile's choice back where nobody picked it just now: the login, the enable and a
--- profile change. Nothing while stood down: a disabled TradeCraft leaves EllesmereUI's option alone
--- (slash-commands-§7, TC-28), and the enable applies the choice.
function PC.WriteBack()
    if running() then PC.Apply() end
end

--- The login (OnEnable): read whether EllesmereUI's restyle runs this session, then write the
--- profile's choice back (the owner's ruling: per profile, re-applied).
function PC.Login()
    Compat.CaptureEllesmere()
    PC.WriteBack()
end

--- A profile switch, copy or reset: the chooser down unanswered, the new profile's choice written back,
--- and a new profile not yet answered is asked again at the window's next open.
function PC.ProfileChanged()
    dismissed, pending = false, false
    if NS.ProfessionChooser then NS.ProfessionChooser.Hide(true) end
    PC.WriteBack()
end

--- The player's pick in the chooser: stored through the settings seam (whose onChange applies it).
--- @param owner string "tradecraft" or "ellesmere"
function PC.Choose(owner)
    if owner ~= "tradecraft" and owner ~= "ellesmere" then return end
    if PC.Owner() == owner then
        PC.Apply(owner)
    else
        NS.SetByPath(PC.OWNER_PATH, owner)
    end
end

--- The chooser was closed unanswered: quiet for the rest of the session.
function PC.Dismiss() dismissed = true end

--- Whether the chooser is due now: standing up, EllesmereUI available, the profile unanswered and the
--- chooser not closed unanswered this session.
--- @return boolean
function PC.Due()
    return running() and NS.db ~= nil and PC.Owner() == "ask" and not dismissed
        and Compat.EllesmereProfessionsAvailable()
end

--- Show the chooser when due (the recipe list's show); in combat it waits for the fight's end.
--- Answers the window, or nil.
function PC.MaybeAsk()
    if not PC.Due() or not NS.ProfessionChooser then return nil end
    if Compat.InCombatLockdown() then
        if not pending then NS.Debug("List", "profession window question waits for combat to end") end
        pending = true
        return nil
    end
    pending = false
    return NS.ProfessionChooser.Show()
end

--- Whether the chooser holds the skin picker back (it is up).
--- @return boolean
function PC.Holding()
    return NS.ProfessionChooser ~= nil and NS.ProfessionChooser.IsShown()
end

--- Whether a show waits for the fight's end (`/tc probe`, the suites).
--- @return boolean
function PC.Pending() return pending end

NS.FEATURE_EVENTS = NS.FEATURE_EVENTS or {}
NS.FEATURE_EVENTS[#NS.FEATURE_EVENTS + 1] = { "PLAYER_REGEN_ENABLED", "OnChoiceRegen" }

--- The fight ended: a refused show is offered again.
function NS.addon:OnChoiceRegen()
    if pending then PC.MaybeAsk() end
end

NS.STAND_DOWN = NS.STAND_DOWN or {}
NS.STAND_DOWN[#NS.STAND_DOWN + 1] = function()
    pending = false
    if NS.ProfessionChooser then NS.ProfessionChooser.Hide(true) end
end
