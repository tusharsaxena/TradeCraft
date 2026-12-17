local _, NS = ...
-- core/Compat.lua — NS.Compat, every client call Ka0s TradeCraft makes outside the library's majors
-- (compat). The ForeverDB reads are LibKa0s-ForeverDB-1.0's (core/ForeverDBSetup.lua); what is
-- left is here: the secret guard, the combat lockdown, an item's icon (the mats bar's sample), the
-- probe's presence check, the data core's reads (the plan's M2): the bag count, an item's class,
-- and the trade-skill API (the open profession, its recipes and a recipe's schematic), and the
-- Professions window's recipe list and its row initializer (the plan's M3), and its SchematicForm,
-- the hooks the reagent badges hang on, Auctionator's frame under the reagents and the map reads of
-- the badges' detail line (the plan's M4), the mats bar's bag scan and links (M6), and the extras'
-- world positions (M7), and the recipe card's reads (v0.2.0's M5): the skill thresholds, the
-- player's skill, an item's Use text and sell price, and Auctionator's auction price, and the card's
-- paint reads (round 3 R1): a vertical gradient, a triangle cut from a texture, a spell's icon, and
-- (R8-TC3) TomTom's waypoint, when TomTom is loaded.
--
-- THE COMPAT FAMILY (compat): this file, the root, and core/CompatMerchant.lua (the merchant window
-- and its slots, the player's money and the one buy), which loads directly after it.
--
-- THE RULES: globals read bare at call time, a value that may be secret meets nothing but IsSecret
-- first, a missing API answers its documented absent value and never raises.
--
-- WoW Forever only (clients-§9): nothing here branches on the client.

NS.Compat = NS.Compat or {}
local Compat = NS.Compat

local CompatLib = LibStub and LibStub("LibKa0s-Compat-1.0", true)

--- True when `v` is a 12.0 secret value. Exactly one boolean. The library's answer, or the same
--- one-rung body: for a GUARD "the library is absent" is not "the client has no secrets".
Compat.IsSecret = CompatLib and CompatLib.IsSecret or function(v)
    return issecretvalue ~= nil and issecretvalue(v) and true or false
end

--- Whether the named addon is loaded (C_AddOns.IsAddOnLoaded): a plain boolean, false without the
--- API or on a secret answer. Reads only; loads nothing.
--- @param name string
--- @return boolean
function Compat.AddOnLoaded(name)
    local fn = C_AddOns and C_AddOns.IsAddOnLoaded
    if type(fn) ~= "function" or type(name) ~= "string" then return false end
    local ok, loaded = pcall(fn, name)
    if not ok or Compat.IsSecret(loaded) then return false end
    return loaded == true or loaded == 1
end

-- Whether one of EllesmereUI's own gate functions holds its restyle back: pcall'd, called as
-- EllesmereUI.PadGamepadUI() is (no self); an error or a secret answer counts as held back.
local function euiHeld(E, key)
    local fn = E[key]
    if type(fn) ~= "function" then return false end
    local ok, v = pcall(fn)
    return not ok or Compat.IsSecret(v) or v == true
end

--- Whether EllesmereUI could restyle the profession window (R9-TC4): its EllesmereUIBlizzardSkin addon
--- loaded and every gate its Frames/EUI_BlizzardSkin_ProfessionTabs.lua reads at file scope (:1-35)
--- open but its Profession Tabs option: not EUI_CLIENT_BLOCKED, EllesmereUIDB.reskinProfessions not
--- false (the card at Blizz Default), not PadGamepadUI(), not BlizzWindowSkinsKilled(). A profile
--- that chose TradeCraft turned Profession Tabs off and still reads this true. Live reads, no writes;
--- false on anything missing or erroring.
--- @return boolean
function Compat.EllesmereProfessionsAvailable()
    local E = EllesmereUI
    if type(E) ~= "table" or EUI_CLIENT_BLOCKED == true then return false end
    if not Compat.AddOnLoaded("EllesmereUIBlizzardSkin") then return false end
    local db = EllesmereUIDB
    if type(db) ~= "table" or db.reskinProfessions == false then return false end
    return not (euiHeld(E, "PadGamepadUI") or euiHeld(E, "BlizzWindowSkinsKilled"))
end

--- EllesmereUI's Profession Tabs option as stored now (EllesmereUIDB.professionTabs: nil or true on,
--- false off; account-wide, read by EllesmereUI at file scope, so a change waits for a reload).
--- @return boolean
function Compat.EllesmereTabs()
    local db = EllesmereUIDB
    return not (type(db) == "table" and db.professionTabs == false)
end

--- Write EllesmereUI's Profession Tabs option (R9-TC4, the owner's ruling): off stores false, on
--- clears the key (EllesmereUI's default, on). The one write TradeCraft makes to another addon's
--- SavedVariables, made only from the profile's choice; never reskinProfessions. True when it changed.
--- @param on boolean
--- @return boolean
function Compat.SetEllesmereTabs(on)
    local db = EllesmereUIDB
    if type(db) ~= "table" or Compat.EllesmereTabs() == (on == true) then return false end
    if on then db.professionTabs = nil else db.professionTabs = false end
    return true
end

local euiSession   -- whether EllesmereUI's restyle runs this session, read once (Compat.CaptureEllesmere)

--- Read, once a session, whether EllesmereUI's restyle runs: available, and Profession Tabs on as the
--- session began. Called at login (OnEnable) before the profile's choice is written back, so a write
--- this session (which waits for a reload) does not change it. Answers the reading.
--- @return boolean
function Compat.CaptureEllesmere()
    euiSession = Compat.EllesmereProfessionsAvailable() and Compat.EllesmereTabs()
    return euiSession
end

--- Whether EllesmereUI's profession restyle is drawing this session (R9-TC3, R9-TC4): the login
--- reading (read now if login has not run).
--- @return boolean
function Compat.EllesmereProfessions()
    if euiSession == nil then return Compat.CaptureEllesmere() end
    return euiSession
end

--- Reload the interface (ReloadUI), for the Profession Tabs change; false without the API.
--- @return boolean
function Compat.ReloadUI()
    if type(ReloadUI) ~= "function" then return false end
    ReloadUI()
    return true
end

--- InCombatLockdown() as a plain boolean (false without the API).
--- @return boolean
function Compat.InCombatLockdown()
    return InCombatLockdown ~= nil and InCombatLockdown() == true
end

--- An item's icon texture (C_Item.GetItemIconByID, which needs no item cache), or nil.
--- @param itemID number
--- @return number|string|nil
function Compat.ItemIcon(itemID)
    if type(itemID) ~= "number" or not (C_Item and C_Item.GetItemIconByID) then return nil end
    local icon = C_Item.GetItemIconByID(itemID)
    if Compat.IsSecret(icon) then return nil end
    return icon
end

--- What a dotted global path holds on this client, by type: "function", "table", "number" and so
--- on, or "missing" when any step is absent. `/tc probe` reads it; nothing is called.
--- @param path string e.g. "C_TradeSkillUI.OpenRecipe"
--- @return string
function Compat.PathType(path)
    local node = _G
    for part in tostring(path):gmatch("[^%.]+") do
        if type(node) ~= "table" then return "missing" end
        node = node[part]
        if node == nil then return "missing" end
    end
    return type(node)
end

-- ── the data core's reads (the plan's M2) ────────────────────────────────────────────────────

--- A number read off the client, or nil when it is secret or not a number.
local function plainNumber(v)
    if Compat.IsSecret(v) or type(v) ~= "number" then return nil end
    return v
end
Compat.PlainNumber = plainNumber

--- A boolean read off the client: true only for a plain `true` (a secret is false, never compared).
local function plainBool(v)
    if Compat.IsSecret(v) then return false end
    return v == true
end
Compat.PlainBool = plainBool

--- A font string's drawn width as a plain number: GetUnboundedStringWidth where the client has it
--- (GetStringWidth with `bounded`, the width cut to the string's box), nil when it has no measure or
--- answers a secret. A string drawn inside a tooltip measures secret while execution is tainted, and
--- a secret width met by a comparison is an error (TradeCraft's recipe-tip skill bar, 2026-12-11).
--- @param fs table|nil
--- @param bounded boolean|nil
--- @return number|nil
function Compat.TextWidth(fs, bounded)
    if not fs then return nil end
    local fn = (not bounded and fs.GetUnboundedStringWidth) or fs.GetStringWidth
    if type(fn) ~= "function" then return nil end
    local ok, w = pcall(fn, fs)
    if not ok then return nil end
    return plainNumber(w)
end

--- A font string's height as a plain number, nil when the client has none or answers a secret.
--- @param fs table|nil
--- @return number|nil
function Compat.TextHeight(fs)
    local fn = fs and fs.GetStringHeight
    if type(fn) ~= "function" then return nil end
    local ok, h = pcall(fn, fs)
    if not ok then return nil end
    return plainNumber(h)
end

--- How many of `itemID` the bags hold (C_Item.GetItemCount(item, false): the bank is not counted).
--- 0 for a nil id, a missing API, a secret or a non-number answer.
--- @param itemID number
--- @return integer
function Compat.ItemCount(itemID)
    if type(itemID) ~= "number" or not (C_Item and C_Item.GetItemCount) then return 0 end
    return plainNumber(C_Item.GetItemCount(itemID, false)) or 0
end

--- An item's class and subclass (C_Item.GetItemInfoInstant, which needs no item cache), or nil.
--- @param itemID number
--- @return number|nil classID, number|nil subclassID
function Compat.ItemClass(itemID)
    if type(itemID) ~= "number" or not (C_Item and C_Item.GetItemInfoInstant) then return nil end
    local _, _, _, _, _, classID, subclassID = C_Item.GetItemInfoInstant(itemID)
    return plainNumber(classID), plainNumber(subclassID)
end

local function tradeSkillCall(name, ...)
    local api = C_TradeSkillUI
    local fn = api and api[name]
    if type(fn) ~= "function" then return nil end
    return fn(...)
end

--- Whether the open profession's recipe list is ready to read (C_TradeSkillUI.IsTradeSkillReady).
--- @return boolean
function Compat.TradeSkillReady()
    return plainBool(tradeSkillCall("IsTradeSkillReady"))
end

--- Whether the open profession is someone else's: a linked or a guild view. Its recipes are not
--- this character's, so nothing is recorded from it.
--- @return boolean
function Compat.TradeSkillForeign()
    return plainBool(tradeSkillCall("IsTradeSkillLinked")) or plainBool(tradeSkillCall("IsTradeSkillGuild"))
end

--- The open profession's parent skill line (the key the known-recipe cache uses): the child
--- profession's parentProfessionID, else the base profession's professionID; nil when unreadable.
--- @return number|nil
function Compat.OpenProfessionParent()
    local child = tradeSkillCall("GetChildProfessionInfo")
    local parent = type(child) == "table" and plainNumber(child.parentProfessionID)
    if parent and parent > 0 then return parent end
    local base = tradeSkillCall("GetBaseProfessionInfo")
    local id = type(base) == "table" and plainNumber(base.professionID)
    if id and id > 0 then return id end
    return nil
end

--- The open profession's recipe ids, learned or not (C_TradeSkillUI.GetAllRecipeIDs); {} if none.
--- @return table
function Compat.AllRecipeIDs()
    local ids = tradeSkillCall("GetAllRecipeIDs")
    return type(ids) == "table" and ids or {}
end

--- Whether the open profession lists `recipeID` as learned (C_TradeSkillUI.GetRecipeInfo).
--- @param recipeID number
--- @return boolean
function Compat.RecipeLearned(recipeID)
    local info = tradeSkillCall("GetRecipeInfo", recipeID)
    return type(info) == "table" and plainBool(info.learned)
end

--- A recipe's live schematic (C_TradeSkillUI.GetRecipeSchematic(recipeID, false)), or nil.
--- @param recipeID number
--- @return table|nil
function Compat.RecipeSchematic(recipeID)
    if type(recipeID) ~= "number" then return nil end
    local s = tradeSkillCall("GetRecipeSchematic", recipeID, false)
    return type(s) == "table" and s or nil
end

-- ── the Professions window (the plan's M3) ───────────────────────────────────────────────────

--- ProfessionsFrame.CraftingPage.RecipeList, read field by field, or nil while Blizzard_Professions
--- has not loaded (or the client lays the window out otherwise). Read only.
--- @return table|nil
function Compat.RecipeListFrame()
    local pf = ProfessionsFrame
    local page = type(pf) == "table" and pf.CraftingPage
    local list = type(page) == "table" and page.RecipeList
    return type(list) == "table" and list or nil
end

--- Register `fn(frame, elementData)` for every row `scrollBox` lays out
--- (ScrollUtil.AddInitializedFrameCallback, registered under `owner`; the caller keeps it and gates
--- it itself). `fn` may be called (owner, frame, elementData) or (frame, elementData). False without
--- the API.
--- @return boolean
function Compat.AddRowInitializer(scrollBox, fn, owner)
    local SU = ScrollUtil
    if type(scrollBox) ~= "table" or type(SU) ~= "table" or type(SU.AddInitializedFrameCallback) ~= "function" then
        return false
    end
    SU.AddInitializedFrameCallback(scrollBox, fn, owner, false)
    return true
end

--- Undo AddRowInitializer: remove `owner`'s row initializer from `scrollBox`
--- (scrollBox:UnregisterCallback(ScrollBoxListMixin.Event.OnInitializedFrame, owner), pcall-guarded;
--- ScrollUtil.AddInitializedFrameCallback registers on the box's own CallbackRegistry under that
--- event). False without the event or the registry, or when the registry refuses: the caller then
--- treats the initializer as still registered.
--- @return boolean
function Compat.RemoveRowInitializer(scrollBox, owner)
    local mixin = ScrollBoxListMixin
    local events = type(mixin) == "table" and mixin.Event
    local event = type(events) == "table" and events.OnInitializedFrame
    if event == nil or type(scrollBox) ~= "table" or type(scrollBox.UnregisterCallback) ~= "function" then
        return false
    end
    return (pcall(scrollBox.UnregisterCallback, scrollBox, event, owner))
end

--- Run `fn` once `addon` has loaded, at once if it already has
--- (EventUtil.ContinueOnAddOnLoaded). False without the API, and `fn` is not run.
--- @return boolean
function Compat.ContinueOnAddOnLoaded(addon, fn)
    local EU = EventUtil
    if type(EU) ~= "table" or type(EU.ContinueOnAddOnLoaded) ~= "function" then return false end
    EU.ContinueOnAddOnLoaded(addon, fn)
    return true
end

--- Add `fn(owner, rootDescription)` to every menu the game builds with the tag `tag`
--- (Menu.ModifyMenu, Blizzard_Menu/Menu.lua:2767; its callbacks run after the game's own entries).
--- Additive: each call adds one more callback, so call it once. False without the API.
--- @return boolean
function Compat.ModifyMenu(tag, fn)
    local M = Menu
    if type(M) ~= "table" or type(M.ModifyMenu) ~= "function" then return false end
    return (pcall(M.ModifyMenu, tag, fn))
end

--- Enum.CraftingReagentType.Basic, the slot type a recipe's required reagents carry (1 when the
--- enum is absent, its value on every client that has the type).
--- @return number
function Compat.BasicReagentType()
    local e = Enum and Enum.CraftingReagentType
    return e and plainNumber(e.Basic) or 1
end

-- ── the SchematicForm (the plan's M4) ────────────────────────────────────────────────────────

--- `frame[key]`, read under pcall (client-quirks §4: a read that raises is treated as forbidden),
--- or nil.
--- @return any
function Compat.Field(frame, key)
    if type(frame) ~= "table" then return nil end
    local ok, v = pcall(function() return frame[key] end)
    return ok and v or nil
end

--- `frame:method()`, pcall-guarded (the method read through Field): its first answer, or nil.
--- @return any
function Compat.Call(frame, method)
    local fn = Compat.Field(frame, method)
    if type(fn) ~= "function" then return nil end
    local ok, v = pcall(fn, frame)
    return ok and v or nil
end

--- Whether a frame answers IsShown with true, pcall-guarded.
--- @return boolean
function Compat.Shown(frame) return Compat.Call(frame, "IsShown") == true end

--- Whether a frame is forbidden: IsForbidden answering true, or the probe itself raising.
--- @return boolean
function Compat.Forbidden(frame)
    local fn = Compat.Field(frame, "IsForbidden")
    if type(fn) ~= "function" then return false end
    local ok, v = pcall(fn, frame)
    return not ok or v == true
end

--- ProfessionsFrame.CraftingPage.SchematicForm, read field by field, or nil while
--- Blizzard_Professions has not loaded or while the form is forbidden. Read only.
--- @return table|nil
function Compat.SchematicForm()
    local page = Compat.Field(ProfessionsFrame, "CraftingPage")
    local form = Compat.Field(page, "SchematicForm")
    if type(form) ~= "table" or Compat.Forbidden(form) then return nil end
    return form
end

--- Run `fn` after every call of `obj[method]` (hooksecurefunc: a secure post-hook, so the method
--- stays Blizzard's and nothing is tainted). False without the API or the method.
--- @return boolean
function Compat.PostHook(obj, method, fn)
    if type(hooksecurefunc) ~= "function" or type(obj) ~= "table" or type(obj[method]) ~= "function" then
        return false
    end
    hooksecurefunc(obj, method, fn)
    return true
end

--- Register `fn` for the SchematicForm's AllocationsModified callback under `owner`
--- (ProfessionsRecipeSchematicFormMixin.Event.AllocationsModified through the form's own
--- RegisterCallback, its CallbackRegistry). `fn` may be called (owner, ...) or (...). False without
--- the event or the registry, or when the registry refuses.
--- @return boolean
function Compat.OnAllocationsModified(form, fn, owner)
    local mixin = ProfessionsRecipeSchematicFormMixin
    local events = type(mixin) == "table" and mixin.Event
    local event = type(events) == "table" and events.AllocationsModified
    if event == nil or type(form) ~= "table" or type(form.RegisterCallback) ~= "function" then return false end
    return (pcall(form.RegisterCallback, form, event, fn, owner))
end

--- Undo OnAllocationsModified: remove `owner`'s AllocationsModified callback from the form
--- (form:UnregisterCallback(ProfessionsRecipeSchematicFormMixin.Event.AllocationsModified, owner),
--- pcall-guarded). False without the event or the registry, or when the registry refuses: the caller
--- then treats the callback as still registered.
--- @return boolean
function Compat.OffAllocationsModified(form, owner)
    local mixin = ProfessionsRecipeSchematicFormMixin
    local events = type(mixin) == "table" and mixin.Event
    local event = type(events) == "table" and events.AllocationsModified
    if event == nil or type(form) ~= "table" or type(form.UnregisterCallback) ~= "function" then return false end
    return (pcall(form.UnregisterCallback, form, event, owner))
end

--- Auctionator's To Craft / Profit frame (AuctionatorCraftingInfoProfessionsFrame, drawn under the
--- SchematicForm's Reagents block), or nil when Auctionator has not built it.
--- @return table|nil
function Compat.AuctionatorCraftFrame()
    local f = AuctionatorCraftingInfoProfessionsFrame
    return type(f) == "table" and f or nil
end

-- ── items, links and the Professions window's edges (the plan's M5) ────────────────────────

--- An item's name if the client has it cached (C_Item.GetItemNameByID, which never waits), else
--- nil: an uncached item, a secret, a missing API.
--- @param itemID number
--- @return string|nil
function Compat.ItemName(itemID)
    if type(itemID) ~= "number" or not (C_Item and C_Item.GetItemNameByID) then return nil end
    local name = C_Item.GetItemNameByID(itemID)
    if Compat.IsSecret(name) or type(name) ~= "string" or name == "" then return nil end
    return name
end

-- A quality read as a number, nil for a secret or anything else.
local function quality(q)
    if Compat.IsSecret(q) or type(q) ~= "number" then return nil end
    return q
end

--- An item's quality (0 poor .. 5 legendary): C_Item.GetItemQualityByID, else C_Item.GetItemInfo's
--- third answer (both unverified on WoW Forever; /tc probe lists them), or nil while the item is not
--- cached, for a secret or without either API. The mats bar's flyout sort and slot border read it.
--- @param itemID number
--- @return number|nil
function Compat.ItemQuality(itemID)
    if type(itemID) ~= "number" or not C_Item then return nil end
    local q = C_Item.GetItemQualityByID and quality(C_Item.GetItemQualityByID(itemID)) or nil
    if q == nil and C_Item.GetItemInfo then q = quality((select(3, C_Item.GetItemInfo(itemID)))) end
    return q
end

--- The game's own color for item quality `q` (C_Item.GetItemQualityColor, else the client's
--- ITEM_QUALITY_COLORS table) as r, g, b, or nil.
--- @param q number
--- @return number|nil, number|nil, number|nil
function Compat.QualityColor(q)
    if type(q) ~= "number" then return nil end
    if C_Item and C_Item.GetItemQualityColor then
        local r, g, b = C_Item.GetItemQualityColor(q)
        if type(r) == "number" and not Compat.IsSecret(r) then return r, g, b end
    end
    local c = type(ITEM_QUALITY_COLORS) == "table" and ITEM_QUALITY_COLORS[q]
    if type(c) == "table" and type(c.r) == "number" then return c.r, c.g, c.b end
    return nil
end

--- Ask the client to load an item's data (C_Item.RequestLoadItemDataByID); ITEM_DATA_LOAD_RESULT
--- answers. A no-op without the API.
--- @param itemID number
function Compat.RequestItem(itemID)
    if type(itemID) == "number" and C_Item and C_Item.RequestLoadItemDataByID then
        C_Item.RequestLoadItemDataByID(itemID)
    end
end

--- The item id an item link names ("|Hitem:<id>:"), or nil (a secret, not a string, no item).
--- @param link any
--- @return number|nil
function Compat.ItemFromLink(link)
    if Compat.IsSecret(link) or type(link) ~= "string" then return nil end
    return tonumber(link:match("|Hitem:(%d+)") or link:match("^item:(%d+)"))
end

--- Which modifier keys are down: alt, shift, ctrl (plain booleans; false without the API).
--- @return boolean, boolean, boolean
function Compat.Modifiers()
    local function down(fn) return type(fn) == "function" and plainBool(fn()) end
    return down(IsAltKeyDown), down(IsShiftKeyDown), down(IsControlKeyDown)
end

--- Run `fn` after every call of the global function `name` (hooksecurefunc's global form: a secure
--- post-hook, the function stays Blizzard's). False without the API or the function.
--- @return boolean
function Compat.PostHookGlobal(name, fn)
    if type(hooksecurefunc) ~= "function" or type(name) ~= "string" then return false end
    -- the client's hooksecurefunc raises on a missing global; the guard turns that into false
    return (pcall(hooksecurefunc, name, fn))
end

--- Register `fn` on Blizzard's EventRegistry for `event` under `owner` (its CallbackRegistry; the
--- callback is called (owner, ...)). False without the registry or when it refuses.
--- @return boolean
function Compat.RegisterCallback(event, fn, owner)
    local R = EventRegistry
    if type(R) ~= "table" or type(R.RegisterCallback) ~= "function" then return false end
    return (pcall(R.RegisterCallback, R, event, fn, owner))
end

--- Unregister `owner`'s callback for `event` on EventRegistry (a no-op without the registry).
function Compat.UnregisterCallback(event, owner)
    local R = EventRegistry
    if type(R) == "table" and type(R.UnregisterCallback) == "function" then
        pcall(R.UnregisterCallback, R, event, owner)
    end
end

--- ProfessionsFrame, or nil while Blizzard_Professions has not loaded or while it is forbidden.
--- @return table|nil
function Compat.ProfessionsFrame()
    local pf = ProfessionsFrame
    if type(pf) ~= "table" or Compat.Forbidden(pf) then return nil end
    return pf
end

--- The current frame's time (GetTime(), the same for every call within one frame), or nil when it
--- cannot be read (no GetTime, a raise, a secret). The Recipe tree's Escape rule compares two hides
--- by it, and only when both were read.
--- @return number|nil
function Compat.FrameTime()
    local fn = GetTime
    if type(fn) ~= "function" then return nil end
    local ok, t = pcall(fn)
    if not ok then return nil end
    return plainNumber(t)
end

--- Whether the frame that holds the mouse focus (the topmost of GetMouseFoci(), both clients) is
--- `frame` or one of its children: true or false, or nil when the focus cannot be read (no
--- GetMouseFoci, a raise, a non-table answer, a forbidden frame on the walk), and the caller falls
--- back on its own read. The recipe row's hover poll (TC-37 review): a rect test alone answers true
--- under a menu or a window laid over the row.
--- @return boolean|nil
function Compat.MouseFocusWithin(frame)
    local fn = GetMouseFoci
    if type(fn) ~= "function" or frame == nil then return nil end
    local ok, foci = pcall(fn)
    if not ok or type(foci) ~= "table" then return nil end
    local f = foci[1]
    if f == nil then return false end
    local walked, within = pcall(function()
        for _ = 1, 16 do
            if f == nil then return false end
            if rawequal(f, frame) then return true end
            f = type(f.GetParent) == "function" and f:GetParent() or nil
        end
        return false
    end)
    if not walked then return nil end
    return within
end

local STRATA_NAMES = { BACKGROUND = true, LOW = true, MEDIUM = true, HIGH = true, DIALOG = true,
    FULLSCREEN = true, FULLSCREEN_DIALOG = true, TOOLTIP = true }

--- A frame's strata (GetFrameStrata, pcall-guarded and secret-guarded), or "MEDIUM" when it cannot
--- be read or is not one of the client's eight names. The docked Recipe tree takes ProfessionsFrame's.
--- @param frame table|nil
--- @return string
function Compat.FrameStrata(frame)
    local s = Compat.Call(frame, "GetFrameStrata")
    if Compat.IsSecret(s) or type(s) ~= "string" or not STRATA_NAMES[s] then return "MEDIUM" end
    return s
end

local EDGE_SLACK = 8  -- a side tab may start this far inside the window's right edge and still count

--- How far past `pf`'s right edge other addons' side tabs reach (ForeverCore, WhatsTraining): the
--- widest shown child of `pf` that ends past that edge and starts within EDGE_SLACK px of it (or
--- past it), in px; 0 for none. `skip` names our own frames. Every read is pcall-guarded and
--- secret-guarded.
--- @param pf table
--- @param skip table|nil a set of frames to leave out
--- @return number
function Compat.RightEdgeTabs(pf, skip)
    local right = plainNumber(Compat.Call(pf, "GetRight"))
    local getChildren = Compat.Field(pf, "GetChildren")
    if not right or type(getChildren) ~= "function" then return 0 end
    local ok, kids = pcall(function() return { getChildren(pf) } end)
    if not ok then return 0 end
    local reach = 0
    for _, kid in ipairs(kids) do
        if not (skip and skip[kid]) and not Compat.Forbidden(kid) and Compat.Shown(kid) then
            local l, r = plainNumber(Compat.Call(kid, "GetLeft")), plainNumber(Compat.Call(kid, "GetRight"))
            if l and r and l >= right - EDGE_SLACK and r > right then reach = math.max(reach, r - right) end
        end
    end
    return reach
end

-- How far past a window's right edge a side tab may START and still be one of its column's (the
-- tab column ForeverCore, SkillUp and the like hang off the Professions window's right edge).
local COLUMN_REACH = 72

-- The shown children of `parent` (pcall-guarded), none for a frame that cannot list them.
local function shownKids(parent)
    local getChildren = Compat.Field(parent, "GetChildren")
    if type(getChildren) ~= "function" then return {} end
    local ok, kids = pcall(function() return { getChildren(parent) } end)
    return ok and kids or {}
end

-- `kid`'s box as a column entry relative to the edge (`right`, `top`, `bottom`), or nil when it is
-- not a side tab: forbidden, hidden, wider or taller than `maxSize`, not starting on the edge, or not
-- hanging within the window's height (2026-12-13: another addon's frame high on the screen in line
-- with the edge was read as the column's top tab, and the side button floated far above the window).
-- `kid`'s edges as plain numbers (left, right, top, bottom), or nil when any is missing or secret.
local function plainBox(kid)
    local l, r = plainNumber(Compat.Call(kid, "GetLeft")), plainNumber(Compat.Call(kid, "GetRight"))
    local t, b = plainNumber(Compat.Call(kid, "GetTop")), plainNumber(Compat.Call(kid, "GetBottom"))
    if not (l and r and t and b) then return nil end
    return l, r, t, b
end

local function columnEntry(kid, right, top, bottom, maxSize)
    if Compat.Forbidden(kid) or not Compat.Shown(kid) then return nil end
    local l, r, t, b = plainBox(kid)
    if not l then return nil end
    local w, h = r - l, t - b
    if w <= 0 or h <= 0 or w > maxSize or h > maxSize then return nil end
    if l < right - EDGE_SLACK or l > right + COLUMN_REACH or r <= right then return nil end
    if t > top + EDGE_SLACK or b < bottom - EDGE_SLACK then return nil end
    return { x = l - right, y = top - t, w = w, h = h }
end

--- The side tabs hanging off `pf`'s right edge, whoever made them (round 4: the Recipe tree's side
--- button finds its slot among them): every shown child of `pf` or of UIParent at most `maxSize` px
--- each way that starts within EDGE_SLACK px inside the edge and at most COLUMN_REACH px past it and
--- hangs within the window's height (EDGE_SLACK px either way), as
--- { x, y, w, h } (x px past the edge, y px down from `pf`'s top), top first. `skip` names our own
--- frames. Every read is pcall-guarded and secret-guarded; none with no readable edge.
--- @param pf table
--- @param skip table|nil
--- @param maxSize number
--- @return table
function Compat.EdgeColumn(pf, skip, maxSize)
    local right, top = plainNumber(Compat.Call(pf, "GetRight")), plainNumber(Compat.Call(pf, "GetTop"))
    local bottom = plainNumber(Compat.Call(pf, "GetBottom"))
    if not (right and top and bottom) then return {} end
    local out, seen = {}, {}
    for _, parent in ipairs({ pf, UIParent }) do
        for _, kid in ipairs(parent and shownKids(parent) or {}) do
            if kid ~= pf and not seen[kid] and not (skip and skip[kid]) then
                seen[kid] = true
                out[#out + 1] = columnEntry(kid, right, top, bottom, maxSize)
            end
        end
    end
    table.sort(out, function(a, b) return a.y < b.y end)
    return out
end

--- The map the player stands on (C_Map.GetBestMapForUnit("player")), or nil.
--- @return number|nil
function Compat.PlayerMap()
    if not (C_Map and C_Map.GetBestMapForUnit) then return nil end
    return plainNumber(C_Map.GetBestMapForUnit("player"))
end

--- The player's position on `uiMapID` (C_Map.GetPlayerMapPosition(uiMapID, "player"):GetXY()),
--- 0..1 each, or nil (no API, no position on that map, or a secret value).
--- @return number|nil, number|nil
function Compat.PlayerMapPosition(uiMapID)
    if type(uiMapID) ~= "number" or not (C_Map and C_Map.GetPlayerMapPosition) then return nil end
    local ok, pos = pcall(C_Map.GetPlayerMapPosition, uiMapID, "player")
    if not ok or type(pos) ~= "table" or type(pos.GetXY) ~= "function" then return nil end
    local ok2, x, y = pcall(pos.GetXY, pos)
    x, y = ok2 and plainNumber(x) or nil, ok2 and plainNumber(y) or nil
    if not (x and y) then return nil end
    return x, y
end

--- A map's name (C_Map.GetMapInfo(uiMapID).name), or nil.
--- @param uiMapID number
--- @return string|nil
function Compat.MapName(uiMapID)
    if type(uiMapID) ~= "number" or not (C_Map and C_Map.GetMapInfo) then return nil end
    local info = C_Map.GetMapInfo(uiMapID)
    local name = type(info) == "table" and info.name
    if Compat.IsSecret(name) or type(name) ~= "string" then return nil end
    return name
end

-- ── TomTom (owner feedback round 8, R8-TC3) ──────────────────────────────────────────────────

-- TomTom's table while it is loaded with an AddWaypoint, else nil. Optional (`## OptionalDeps`);
-- nothing else of TomTom is read.
local function tomTom()
    if not Compat.AddOnLoaded("TomTom") then return nil end
    local tt = TomTom
    if Compat.IsSecret(tt) or type(tt) ~= "table" or type(tt.AddWaypoint) ~= "function" then return nil end
    return tt
end

--- Whether TomTom is loaded and takes waypoints (C_AddOns.IsAddOnLoaded("TomTom") and its global's
--- AddWaypoint). Reads only.
--- @return boolean
function Compat.TomTom()
    return tomTom() ~= nil
end

--- Add a TomTom waypoint at `x`, `y` (0..1) on `mapID`, named `title`, from TradeCraft. True when
--- TomTom took it; false with no TomTom, no plain map or point, or an AddWaypoint that raised (under
--- pcall). TomTom's AddWaypoint answers a uid on every path that returns (the existing one for a
--- duplicate point), so a call that did not raise took the point.
--- @param mapID number
--- @param x number
--- @param y number
--- @param title string|nil
--- @return boolean
function Compat.AddTomTomWaypoint(mapID, x, y, title)
    local tt = tomTom()
    mapID, x, y = plainNumber(mapID), plainNumber(x), plainNumber(y)
    if not (tt and mapID and x and y) then return false end
    local ok = pcall(tt.AddWaypoint, tt, mapID, x, y, { title = title, from = "TradeCraft" })
    return ok == true
end

-- ── the mats bar's reads (the plan's M6) ────────────────────────────────────────────────────

-- The backpack and the four bag slots (0..4), plus the reagent bag when the client has one
-- (Enum.BagIndex.ReagentBag; unconfirmed on WoW Forever, so read, never assumed).
local function bagIDs()
    local ids = { 0, 1, 2, 3, 4 }
    local reagent = Enum and Enum.BagIndex and plainNumber(Enum.BagIndex.ReagentBag)
    if reagent and reagent > 4 then ids[#ids + 1] = reagent end
    return ids
end

-- One slot's item into `out` (itemID -> count); an empty slot, a secret or a reshaped answer adds nothing.
local function addSlot(out, info)
    if Compat.IsSecret(info) or type(info) ~= "table" then return end
    local id, n = plainNumber(info.itemID), plainNumber(info.stackCount)
    if id and n and n > 0 then out[id] = (out[id] or 0) + n end
end

--- What the bags hold, item id -> count, every stack summed (C_Container.GetContainerNumSlots /
--- GetContainerItemInfo over bags 0..4 and the reagent bag). {} without the API.
--- @return table
function Compat.BagItems()
    local api = C_Container
    local out = {}
    if not (api and api.GetContainerNumSlots and api.GetContainerItemInfo) then return out end
    for _, bag in ipairs(bagIDs()) do
        local slots = plainNumber(api.GetContainerNumSlots(bag)) or 0
        for slot = 1, slots do addSlot(out, api.GetContainerItemInfo(bag, slot)) end
    end
    return out
end

--- An item's chat link (the second answer of C_Item.GetItemInfo, which needs the item cached), or nil.
--- @param itemID number
--- @return string|nil
function Compat.ItemLink(itemID)
    if type(itemID) ~= "number" or not (C_Item and C_Item.GetItemInfo) then return nil end
    local _, link = C_Item.GetItemInfo(itemID)
    if Compat.IsSecret(link) or type(link) ~= "string" then return nil end
    return link
end

--- Whether the client has C_TradeSkillUI.OpenRecipe (the row menu's Show in Professions offers it only
--- then; `/tc probe` reports it).
--- @return boolean
function Compat.CanOpenRecipe()
    return type(C_TradeSkillUI) == "table" and type(C_TradeSkillUI.OpenRecipe) == "function"
end

--- Select `recipeID` in the Professions window through C_TradeSkillUI.OpenRecipe, the documented C
--- call whose answer Blizzard's own event handler acts on (nothing of ours touches the window), under
--- pcall. False without the API, in combat, or when the call raised.
--- @param recipeID number
--- @return boolean
function Compat.OpenRecipe(recipeID)
    if type(recipeID) ~= "number" or not Compat.CanOpenRecipe() or Compat.InCombatLockdown() then return false end
    return (pcall(C_TradeSkillUI.OpenRecipe, recipeID)) == true
end

--- Put `link` into the open chat edit box, as a Shift+click on a bag item does (ChatEdit_InsertLink,
--- or ChatFrameUtil.InsertLink where the client moved it). False without either, or with no link.
--- @param link string
--- @return boolean
function Compat.InsertLink(link)
    if type(link) ~= "string" then return false end
    local util = ChatFrameUtil
    if type(util) == "table" and type(util.InsertLink) == "function" then return util.InsertLink(link) == true end
    if type(ChatEdit_InsertLink) == "function" then return ChatEdit_InsertLink(link) == true end
    return false
end

-- ── the auction house's search box (owner feedback 2026-12-18) ─────────────────────────────
-- Which AH UI WoW Forever ships is unverified, so both are read: the modern AuctionHouseFrame's
-- SearchBar (SearchBox + StartSearch) and the legacy AuctionFrame's BrowseName +
-- AuctionFrameBrowse_Search. Nothing is hooked or replaced: text set on a box and the frame's own
-- search started, as a player typing would. Neither is protected.

local function visible(f)
    return type(f) == "table" and type(f.IsVisible) == "function" and f:IsVisible() == true
end

--- Whether an auction house window is open (modern or legacy).
--- @return boolean
function Compat.AuctionHouseOpen()
    return visible(AuctionHouseFrame) or visible(AuctionFrame)
end

--- Put `name` in the open AH's search box and start its search. False when no AH search box is
--- visible (the AH closed, or another addon's tab on top of it) or with no name.
--- @param name string
--- @return boolean
function Compat.AuctionSearch(name)
    if type(name) ~= "string" or name == "" then return false end
    local bar = visible(AuctionHouseFrame) and AuctionHouseFrame.SearchBar
    if visible(bar) and visible(bar.SearchBox) and type(bar.SearchBox.SetText) == "function" then
        bar.SearchBox:SetText(name)
        if type(bar.StartSearch) == "function" then pcall(bar.StartSearch, bar) end
        return true
    end
    if visible(BrowseName) and type(BrowseName.SetText) == "function" then
        BrowseName:SetText(name)
        if type(AuctionFrameBrowse_Search) == "function" then pcall(AuctionFrameBrowse_Search) end
        return true
    end
    return false
end

-- ── the extras' reads (the plan's M7): world positions ─────────────────────────────────────

local function xyOf(pos)
    if Compat.IsSecret(pos) or type(pos) ~= "table" then return nil end
    if type(pos.GetXY) == "function" then
        local ok, x, y = pcall(pos.GetXY, pos)
        if ok then return plainNumber(x), plainNumber(y) end
        return nil
    end
    return plainNumber(pos.x), plainNumber(pos.y)
end

--- A map point's (0..1) place in the world (C_Map.GetWorldPosFromMapPos): instance (the
--- continent), x, y; or nil (no API, an unknown map, a secret).
--- @return number|nil, number|nil, number|nil
function Compat.MapWorldPos(uiMapID, x, y)
    if not (plainNumber(uiMapID) and plainNumber(x) and plainNumber(y)) then return nil end
    local api = C_Map
    if type(api) ~= "table" or type(api.GetWorldPosFromMapPos) ~= "function"
        or type(CreateVector2D) ~= "function" then return nil end
    local ok, instance, pos = pcall(api.GetWorldPosFromMapPos, uiMapID, CreateVector2D(x, y))
    if not ok or not plainNumber(instance) then return nil end
    local wx, wy = xyOf(pos)
    if not (wx and wy) then return nil end
    return instance, wx, wy
end

--- The player's place in the world: their map, their position on it, that point in the world
--- (instance, x, y), or nil.
--- @return number|nil, number|nil, number|nil
function Compat.PlayerWorldPos()
    local map = Compat.PlayerMap()
    local x, y = Compat.PlayerMapPosition(map)
    if not x then return nil end
    return Compat.MapWorldPos(map, x, y)
end

--- `copper` (a whole number of copper, 0 or more) as the game draws money, with its gold, silver and
--- copper coin icons (C_CurrencyInfo.GetCoinTextureString, else the older global of the same name);
--- nil without either, for a non-string answer or a secret (the caller writes the plain text).
--- @param copper number
--- @return string|nil
function Compat.CoinText(copper)
    local api = C_CurrencyInfo and C_CurrencyInfo.GetCoinTextureString or GetCoinTextureString
    if type(api) ~= "function" or type(copper) ~= "number" then return nil end
    local ok, text = pcall(api, copper)
    if not ok or Compat.IsSecret(text) or type(text) ~= "string" or text == "" then return nil end
    return text
end

-- ── the recipe card's reads (v0.2.0's M5) ──────────────────────────────────────────────────

local BANDS = { "orange", "yellow", "green", "gray" }

-- The client's thresholds: the four C.SKILL_THRESHOLD_FIELDS read off GetRecipeInfo, all plain
-- numbers, or nil (a field unnamed, absent or secret: a partial answer counts as absent).
local function clientThresholds(recipeID)
    local fields = NS.Constants.SKILL_THRESHOLD_FIELDS
    if type(fields) ~= "table" then return nil end
    local info = tradeSkillCall("GetRecipeInfo", recipeID)
    if Compat.IsSecret(info) or type(info) ~= "table" then return nil end
    local out = { source = "client" }
    for _, band in ipairs(BANDS) do
        local key = fields[band]
        local v = type(key) == "string" and plainNumber(info[key])
        if not v then return nil end
        out[band] = v
    end
    return out
end

-- LibKa0s-Recipes-1.0's thresholds: min (orange), yellow and gray, green the record's own or the
-- standard midpoint; nil unless min, yellow and gray are numbers. A degenerate record is no record:
-- yellow or gray at 0 or below (the data carries a few with yellow = gray = 0) answers nil, so the bar
-- and the chance hide; an orange above yellow (min past yellow in the data) is clamped to yellow, so
-- the bands stay in order.
local function recipesThresholds(recipeID)
    local R = NS.Recipes
    local rec = R and type(R.Get) == "function" and R.Get(recipeID)
    if type(rec) ~= "table" then return nil end
    local o, y, g = rec.min, rec.yellow, rec.gray
    if type(o) ~= "number" or type(y) ~= "number" or type(g) ~= "number" then return nil end
    if y <= 0 or g <= 0 then return nil end
    local green = type(rec.green) == "number" and rec.green or math.floor((y + g) / 2)
    return { orange = math.min(o, y), yellow = y, green = green, gray = g, source = "recipes" }
end

--- A recipe's skill thresholds, { orange, yellow, green, gray, source }: the client's recipe info
--- first (the fields C.SKILL_THRESHOLD_FIELDS names, source "client"), else LibKa0s-Recipes-1.0's
--- min / yellow / gray with green their midpoint unless the record carries one (source "recipes"),
--- else nil.
--- @param recipeID number
--- @return table|nil
function Compat.RecipeSkillThresholds(recipeID)
    if type(recipeID) ~= "number" then return nil end
    return clientThresholds(recipeID) or recipesThresholds(recipeID)
end

--- Every field of a recipe's info (C_TradeSkillUI.GetRecipeInfo), as sorted "name=type" strings:
--- `/tc probe`'s row, so the threshold field names can be read in game. {} without an answer.
--- @param recipeID number
--- @return table
function Compat.RecipeInfoFields(recipeID)
    local info = type(recipeID) == "number" and tradeSkillCall("GetRecipeInfo", recipeID)
    local out = {}
    if Compat.IsSecret(info) or type(info) ~= "table" then return out end
    for k, v in pairs(info) do out[#out + 1] = ("%s=%s"):format(tostring(k), Compat.IsSecret(v) and "secret" or type(v)) end
    table.sort(out)
    return out
end

-- Whether `recipeID` belongs to the open profession: its LibKa0s-Recipes-1.0 skill line (or one of
-- the shared lines) is the open profession's parent line.
local function ofOpenProfession(recipeID)
    local open = Compat.OpenProfessionParent()
    local R = NS.Recipes
    local rec = open and R and type(R.Get) == "function" and R.Get(recipeID)
    if type(rec) ~= "table" then return false end
    if rec.skillLine == open then return true end
    for _, line in ipairs(type(rec.skillLines) == "table" and rec.skillLines or {}) do
        if line == open then return true end
    end
    return false
end

-- A skillLevel read off a profession-info answer: a plain number above 0, else nil (a profession
-- the player lacks answers 0).
local function skillOf(info)
    if Compat.IsSecret(info) or type(info) ~= "table" then return nil end
    local v = plainNumber(info.skillLevel)
    return v and v > 0 and v or nil
end

-- The open profession's skill: the child profession's skillLevel, else the base's; nil unreadable.
local function openSkill()
    for _, name in ipairs({ "GetChildProfessionInfo", "GetBaseProfessionInfo" }) do
        local v = skillOf(tradeSkillCall(name))
        if v then return v end
    end
    return nil
end

--- The player's skill in `recipeID`'s profession: C_TradeSkillUI.GetProfessionInfoByRecipeID's
--- skillLevel where the client has it; else the open profession's skill, only when the recipe
--- belongs to it; nil otherwise (another profession's recipe, nothing open, a secret, a skill of 0:
--- a profession the player lacks). Nil in a linked or guild view (Compat.TradeSkillForeign): the
--- open profession is another player's, and whether GetProfessionInfoByRecipeID follows the viewed
--- player there is unverified, so neither read is trusted (docs/forever-quirks.md).
--- @param recipeID number
--- @return number|nil
function Compat.ProfessionSkill(recipeID)
    if type(recipeID) ~= "number" or Compat.TradeSkillForeign() then return nil end
    local api = C_TradeSkillUI
    if type(api) == "table" and type(api.GetProfessionInfoByRecipeID) == "function" then
        local ok, info = pcall(api.GetProfessionInfoByRecipeID, recipeID)
        return ok and skillOf(info) or nil
    end
    if not ofOpenProfession(recipeID) then return nil end
    return openSkill()
end

--- The name of `recipeID`'s profession: C_TradeSkillUI.GetProfessionInfoByRecipeID's professionName,
--- else C_TradeSkillUI.GetTradeSkillDisplayName(skillLine); a plain non-empty string, or nil (the
--- Ready to craft card leaves it out). Under pcall: neither read is verified on WoW Forever.
--- @param recipeID number
--- @param skillLine number|nil
--- @return string|nil
function Compat.ProfessionName(recipeID, skillLine)
    local api = C_TradeSkillUI
    if type(api) ~= "table" then return nil end
    local function plain(s)
        if Compat.IsSecret(s) or type(s) ~= "string" or s == "" then return nil end
        return s
    end
    if type(recipeID) == "number" and type(api.GetProfessionInfoByRecipeID) == "function" then
        local ok, info = pcall(api.GetProfessionInfoByRecipeID, recipeID)
        local name = ok and type(info) == "table" and not Compat.IsSecret(info) and plain(info.professionName)
        if name then return name end
    end
    if type(skillLine) == "number" and type(api.GetTradeSkillDisplayName) == "function" then
        local ok, name = pcall(api.GetTradeSkillDisplayName, skillLine)
        return ok and plain(name) or nil
    end
    return nil
end

--- An item's Use text: C_Item.GetItemSpell's spell, then C_Spell.GetSpellDescription, a non-empty
--- plain string; nil without. The spell id comes second, so a caller can wait on a description
--- the client has not loaded yet; without C_Spell.GetSpellDescription there is nothing to wait for,
--- so neither answers. No module calls it since round 5c dropped the recipe card's Use section; its
--- case in tests/test_recipe_card.lua keeps the read honest for a future caller.
--- @param itemID number
--- @return string|nil, number|nil spellID
function Compat.ItemUseText(itemID)
    if type(itemID) ~= "number" or not (C_Item and type(C_Item.GetItemSpell) == "function") then return nil end
    local ok, _, spellID = pcall(C_Item.GetItemSpell, itemID)
    spellID = ok and plainNumber(spellID) or nil
    if not spellID then return nil end
    local api = C_Spell
    if type(api) ~= "table" or type(api.GetSpellDescription) ~= "function" then return nil end
    local ok2, text = pcall(api.GetSpellDescription, spellID)
    if not ok2 or Compat.IsSecret(text) or type(text) ~= "string" or text == "" then return nil, spellID end
    return text, spellID
end

--- What a vendor pays for one of the item (C_Item.GetItemInfo's 11th answer), in copper; 0 for an
--- item no vendor buys, nil while the item is uncached (or the API is missing, or a secret).
--- @param itemID number
--- @return number|nil
function Compat.ItemSellPrice(itemID)
    if type(itemID) ~= "number" or not (C_Item and type(C_Item.GetItemInfo) == "function") then return nil end
    local ok, sell = pcall(function() return select(11, C_Item.GetItemInfo(itemID)) end)
    return ok and plainNumber(sell) or nil
end

-- ── the bank and alt counts' data addons (TradeCraft #1, #3) ─────────────────────────────────

-- `fn(...)` under pcall, true only for a plain `true` answer.
local function truthy(fn, ...)
    if type(fn) ~= "function" then return false end
    local ok, v = pcall(fn, ...)
    return ok and v == true
end

--- Ka0s Loot History's public API v1 table (LootHistory.API.v1) while it answers IsAvailable(), else
--- nil. Optional (`## OptionalDeps`), presence-guarded (library-stack-§6); nothing else of Loot
--- History is read.
--- @return table|nil
function Compat.LootHistoryAPI()
    local lh = LootHistory
    if Compat.IsSecret(lh) or type(lh) ~= "table" or type(lh.API) ~= "table" then return nil end
    local api = lh.API.v1
    if type(api) ~= "table" or type(api.ItemCount) ~= "function" then return nil end
    return truthy(api.IsAvailable) and api or nil
end

--- Syndicator's public API table (Syndicator.API) while it answers IsReady(), and its callback
--- registry (Syndicator.CallbackRegistry, may be nil), else nil. Optional, presence-guarded;
--- nothing else of Syndicator is read.
--- @return table|nil api, table|nil registry
function Compat.SyndicatorAPI()
    local s = Syndicator
    if Compat.IsSecret(s) or type(s) ~= "table" or type(s.API) ~= "table" then return nil end
    local api = s.API
    if type(api.GetInventoryInfoByItemID) ~= "function" or not truthy(api.IsReady) then return nil end
    local reg = type(s.CallbackRegistry) == "table" and s.CallbackRegistry or nil
    return api, reg
end

-- Auctionator's public API table (Auctionator.API.v1), or nil while the addon is not loaded. Optional
-- (`## OptionalDeps`); nothing else of Auctionator is read.
local function auctionatorAPI()
    local a = Auctionator
    if Compat.IsSecret(a) or type(a) ~= "table" then return nil end
    local api = type(a.API) == "table" and a.API.v1 or nil
    return type(api) == "table" and api or nil
end

--- Whether Auctionator is loaded with the price read the card asks (its public API v1's
--- GetAuctionPriceByItemID).
--- @return boolean
function Compat.AuctionatorLoaded()
    local api = auctionatorAPI()
    return api ~= nil and type(api.GetAuctionPriceByItemID) == "function"
end

--- The price a unit of the item last sold for as Auctionator scanned it, in copper:
--- Auctionator.API.v1.GetAuctionPriceByItemID(C.PRICES.AUCTION_CALLER, itemID) under pcall, a positive
--- plain number only. Nil without Auctionator, with no scan of the item, or on an error. Read only.
--- @param itemID number
--- @return number|nil
function Compat.AuctionPrice(itemID)
    local api = auctionatorAPI()
    if type(itemID) ~= "number" or not api or type(api.GetAuctionPriceByItemID) ~= "function" then return nil end
    local ok, v = pcall(api.GetAuctionPriceByItemID, NS.Constants.PRICES.AUCTION_CALLER, itemID)
    v = ok and plainNumber(v) or nil
    return v and v > 0 and v or nil
end

-- ── the card's paint reads (round 3 R1) ─────────────────────────────────────────────────────

-- `obj`'s method `name`, or nil. Read under pcall: a region that does not model a method may raise
-- on the read itself (the kit's paint recorder does, as an unknown method fails in the client).
local function method(obj, name)
    local ok, fn = pcall(function() return obj[name] end)
    if ok and type(fn) == "function" then return fn end
    return nil
end

local function rgba(c) return c[1] or 1, c[2] or 1, c[3] or 1, c[4] or 1 end

--- A gradient on texture `tex` from `top` to `bottom` ({ r, g, b, a } each) along `orientation`
--- ("VERTICAL": `top` at the top; "HORIZONTAL": `top` at the right end, `bottom` at the left, the
--- client's max and min). The modern SetGradient with two CreateColor colors (its minimum is
--- the bottom), else the older SetGradientAlpha with the eight numbers. Answers whether one drew.
--- @param tex table
--- @param orientation string
--- @param top table
--- @param bottom table
--- @return boolean
function Compat.SetGradient(tex, orientation, top, bottom)
    if type(tex) ~= "table" or type(top) ~= "table" or type(bottom) ~= "table" then return false end
    local set = method(tex, "SetGradient")
    if set and type(CreateColor) == "function" then
        local ok = pcall(set, tex, orientation, CreateColor(rgba(bottom)), CreateColor(rgba(top)))
        if ok then return true end
    end
    local old = method(tex, "SetGradientAlpha")
    if not old then return false end
    local br, bg, bb, ba = rgba(bottom)
    local tr, tg, tb, ta = rgba(top)
    return (pcall(old, tex, orientation, br, bg, bb, ba, tr, tg, tb, ta))
end

-- The vertices SetVertexOffset numbers (the client's UPPER_LEFT 1, LOWER_LEFT 2, UPPER_RIGHT 3,
-- LOWER_RIGHT 4): a triangle pointing `dir` is the quad with its two corners on the other side moved
-- together to the middle.
local TRI_CORNERS = { DOWN = { 2, 4 }, UP = { 1, 3 } }
local TRI_ART = { DOWN = "chevron-down", UP = "chevron-up" }

--- Cut texture `tex` (a color texture, already sized) into a solid triangle pointing `dir` ("UP" or
--- "DOWN") through SetVertexOffset. Without that method (or when either move raises, which puts the
--- quad back square first), the declared chevron art pointing the same way (NS.Icon), sized square
--- on the texture's width so it is not squashed. Answers true for the triangle, false for the art.
--- @param tex table
--- @param dir string
--- @return boolean
function Compat.Triangle(tex, dir)
    if type(tex) ~= "table" then return false end
    local corners = TRI_CORNERS[dir] or TRI_CORNERS.DOWN
    local offset = method(tex, "SetVertexOffset")
    local w = tonumber(tex:GetWidth()) or 0
    if offset then
        if pcall(offset, tex, corners[1], w / 2, 0) then
            if pcall(offset, tex, corners[2], -w / 2, 0) then return true end
            pcall(offset, tex, corners[1], 0, 0)
        end
    end
    local art = NS.Icon and NS.Icon(TRI_ART[dir] or TRI_ART.DOWN)
    local setTexture, setSize = method(tex, "SetTexture"), method(tex, "SetSize")
    if art and setTexture then pcall(setTexture, tex, art) end
    if setSize and w > 0 then pcall(setSize, tex, w, w) end
    return false
end

--- A spell's icon (C_Spell.GetSpellTexture): a plain file id or path, nil without the API, for an
--- unknown spell or on a secret answer. The recipe card's header reads it for an enchant, which makes
--- no item to take an icon from.
--- @param spellID number
--- @return number|string|nil
function Compat.SpellIcon(spellID)
    local api = C_Spell
    if type(spellID) ~= "number" or type(api) ~= "table" or type(api.GetSpellTexture) ~= "function" then return nil end
    local ok, icon = pcall(api.GetSpellTexture, spellID)
    if not ok or icon == nil or Compat.IsSecret(icon) then return nil end
    return icon
end
