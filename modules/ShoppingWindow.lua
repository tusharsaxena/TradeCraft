local addonName, NS = ...
-- modules/ShoppingWindow.lua — NS.ShoppingWindow, the shopping list beside the merchant (the plan's M7,
-- the design's §6.6; on the shared Ka0s window chrome since v0.2.0's M6): a small window beside
-- MerchantFrame listing the shopping list, one row per item with a checkbox, the item and the recipes
-- it is for, its need and its price, a total of the ticked rows, and Later and Buy. A row the merchant
-- does not sell is grayed, unticked, and reads "not sold here".
--
-- THE CHROME is NS.TreeChrome's: the title `TradeCraft - Shopping List` with the settings and close
-- marks (the settings mark opens the Shopping and Tracker page). It is not a companion of the merchant
-- window (standalone-windows): MERCHANT_SHOW and /tc shop open it, it opens away from a vendor too,
-- and it keeps its own saved point, so it owes the settings mark. Below the title: the column
-- header (an unlabeled check column, Item, Need, Price), striped rows with a hover wash (S.ListRow,
-- read from the pointer at paint time) and a tooltip each (the item, its need, the vendor's stock
-- when that is less, its price each and in all, the recipes it is for), the action bar (the hint
-- "Buy missing mats" left, Later and Buy right) and the library Footer (the total left, `v<version>`
-- right). The title bar takes the skin's title.height through the chrome (D7 retired).
--
-- ROUND 5: under the pointer each row shows − + × (NS.TreeChrome.QtyControls) left of the Need
-- column: − and + move the item's gross need by one (NS.Shopping:SetNeed; − down to what the bags,
-- and the bank and alts while counted, hold takes it off), × removes it. The title bar drags the window, always (no lock); the drop is kept
-- per character (char.shopPoint) and used whenever it opens away from a vendor.
--
-- BUYING: BuyMerchantItem (through NS.Compat.BuyMerchantItem) is called from one place, the Buy
-- button's OnClick (`buy` below, local, reached by nothing else): never on MERCHANT_SHOW, a
-- refresh, Later or a list change; never in combat (refused with one chat line); never while stood
-- down; once per ticked row and never more. Before each buy the row's merchant slot is read again
-- and, if the list moved, the item is found again by id (or skipped when the vendor no longer
-- sells it). Each buy is n rounded up to the slot's whole bundles (its stackCount), then capped at
-- the most one purchase takes and at the slot's stock when limited, and at what the money left
-- after the rows before it pays for (GetMoney; a row it cannot pay for is skipped, one chat line
-- says so). The list is never lowered here: NS.Shopping lowers it when the bags show what arrived,
-- so a buy the server refuses (no gold, bags full) leaves the row listed. Buy stays off after a
-- click until the list changes or BUY_SETTLE seconds pass, so a second click cannot buy the same
-- row again before the first purchase lands.
--
-- MINIMIZE (MIN-TC, the M6 minimize rollout; standalone-windows): the stock minimize mark sits inward of
-- settings, and the chrome's one Fold folds the window to its title bar (the column header, the rows,
-- the action bar and the Footer hide). Folded is the `shop.minimized` profile row (like a Lock: a
-- profile switch reaches it), written by the mark alone; existing profiles start expanded. A fold
-- writes no saved point: the height is laid here from the rows or the fold (`setHeight`), and a
-- folded window opening at its saved point stands by its top edge (NS.TreeChrome.FoldPoint). With
-- three marks the title is fitted left of them (the chrome's SetTitleFit): centered, it would run
-- under the minimize mark at 300 px. Nothing here is secure, so it folds in combat.
--
-- THE FADE (FF-2, LibKa0s#98): SW.Show fades the window in and SW.Hide fades it out through
-- LibKa0s-Widgets-1.0's fader, with the General > Window tab's switch and durations; SW.IsShown is the
-- logical state, so the shop mark pressed during a fade-out opens it again. Escape still hides it at
-- once. Its rows are parts of the window and never fade on their own (C8).
--
-- TEST MODE (preview-mode; the test-sim re-look's TS-5): the window shows NS.TestMode.ShopRows() under
-- its test strip, never char.shopping, at the player's point (never docked to a merchant); Buy, Later
-- and the row controls do nothing, as the tree's moves do. core/TradeCraft.lua opens and closes it.
--
-- The window is ours: at a vendor anchored to MerchantFrame's right edge (an anchor, never a field written on
-- it, never a hook on it), at the window tier (HIGH: opened on demand), closed by Escape
-- (UISpecialFrames), and it takes nothing protected, so it shows and hides in combat.

NS.ShoppingWindow = NS.ShoppingWindow or {}
local SW = NS.ShoppingWindow
local L, C = NS.L, NS.Constants
local WIN, LAYERS, TREE = C.SHOP_WINDOW, C.LAYERS, C.TREE
local Compat = NS.Compat
local Pool = NS.Pool
local Tip = LibStub("LibKa0s-Tooltip-1.0", true)

local frame, chrome
local laidCount = 0                                   -- how many rows the last lay put up
local rows                                            -- the row pool
local rowInfo = setmetatable({}, { __mode = "k" })    -- row -> { itemID, n, need, sold, checked, index, price, for }
local rowOf = setmetatable({}, { __mode = "k" })      -- a row's checkbox -> the row
local unticked = {}                                   -- itemID -> true: rows the player unticked this visit
local busy = false                                    -- a Buy click's purchases are on their way

-- ── the rows ────────────────────────────────────────────────────────────────────────────────

local function recipeName(recipeID)
    local f = NS.RecipeFacts:Get(recipeID)
    return f and f.name or L["Recipe %d"]:format(recipeID)
end

local function recipeNames(list)
    list = type(list) == "table" and list or {}
    if #list == 0 then return "" end
    local text = recipeName(list[1])
    if list[2] then text = L["%s, %s"]:format(text, recipeName(list[2])) end
    if #list > 2 then text = L["%s +%d"]:format(text, #list - 2) end
    return text
end

local function checkedRows()
    local out = {}
    for _, r in ipairs(rows and rows.active or {}) do
        local info = rowInfo[r]
        if info and info.sold and info.checked then out[#out + 1] = info end
    end
    return out
end

--- The total of the ticked rows, in copper.
--- @return number
function SW.Total()
    local total = 0
    for _, info in ipairs(checkedRows()) do total = total + (info.price or 0) * info.n end
    return math.floor(total + 0.5)
end

local function paintFooter()
    local n = #checkedRows()
    chrome:SetStatus(L["Total: %s"]:format(NS.Format.Coins(SW.Total())))
    frame.buy.Text:SetText(n == 1 and L["Buy %d item"]:format(n) or L["Buy %d items"]:format(n))
    frame.buy:SetEnabled(n > 0 and not busy)
end

local requested, pending = {}, {}   -- item loads asked for this session; ids the painted rows wait on
local queued = false                -- a repaint waits for the next frame

-- An item's name, "Loading item <id>" while the client has not cached it (its data asked for once a
-- session; ITEM_DATA_LOAD_RESULT repaints the window once: Review Focus 2), "Unknown item <id>" once
-- its load failed (NS.TreeModel's failed set, never asked for again).
local function itemName(itemID)
    local name = Compat.ItemName(itemID)
    if name then return name end
    if NS.TreeModel:IsFailed(itemID) then return L["Unknown item %d"]:format(itemID) end
    pending[itemID] = true
    if not requested[itemID] then
        requested[itemID] = true
        Compat.RequestItem(itemID)
    end
    return L["Loading item %d"]:format(itemID)
end

local function moneyText(copper) return NS.Format.Coins(copper) end

-- What the row still needs (the list's own count), which a limited vendor's stock never lowers.
local function needOf(info) return info.need or info.n end

-- The recipes a row is for, one line each, TIP_FOR_MAX at most and then "+N more".
local function forLines(lines, list)
    list = type(list) == "table" and list or {}
    for i = 1, math.min(#list, WIN.TIP_FOR_MAX) do
        lines[#lines + 1] = L["For %s"]:format(recipeName(list[i]))
    end
    if #list > WIN.TIP_FOR_MAX then lines[#lines + 1] = L["+%d more"]:format(#list - WIN.TIP_FOR_MAX) end
end

-- A row's tooltip lines: its need, the vendor's stock when that is less, its price each and in all
-- (what Buy takes; or "not sold here"), the recipes it is for.
local function tipLines(info)
    local lines = { { left = L["Need"], right = tostring(needOf(info)) } }
    if info.sold then
        if info.n < needOf(info) then lines[#lines + 1] = L["%d in stock"]:format(info.n) end
        lines[#lines + 1] = { left = L["Each"], right = moneyText(info.price) }
        lines[#lines + 1] = { left = L["Price"], right = moneyText((info.price or 0) * info.n) }
    else
        lines[#lines + 1] = L["not sold here"]
    end
    forLines(lines, info["for"])
    return lines
end

-- The row's wash (the skin's list rows): the stripe on every other row, the hover while the pointer
-- is on it or its box. A row is our own frame, so its state sits on it.
local function wash(r)
    NS.Skin.ListRow(r, { stripe = (r.pos or 0) % 2 == 0, hover = r.hover == true })
end

-- What a row's tooltip opens beside: the window, and the merchant window with it while it is open,
-- so a tooltip never covers MerchantFrame (nothing is written onto it).
local function tipGroup()
    local mf = Compat.MerchantOpen() and MerchantFrame
    if mf then return { main = frame, panels = { mf } } end
    return frame
end

local function showTip(r)
    local info = rowInfo[r]
    if not (info and Tip and type(Tip.ShowLines) == "function") then return end
    Tip.ShowLines(r, itemName(info.itemID), tipLines(info), "body", { skin = addonName, group = tipGroup })
end

-- Whether the pointer is on the row now (the box is inside it): the hover is read from the pointer at
-- paint time, never from a flag a hidden row kept.
local function overRow(r)
    return type(r.IsMouseOver) == "function" and r:IsMouseOver() == true
end

-- The row's − + × controls under the pointer, the name cut before them while they show.
local function showControls(r, on)
    NS.TreeChrome.ShowQtyControls(r, on)
    r.name:SetPoint("RIGHT", on and r.minus or r.need, "LEFT", -TREE.GAP, 0)
    r.note:SetPoint("RIGHT", on and r.minus or r.need, "LEFT", -TREE.GAP, 0)
end

local function enterRow(r)
    r.hover = true
    wash(r)
    showControls(r, true)
    showTip(r)
end

local function leaveRow(r)
    r.hover = false
    wash(r)
    showControls(r, overRow(r))   -- onto a control: the pointer is still on the row
    if Tip and type(Tip.HideFor) == "function" then Tip.HideFor(nil, r) end
end

-- A row leaving the screen (a relayout, the window closing) drops its hover, its tooltip and its
-- controls (the pointer may still be on it: leaveRow alone would keep them).
local function releaseRow(r)
    if r.hover then leaveRow(r) end
    showControls(r, false)
end

local function releaseRows()
    for _, r in ipairs(rows and rows.active or {}) do releaseRow(r) end
end

local function paintRow(r, info)
    r.name:SetText(itemName(info.itemID))
    NS.SetIcon(r.icon, Compat.ItemIcon(info.itemID) or NS.TreeModel.PLACEHOLDER_ICON)
    r.need:SetText(tostring(needOf(info)))
    if info.sold then
        r.note:SetText(recipeNames(info["for"]))
        r.price:SetText(moneyText((info.price or 0) * info.n))
    else
        r.note:SetText(L["not sold here"])
        r.price:SetText("")
    end
    NS.Skin.Text(r.name, info.sold and "body" or "muted")
    NS.Skin.Text(r.need, info.sold and "body" or "muted")
    r.check:SetEnabled(info.sold)
    r.check:SetChecked(info.checked)
    if overRow(r) then
        enterRow(r)   -- a repaint under a still pointer refreshes its tooltip
    else
        r.hover = false
        wash(r)
        showControls(r, false)
    end
end

-- A row's − or +: the item's gross need (what every add summed) moved by one.
local function bump(r, delta)
    local info = rowInfo[r]
    if not info or NS.IsTestMode() then return end
    NS.Shopping:SetNeed(info.itemID, (info.gross or info.need or 0) + delta)
end

local function onCheck(self)
    local info = rowInfo[rowOf[self]]
    if not info or not info.sold then return end
    info.checked = not info.checked
    unticked[info.itemID] = (not info.checked) or nil
    self:SetChecked(info.checked)
    paintFooter()
end

-- A cell on the row's right: the columns' widths, right to left, as the header lays its labels.
local function cell(r, rightOf, width)
    local fs = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    fs:SetPoint("RIGHT", r, "RIGHT", -rightOf - TREE.GAP, 0)
    fs:SetWidth(width - TREE.GAP)
    fs:SetJustifyH("RIGHT")
    fs:SetWordWrap(false)
    return fs
end

-- A Shift left-click on a row: its item's link, or the open auction house's search (owner feedback
-- 2026-12-18, NS.TreeNav.LinkItem). Any other click on the row does nothing (the box is its own).
local function onRowMouseUp(r, button)
    local info = rowInfo[r]
    if info and NS.TreeNav.IsShiftLeft(button) then NS.TreeNav.LinkItem(info.itemID) end
end

local function newRow()
    local r = CreateFrame("Frame", nil, frame.body)
    r:SetHeight(WIN.ROW_H)
    r:EnableMouse(true)
    r:SetScript("OnEnter", enterRow)
    r:SetScript("OnLeave", leaveRow)
    r:SetScript("OnMouseUp", onRowMouseUp)
    r.check = CreateFrame("CheckButton", nil, r, "UICheckButtonTemplate")
    r.check:SetSize(WIN.CHECK, WIN.CHECK)
    r.check:SetPoint("LEFT", r, "LEFT", 0, 0)
    r.check:SetScript("OnClick", onCheck)
    r.check:SetScript("OnEnter", function() enterRow(r) end)   -- the box's hover is the row's
    r.check:SetScript("OnLeave", function() leaveRow(r) end)
    NS.SkinPaint(r.check, NS.Skin.Checkbox)
    rowOf[r.check] = r
    r.icon = r:CreateTexture(nil, "ARTWORK")
    r.icon:SetSize(WIN.CHECK, WIN.CHECK)
    r.icon:SetPoint("LEFT", r.check, "RIGHT", WIN.GAP, 0)
    r.price = cell(r, 0, WIN.COL_PRICE)
    r.need = cell(r, WIN.COL_PRICE, WIN.COL_NEED)
    r.name = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    r.name:SetPoint("TOPLEFT", r.icon, "TOPRIGHT", WIN.GAP, 2)
    r.name:SetPoint("RIGHT", r.need, "LEFT", -TREE.GAP, 0)
    r.name:SetJustifyH("LEFT")
    r.name:SetWordWrap(false)
    r.note = r:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    r.note:SetPoint("TOPLEFT", r.name, "BOTTOMLEFT", 0, -2)
    r.note:SetPoint("RIGHT", r.need, "LEFT", -TREE.GAP, 0)
    r.note:SetJustifyH("LEFT")
    r.note:SetWordWrap(false)
    NS.Skin.Text(r.price, "body")
    NS.Skin.Text(r.note, "muted")
    -- Round 5: − + × under the pointer, left of the Need column (the gross need, by one item).
    NS.TreeChrome.QtyControls(r, {
        anchor = r.need,
        tips = { minus = L["Need one fewer"], plus = L["Need one more"], remove = L["Remove"] },
        onMinus = function(row) bump(row, -1) end,
        onPlus = function(row) bump(row, 1) end,
        onRemove = function(row)
            local info = rowInfo[row]
            if info and not NS.IsTestMode() then NS.Shopping:Remove(info.itemID) end
        end,
        onEnter = function() r.hover = true; wash(r); showControls(r, true) end,
        onLeave = function() if overRow(r) then enterRow(r) else leaveRow(r) end end,
    })
    return r
end

-- The list merged with the merchant's matches: one entry per item still to buy, the sold ones
-- first (each part in list order) and ticked unless the player unticked them this visit, ROWS_MAX
-- at most, so a sold item is never cut off behind unsold ones. Test mode's sample in test mode.
local function entries(matches)
    if NS.IsTestMode() then return NS.TestMode.ShopRows() end
    local byItem, sold, unsold = {}, {}, {}
    for _, m in ipairs(type(matches) == "table" and matches or {}) do byItem[m.itemID] = m end
    for _, e in ipairs(NS.Shopping:List()) do
        local m = byItem[e.itemID]
        if m then
            sold[#sold + 1] = { itemID = e.itemID, n = m.n, need = e.n, gross = e.need, sold = true,
                                checked = not unticked[e.itemID], index = m.index, price = m.price, ["for"] = e["for"] }
        else
            unsold[#unsold + 1] = { itemID = e.itemID, n = e.n, need = e.n, gross = e.need, sold = false,
                                    checked = false, ["for"] = e["for"] }
        end
    end
    for _, u in ipairs(unsold) do sold[#sold + 1] = u end
    for i = #sold, WIN.ROWS_MAX + 1, -1 do sold[i] = nil end
    return sold
end

-- ── buying (the Buy button's OnClick, and nothing else) ─────────────────────────────────────

-- The merchant slot that sells `info.itemID` now: its remembered slot if it still does, else the
-- first slot that does; nil when none does.
local function slotFor(info)
    if Compat.MerchantItemID(info.index) == info.itemID then return info.index end
    for index = 1, Compat.MerchantNumItems() do
        if Compat.MerchantItemID(index) == info.itemID then return index end
    end
    return nil
end

-- The most of `maxStack` one purchase takes in whole bundles of `stack` (maxStack itself when a
-- bundle is bigger).
local function wholeBundles(maxStack, stack)
    if maxStack < stack then return maxStack end
    return math.floor(maxStack / stack) * stack
end

-- How many of slot `offer` one buy of `want` takes: whole bundles (rounded up), at most one
-- purchase's worth, at most the stock when limited, at most what `budget` copper pays for (nil:
-- unknown, no cap).
local function buyQty(offer, want, budget)
    local stack = math.max(1, offer.stack or 1)
    local qty = math.min(math.ceil(want / stack) * stack, wholeBundles(offer.maxStack, stack))
    if offer.available >= 0 then qty = math.min(qty, offer.available) end
    local unit = (offer.price or 0) * stack
    if budget and unit > 0 then qty = math.min(qty, math.floor(budget / unit) * stack) end
    return qty
end

-- One ticked row's buy. Answers the copper it spent, whether the money fell short for it, and why it
-- asked for nothing (nil when it asked).
local function buyRow(info, budget)
    local index = slotFor(info)
    local offer = index and Compat.MerchantItem(index)
    if not (offer and offer.itemID == info.itemID and offer.purchasable) then return 0, false, "gone" end
    local want = buyQty(offer, info.n, nil)
    local qty = buyQty(offer, info.n, budget)
    if qty <= 0 then return 0, qty < want, want <= 0 and "stock" or "money" end
    if not Compat.BuyMerchantItem(index, qty) then return 0, qty < want, "refused" end
    return math.ceil((offer.price or 0) * qty), qty < want
end

local function settle()
    busy = false
    SW.Refresh()
end

-- One Buy click's trace: the rows that asked for nothing under their reason, and those cut short.
local function noteRow(log, info, low, why)
    if not why then log.asked = log.asked + 1 end
    if low then why = "money" end
    local list = why and log[why]
    if list then list[#list + 1] = info.itemID end
end

local WHY = { { "money", "short of money for" }, { "gone", "no longer sold:" }, { "stock", "out of stock:" },
              { "refused", "the client refused" } }
local function noteBuy(log, ticked, spent)
    local tail = ""
    for _, w in ipairs(WHY) do
        if #log[w[1]] > 0 then tail = tail .. "; " .. w[2] .. " " .. NS.DebugList(log[w[1]]) end
    end
    NS.Debug("Shop", "buy: %s of %s rows asked for, %sc%s", log.asked, ticked, spent, tail)
end

local function buy()
    if NS.IsStoodDown() or NS.IsTestMode() then return end
    if busy then return NS.Debug("Shop", "buy ignored: the last one is still settling") end
    if Compat.InCombatLockdown() then
        NS.Debug("Shop", "buy refused: in combat")
        NS.Print(L["Buying waits until combat ends."])
        return
    end
    if not Compat.MerchantOpen() then
        NS.Debug("Shop", "buy refused: no vendor is open")
        NS.Print(L["Talk to a vendor to buy from the shopping list."])
        return
    end
    local money, spent, short = Compat.Money(), 0, false
    local ticked = checkedRows()   -- a snapshot of the ticked rows, read once
    local log = NS.State.debug and { asked = 0, money = {}, gone = {}, stock = {}, refused = {} } or nil
    for _, info in ipairs(ticked) do
        local cost, low, why = buyRow(info, money and math.max(0, money - spent))
        spent, short = spent + cost, short or low
        if log then noteRow(log, info, low, why) end
    end
    if log then noteBuy(log, #ticked, spent) end
    if short then NS.Print(L["Not enough money for every ticked row: the rest stays on the list."]) end
    if spent > 0 then
        busy = true
        NS.addon:ScheduleTimer(settle, WIN.BUY_SETTLE)
    end
    SW.Refresh()
end

-- ── building ────────────────────────────────────────────────────────────────────────────────

-- The check column (unlabeled), Item (flex, its label over the names past the box and the icon),
-- Need and Price.
local function columns()
    return {
        { key = "check", title = "", width = WIN.COL_CHECK },
        { key = "item", title = L["Item"], inset = WIN.CHECK + WIN.GAP + WIN.CHECK + WIN.GAP },
        { key = "need", title = L["Need"], width = WIN.COL_NEED, justify = "RIGHT" },
        { key = "price", title = L["Price"], width = WIN.COL_PRICE, justify = "RIGHT" },
    }
end

local function actionButton(parent, label, width, onClick)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(width, WIN.BTN_H)
    b.Text = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    b.Text:SetPoint("CENTER", b, "CENTER", 0, 0)
    b.Text:SetText(label)
    b:SetFontString(b.Text)
    b:SetScript("OnClick", onClick)
    NS.SkinPaint(b, NS.Skin.Button)
    return b
end

-- The action bar, above the Footer: the hint on the left (what the window is for, now that the title
-- carries the brand), Later and Buy on the right (actions, never window controls).
local function buildActions(f)
    local a = chrome.actionBar
    f.buy = actionButton(a, L["Buy %d items"]:format(0), WIN.BUY_W, buy)
    f.buy:SetPoint("RIGHT", a, "RIGHT", 0, 0)
    f.later = actionButton(a, L["Later"], WIN.LATER_W, function() if not NS.IsTestMode() then SW.Hide() end end)
    f.later:SetPoint("RIGHT", f.buy, "LEFT", -WIN.GAP, 0)
    f.hint = a:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    f.hint:SetPoint("LEFT", a, "LEFT", 0, 0)
    f.hint:SetPoint("RIGHT", f.later, "LEFT", -WIN.GAP, 0)
    f.hint:SetJustifyH("LEFT")
    f.hint:SetWordWrap(false)
    f.hint:SetText(L["Buy missing mats"])
    NS.Skin.Text(f.hint, "muted")
end

-- The window's height for `n` rows: the chrome's own layout around a body of the rows.
local function height(n)
    return chrome:HeightFor(math.max(1, n) * WIN.ROW_H + WIN.GAP)
end

-- The window's height now: its title bar while folded, else its rows'.
local function setHeight()
    frame:SetHeight(chrome:IsFolded() and chrome:FoldedHeight() or height(laidCount))
end

local function minimized() return NS.GetSetting("shop.minimized") == true end

-- Where the player last dropped the window, per character (char.shopPoint, a raw char field as the
-- tracker's char.trackerPoint is): { point, relativePoint, x, y } against UIParent.
local function charStore() return NS.db and NS.db.char end

local function savePoint()
    local ch = charStore()
    local pt = NS.TreeChrome.ScreenPoint(frame, chrome:IsFolded())   -- folded: by its top (TC-M6REV)
    if ch and pt then ch.shopPoint = pt end
end

local function build()
    local f = CreateFrame("Frame", WIN.NAME, UIParent, "BackdropTemplate")
    f:SetFrameStrata(LAYERS.STRATA.WINDOW)
    f:SetToplevel(true)
    f:SetClampedToScreen(true)
    f:SetMovable(true)          -- round 5: always, by the title bar; no lock
    f:EnableMouse(true)
    f:SetWidth(WIN.WIDTH)
    f:Hide()
    frame = f
    chrome = NS.TreeChrome.Build(f, {
        title = NS.TreeChrome.Title(L["Shopping List"]), close = function() SW.Hide() end,
        -- The settings mark opens the Shopping and Tracker page (C06: not a companion, below).
        settings = function() NS.OpenOptionsPanel("shop") end,
        columns = columns(), actions = true,
        testText = L["Test mode: the shopping list shows a sample list, not yours."],
        onDragStart = function() f:StartMoving() end,
        onDragStop = function()
            f:StopMovingOrSizing()
            savePoint()
        end,
        -- MIN-TC: the stock minimize mark and the chrome's Fold; the height is laid here.
        minimize = {
            get = minimized,
            set = function(down) NS.SetByPath("shop.minimized", down) end,
            onFold = function() setHeight() end,
        },
    })
    chrome:SetTitleFit(true)   -- left of the three marks (see MINIMIZE above)
    chrome:SetColumnsWidth(WIN.WIDTH - 2 - 2 * TREE.PAD)   -- the rows' width: the body, PAD in each side
    f.footer, f.body = chrome.footer, chrome.body
    f.empty = f.body:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    f.empty:SetPoint("TOPLEFT", f.body, "TOPLEFT", TREE.PAD, 0)
    f.empty:SetText(L["The shopping list is empty. Use Add to shopping list on a recipe to add its mats."])
    NS.Skin.Text(f.empty, "muted")
    buildActions(f)
    rows = Pool.New()
    f:SetScript("OnHide", releaseRows)   -- Escape, MERCHANT_CLOSED, Later: no hover outlives the window
    -- A skin switch replays the title bar's title.height after this window was sized: size it again.
    NS.SkinPaint(f, function() if SW.IsShown() then setHeight() end end)
    if type(UISpecialFrames) == "table" then tinsert(UISpecialFrames, WIN.NAME) end
    return f
end

-- At a vendor, beside the merchant (the window's job); elsewhere where the player last dropped it
-- (char.shopPoint), else the screen's center. Clamped to the screen either way. Test mode's sample is
-- never docked to a merchant: the player is placing the window. Folded, it stands by its top edge
-- where the expanded window's would be (NS.TreeChrome.FoldPoint; the saved point is never written).
local function place()
    frame:ClearAllPoints()
    local mf = not NS.IsTestMode() and Compat.MerchantOpen() and MerchantFrame
    local ch = charStore()
    local pt = ch and ch.shopPoint
    if mf then
        frame:SetPoint("TOPLEFT", mf, "TOPRIGHT", WIN.GAP, 0)
        return
    end
    if not (type(pt) == "table" and type(pt[1]) == "string") then pt = { "CENTER", "CENTER", 0, 0 } end
    NS.TreeChrome.PlaceAt(frame, pt, chrome:IsFolded() and height(laidCount) or nil)
end

local function lay(list)
    releaseRows()
    Pool.ReleaseAll(rows)
    pending = {}
    for i, info in ipairs(list) do
        local r = Pool.Acquire(rows, newRow)
        r:ClearAllPoints()
        r:SetPoint("TOPLEFT", frame.body, "TOPLEFT", TREE.PAD, -(i - 1) * WIN.ROW_H)
        r:SetPoint("TOPRIGHT", frame.body, "TOPRIGHT", -TREE.PAD, -(i - 1) * WIN.ROW_H)
        rowInfo[r], r.pos = info, i
        paintRow(r, info)
    end
    frame.empty:SetShown(#list == 0)
    laidCount = #list
    chrome:ShowStrip(NS.IsTestMode())
    chrome:ApplyFold()   -- folded, the rows stay under it; its onFold lays the height
    setHeight()
    paintFooter()
end

--- Open the window on `matches` (NS.Shopping:OnMerchantShow's answer): every listed item, the
--- sold ones ticked. Refused while stood down. Takes both call forms, SW:Show(matches) (the plan's)
--- and SW.Show(matches).
--- @param a table|nil matches, or SW itself for the colon form
--- @param b table|nil matches in the colon form
function SW.Show(a, b)
    if NS.IsStoodDown() then return end
    local matches = (a == SW) and b or a
    local open = not SW.IsShown()
    local timer = NS.OpenTimer(open and "Shopping list open" or "Shopping list show", open and "open" or "transition")
    if not frame then build() end
    NS.TreeChrome.ApplyScale(frame, "shop.scale")   -- D-1: before place()
    lay(entries(matches))
    place()   -- after the rows: a folded window stands by the top its rows give it
    NS.FadeShow(frame)   -- FF-2: fades in, or reverses a fade-out under way
    timer:Done()
end

--- Re-read the list and the merchant (a buy, a list change) while the window is open.
function SW.Refresh()
    if not SW.IsShown() then return end
    lay(entries(NS.Shopping:OnMerchantShow()))
end

--- Close the window; the next visit ticks every sold row again.
function SW.Hide()
    unticked, busy = {}, false
    releaseRows()
    if frame then NS.FadeHide(frame) end   -- FF-2: fades out, then the real Hide
end

--- Whether the window is on screen: the LOGICAL state (FF-2), false from the start of a fade-out, so
--- a toggle pressed while it fades out opens it again (the fade reverses).
function SW.IsShown() return frame ~= nil and NS.FadeShown(frame) end

--- Lay the window out for `shop.minimized` (the row's onChange: the mark, a profile switch, the CLI).
--- A no-op before the window exists.
function SW.ApplyFold()
    if not chrome then return end
    chrome:ApplyFold()
    setHeight()
end

--- Scale the window for `shop.scale` (the row's onChange, a profile switch), kept where it stands: beside
--- the merchant, or at the player's drop. A no-op before the window exists.
function SW.ApplyScale()
    if frame and NS.TreeChrome.ApplyScale(frame, "shop.scale") then place() end
end

--- Whether the window is folded to its title bar (`shop.minimized`, MIN-TC).
--- @return boolean
function SW.IsMinimized() return minimized() end

--- Open the shopping list (as `/tc shop` does: beside the vendor when one is open) or close it: the
--- Recipe tree's shop mark (the window redo's decision 10). Refused while stood down, as Show is.
function SW.Toggle()
    if SW.IsShown() then return SW.Hide() end
    NS.Shopping.Verb()
end

--- The rows on screen now, in list order.
function SW.Rows()
    local out = {}
    for _, r in ipairs(rows and rows.active or {}) do if r:IsShown() then out[#out + 1] = r end end
    return out
end

--- What a row shows: { itemID, n (what Buy takes), need (what the list asks), sold, checked, index, price, for }.
function SW.Info(row) return rowInfo[row] end

function SW.Frame() return frame end
--- The window's chrome (NS.TreeChrome.Build's answer), nil until the window first opens.
function SW.Chrome() return chrome end
function SW.Hint() return frame and frame.hint end
function SW.BuyButton() return frame and frame.buy end
function SW.LaterButton() return frame and frame.later end

-- A list change while the window is open (an add, a purchase the bags showed) repaints it and
-- lets Buy be clicked again; the stand-down takes it down.
local target = NS.NewBusTarget()
if target then target:RegisterMessage(NS.MSG.SHOP_CHANGED, settle) end

-- An item the painted rows wait on loaded, or failed to: one repaint next frame (a failed one is
-- marked in NS.TreeModel, reads "Unknown item" and is never asked for again).
NS.FEATURE_EVENTS = NS.FEATURE_EVENTS or {}
NS.FEATURE_EVENTS[#NS.FEATURE_EVENTS + 1] = { "ITEM_DATA_LOAD_RESULT", "OnShoppingItemData" }

function NS.addon:OnShoppingItemData(_, itemID, success)
    if success ~= true then NS.TreeModel:MarkFailed(itemID) end
    if not pending[itemID] or queued then return end
    queued = true
    NS.addon:ScheduleTimer(function()
        queued = false
        SW.Refresh()
    end, 0)
end

NS.STAND_DOWN = NS.STAND_DOWN or {}
NS.STAND_DOWN[#NS.STAND_DOWN + 1] = function()
    queued = false
    requested, pending = {}, {}
    SW.Hide()
end
