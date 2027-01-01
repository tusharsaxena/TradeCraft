local addonName, NS = ...
-- modules/MatsBar.lua — NS.MatsBar, the mats bar HUD (the plan's M6, the design's §6.5): the model
-- (a bag scan grouped by mat category), the host frame with its lock, move, scale, opacity and
-- visibility through the Master controls, its backdrop, its drag strip and test strip, what a click
-- on a slot does, the hidden list and the category order, and the `bar` verb's act (the launcher's
-- "Mats bar" entry runs that verb). The slot itself, its look and its tooltip are
-- modules/MatsBarSlot.lua's (v0.2.0's M7).
--
-- THE MODEL is the bags (NS.Compat.BagItems: bags 0..4 and the reagent bag, every stack summed) and
-- the Always show list, kept to what NS.MatsBarItems.Visible shows (the window redo's R6: bar.mode,
-- Always show at count 0 grayed, Never show), grouped by NS.MatsBarItems.CategoryOf (an override,
-- else the natural category) in the order MB.Order gives (bar.order, the player's own categories
-- among the built-in ones), each category's items most-held first: { { key, total, top, items } },
-- empty categories dropped. Under "only my Always show list" with that list empty the bar shows one
-- hint line instead (Review Focus 3). It is scanned once per bag generation (NS.Counts bumps it on
-- a debounced BAG_UPDATE_DELAYED and sends BAGS_CHANGED, which refreshes the bar) and again after a
-- setting changes. Test mode's sample replaces it while test mode is on. A bag change that leaves the
-- bar's shape as last laid (the same categories, the same icons, the grid's items in the same order)
-- does not lay the bar again: it rewrites the counts in place, or does nothing when they are the same
-- too (2026-12-10 perf capture, PF-TC-01). Every other refresh lays the bar from scratch.
--
-- THE ACCOUNT MODE (MA-03, docs/superpowers/specs/2026-12-24-matsbar-account-design.md): while
-- MB.AccountActive (Count the whole account on, and NS.Holdings:AccountItems answering), the model is
-- every item the account holds in a ticked location (bar.where, in the bar.whereOrder priority that
-- MB.Locations reads), and the bags. Each item carries its live bags count (`n`, the slot's number as
-- before), its `total` over the ticked locations, its `rank` (the place in the Locations order of the
-- first ticked location holding any; a bag mat whose Bags row is unticked, or an Always show mat held
-- nowhere, ranks after them all) and `away` (none in the bags, some elsewhere); each category its
-- `account` (the sum of its items' totals). Items sort by rank, then as before, so a mat in the bags
-- comes before one on an alt whatever the counts. "Held" is held anywhere: NS.MatsBarItems.Visible is
-- asked with the larger of the bags and the total. Inactive, none of those fields exist and the model
-- is the bags-only one, field for field (Review Focus 1). The memo keys on the holdings generation
-- too, but only while active: Holdings bumps after every bag change, and an inactive bar must not
-- scan twice for one. The bar follows HOLDINGS_CHANGED (an alt's mail scanned, a source come or gone)
-- through the same recount-in-place path as a bag change, totals and away flags part of its counts.
--
-- THE LAYOUTS: bar.layout "bar" is modules/MatsBarBar.lua (one button per category and its flyout),
-- "grid" modules/MatsBarGrid.lua (one row per category). Both draw from three LibKa0s-Pool-1.0
-- pools held here (category buttons, item slots, grid labels): a rebuild releases every pool and
-- the layout acquires what it needs, so a layout switch makes no new frame once both have drawn.
--
-- THE HEADER (MH-01, modules/MatsBarHeader.lua) sits over either layout inside the frame: lay() reads
-- its height once, MB.Place puts everything that much lower, and the frame grows by it and is never
-- narrower than it needs. It follows a data addon that comes or goes in either mode (a relight, never a
-- walk of the account while the mode is off), and holds an empty bar up while its switch could fill it.
--
-- A SLOT (modules/MatsBarSlot.lua): its item's icon (the question mark while the client has not
-- cached the item, whose data is asked for once a session here; ITEM_DATA_LOAD_RESULT for an item the
-- painted bar waits on repaints it once, next frame: Review Focus 2), its count, and the game's item
-- tooltip. A click shows where the item is used: the Recipe tree's mat view (NS.RecipeTree.ShowUsedIn,
-- round 3 R4: the item alone, its card on Used in), Shift+click puts its link in chat, Alt+click
-- hides it, a right-click opens its menu (modules/MatsBarSlot.lua).
--
-- THE LOOK is the HUD's, ConsumableMaster's macro-bar look (v0.2.0's M7), set by the Mats Bar page's
-- Look tab (the window redo's R5): the backdrop and its edge as bar.backdrop*/bar.border* say
-- (NS.MatsBarSlot.Backdrop: the skin's bar.bg and bar.border while each color's companion is on), padded by
-- bar.padding, and the unlocked drag strip reads "TradeCraft - Mats bar" (owner ruling 1). Its alpha
-- (MB.Alpha) is the Master controls' opacity, times bar.combatAlpha in combat and bar.fadeAlpha while
-- the pointer is not over it and no flyout is open, or 0 under Show the bar "on hover"; "out of combat only" hides it in
-- combat alongside the Master controls' visibility.
--
-- THE FADE (FF-2, LibKa0s#98): the bar shows and hides through LibKa0s-Widgets-1.0's fader
-- (core/WidgetsSetup.lua NS.FadeShow / NS.FadeHide, this addon's owner), with the General > Window
-- tab's switch and durations. MB.Alpha is the fader's resting alpha (`spec.alpha`, read at every
-- fade), so a fade-in ends at the bar's opacity; the hover re-apply (MB.UpdateFade) leaves a running
-- fade alone. MB.IsShown is the logical state, false from the start of a fade-out. Its slots, labels,
-- flyout, drag strip and test strip are parts of the display and never fade on their own (C8).
--
-- Nothing here is protected: the bar, its buttons and its flyout are plain frames, never a secure
-- template, and no click calls a protected API, so the bar works the same in combat.

NS.MatsBar = NS.MatsBar or {}
local MB = NS.MatsBar
local L, C = NS.L, NS.Constants
local BAR, LAYERS = C.MATS_BAR, C.LAYERS
local Compat = NS.Compat
local Pool = NS.Pool
local bracket = NS.PerfBracket   -- one `key` perf bracket (core/PerfSetup.lua)

local frame
local pools = {}                                      -- name -> pool, built with the frame
local memo = {}                                       -- the scanned model and its bag generation
local requested, pending = {}, {}                     -- item loads asked for; ids the painted bar waits on
local queued = false                                  -- a repaint waits for the next frame
local combatEdge                                      -- the last combat edge seen (nil before any)
local pad = BAR.PAD                                   -- bar.padding, as last laid
local top = 0                                         -- the header's height, as last laid (THE HEADER)
local placed = setmetatable({}, { __mode = "k" })     -- object -> { x, y } inside the padding, as last laid
local laid = {}                                       -- the last lay's shape and counts (PF-TC-01)

-- ── state ───────────────────────────────────────────────────────────────────────────────────

local function barStore()
    local p = NS.db and NS.db.profile
    return type(p) == "table" and type(p.bar) == "table" and p.bar or nil
end

-- In combat now. Inside the PLAYER_REGEN_DISABLED handler InCombatLockdown() is still false
-- (events-frames-taint-§2, the combat-start edge), so the last edge the bar saw counts too.
local function fighting() return Compat.InCombatLockdown() or combatEdge == true end

-- The Master controls' visibility (options-ui-§15), read against the combat state, then the Mats bar
-- page's Show the bar: out of combat only hides it in combat too (both apply). The second answer is
-- why not, for the trace and the diagnostics report.
local function visibleNow()
    local mode = NS.GetSetting("visibility")
    if mode == "never" then return false, "visibility is set to never" end
    local inCombat = fighting()
    if inCombat and NS.GetSetting("bar.show") == "nocombat" then return false, "in combat" end
    if mode == "inCombat" then return inCombat, "visible in combat only" end
    if mode == "outOfCombat" then return not inCombat, "in combat" end
    return true
end

-- ── the model ───────────────────────────────────────────────────────────────────────────────

--- The category order both layouts share: bar.order's keys that name a category the bar has
--- (NS.MatsBarItems.IsCategory: built-in, or one of the player's own), each once, then any built-in
--- key it lacks in the default order (an older or hand-edited list still lists every category), then
--- any custom category it lacks, in creation order.
--- @return table
function MB.Order()
    local MI = NS.MatsBarItems
    local seen, out = {}, {}
    local function add(key)
        if not seen[key] and MI.IsCategory(key) then
            seen[key] = true
            out[#out + 1] = key
        end
    end
    local stored = NS.GetSetting("bar.order")
    for _, key in ipairs(type(stored) == "table" and stored or {}) do add(key) end
    for _, key in ipairs(C.CATEGORIES) do add(key) end
    for _, e in ipairs(MI.Custom()) do add(e.key) end
    return out
end

--- The account locations in the player's priority order (bar.whereOrder), each { key, on } with its
--- tick (bar.where.<key>; anything but false counts as ticked). The stored list is repaired on read
--- as MB.Order repairs bar.order: unknown and repeated keys are dropped, and any key it lacks is
--- appended in the default order (C.LOCATIONS), so an older or hand-edited list still lists all eight.
--- @return table
function MB.Locations()
    local known, seen, out = {}, {}, {}
    for _, key in ipairs(C.LOCATIONS) do known[key] = true end
    local function add(key)
        if known[key] and not seen[key] then
            seen[key] = true
            out[#out + 1] = { key = key, on = NS.GetSetting("bar.where." .. key) ~= false }
        end
    end
    local stored = NS.GetSetting("bar.whereOrder")
    for _, key in ipairs(type(stored) == "table" and stored or {}) do add(key) end
    for _, key in ipairs(C.LOCATIONS) do add(key) end
    return out
end

--- Whether the bar counts the whole account: Count the whole account is on (bar.account) and a data
--- source can enumerate the account (NS.Holdings:AccountItems answers). Otherwise the bar is the bags
--- only, exactly as before the account mode existed.
--- @return boolean
function MB.AccountActive()
    return NS.GetSetting("bar.account") ~= false and NS.Holdings:AccountItems() ~= nil
end

-- Most held first: the bags count, then the account total (nil outside the account mode), then the id.
local function byCount(a, b)
    if a.n ~= b.n then return a.n > b.n end
    local ta, tb = a.total or 0, b.total or 0
    if ta ~= tb then return ta > tb end
    return a.itemID < b.itemID
end

-- The account rank's verdict on `a` before `b`: a boolean while both are ranked and the ranks
-- differ, nil while they tie or the model has no ranks (the account mode off).
local function byRank(a, b)
    local ra, rb = a.rank, b.rank
    if ra and rb and ra ~= rb then return ra < rb end
    return nil
end

-- The rank, then most held: the model's own order and the "count" sort.
local function byRankCount(a, b)
    local r = byRank(a, b)
    if r ~= nil then return r end
    return byCount(a, b)
end

-- A sort key per item for `how`: its cached name ("name"; nil while loading) or its quality.
local function keysFor(items, how)
    local out = {}
    for _, it in ipairs(items) do
        if how == "name" then out[it.itemID] = Compat.ItemName(it.itemID)
        else out[it.itemID] = Compat.ItemQuality(it.itemID) or -1 end
    end
    return out
end

--- A copy of `items` ({ itemID, n } each) in order `how`: "count" (most held first), "name" (an item
--- whose name the client has not cached sorts after the named ones, by id) or "quality" (best first,
--- then most held). In the account mode the items' rank comes before `how` (THE ACCOUNT MODE). The
--- grid's sort and the flyout's read it.
--- @return table
function MB.SortItems(items, how)
    local out = {}
    for i, it in ipairs(items) do out[i] = it end
    if how ~= "name" and how ~= "quality" then
        table.sort(out, byRankCount)
        return out
    end
    local k = keysFor(out, how)
    table.sort(out, function(a, b)
        local r = byRank(a, b)
        if r ~= nil then return r end
        local ka, kb = k[a.itemID], k[b.itemID]
        if how == "quality" then
            if ka ~= kb then return ka > kb end
            return byCount(a, b)
        end
        if (ka ~= nil) ~= (kb ~= nil) then return ka ~= nil end
        if ka and ka ~= kb then return ka < kb end
        return a.itemID < b.itemID
    end)
    return out
end

-- `itemID` with `n` held into its category's bucket when the resolver shows it.
local function consider(buckets, itemID, n)
    local MI = NS.MatsBarItems
    local shown, grayed = MI.Visible(itemID, n)
    if not shown then return end
    local cat = MI.CategoryOf(itemID) or "Other"
    buckets[cat] = buckets[cat] or {}
    table.insert(buckets[cat], { itemID = itemID, n = n, grayed = grayed or nil })
end

-- The shown items by category: category -> { { itemID, n, grayed } }: every item held, then every
-- Always show item none of is held (count 0).
local function bucketize(held)
    local buckets = {}
    for id, n in pairs(held) do consider(buckets, id, n) end
    for id in pairs(NS.MatsBarItems.AlwaysIds()) do
        if held[id] == nil then consider(buckets, id, 0) end
    end
    return buckets
end

-- One account row's weight (THE ACCOUNT MODE): its bags count, its total over the ticked locations
-- and its rank, the place in `locs` (MB.Locations) of the first ticked location holding any, else `last`.
local function weigh(row, locs, last)
    local total, rank = 0, last
    for i, loc in ipairs(locs) do
        local n = loc.on and row[loc.key] or 0
        if n > 0 then
            total = total + n
            if i < rank then rank = i end
        end
    end
    return row.bags or 0, total, rank
end

--- One account row ({ <location key> = count }) weighed against `locs` (MB.Locations): its bags count,
--- its total over the ticked locations and its rank (`last` when no ticked location holds any). The
--- live model's own rule, exposed so test mode's sample follows the Locations list too
--- (docs/test-sim/2026-12-26/ TS-1).
--- @return integer, integer, integer
function MB.Weigh(row, locs, last) return weigh(row, locs, last) end

-- An account item into its category's bucket when the resolver shows it, held anywhere: asked with
-- the larger of the bags and the total. A grayed one (Always show, held nowhere) carries no total.
local function considerAccount(buckets, itemID, bags, total, rank)
    local MI = NS.MatsBarItems
    local shown, grayed = MI.Visible(itemID, math.max(bags, total))
    if not shown then return end
    local cat = MI.CategoryOf(itemID) or "Other"
    buckets[cat] = buckets[cat] or {}
    table.insert(buckets[cat], { itemID = itemID, n = bags, total = (not grayed) and total or nil, rank = rank,
        away = bags == 0 and total > 0, grayed = grayed or nil })
end

-- The account mode's buckets from `acct` (NS.Holdings:AccountItems, the live bags in it): every item
-- with some in the bags or in a ticked location, then every Always show item with neither.
local function bucketizeAccount(acct)
    local locs = MB.Locations()
    local last = #locs + 1
    local buckets, entered = {}, {}
    for id, row in pairs(acct) do
        local bags, total, rank = weigh(row, locs, last)
        if bags > 0 or total > 0 then
            entered[id] = true
            considerAccount(buckets, id, bags, total, rank)
        end
    end
    for id in pairs(NS.MatsBarItems.AlwaysIds()) do
        if not entered[id] then considerAccount(buckets, id, 0, 0, last) end
    end
    return buckets
end

-- The model from the bags, or from `acct` in the account mode (each category's `account` then too).
local function scan(acct)
    local buckets = acct and bucketizeAccount(acct) or bucketize(Compat.BagItems())
    local out = {}
    for _, key in ipairs(MB.Order()) do
        local items = buckets[key]
        if items then
            table.sort(items, byRankCount)
            local total, sum = 0, 0
            for _, it in ipairs(items) do
                total = total + it.n
                sum = sum + (it.total or 0)
            end
            out[#out + 1] = { key = key, total = total, account = acct and sum or nil, top = items[1], items = items }
        end
    end
    return out
end

--- The bar's model: shown categories in MB.Order, each { key, total, account, top = { itemID, n },
--- items }, the items NS.MatsBarItems shows ({ itemID, n, total, rank, away, grayed }: an Always show
--- item none of is held at n 0, grayed) and empty categories dropped (the plan's M6, the window
--- redo's R6). `account`, `total`, `rank` and `away` only in THE ACCOUNT MODE. Test mode's sample
--- while test mode is on. Scanned once per bag generation, and per holdings generation while the
--- account mode is on; a setting change scans again.
--- @return table
function MB.Model()
    if NS.IsTestMode() then return NS.TestMode.BarModel() end
    local gen = NS.Counts:Generation()
    local acct = NS.GetSetting("bar.account") ~= false and NS.Holdings:AccountItems() or nil
    local hgen = acct and NS.Holdings:Generation() or false
    if memo.gen ~= gen or memo.hgen ~= hgen or not memo.model then
        memo.gen, memo.hgen, memo.model = gen, hgen, scan(acct)
    end
    return memo.model
end

--- How many categories the model holds as last scanned (0 before any scan; test mode's sample while
--- it is on), never scanning: the diagnostics report's read. A scan reads the account through
--- NS.Holdings, whose source read may hook a data addon and arm a bump, and the report must not act.
--- @return integer
function MB.CategoryCount()
    if NS.IsTestMode() then return #NS.TestMode.BarModel() end
    return memo.model and #memo.model or 0
end

--- Whether the bar should be on screen now: standing up, and either test mode or the bar switched
--- on and visible by the Master controls.
--- @return boolean, string|nil why, read only when the first is false
function MB.Wanted()
    if NS.IsStoodDown() then return false, "the addon is disabled" end
    if NS.IsTestMode() then return true end
    if NS.GetSetting("bar.enabled") ~= true then return false, "turned off" end
    return visibleNow()
end

-- One line when what the bar shows, or what hides it, differs from the last (debug-logging-§9): a bag
-- update or a fight that changes neither writes nothing.
local function noteBar()
    if not NS.State.debug or NS.IsStoodDown() then return end
    local wanted, why = MB.Wanted()
    if not wanted then return NS.DebugChanged("bar", "Bar", "hidden: %s", why) end
    local model, mats = MB.Model(), 0
    if #model == 0 then return NS.DebugChanged("bar", "Bar", "empty: no mats held") end
    for _, cat in ipairs(model) do mats = mats + #cat.items end
    local from = NS.IsTestMode() and "test sample" or MB.AccountActive() and "account" or "bags"
    NS.DebugChanged("bar", "Bar", "shown: %s categories, %s mats (%s)", #model, mats, from)
end

-- ── position: drag-only state, written here alone (profile.bar.point, no default) ───────────

local function savePoint()
    local store = barStore()
    local point, _, relativePoint, x, y = frame:GetPoint(1)
    if store and point then store.point = { point, relativePoint, x, y } end
end

local function applyPoint()
    local store = barStore()
    local pt = store and store.point
    frame:ClearAllPoints()
    if type(pt) == "table" and type(pt[1]) == "string" then
        frame:SetPoint(pt[1], UIParent, pt[2] or pt[1], tonumber(pt[3]) or 0, tonumber(pt[4]) or 0)
    else
        frame:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
    end
end

-- ── the slots ───────────────────────────────────────────────────────────────────────────────

local function locked() return NS.GetSetting("locked") == true end

--- An item's icon and name, the question mark for an uncached one (its data asked for once a
--- session, and the painted bar waits on it). A slot's paint reads it (modules/MatsBarSlot.lua).
--- @return any icon, string|nil name
function MB.ItemLook(itemID)
    local icon, name = Compat.ItemIcon(itemID), Compat.ItemName(itemID)
    if not (icon and name) then
        pending[itemID] = true
        if not requested[itemID] then
            requested[itemID] = true
            Compat.RequestItem(itemID)
        end
    end
    return icon or NS.TreeModel.PLACEHOLDER_ICON, name
end

--- The item's name as the grid's name sort and the hide message read it: the client's cached name,
--- or nil while it is loading.
MB.ItemName = function(itemID) return Compat.ItemName(itemID) end

--- What one of the host's pools hands out: "cat" (a category button), "slot" (a grid item) or
--- "label" (a grid row's name), shown.
--- @param name string
--- @return table
function MB.Acquire(name)
    local p = pools[name]
    if name == "label" then
        return Pool.Acquire(p, function()
            local fs = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
            NS.MatsBarSlot.LabelLook(fs)
            return fs
        end)
    end
    return Pool.Acquire(p, function() return NS.MatsBarSlot.New(frame) end)
end

--- Put `obj` at (x, y) inside the bar's padding (bar.padding), from its top left, under the header.
function MB.Place(obj, x, y)
    y = y + top
    obj:ClearAllPoints()
    obj:SetPoint("TOPLEFT", frame, "TOPLEFT", pad + x, -(pad + y))
    placed[obj] = { x, y }
end

--- Where `obj` was last placed inside the bar's padding: x, y from its top left, the header's height
--- in y (the suites' read).
--- @return number|nil, number|nil
function MB.PlaceOf(obj)
    local p = placed[obj]
    if p then return p[1], p[2] end
end

-- bar.wrapGrow across bar.grow: a stored wrap along the bar reads as the first across it (down for a
-- bar growing sideways, right for one growing up or down).
local function across(grow, wrap)
    if grow == "up" or grow == "down" then return (wrap == "left" or wrap == "right") and wrap or "right" end
    return (wrap == "up" or wrap == "down") and wrap or "down"
end

local function number(path, fallback) return tonumber(NS.GetSetting(path)) or fallback end

--- The look both layouts and the slots read: icon size, spacing, padding, which way the bar grows
--- (`vertical` while up or down) and wraps, the counts and where they sit, the labels (their line's
--- height, `labelLine`, and `labelH` while shown, and whether they sit above), the icon zoom (a
--- fraction off each side) and the grid's sort.
--- @return table
function MB.Look()
    local grow = NS.GetSetting("bar.grow") or "right"
    local labels = NS.GetSetting("bar.labels") == true
    -- the label's line is its drawn size (the skin's HUD text size taken in, as S.HudFont draws it)
    local line = NS.Skin.HudFontSize(number("bar.labelSize", BAR.LABEL_SIZE), true) + BAR.LABEL_PAD
    return {
        size = NS.GetSetting("bar.iconSize"), gap = NS.GetSetting("bar.spacing"),
        pad = number("bar.padding", BAR.PAD),
        grow = grow, vertical = grow == "up" or grow == "down",
        wrapAfter = math.max(0, math.floor(number("bar.wrapAfter", 0))),
        wrapGrow = across(grow, NS.GetSetting("bar.wrapGrow")),
        counts = NS.GetSetting("bar.counts") == true, countPoint = NS.GetSetting("bar.countPoint"),
        labels = labels, labelLine = line, labelH = labels and line or 0,
        labelAbove = NS.GetSetting("bar.labelPoint") == "above",
        zoom = number("bar.iconZoom", BAR.ZOOM) / 100,
        sort = NS.GetSetting("bar.gridSort"),
    }
end

-- Whether the bar counts as hovered: the pointer over it (geometry, so a slot counts as the bar), or
-- its flyout open, which holds the bar seen across the gap to it and through the close delay
-- (NS.MatsBarBar.Close re-applies the fade once it shuts).
local function pointerOver()
    if frame and frame:IsMouseOver() == true then return true end
    return NS.MatsBarBar.OpenKey() ~= nil
end

--- The bar's alpha now: the Master controls' opacity, times bar.combatAlpha in combat, and while the
--- pointer is not over it, times bar.fadeAlpha, or 0 under Show the bar "on hover". Unlocked or in
--- test mode it is never faded, so it can be found and placed.
--- @return number
function MB.Alpha()
    local a = number("alpha", 1)
    if NS.IsTestMode() or not NS.GetSetting("locked") then return a end
    if fighting() then a = a * number("bar.combatAlpha", 1) end
    if pointerOver() then return a end
    if NS.GetSetting("bar.show") == "hover" then return 0 end
    return a * number("bar.fadeAlpha", 1)
end

--- Re-apply the alpha (the pointer entered or left the bar, a slot or the flyout). Plain SetAlpha on
--- a frame of ours: safe in combat.
function MB.UpdateFade()
    if frame and not NS.FadeIsFading(frame) then frame:SetAlpha(MB.Alpha()) end
end

-- ── the clicks ──────────────────────────────────────────────────────────────────────────────

--- A slot's click on `itemID`: Alt hides it (and says where to bring it back), Shift links it in
--- chat (NS.TreeNav.LinkItem, which says why when it cannot), a plain click opens the Recipe tree's mat
--- view on it (NS.RecipeTree.ShowUsedIn: floating, or docked while the Professions window is open;
--- refused with one line while stood down).
function MB.ClickItem(itemID, alt, shift)
    if alt then
        if MB.HideItem(itemID) then
            NS.Print(L["%s is hidden from the mats bar. Unhide it on Mats Bar > Items."]:format(
                MB.ItemName(itemID) or L["Item %d"]:format(itemID)))
        end
        return
    end
    if shift then
        NS.TreeNav.LinkItem(itemID)
        return
    end
    if NS.RecipeTree.ShowUsedIn(itemID) then NS.MatsBarBar.Close() end   -- refused: nothing moves
end

--- Hide `itemID` from the bar: Never show (bar.hidden, through the seam), which takes it off Always
--- show. Answers whether the write landed.
--- @return boolean
function MB.HideItem(itemID) return NS.MatsBarItems.SetNever(itemID, true) end

--- Show `itemID` on the bar again (the Never show list on the Mats Bar page's Items tab). Answers
--- whether it landed; false when it was not hidden.
--- @return boolean
function MB.UnhideItem(itemID)
    if not NS.MatsBarItems.IsNever(itemID) then return false end
    return NS.MatsBarItems.SetNever(itemID, false)
end

--- Move the category at place `from` of bar.order to place `to` (the Mats Bar page's drag list,
--- LibKa0s-Widgets-1.0 ReorderPool's onMove), writing the whole order through the seam. Answers
--- whether it moved: a drop where it started, or a place outside the list, writes nothing.
--- @param from number
--- @param to number
--- @return boolean
function MB.MoveCategoryTo(from, to)
    local order = MB.Order()
    from, to = tonumber(from), tonumber(to)
    if not (from and to and order[from] and order[to]) or from == to then return false end
    local key = table.remove(order, from)
    table.insert(order, to, key)
    return (NS.SetByPath("bar.order", order))
end

--- Move category `key` `delta` places in bar.order. Answers whether it moved.
--- @return boolean
function MB.MoveCategory(key, delta)
    local at
    for i, k in ipairs(MB.Order()) do if k == key then at = i end end
    return at ~= nil and MB.MoveCategoryTo(at, at + (tonumber(delta) or 0))
end

-- ── building ────────────────────────────────────────────────────────────────────────────────

-- The unlocked bar's strip: LibKa0s-Widgets-1.0's DragHandle, "TradeCraft - Mats bar" centered (owner
-- ruling 1) and its three marks (`?`, settings, X). The X turns the bar off (bar.enabled) and says how to bring it back.
-- Nil on a build without the widget: the bar's body still drags while unlocked.
local function buildHandle(f)
    local title = NS.TreeChrome.Title(L["Mats bar"])
    return NS.Widgets.DragHandle(f, {
        name      = BAR.NAME .. "Handle",
        label     = title,
        moveFrame = f,
        owner     = addonName,
        helpIcon  = NS.Icon("info"),
        canDrag   = function() return not locked() end,
        onDragStop = function() savePoint() end,
        openSettings = function() NS.OpenOptionsPanel("bar") end,
        onClose   = function()
            MB.Toggle(false)
            NS.Print(L["Mats bar hidden. Turn it back on with /tc bar."])
        end,
        place     = { extent = f },
        tooltip   = { title = title, body = { L["Drag to move the mats bar."] } },
        helpTooltip = {
            title  = L["Mats bar"],
            body   = { L["Drag this handle, or the bar itself, to move the bar."] },
            footer = { L["Lock the bar to hide this handle: /tc lock."] },
        },
    })
end

-- The test-mode marker (preview-mode), docked on the drag strip's side (`dock = "anchor"`).
local function buildStrip(f)
    return NS.Widgets.TestStrip(f, {
        text   = L["Test mode: the bar shows sample mats."],
        icon   = NS.Icon("info"),
        owner  = addonName,
        onEnd  = function() NS.ToggleTestMode() end,
        dock   = "anchor",
        handle = f.handle,
    })
end

local function build()
    local f = CreateFrame("Frame", BAR.NAME, UIParent, "BackdropTemplate")
    f:SetFrameStrata(LAYERS.STRATA.HUD)
    f:SetMovable(true)
    f:SetClampedToScreen(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", function(self) if not locked() then self:StartMoving() end end)
    f:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        savePoint()
    end)
    f:SetScript("OnEnter", function() MB.UpdateFade() end)
    f:SetScript("OnLeave", function() MB.UpdateFade() end)
    -- bar.flyout "click": a click on the bar's body (not a button) closes the open flyout.
    f:SetScript("OnMouseDown", function()
        if NS.GetSetting("bar.flyout") == "click" then NS.MatsBarBar.Close() end
    end)
    f:SetSize(BAR.MIN_WIDTH, NS.GetSetting("bar.iconSize") + 2 * BAR.PAD)
    f:Hide()
    frame = f
    NS.Fader(f, function() return MB.Alpha() end)   -- THE FADE: the bar's alpha is its resting alpha
    pools.cat, pools.slot, pools.label = Pool.New(), Pool.New(), Pool.New()
    applyPoint()
    NS.MatsBarSlot.Backdrop(f)
    f.handle = buildHandle(f)
    if f.handle then
        f.handle:SetFrameLevel(f:GetFrameLevel() + LAYERS.LEVEL.HANDLE)
        f.handle:Hide()
    end
    f.strip = buildStrip(f)
    if f.strip then f.strip:Hide() end
    -- the empty whitelist's one line (Review Focus 3), in the slot label's look
    f.hint = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    f.hint:SetPoint("LEFT", f, "LEFT", BAR.HINT_INSET, 0)
    f.hint:SetJustifyH("LEFT")
    f.hint:SetWordWrap(false)
    NS.MatsBarSlot.LabelLook(f.hint)
    f.hint:Hide()
    return f
end

local function ensureFrame()
    return frame or build()
end

-- ── painting ────────────────────────────────────────────────────────────────────────────────

-- The hint line on an empty bar (NS.MatsBarItems.Hint), shown under the header; answers the width and
-- height it needs, nil while there is none. Measured with GetUnboundedStringWidth where the client has it.
local function layHint(model)
    local hint = #model == 0 and not NS.IsTestMode() and NS.MatsBarItems.Hint() or nil
    frame.hint:SetShown(hint ~= nil)
    if not hint then return nil end
    frame.hint:SetText(hint)
    local fs = frame.hint
    NS.MatsBarSlot.LabelLook(fs)   -- the label size may have changed since the build (SkinPaint keys by target)
    fs:ClearAllPoints()
    fs:SetPoint("LEFT", frame, "LEFT", BAR.HINT_INSET, -top / 2)   -- the middle of what the header leaves
    local w = Compat.TextWidth(fs) or 0
    return math.max(BAR.MIN_WIDTH, w + 2 * BAR.HINT_INSET), BAR.HINT_H + 2 * pad
end

-- Release every pool and lay the model in bar.layout; size the bar to what was laid (an empty bar
-- keeps its least width so the unlocked drag strip can be placed, or takes the hint line's size), and
-- the header over it. Answers whether an empty bar has something to show: the hint, or the switch
-- (NS.MatsBarHeader.Holds), a locked bar held up for the switch alone being the header and its padding.
local function lay(model)
    for _, p in pairs(pools) do Pool.ReleaseAll(p) end
    local look = MB.Look()
    local MH = NS.MatsBarHeader
    pad, top = look.pad, MH.Height()
    local w, h
    if NS.GetSetting("bar.layout") == "grid" then
        NS.MatsBarBar.Close()
        w, h = NS.MatsBarGrid.Lay(model, look)
    else
        w, h = NS.MatsBarBar.Lay(model, look)
    end
    local hintW, hintH = layHint(model)
    local held = #model == 0 and not hintW and MH.Holds()
    if hintW then
        w, h = hintW, hintH
    elseif #model == 0 then
        w = math.max(w, BAR.MIN_WIDTH)
        if held and locked() then h = 2 * pad end
    end
    if top > 0 then w = math.max(w, MH.MinWidth()) end
    frame:SetSize(w, h + top)
    MH.Paint(frame, w)
    return hintW ~= nil or held
end

-- The model's shape as bar.layout draws it: the layout, then each category's key and, in the bar
-- layout, its top item (the button's icon); in the grid, its items in the grid's sort. Two models of
-- one shape lay out the same, so only their counts can differ.
local function shapeOf(model, layout)
    local parts = { layout }
    local sort = layout == "grid" and NS.GetSetting("bar.gridSort") or nil
    for _, cat in ipairs(model) do
        parts[#parts + 1] = cat.key
        if layout == "grid" then
            for _, it in ipairs(MB.SortItems(cat.items, sort)) do parts[#parts + 1] = it.itemID end
        else
            parts[#parts + 1] = cat.top.itemID
        end
    end
    return table.concat(parts, ",")
end

-- Every count the model holds: each category's total and each item's stack, in model order, and in
-- THE ACCOUNT MODE each category's account total and each item's total and away flag.
local function countsOf(model)
    local parts = {}
    for _, cat in ipairs(model) do
        parts[#parts + 1] = cat.account and (cat.total .. "/" .. cat.account) or cat.total
        for _, it in ipairs(cat.items) do
            local part = it.itemID .. ":" .. it.n
            if it.total then part = part .. "/" .. it.total .. (it.away and "a" or "") end
            parts[#parts + 1] = part
        end
    end
    return table.concat(parts, ",")
end

local function layoutNow() return NS.GetSetting("bar.layout") == "grid" and "grid" or "bar" end

local function remember(model)
    local layout = layoutNow()
    laid.layout, laid.shape, laid.counts = layout, shapeOf(model, layout), countsOf(model)
end

local function paint()
    pending = {}
    local model = MB.Model()
    local kept = lay(model)
    remember(model)
    local unlocked = not locked()
    frame:SetScale(NS.GetSetting("scale"))
    NS.MatsBarSlot.Backdrop(frame)   -- the backdrop and border rows
    NS.MatsBarBar.PaintBackdrop()    -- an open flyout's too, its own rows or the bar's (ML-03)
    MB.UpdateFade()
    NS.FadeSetShown(frame, #model > 0 or unlocked or kept)   -- THE FADE
    local on = MB.IsShown()
    if not on then NS.MatsBarBar.Close() end
    if frame.handle then frame.handle:SetShown(unlocked and on) end
    if frame.strip then frame.strip:SetShown(NS.IsTestMode() and on) end
    NS.MatsBarSlot.Refill()   -- the hovered slot's tooltip follows the repaint
end

--- Rebuild the bar from the current state, or hide it while it is not wanted. One `bar` bracket.
function MB.Refresh()
    if not MB.Wanted() then
        if frame then NS.FadeHide(frame) end
        NS.MatsBarBar.Close()
        noteBar()
        return
    end
    ensureFrame()
    bracket("bar", paint)
    noteBar()
end

-- A bag change (BAGS_CHANGED, inside the `bags` bump): the model is scanned again, then a model of
-- the shape last laid keeps its layout. New counts are written into the slots already on screen
-- (the open flyout laid again with them); the same counts change nothing. Any other model lays the
-- bar from scratch. Built once at load (the bracket's body allocates nothing at the call).
local function bagsBody()
    local model = MB.Model()
    local layout = layoutNow()
    if laid.shape == nil or laid.layout ~= layout or shapeOf(model, layout) ~= laid.shape then
        return paint()
    end
    local counts = countsOf(model)
    if counts == laid.counts then return end
    laid.counts = counts
    local look = MB.Look()
    if layout == "grid" then NS.MatsBarGrid.Recount(model, look) else NS.MatsBarBar.Recount(model, look) end
    NS.MatsBarSlot.Refill()   -- the hovered slot's tooltip reads the new count
end

--- The bags changed: a bar on screen keeps its layout when the model's shape did not move
--- (bagsBody); a bar not on screen, or not wanted, refreshes as MB.Refresh does. One `bar` bracket.
function MB.OnBagsChanged()
    if not (MB.IsShown() and MB.Wanted()) then return MB.Refresh() end
    bracket("bar", bagsBody)
    noteBar()
end

--- The account's holdings changed (HOLDINGS_CHANGED): as a bag change, while the account mode is on
--- or the model on screen was built in it (a source gone takes the bar back to the bags). Otherwise
--- only the header's switch follows (a data addon came or went; an empty bar may show or hide with
--- it): Holdings bumps after every bag change, which the bar has already followed.
function MB.OnHoldingsChanged()
    if memo.hgen == false and not MB.AccountActive() then
        if NS.MatsBarHeader.Relight() and MB.CategoryCount() == 0 and MB.Wanted() then MB.Refresh() end
        return
    end
    MB.OnBagsChanged()
    -- a recount in place lays no header, and a data addon may have gone with the bags' mats unchanged
    if MB.IsShown() then NS.MatsBarHeader.Relight() end
end

-- ── the surface the verbs, the launcher, the settings and the suites call ───────────────────

function MB.Frame() return frame end

--- Whether the bar is on screen: the LOGICAL state (THE FADE), false from the start of a fade-out.
function MB.IsShown() return frame ~= nil and NS.FadeShown(frame) end

-- The shown objects one pool has out, in acquire order.
local function shown(name)
    local out = {}
    local p = pools[name]
    for _, obj in ipairs(p and p.active or {}) do if obj:IsShown() then out[#out + 1] = obj end end
    return out
end

--- The category buttons on screen now (the bar layout), in model order.
function MB.Icons() return shown("cat") end

--- The grid's item slots on screen now, row by row.
function MB.Slots() return shown("slot") end

--- The grid's rows as last laid: { { key, label, items = { itemID... } } }.
function MB.GridRows() return NS.MatsBarGrid.Rows() end

--- Every pool's size (parked plus out), the flyout's included: a layout switch must not grow them.
--- @return table
function MB.PoolSizes()
    local out = {}
    for name, p in pairs(pools) do
        local free, active = Pool.Counts(p)
        out[name] = free + active
    end
    out.flyout = NS.MatsBarBar.PoolSize()
    return out
end

--- Re-apply the stored scale, opacity, lock, position, look and visibility (a setting, a Master
--- control, a profile switch, a combat edge). A setting may change the model, so it is scanned again.
function MB.ApplySettings()
    memo.model = nil
    NS.MatsBarSlot.Restyle()   -- the counters' looks (ML-01) are read again; a face is set only if one moved
    if frame then applyPoint() end
    MB.Refresh()
end

--- `/tc bar` and the launcher's "Mats bar" entry: switch the bar on or off (bar.enabled) through
--- the one write seam. Refused while stood down. Answers the new state.
--- @param on boolean|nil the state to set; nil flips it
--- @return boolean
function MB.Toggle(on)
    local refusal = NS.StoodDownRefusal()
    if refusal then NS.Print(refusal) return NS.GetSetting("bar.enabled") == true end
    if on == nil then on = NS.GetSetting("bar.enabled") ~= true end
    NS.SetByPath("bar.enabled", on and true or false)
    return NS.GetSetting("bar.enabled") == true
end

--- Write bar.layout ("bar" or "grid") through the seam: what the Mats Bar page's Layout row and
--- `/tc set bar.layout <bar|grid>` write. Takes both call forms, MB.SetLayout(v) and MB:SetLayout(v).
--- @return boolean ok
function MB.SetLayout(a, b)
    local layout = (a == MB) and b or a
    return (NS.SetByPath("bar.layout", layout))
end

--- Master controls' Reset position: the bar back to the screen's center.
function MB.ResetPosition()
    local store = barStore()
    if store then store.point = nil end
    if frame then applyPoint() end
end

--- The stand-down: the bar and its flyout come down with the addon (slash-commands-§7).
function MB.StandDown()
    if frame then NS.FadeHide(frame) end
    NS.MatsBarBar.Close()
end

-- ── wiring ──────────────────────────────────────────────────────────────────────────────────

-- A combat edge moves the visibility ladder; an item the painted bar waits on repaints it once.
NS.FEATURE_EVENTS = NS.FEATURE_EVENTS or {}
NS.FEATURE_EVENTS[#NS.FEATURE_EVENTS + 1] = { "PLAYER_REGEN_DISABLED", "OnMatsBarCombat" }
NS.FEATURE_EVENTS[#NS.FEATURE_EVENTS + 1] = { "PLAYER_REGEN_ENABLED", "OnMatsBarCombat" }
NS.FEATURE_EVENTS[#NS.FEATURE_EVENTS + 1] = { "ITEM_DATA_LOAD_RESULT", "OnMatsBarItemData" }

function NS.addon:OnMatsBarCombat(event)
    combatEdge = event == "PLAYER_REGEN_DISABLED"
    MB.Refresh()
end

-- An item's data arrived: one repaint next frame when the painted bar waits on it. A failed load
-- repaints nothing (the item was asked for once and is not asked for again).
function NS.addon:OnMatsBarItemData(_, itemID, success)
    if success ~= true or not pending[itemID] or queued then return end
    queued = true
    NS.addon:ScheduleTimer(function()
        queued = false
        MB.Refresh()
    end, 0)
end

-- The bags changed (NS.Counts' debounced bump): a new generation, so the model scans again.
local target = NS.NewBusTarget()
if target then target:RegisterMessage(NS.MSG.BAGS_CHANGED, function() MB.OnBagsChanged() end) end
-- The account's holdings changed (NS.Holdings' debounced bump): the account mode scans again.
if target then target:RegisterMessage(NS.MSG.HOLDINGS_CHANGED, function() MB.OnHoldingsChanged() end) end

-- The stand-down cancels every timer (core/TradeCraft.lua): forget the queued repaint and the
-- session's item requests with it.
NS.STAND_DOWN = NS.STAND_DOWN or {}
NS.STAND_DOWN[#NS.STAND_DOWN + 1] = function()
    queued = false
    combatEdge = nil
    requested, pending = {}, {}
    memo.model, memo.hgen = nil, nil
    laid = {}
end
