local _, NS = ...
-- core/CompatMerchant.lua — the compat family's merchant file (compat): the merchant window and its
-- slots, the player's money and the one buy (the plan's M7: the shopping window beside the
-- merchant). Hand-written shims only, on core/Compat.lua's rules (its header): globals read bare at
-- call time, a value that may be secret meets nothing but Compat.IsSecret first, a missing API
-- answers its documented absent value and never raises. It extends the NS.Compat table
-- core/Compat.lua makes, so it loads directly after it (toc-file-§5).
--
-- WoW Forever only (clients-§9): nothing here branches on the client.

local Compat = NS.Compat

--- Whether the merchant window is open (MerchantFrame shown; false without it or when forbidden).
--- @return boolean
function Compat.MerchantOpen()
    local f = MerchantFrame
    return f ~= nil and not Compat.Forbidden(f) and Compat.Shown(f) == true
end

--- How many items the open merchant lists (GetMerchantNumItems), 0 without the API.
--- @return integer
function Compat.MerchantNumItems()
    if type(GetMerchantNumItems) ~= "function" then return 0 end
    return Compat.PlainNumber(GetMerchantNumItems()) or 0
end

--- The item at merchant slot `index` (GetMerchantItemID), or nil.
--- @return number|nil
function Compat.MerchantItemID(index)
    if type(index) ~= "number" or type(GetMerchantItemID) ~= "function" then return nil end
    return Compat.PlainNumber(GetMerchantItemID(index))
end

-- C_MerchantFrame.GetItemInfo's record for `index`, or nil.
local function merchantInfo(index)
    local api = C_MerchantFrame
    if type(api) ~= "table" or type(api.GetItemInfo) ~= "function" then return nil end
    local ok, info = pcall(api.GetItemInfo, index)
    if not ok or Compat.IsSecret(info) or type(info) ~= "table" then return nil end
    return info
end

--- What merchant slot `index` offers: { itemID, price (copper per item), stack (the items one
--- bundle holds, its stackCount), available (items in stock: numAvailable bundles times stack; -1
--- for unlimited), maxStack (the most one purchase takes), purchasable }, or nil (an empty slot, a
--- missing API, a secret). A Classic-derived merchant sells a bundle item in whole bundles and
--- counts its limited stock in bundles (docs/forever-quirks.md, unverified on WoW Forever).
--- @param index number
--- @return table|nil
function Compat.MerchantItem(index)
    local id = Compat.MerchantItemID(index)
    local info = id and merchantInfo(index)
    if not info then return nil end
    local price = Compat.PlainNumber(info.price) or 0
    local per = math.max(1, math.floor(Compat.PlainNumber(info.stackCount) or 1))
    local maxStack = type(GetMerchantItemMaxStack) == "function" and Compat.PlainNumber(GetMerchantItemMaxStack(index))
    local avail = Compat.PlainNumber(info.numAvailable) or -1
    local buyable = info.isPurchasable
    return {
        itemID = id, price = price / per, stack = per, available = avail >= 0 and avail * per or -1,
        maxStack = math.max(1, maxStack or 1), purchasable = Compat.IsSecret(buyable) or buyable ~= false,
    }
end

--- The player's money in copper (GetMoney), or nil without the API or for a secret.
--- @return number|nil
function Compat.Money()
    if type(GetMoney) ~= "function" then return nil end
    return Compat.PlainNumber(GetMoney())
end

--- Buy `qty` of merchant slot `index` (BuyMerchantItem). The shopping window's Buy click is the
--- one caller (modules/ShoppingWindow.lua). False without the API.
--- @return boolean
function Compat.BuyMerchantItem(index, qty)
    if type(BuyMerchantItem) ~= "function" or type(index) ~= "number" or type(qty) ~= "number" then return false end
    BuyMerchantItem(index, qty)
    return true
end
