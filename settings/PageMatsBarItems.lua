local _, NS = ...
-- settings/PageMatsBarItems.lua — the Mats Bar page's Items tab (the window redo's R6, spec 9), out of
-- settings/PageMatsBar.lua: its schema rows and the host tab that draws them.
--
--   Which items       Bar shows (bar.mode): every mat held less Never show, or only Always show
--   Always show       bar.always: an add box (a name, an id or a link) and the list with Remove
--   Never show        bar.hidden (v0.2.0's hidden list), now with an add box; Alt+click still adds
--   Category for an item   bar.catOf: a category dropdown (built-in and the player's own), an add box
--                     and the overrides, each with its category
--   My categories     bar.custom: a name box with Add inside it (the library's save box) and the
--                     categories with Remove; they join the Order tab and the bar like the built-in ones
--   Locations         bar.account (Count the whole account) and the account locations: a tick each
--                     (bar.where.<key>, skipRender) and their priority (bar.whereOrder, a map row),
--                     drawn first on the tab by settings/LocationList.lua's list
--                     (docs/superpowers/specs/2026-12-24-matsbar-account-design.md)
--
-- The three id lists are the library's O.IdList (the add box resolves a name, an id or a link through
-- O.ResolveId and refuses an unknown name on its status line; it refuses a change in combat), in this
-- addon's words (`strings`, from the locale). My categories is drawn here: a name is not an id. While
-- the bar is off every editor here is drawn dimmed, as the page's other rows are, and its tooltip ends
-- with the switch it needs and where that is (options-ui-§21, Dependent rows; Bar shows takes the same
-- tail from settings/PageMatsBar.lua). Every write goes through NS.MatsBarItems, so through
-- the one seam. The tables are map rows (skipRender), drawn by this tab and never by the flow engine.
--
-- LOAD-BEARING: after settings/RowMakers.lua (NS.Settings.RowMakers) and settings/LocationList.lua
-- (the Locations list, read at render time), and before
-- settings/PageMatsBar.lua, which reads NS.Settings.MatsBarItems at FILE SCOPE.

local H = NS.Helpers
local L = NS.L
local P = NS.defaults.profile
local M = NS.Settings.RowMakers
local BAR = NS.Constants.MATS_BAR

local BUILT_IN = {}
for _, key in ipairs(NS.Constants.CATEGORIES) do BUILT_IN[key] = true end

local function isCustomKey(key) return type(key) == "string" and key:match("^c%d+$") ~= nil end

-- ── the checks ──────────────────────────────────────────────────────────────────────────────

-- itemID -> true (bar.always, bar.hidden).
local function isIdSet(v)
    if type(v) ~= "table" then return false end
    for id, on in pairs(v) do
        if type(id) ~= "number" or on ~= true then return false end
    end
    return true
end

-- itemID -> a built-in category key or a custom category's key (bar.catOf).
local function isCatOf(v)
    if type(v) ~= "table" then return false end
    for id, key in pairs(v) do
        if type(id) ~= "number" or not (BUILT_IN[key] or isCustomKey(key)) then return false end
    end
    return true
end

local function isEntry(e, seen)
    if type(e) ~= "table" or not isCustomKey(e.key) or seen[e.key] then return false end
    seen[e.key] = true
    return NS.Settings.Checks.nonEmptyString(e.name) and NS.MatsBarItems.Letters(e.name) <= BAR.NAME_MAX
end

-- { { key, name } } with unique keys, at most CUSTOM_MAX (bar.custom).
local function isCustom(v)
    if type(v) ~= "table" then return false end
    local n, seen = 0, {}
    for _ in pairs(v) do n = n + 1 end
    if n ~= #v or n > BAR.CUSTOM_MAX then return false end
    for _, e in ipairs(v) do
        if not isEntry(e, seen) then return false end
    end
    return true
end

-- bar.whereOrder: every location key (core/Constants.lua C.LOCATIONS) exactly once, as a list. An
-- older or hand-edited list stored past this check is repaired on read by NS.MatsBar.Locations.
local LOCATION = {}
for _, key in ipairs(NS.Constants.LOCATIONS) do LOCATION[key] = true end

local function isWhereOrder(v)
    if type(v) ~= "table" then return false end
    local n, seen = 0, {}
    for _ in pairs(v) do n = n + 1 end
    if n ~= #v or n ~= #NS.Constants.LOCATIONS then return false end
    for _, key in ipairs(v) do
        if not LOCATION[key] or seen[key] then return false end
        seen[key] = true
    end
    return true
end

-- ── the rows ────────────────────────────────────────────────────────────────────────────────

-- Each location's label and its hint (the Locations list shows both; MA-05).
local LOCATION_LABEL = {
    bags = L["Bags"], bank = L["Bank"], mail = L["Mail"], auctions = L["Auctions"],
    altBags = L["Alts' bags"], altBank = L["Alts' banks"], altMail = L["Alts' mail"], altAuctions = L["Alts' auctions"],
}
local LOCATION_TIP = {
    bags = L["This character's bags."],
    bank = L["This character's bank."],
    mail = L["This character's mail, as of the last mailbox visit."],
    auctions = L["This character's auctions, as of the last auction house visit."],
    altBags = L["Your other characters' bags."],
    altBank = L["Your other characters' banks."],
    altMail = L["Your other characters' mail, as of each one's last mailbox visit."],
    altAuctions = L["Your other characters' auctions, as of each one's last auction house visit."],
}

--- The Items tab's rows, in `on` (the page's group fields, the Items group and the bar-off dimming).
local function rows(on)
    M.pick("bar.mode", P.bar.mode,
        M.choices{ "held", L["Every mat I hold, minus Never show"], "always", L["Only my Always show list"] },
        L["Bar shows"], L["Every mat in your bags less the Never show list, or only the mats on your Always show list."], on)
    M.map("bar.always", P.bar.always, isIdSet, L["Always show"],
        L["Mats the bar always shows, grayed at 0 when you hold none."], on)
    M.map("bar.hidden", P.bar.hidden, isIdSet, L["Never show"],
        L["Mats the bar leaves out. Alt+click a mat on the bar to add it."], on)
    M.map("bar.catOf", P.bar.catOf, isCatOf, L["Category for an item"],
        L["Mats the bar files under another category than their own."], on)
    M.map("bar.custom", P.bar.custom, isCustom, L["My categories"],
        L["Categories of your own, on the bar and the Order tab like the built-in ones."], on)
    -- The account-wide mats (MA-02): the switch, drawn by this tab's Locations section, and the
    -- Locations list's ticks and order, drawn by that list and never by the flow engine.
    M.bool("bar.account", P.bar.account, L["Count the whole account"],
        L["Show mats from your bank, mail, auctions and alts too, with the account total in each slot's corner."],
        M.with(on, { tails = { L["Needs Loot History or Syndicator."] } }))
    for _, key in ipairs(NS.Constants.LOCATIONS) do
        M.bool("bar.where." .. key, P.bar.where[key], LOCATION_LABEL[key], LOCATION_TIP[key],
            M.with(on, { skipRender = true }))
    end
    M.map("bar.whereOrder", P.bar.whereOrder, isWhereOrder, L["Locations"],
        L["The order of the locations: each mat shows by the highest ticked location that holds it."], on)
end

-- ── the id lists ────────────────────────────────────────────────────────────────────────────

local MI = function() return NS.MatsBarItems end

-- Every editor on this tab is dimmed while the bar is off (the page's offOr rule), and says so.
local function barOff() return NS.GetSetting("bar.enabled") ~= true end
local function needsBar(tip) return L["%s %s"]:format(tip, L["Needs Show the mats bar (Mats Bar > General)."]) end

-- O.IdList's words in this addon's locale (its `{name}` tokens are the library's).
local function idWords()
    return {
        add = L["Add"], remove = L["Remove"], empty = L["Type an id, a link or a name."],
        notFound = L["No item named '{text}' that the game can find. {hint}"],
        nameHint = L["Names work for items you carry (or carried this session) and ones this list knows; otherwise use the id or shift-click a link."],
        ambiguous = L["Several items are named '{text}'. Pick one from the list, or use the id."],
        unknown = L["Unknown item {id}"], looking = L["Looking up items."], more = L["+{count} more"],
    }
end

local function itemLabel(id) return NS.Compat.ItemName(id) or tostring(id) end

-- The ids of a set, sorted, in O.IdList's entry shape, each with its bar category as a suffix (an
-- item that is no bar item, a non-mat on Never show, reads Other, where it would be filed).
local function setEntries(path)
    return function()
        local out = {}
        local set = NS.GetSetting(path)
        for id in pairs(type(set) == "table" and set or {}) do
            out[#out + 1] = { id = id, suffix = MI().Label(MI().CategoryOf(id) or "Other") }
        end
        table.sort(out, function(a, b) return a.id < b.id end)
        return out
    end
end

-- The ids the add boxes suggest: every item in the bags now.
local function heldItems()
    local out = {}
    for id in pairs(NS.Compat.BagItems()) do out[#out + 1] = id end
    table.sort(out)
    return out
end

local function alwaysList(ctx)
    H.IdList(ctx, {
        kind = "item", heading = L["Always show"], label = L["Show a mat"],
        tooltip = needsBar(L["An item id, a link or the name of an item in your bags. It stays on the bar, grayed at 0."]),
        emptyText = L["No mats are on Always show."],
        entries = setEntries("bar.always"), candidates = heldItems,
        strings = idWords(), disabled = barOff(),
        onAdd = function(id)
            if not MI().SetAlways(id, true) then NS.Print(L["The game knows no item with the id %d."]:format(id)) end
        end,
        onRemove = function(id) MI().SetAlways(id, false) end,
    })
end

local function neverList(ctx)
    H.IdList(ctx, {
        kind = "item", heading = L["Never show"], label = L["Hide a mat"],
        tooltip = needsBar(L["An item id, a link or the name of a mat in your bags."]),
        emptyText = L["No mats are hidden. Alt+click a mat on the bar to hide it."],
        entries = setEntries("bar.hidden"), candidates = heldItems,
        strings = idWords(), disabled = barOff(),
        onAdd = function(id) NS.MatsBar.HideItem(id) end,
        onRemove = function(id) NS.MatsBar.UnhideItem(id) end,
    })
end

-- ── category for an item ────────────────────────────────────────────────────────────────────

local picked   -- the category dropdown's choice, for this session

-- The dropdown's choice, healed to the first category when it names one that is gone.
local function pickedCategory()
    if picked and MI().IsCategory(picked) then return picked end
    return NS.MatsBar.Order()[1]
end

local function categoryChoices()
    local out = {}
    for _, key in ipairs(NS.MatsBar.Order()) do out[#out + 1] = { value = key, text = MI().Label(key) } end
    return out
end

-- The overrides, sorted by id, each with the category it is filed under.
local function overrideEntries()
    local out = {}
    local map = NS.GetSetting("bar.catOf")
    for id, key in pairs(type(map) == "table" and map or {}) do
        out[#out + 1] = { id = id, suffix = MI().Label(key) }
    end
    table.sort(out, function(a, b) return a.id < b.id end)
    return out
end

-- Move a mat's add: the item to the dropdown's category. One already there by nature stores nothing,
-- so that says so; an item the game does not know is refused with a line.
local function moveItem(id)
    local key = pickedCategory()
    local map = NS.GetSetting("bar.catOf")
    if key == MI().NaturalOf(id) and (type(map) ~= "table" or map[id] == nil) then
        return NS.Print(L["%s is already in %s."]:format(itemLabel(id), MI().Label(key)))
    end
    if not MI().SetCategory(id, key) then NS.Print(L["The game knows no item with the id %d."]:format(id)) end
end

local function categoryBlock(ctx)
    H.Section(ctx, L["Category for an item"])
    H.RenderGrid(ctx, { {
        type = "string", label = L["Move it to"],
        tooltip = needsBar(L["The category the next item you add here is filed under."]),
        disabledIf = barOff,
        values = categoryChoices,
        get = function() return pickedCategory() end,
        set = function(v) picked = v end,
    } })
    H.IdList(ctx, {
        kind = "item", label = L["Move a mat"],
        tooltip = needsBar(L["An item id, a link or the name of an item in your bags. Remove puts it back in its own category."]),
        emptyText = L["No mats are moved to another category."],
        entries = overrideEntries, candidates = heldItems,
        strings = idWords(), disabled = barOff(),
        onAdd = moveItem,
        onRemove = function(id) MI().SetCategory(id, nil) end,
    })
end

-- ── my categories ───────────────────────────────────────────────────────────────────────────

local function redraw(ctx)
    if type(ctx.rebuild) == "function" then return ctx.rebuild(ctx) end
    H.RefreshAllPanels()
end

-- Is a change from this block refused in combat, as the library's id lists refuse theirs? Says so.
local function lockedNow()
    if not NS.Compat.InCombatLockdown() then return false end
    NS.Print(L["Categories change out of combat."])
    return true
end

-- The name box's save. Answers whether the category was made: a refusal is said in chat, and the name
-- stays in the box, still not added, to be corrected.
local function addCategory(ctx, text)
    if lockedNow() then return false end
    local key, why = MI().AddCategory(text)
    if not key then
        if why then NS.Print(why) end
        return false
    end
    redraw(ctx)
    return true
end

local function removeCategory(ctx, key)
    if lockedNow() then return end
    MI().RemoveCategory(key)
    redraw(ctx)
end

-- One line of the AceGUI Flow: a full-width group holding `widgets`.
local function line(scroll, widgets)
    local group = NS.AceGUI:Create("SimpleGroup")
    group:SetFullWidth(true)
    group:SetLayout("Flow")
    for _, w in ipairs(widgets) do group:AddChild(w) end
    scroll:AddChild(group)
end

-- An add box (options-ui-§36): Enter or the Add inside it makes the category and empties it, leaving it
-- does neither. The tab is drawn again on every change, so the key brings an unsaved name back; a profile
-- change drops it (core/TradeCraft.lua, reloadProfile). The letter limit goes on before the library's call.
local function nameBox(ctx, scroll)
    local eb = NS.AceGUI:Create("EditBox")
    eb:SetLabel(L["New category name"])
    eb:SetRelativeWidth(0.98)   -- its right end over the Remove buttons' below
    eb:SetMaxLetters(BAR.NAME_MAX)
    H.SaveBox(eb, {
        add = true, draftKey = "bar.custom:new", word = L["Add"], savedWord = L["Saved"],
        onSave = function(text) return addCategory(ctx, text) end,
    })
    H.AttachTooltip(eb, L["New category name"],
        needsBar(L["A name for a category of your own, up to %d letters."]:format(BAR.NAME_MAX)))
    if barOff() then eb:SetDisabled(true) end
    line(scroll, { eb })
end

local function categoryLine(ctx, scroll, e)
    local n = MI().CountIn(e.key)
    local label = NS.AceGUI:Create("Label")
    label:SetText(L["%s · %s"]:format(e.name, n == 1 and L["1 item"] or L["%d items"]:format(n)))
    label:SetRelativeWidth(0.78)
    local remove = NS.AceGUI:Create("Button")
    remove:SetText(L["Remove"])
    remove:SetRelativeWidth(0.2)
    remove:SetCallback("OnClick", function() removeCategory(ctx, e.key) end)
    H.AttachTooltip(remove, L["Remove"], L["Remove this category. Its mats go back to their own categories."])
    if barOff() then remove:SetDisabled(true) end
    line(scroll, { label, remove })
end

local function customBlock(ctx)
    H.Section(ctx, L["My categories"])
    local scroll = H.EnsureScroll(ctx)
    if not (scroll and NS.AceGUI) then return end
    nameBox(ctx, scroll)
    local list = MI().Custom()
    if #list == 0 then H.TextRow(ctx, L["You have no categories of your own."]) end
    for _, e in ipairs(list) do categoryLine(ctx, scroll, e) end
    H.TextRow(ctx, L["Your categories join the Order tab next to the built-in ones."])
end

-- ── the locations ───────────────────────────────────────────────────────────────────────────

-- The Locations list's spec (settings/LocationList.lua): a row per location, in the order the bar
-- ranks them (NS.MatsBar.Locations, which repairs an old or partial stored list), each its tick. The
-- boxes dim while the bar is off or the account count is inactive (the switch off, or no source that
-- can enumerate: NS.MatsBar.AccountActive), and the tooltip names what they need.
local LOCATION_SECTIONS = {}
for _, key in ipairs(NS.Constants.LOCATIONS) do
    LOCATION_SECTIONS[#LOCATION_SECTIONS + 1] = { key = key, label = LOCATION_LABEL[key], tip = LOCATION_TIP[key] }
end

local LOCATION_SPEC = {
    orderPath = "bar.whereOrder",
    sections = LOCATION_SECTIONS,
    pathOf = function(key) return "bar.where." .. key end,
    order = function()
        local out = {}
        for i, e in ipairs(NS.MatsBar.Locations()) do out[i] = e.key end
        return out
    end,
    disabled = function() return barOff() or not NS.MatsBar.AccountActive() end,
    why = function()
        if barOff() then return L["Needs Show the mats bar (Mats Bar > General)."] end
        return L["Needs Count the whole account, and Loot History or Syndicator."]
    end,
    help = L["Tick a location to count the mats it holds. Drag a location by its handle to set the priority: each mat shows by the highest location that holds it. Mail and auctions count as of each character's last visit."],
}

-- The Locations section, first on the tab: Count the whole account (its schema row, drawn here), then
-- the help and the drag list.
local function locationsBlock(ctx, tabRows)
    H.Section(ctx, L["Locations"])
    for _, row in ipairs(tabRows or {}) do
        if row.path == "bar.account" then H.RenderGrid(ctx, { row }) end
    end
    NS.Settings.LocationList.Render(ctx, LOCATION_SPEC)
end

-- ── the tab ─────────────────────────────────────────────────────────────────────────────────

local function itemsTab(ctx, tabRows)
    locationsBlock(ctx, tabRows)
    H.Section(ctx, L["Which items"])
    for _, row in ipairs(tabRows or {}) do
        if row.path == "bar.mode" then H.RenderGrid(ctx, { row }) end
    end
    H.TextRow(ctx, L["Always show mats stay on the bar when you hold none, grayed at 0."])
    alwaysList(ctx)
    neverList(ctx)
    categoryBlock(ctx)
    customBlock(ctx)
end

NS.Settings.MatsBarItems = {
    Rows = rows, Render = itemsTab,
    LocationSpec = LOCATION_SPEC,   -- the Locations list's spec (the suites drive its writes)
}
