local _, NS = ...
-- modules/ShoppingWindow.lua — NS.ShoppingWindow, "Buy missing mats" (the plan's M7, the design's
-- §6.6): a small window beside MerchantFrame listing the shopping list, one row per item with a
-- checkbox, "<item> ×n", the recipes it is for and its price, a total of the ticked rows, and Later
-- and Buy. A row the merchant does not sell is grayed, unticked, and reads "not sold here".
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
-- The window is ours: anchored to MerchantFrame's right edge (an anchor, never a field written on
-- it, never a hook on it), at the window tier (HIGH: opened on demand), closed by Escape
-- (UISpecialFrames), and it takes nothing protected, so it shows and hides in combat.

NS.ShoppingWindow = NS.ShoppingWindow or {}
local SW = NS.ShoppingWindow
local L, C = NS.L, NS.Constants
local WIN, LAYERS = C.SHOP_WINDOW, C.LAYERS
local Compat = NS.Compat
local Pool = NS.Pool

local frame
local rows                                            -- the row pool
local rowInfo = setmetatable({}, { __mode = "k" })    -- row -> { itemID, n, sold, checked, index, price, for }
local rowOf = setmetatable({}, { __mode = "k" })      -- a row's checkbox -> the row
local unticked = {}                                   -- itemID -> true: rows the player unticked this visit
local busy = false                                    -- a Buy click's purchases are on their way

-- ── the rows ────────────────────────────────────────────────────────────────────────────────

local function recipeNames(list)
    list = type(list) == "table" and list or {}
    local function name(recipeID)
        local f = NS.RecipeFacts:Get(recipeID)
        return f and f.name or L["Recipe %d"]:format(recipeID)
    end
    if #list == 0 then return "" end
    local text = name(list[1])
    if list[2] then text = L["%s, %s"]:format(text, name(list[2])) end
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
    frame.footer:SetLeft(L["Total: %s"]:format(NS.Format.Money(SW.Total())))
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

local function paintRow(r, info)
    r.name:SetText(L["%s ×%d"]:format(itemName(info.itemID), info.n))
    r.icon:SetTexture(Compat.ItemIcon(info.itemID) or NS.TreeModel.PLACEHOLDER_ICON)
    if info.sold then
        r.note:SetText(recipeNames(info["for"]))
        r.price:SetText(NS.Format.Money(math.floor((info.price or 0) * info.n + 0.5)))
    else
        r.note:SetText(L["not sold here"])
        r.price:SetText("")
    end
    NS.Skin.Text(r.name, info.sold and "body" or "muted")
    r.check:SetEnabled(info.sold)
    r.check:SetChecked(info.checked)
end

local function onCheck(self)
    local info = rowInfo[rowOf[self]]
    if not info or not info.sold then return end
    info.checked = not info.checked
    unticked[info.itemID] = (not info.checked) or nil
    self:SetChecked(info.checked)
    paintFooter()
end

local function newRow()
    local r = CreateFrame("Frame", nil, frame.body)
    r:SetHeight(WIN.ROW_H)
    r.check = CreateFrame("CheckButton", nil, r, "UICheckButtonTemplate")
    r.check:SetSize(WIN.CHECK, WIN.CHECK)
    r.check:SetPoint("LEFT", r, "LEFT", 0, 0)
    r.check:SetScript("OnClick", onCheck)
    rowOf[r.check] = r
    r.icon = r:CreateTexture(nil, "ARTWORK")
    r.icon:SetSize(WIN.CHECK, WIN.CHECK)
    r.icon:SetPoint("LEFT", r.check, "RIGHT", WIN.GAP, 0)
    r.price = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    r.price:SetPoint("TOPRIGHT", r, "TOPRIGHT", 0, -2)
    r.name = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    r.name:SetPoint("TOPLEFT", r.icon, "TOPRIGHT", WIN.GAP, 2)
    r.name:SetPoint("RIGHT", r.price, "LEFT", -WIN.GAP, 0)
    r.name:SetJustifyH("LEFT")
    r.note = r:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    r.note:SetPoint("TOPLEFT", r.name, "BOTTOMLEFT", 0, -2)
    r.note:SetPoint("RIGHT", r, "RIGHT", 0, 0)
    r.note:SetJustifyH("LEFT")
    NS.Skin.Text(r.price, "body")
    NS.Skin.Text(r.note, "muted")
    return r
end

-- The list merged with the merchant's matches: one entry per item still to buy, the sold ones
-- first (each part in list order) and ticked unless the player unticked them this visit, ROWS_MAX
-- at most, so a sold item is never cut off behind unsold ones.
local function entries(matches)
    local byItem, sold, unsold = {}, {}, {}
    for _, m in ipairs(type(matches) == "table" and matches or {}) do byItem[m.itemID] = m end
    for _, e in ipairs(NS.Shopping:List()) do
        local m = byItem[e.itemID]
        if m then
            sold[#sold + 1] = { itemID = e.itemID, n = m.n, sold = true, checked = not unticked[e.itemID],
                                index = m.index, price = m.price, ["for"] = e["for"] }
        else
            unsold[#unsold + 1] = { itemID = e.itemID, n = e.n, sold = false, checked = false }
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

-- One ticked row's buy. Answers the copper it spent, and whether the money fell short for it.
local function buyRow(info, budget)
    local index = slotFor(info)
    local offer = index and Compat.MerchantItem(index)
    if not (offer and offer.itemID == info.itemID and offer.purchasable) then return 0, false end
    local want = buyQty(offer, info.n, nil)
    local qty = buyQty(offer, info.n, budget)
    if qty <= 0 or not Compat.BuyMerchantItem(index, qty) then return 0, qty < want end
    return math.ceil((offer.price or 0) * qty), qty < want
end

local function settle()
    busy = false
    SW.Refresh()
end

local function buy()
    if NS.IsStoodDown() or busy then return end
    if Compat.InCombatLockdown() then
        NS.Print(L["Buying waits until combat ends."])
        return
    end
    if not Compat.MerchantOpen() then
        NS.Print(L["Talk to a vendor to buy from the shopping list."])
        return
    end
    local money, spent, short = Compat.Money(), 0, false
    for _, info in ipairs(checkedRows()) do   -- a snapshot of the ticked rows, read once
        local cost, low = buyRow(info, money and math.max(0, money - spent))
        spent, short = spent + cost, short or low
    end
    if short then NS.Print(L["Not enough money for every ticked row: the rest stays on the list."]) end
    if spent > 0 then
        busy = true
        NS.addon:ScheduleTimer(settle, WIN.BUY_SETTLE)
    end
    SW.Refresh()
end

-- ── building ────────────────────────────────────────────────────────────────────────────────

local function footButton(f, label, width, onClick)
    local b = CreateFrame("Button", nil, f)
    b:SetSize(width, WIN.BTN_H)
    b.Text = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    b.Text:SetPoint("CENTER", b, "CENTER", 0, 0)
    b.Text:SetText(label)
    b:SetFontString(b.Text)
    b:SetScript("OnClick", onClick)
    NS.SkinPaint(b, NS.Skin.Button)
    return b
end

local function buildTitle(f)
    local bar = CreateFrame("Frame", nil, f)
    bar:SetPoint("TOPLEFT", f, "TOPLEFT", 1, -1)
    bar:SetPoint("TOPRIGHT", f, "TOPRIGHT", -1, -1)
    bar:SetHeight(WIN.TITLE_H)
    f.title = bar:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    f.title:SetPoint("CENTER", bar, "CENTER", 0, 0)
    f.title:SetText(L["Buy missing mats"])
    NS.Skin.TitleBar(bar, { text = f.title, place = { left = 8, right = 8 } })
    local close = NS.MakeCloseButton(bar, function() SW.Hide() end)
    if close then
        close:SetPoint("RIGHT", bar, "RIGHT", -6, 0)
        close:SetFrameLevel(f:GetFrameLevel() + LAYERS.LEVEL.CHROME)
    end
    f.titleBar = bar
end

-- The bottom: the library's footer along the edge, the total on its status line, and above it,
-- clear of its divider, the window's button row (Buy, Later: actions, never window controls).
local function buildFooter(f)
    f.footer = NS.MakeFooter(f)
    f.buy = footButton(f, L["Buy %d items"]:format(0), WIN.BUY_W, buy)
    f.buy:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -WIN.INSET, NS.Widgets.FOOTER.HEIGHT + WIN.GAP)
    f.later = footButton(f, L["Later"], WIN.LATER_W, function() SW.Hide() end)
    f.later:SetPoint("RIGHT", f.buy, "LEFT", -WIN.GAP, 0)
end

local function build()
    local f = CreateFrame("Frame", WIN.NAME, UIParent, "BackdropTemplate")
    f:SetFrameStrata(LAYERS.STRATA.WINDOW)
    f:SetToplevel(true)
    f:SetClampedToScreen(true)
    f:EnableMouse(true)
    f:SetWidth(WIN.WIDTH)
    f:Hide()
    frame = f
    NS.Skin.Panel(f)
    buildTitle(f)
    f.body = CreateFrame("Frame", nil, f)
    f.body:SetPoint("TOPLEFT", f.titleBar, "BOTTOMLEFT", WIN.INSET, -WIN.GAP)
    f.body:SetPoint("TOPRIGHT", f.titleBar, "BOTTOMRIGHT", -WIN.INSET, -WIN.GAP)
    f.empty = f.body:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    f.empty:SetPoint("TOPLEFT", f.body, "TOPLEFT", 0, 0)
    f.empty:SetText(L["The shopping list is empty. Add mats with + Shopping list."])
    NS.Skin.Text(f.empty, "muted")
    buildFooter(f)
    rows = Pool.New()
    if type(UISpecialFrames) == "table" then tinsert(UISpecialFrames, WIN.NAME) end
    return f
end

-- Beside the merchant when it is open, else the screen's center.
local function place()
    frame:ClearAllPoints()
    local mf = Compat.MerchantOpen() and MerchantFrame
    if mf then
        frame:SetPoint("TOPLEFT", mf, "TOPRIGHT", WIN.GAP, 0)
    else
        frame:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
    end
end

local function lay(list)
    Pool.ReleaseAll(rows)
    pending = {}
    for i, info in ipairs(list) do
        local r = Pool.Acquire(rows, newRow)
        r:ClearAllPoints()
        r:SetPoint("TOPLEFT", frame.body, "TOPLEFT", 0, -(i - 1) * WIN.ROW_H)
        r:SetPoint("TOPRIGHT", frame.body, "TOPRIGHT", 0, -(i - 1) * WIN.ROW_H)
        rowInfo[r] = info
        paintRow(r, info)
    end
    frame.empty:SetShown(#list == 0)
    frame:SetHeight(WIN.TITLE_H + WIN.GAP + math.max(1, #list) * WIN.ROW_H
        + WIN.GAP + WIN.BTN_H + WIN.GAP + NS.Widgets.FOOTER.HEIGHT)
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
    if not frame then build() end
    place()
    lay(entries(matches))
    frame:Show()
end

--- Re-read the list and the merchant (a buy, a list change) while the window is open.
function SW.Refresh()
    if not SW.IsShown() then return end
    lay(entries(NS.Shopping:OnMerchantShow()))
end

--- Close the window; the next visit ticks every sold row again.
function SW.Hide()
    unticked, busy = {}, false
    if frame then frame:Hide() end
end

function SW.IsShown() return frame ~= nil and frame:IsShown() == true end

--- The rows on screen now, in list order.
function SW.Rows()
    local out = {}
    for _, r in ipairs(rows and rows.active or {}) do if r:IsShown() then out[#out + 1] = r end end
    return out
end

--- What a row shows: { itemID, n, sold, checked, index, price, for }.
function SW.Info(row) return rowInfo[row] end

function SW.Frame() return frame end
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
