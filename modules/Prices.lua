local _, NS = ...
-- modules/Prices.lua — NS.Prices, what an item costs and what it sells for (v0.2.0's M5, its spec 5),
-- read by the recipe card (modules/RecipeCard.lua) and the Recipe tree's model (modules/TreeModel.lua,
-- whose vendor price moved here so there is one copy).
--
-- A vendor's buy price comes from ForeverDB: the item's sources (NS.Classify:Sources, read only while
-- ForeverDB is loaded; nothing here loads it) handed to NS.Classify:BestVendor, which ranks a sources
-- table (unlimited, nearest, cheapest). The auction price comes from Auctionator's public API
-- (Compat.AuctionPrice) when it is loaded. The sell price is the item's own (Compat.ItemSellPrice).
-- Every price is read when asked and nothing is stored (v0.2.0's Global Constraints: no price history).
--
-- A REAGENT'S SOURCE TEXT (owner feedback round 8, R8-TC1): Prices.SourceText words a reagent's source
-- kind with its price, once for every surface that prints it: the Professions window's reagent badges
-- (modules/ReagentBadges.lua), the item tooltip's Gathered line (modules/Tooltip.lua) and the Recipe
-- tree's reagent header (modules/TreeCard.lua). A gathered price is the auction house's, marked "AH"
-- (Auctionator's scan); a vendor price is never an AH one. It lives here, not in ReagentBadges, which
-- needs Blizzard_Professions loaded.

NS.Prices = NS.Prices or {}
local Prices = NS.Prices
local L = NS.L

-- A source kind's color token (core/SkinSetup.lua's badge palette); anything else is unknown.
local SOURCE_TOKEN = { gathered = "tc.badgeGathered", vendor = "tc.badgeVendor", crafted = "tc.badgeCrafted",
                       unknown = "tc.badgeUnknown" }

--- The best vendor's buy price for one of `itemID`, in copper, or nil (no vendor, ForeverDB not
--- loaded). `src` is the item's sources when the caller already read them.
--- @param itemID number
--- @param src table|nil
--- @return number|nil
function Prices.Vendor(itemID, src)
    src = src or NS.Classify:Sources(itemID)
    local v = type(src) == "table" and NS.Classify:BestVendor(src)
    return v and type(v.price) == "number" and v.price or nil
end

--- The auction price of one of `itemID` as Auctionator last scanned it, or nil.
--- @param itemID number
--- @return number|nil
function Prices.Auction(itemID)
    return NS.Compat.AuctionPrice(itemID)
end

--- What a vendor pays for one of `itemID`, or nil: an uncached item, or one no vendor buys.
--- @param itemID number
--- @return number|nil
function Prices.Sell(itemID)
    local v = NS.Compat.ItemSellPrice(itemID)
    return v and v > 0 and v or nil
end

--- One of `itemID`'s price and where it came from: the best vendor first, then the auction price;
--- nil, nil with neither.
--- @param itemID number
--- @return number|nil, string|nil "vendor" | "auction"
function Prices.Unit(itemID)
    local v = Prices.Vendor(itemID)
    if v then return v, "vendor" end
    local a = Prices.Auction(itemID)
    if a then return a, "auction" end
    return nil, nil
end

--- `copper` marked as an auction house price: "AH <coins>" (`money` formats it, NS.Format.Coins by
--- default); nil for no price.
--- @param copper number|nil
--- @param money function|nil
--- @return string|nil
function Prices.AHText(copper, money)
    if type(copper) ~= "number" then return nil end
    return L["AH %s"]:format((money or NS.Format.Coins)(copper))
end

-- SourceText's gathered line: the subtype, then the sample's or the live auction price when known.
local function gatheredText(sub, itemID, opts, money)
    local text = L["Gathered · %s"]:format(NS.Format.SubLabel(sub))
    local price
    if opts.sample then price = NS.TestMode.BadgePrice("gathered") else price = Prices.Auction(itemID) end
    local ah = Prices.AHText(price, money)
    return ah and L["%s · %s"]:format(text, ah) or text
end

-- SourceText's vendor line: the caller's price, else the sample's, else the live vendor price.
local function vendorText(itemID, opts, money)
    local price
    if type(opts.price) == "number" then price = opts.price
    elseif opts.sample then price = NS.TestMode.BadgePrice("vendor")
    else price = Prices.Vendor(itemID, opts.src) end
    return type(price) == "number" and L["Vendor · %s"]:format(money(price)) or L["Vendor"]
end

--- A reagent's source in words with its price, and the kind's color token: "Gathered · Herb · AH 89c"
--- (the auction price, when Auctionator has scanned it), "Vendor · 20c" (the best vendor's, never an AH
--- price), "Crafted", "Unknown". `opts.sample` (test mode) prices gathered and vendor reagents with
--- NS.TestMode.BadgePrice and reads neither Auctionator nor ForeverDB; `opts.note` stands in for the
--- crafted and unknown words (the Recipe tree's row note); `opts.money` formats the price
--- (NS.Format.Coins by default); `opts.src` is the item's sources when the caller already read them;
--- `opts.price` is a vendor price the caller already holds (a test-mode sample node's own, TS-2 of the
--- 2026-12-16 test-sim re-look), and wins over the sample's and the live price.
--- @param kind string|nil "gathered" | "vendor" | "crafted" | anything else (unknown)
--- @param sub string|nil a gathered item's subtype (NS.Classify:Primary's)
--- @param itemID number|nil
--- @param opts table|nil
--- @return string text, string token
function Prices.SourceText(kind, sub, itemID, opts)
    opts = opts or {}
    local money = opts.money or NS.Format.Coins
    local token = SOURCE_TOKEN[kind] or SOURCE_TOKEN.unknown
    if kind == "gathered" then
        return gatheredText(sub, itemID, opts, money), token
    elseif kind == "vendor" then
        return vendorText(itemID, opts, money), token
    elseif kind == "crafted" then
        return opts.note or L["Crafted"], token
    end
    return opts.note or L["Unknown"], token
end
