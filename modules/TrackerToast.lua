local addonName, NS = ...
-- modules/TrackerToast.lua — NS.TrackerToast, the tracker's *Ready to craft* toast (LibKa0s-Toast-1.0),
-- out of modules/Tracker.lua since the owner's feedback of 2026-12-18
-- (docs/superpowers/specs/2026-12-18-toast-ah-search-design.md, the mockup's variant A).
--
-- THE CARD: the made item's icon in a quality-colored edge; the eyebrow "Ready to craft" (led by the
-- test marker for test mode's preview); the made item's name in its quality color with ×N; a detail
-- line with the profession and the player's skill, the difficulty word in its band color and the
-- skill-up chance ("100% skill-up", "no skill-up" on gray); and a hint, "Click to open in
-- <profession>" ("Opens when combat ends" in combat). A part that does not read (no skill, no
-- thresholds, no profession name) is left out of the line, never guessed. The difficulty reads are
-- the recipe list's: Compat.ProfessionSkill, Compat.RecipeSkillThresholds, NS.RecipeCard.SkillBar
-- (the order check) and BandOf, NS.RecipeCard.SkillUpChance.
--
-- THE CLICK: a left click opens the Professions window on the recipe (NS.TreeNav.ShowInProfessions,
-- C_TradeSkillUI.OpenRecipe only), then closes the toast. In combat it says so (TreeNav's line) and
-- the toast stays. Test mode's preview is sample data, and a left drag places it there: its left
-- click does nothing (its close mark and a right click close it). Hover shows the made
-- item's game tooltip (NS.Tooltip.ShowItem); the library holds the countdown on hover. Right click
-- and the close mark close it, as the library does.
--
-- HOW LONG AND WHERE (the 2026-12-30 settings review, D-3): `tracker.toastDuration` is read as each toast
-- shows, and `tracker.toastPoint` is its place, in the library's shape { point, relativePoint, x, y } in
-- the screen's units. Test mode alone lets a left drag move it, a live card as well as the preview, and
-- the button coming up at a drag's end is no click. A profile change re-places it (TT.Refresh).

NS.TrackerToast = NS.TrackerToast or {}
local TT = NS.TrackerToast
local L, C = NS.L, NS.Constants
local TRK = C.TRACKER
local Compat = NS.Compat
local Toast = LibStub and LibStub("LibKa0s-Toast-1.0", true)

local PAD, GAP = 10, 8

local function recipeName(recipeID, english)
    local f = NS.RecipeFacts:Get(recipeID)
    return f and f.name or english or L["Recipe %d"]:format(recipeID)
end

--- The one-line form: "Ready to craft: <recipe> ×N", led by the test marker for test mode's preview
--- (the chat line without the toast library, and the suites' read of the preview).
--- @param payload table { recipeID, qty, name (the English stand-in), test }
--- @return string
function TT.Text(payload)
    local text = L["Ready to craft: %s ×%d"]:format(recipeName(payload.recipeID, payload.name), payload.qty)
    if payload.test then text = L["%s · %s"]:format(L["Test mode: sample data"], text) end
    return text
end

local BAND_WORD = { orange = "Orange", yellow = "Yellow", green = "Green", gray = "Gray" }

local function hex(r, g, b)
    local function c(v) return math.floor(math.max(0, math.min(1, v or 1)) * 255 + 0.5) end
    return ("%02x%02x%02x"):format(c(r), c(g), c(b))
end

local function colored(text, r, g, b)
    if type(r) ~= "number" then return text end
    return ("|cff%s%s|r"):format(hex(r, g, b), text)
end

-- The skill the card reads: test mode's preview's sample skill when it gives one (so the band and the
-- chance draw on a character without the profession; docs/test-sim/2026-12-26/ TS-2), else the
-- player's own. A live card always reads the player's.
local function skillFor(payload)
    if payload.test and type(payload.skill) == "number" then return payload.skill end
    return Compat.ProfessionSkill(payload.recipeID)
end

-- The difficulty at `skill`: band name, its word, its token and the chance text; or nil.
local function difficulty(recipeID, skill)
    local RC = NS.RecipeCard
    local th = Compat.RecipeSkillThresholds(recipeID)
    if not (RC and type(skill) == "number" and type(th) == "table" and RC.SkillBar(th, skill)) then return nil end
    local band = RC.BandOf(skill, th)
    local chance = RC.SkillUpChance(skill, th.yellow, th.gray)
    local chanceText
    if chance == 0 then chanceText = L["no skill-up"]
    elseif chance then chanceText = L["%s skill-up"]:format(NS.Format.Percent(chance) or "0%") end
    return { band = band, word = L[BAND_WORD[band]], token = RC.BAND_TOKEN[band], chance = chanceText }
end

-- The card's head: the icon, the eyebrow (marked under test mode) and the colored name with its count.
local function headline(m, payload, itemID)
    m.icon = itemID and Compat.ItemIcon(itemID) or nil
    m.eyebrow = L["Ready to craft"]
    if m.test then m.eyebrow = L["%s · %s"]:format(L["Test mode: sample data"], m.eyebrow) end
    local name = (itemID and Compat.ItemName(itemID)) or recipeName(m.recipeID, payload.name)
    local q = itemID and Compat.ItemQuality(itemID)
    m.qr, m.qg, m.qb = Compat.QualityColor(q)
    m.name = L["%s ×%d"]:format(colored(name, m.qr, m.qg, m.qb), payload.qty or 1)
end

-- The detail line: the profession and skill, the difficulty word in its color and the skill-up chance.
local function detailLine(m, d)
    local parts = {}
    if m.profession then
        parts[#parts + 1] = m.skill and L["%s %d"]:format(m.profession, m.skill) or m.profession
    end
    if d then
        m.band, m.bandWord, m.bandToken, m.chance = d.band, d.word, d.token, d.chance
        parts[#parts + 1] = colored(d.word, NS.SkinColor(d.token))
        if d.chance then parts[#parts + 1] = d.chance end
    end
    m.detail = #parts > 0 and table.concat(parts, " · ") or nil
end

--- What the card draws for `payload`: { recipeID, itemID, icon, eyebrow, name (colored, ×N),
--- profession, skill, band, bandWord, bandToken, chance, detail, hint, test }. Fields that do not
--- read are nil. Test mode's preview may carry a sample `skill`, read in place of the player's.
--- @param payload table { recipeID, qty, name, test, skill }
--- @return table
function TT.Model(payload)
    local recipeID = payload.recipeID
    local facts = NS.RecipeFacts:Get(recipeID)
    local itemID = facts and facts.made
    local m = { recipeID = recipeID, itemID = itemID, test = payload.test == true }
    headline(m, payload, itemID)
    m.profession = Compat.ProfessionName(recipeID, facts and facts.skillLine)
    m.skill = skillFor(payload)
    detailLine(m, difficulty(recipeID, m.skill))
    if Compat.InCombatLockdown() then
        m.hint = L["Opens when combat ends"]
    else
        m.hint = L["Click to open in %s"]:format(m.profession or L["Professions"])
    end
    return m
end

-- ── the card ────────────────────────────────────────────────────────────────────────────────

local toast

local function text(f, key, token, anchor, dy)
    local fs = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    fs:SetPoint("TOPLEFT", anchor, anchor == f.edge and "TOPRIGHT" or "BOTTOMLEFT", anchor == f.edge and GAP or 0, dy)
    fs:SetPoint("RIGHT", f, "RIGHT", -(PAD + 18), 0)   -- clear of the library's close mark
    fs:SetJustifyH("LEFT")
    fs:SetWordWrap(false)
    NS.Skin.Text(fs, token)
    f[key] = fs
    return fs
end

local function onEnter(f)
    local m = f.tcModel
    if m and m.itemID and NS.Tooltip and NS.Tooltip.ShowItem then
        NS.Tooltip.ShowItem(f, m.itemID, function() return { m.hint } end, f)
    end
end

local function onLeave(f)
    if NS.Tooltip and NS.Tooltip.HideItem then NS.Tooltip.HideItem(f) end
end

-- A press starts clean; a drag in it (test mode's) makes the button coming up no click.
local function onMouseDown(f) f.tcDragged = nil end
local function onDragStart(f) f.tcDragged = NS.IsTestMode() or nil end

local function onMouseUp(f, button)
    if button ~= "LeftButton" or not f.tcModel or f.tcDragged then return end
    TT.Click(f.tcModel)
end

local function buildParts(f)
    f.edge = f:CreateTexture(nil, "ARTWORK", nil, 0)
    f.edge:SetSize(TRK.TOAST_ICON + 2, TRK.TOAST_ICON + 2)
    f.edge:SetPoint("TOPLEFT", f, "TOPLEFT", PAD, -PAD)
    f.icon = f:CreateTexture(nil, "ARTWORK", nil, 1)
    f.icon:SetPoint("TOPLEFT", f.edge, "TOPLEFT", 1, -1)
    f.icon:SetPoint("BOTTOMRIGHT", f.edge, "BOTTOMRIGHT", -1, 1)
    text(f, "eyebrow", "heading", f.edge, 0)
    text(f, "name", "body", f.eyebrow, -2)
    text(f, "detail", "body", f.name, -2)
    text(f, "hint", "muted", f.detail, -2)
    f:HookScript("OnEnter", onEnter)
    f:HookScript("OnLeave", onLeave)
    f:HookScript("OnMouseDown", onMouseDown)
    f:HookScript("OnDragStart", onDragStart)
    f:HookScript("OnMouseUp", onMouseUp)
end

--- The library's builder: draw `payload` on the toast frame `f`. Answers its width and height.
--- @param f table
--- @param payload table
--- @return number, number
function TT.Build(f, payload)
    if not f.edge then buildParts(f) end
    local m = TT.Model(payload)
    f.tcModel = m
    -- the edge in the item's quality color; with no quality read, the skin's unknown gray
    local r, g, b, a = m.qr, m.qg, m.qb, nil
    if not r then r, g, b, a = NS.SkinColor("tc.badgeUnknown") end
    if r then f.edge:SetColorTexture(r, g, b, a or 1) end
    NS.SetIcon(f.icon, m.icon or "Interface\\Icons\\INV_Misc_QuestionMark")
    f.eyebrow:SetText(m.eyebrow)
    f.name:SetText(m.name)
    f.detail:SetText(m.detail or "")
    f.detail:SetShown(m.detail ~= nil)
    f.hint:SetText(m.hint)
    f.hint:ClearAllPoints()
    f.hint:SetPoint("TOPLEFT", m.detail and f.detail or f.name, "BOTTOMLEFT", 0, -2)
    f.hint:SetPoint("RIGHT", f, "RIGHT", -(PAD + 18), 0)
    return TRK.TOAST_W, TRK.TOAST_H
end

--- A left click on the card for model `m`: the recipe in the Professions window, then the toast
--- closes. In combat TreeNav says it waits and the toast stays; test mode's preview does nothing
--- (a left drag places it).
--- Answers whether the Professions window was asked to open.
--- @param m table TT.Model's answer
--- @return boolean
function TT.Click(m)
    if m.test then return false end
    if Compat.InCombatLockdown() then
        NS.TreeNav.ShowInProfessions(m.recipeID)   -- its line: it waits until combat ends
        return false
    end
    local opened = NS.TreeNav.ShowInProfessions(m.recipeID) == true
    if not opened then NS.Print(L["TradeCraft could not open %s in Professions."]:format(recipeName(m.recipeID))) end
    if toast then toast:Remove(m.recipeID) end
    return opened
end

toast = Toast and Toast:New({ owner = addonName, name = TRK.TOAST, width = TRK.TOAST_W, height = TRK.TOAST_H,
    build = TT.Build,
    debug = function(tag, fmt, ...) NS.Debug(tag, fmt, ...) end,   -- shown, queued, and a card that raised
    duration = function() return NS.GetSetting("tracker.toastDuration") end,
    draggable = function() return NS.IsTestMode() end,
    getPosition = function() return NS.GetSetting("tracker.toastPoint") end,
    setPosition = function(pt) NS.SetByPath("tracker.toastPoint", pt or NS.defaults.profile.tracker.toastPoint) end })

--- The toast placed again from the settings (its row's onChange, a profile change).
function TT.Refresh()
    if toast then toast:Refresh() end
end

--- The toast instance (LibKa0s-Toast-1.0), or nil without the library.
function TT.Object() return toast end
