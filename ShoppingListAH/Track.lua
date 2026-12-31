-- Counts what is bought, by watching the game's own purchase calls: it works
-- the same from DaylightUI's window, Blizzard's or Auctionator's. Nothing here
-- ever buys anything.

local _, ns = ...

-- Stackable goods: the confirm names the item and how many, the event says
-- it went through.
local commodity
hooksecurefunc(C_AuctionHouse, "ConfirmCommoditiesPurchase", function(itemID, quantity)
    commodity = { id = itemID, qty = quantity }
end)

ns.Event("COMMODITY_PURCHASE_SUCCEEDED", function()
    local c = commodity
    commodity = nil
    if c then ns.Bought(c.id, c.qty) end
end)
ns.Event("COMMODITY_PURCHASE_FAILED", function() commodity = nil end)

-- Gear: a buyout is a bid at the full price, and the event names the auction.
local bids = {}
hooksecurefunc(C_AuctionHouse, "PlaceBid", function(auctionID)
    local info = C_AuctionHouse.GetAuctionInfoByID(auctionID)
    bids[auctionID] = info and info.itemKey and info.itemKey.itemID or ns.openItem
end)

ns.Event("AUCTION_HOUSE_PURCHASE_COMPLETED", function(auctionID)
    local id = bids[auctionID]
    bids[auctionID] = nil
    if id then ns.Bought(id, 1) end
end)
