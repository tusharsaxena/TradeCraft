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

NS.Prices = NS.Prices or {}
local Prices = NS.Prices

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
