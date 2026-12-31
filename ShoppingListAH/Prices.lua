-- Unit prices. With DaylightUI's Auction House module its own numbers and
-- searches are used (DaylightUI.AuctionPrices, a documented API). Without it:
-- what our own searches answered this visit, then Auctionator, then what our
-- searches answered before.

local ADDON, ns = ...

ns.ahOpen = false
local live = {}      -- id -> cheapest unit price answered this visit, false = none up
local queue = {}     -- { id, run, fn } still to search (our own searches)
local asking         -- the id being searched: { id, sent }

local function theirs() return type(DaylightUI) == "table" and DaylightUI.AuctionPrices or nil end

local function auctionator(id)
    local api = type(Auctionator) == "table" and Auctionator.API and Auctionator.API.v1
    if not (api and api.GetAuctionPriceByItemID) then return nil end
    local ok, price = pcall(api.GetAuctionPriceByItemID, ADDON, id)
    return ok and type(price) == "number" and price or nil
end

-- The price of one, or nil. Second value: true when a search this visit found
-- none for sale.
function ns.Price(id)
    if live[id] == false then return nil, true end
    if live[id] then return live[id] end
    local AP = theirs()
    if AP then
        local price = AP.Last(id) or AP.Item(id)
        if type(price) == "number" then return price end
    end
    local price = auctionator(id)
    if price then return price end
    local saved = ns.db.prices[id]
    return saved and saved.p or nil
end

--------------------------------------------------------------------------------
-- Refreshing a list's prices
--------------------------------------------------------------------------------

-- ns.refreshing = { done, total } while searches run.
local function answer(id, price)
    live[id] = price or false
    if price then ns.db.prices[id] = { p = price, t = time() } end
end

local function count(run)
    if not run or ns.refreshing ~= run then return end
    run.done = run.done + 1
    if run.done >= run.total then ns.refreshing = nil end
    ns.Changed()
end

local function priceSort(gear)
    local order = Enum and Enum.AuctionHouseSortOrder
    if not order then return {} end
    return { { sortOrder = gear and order.Buyout or order.Price, reverseSort = false } }
end

local function read(id, key, commodity)
    local api = C_AuctionHouse
    if commodity then
        local r = api.GetNumCommoditySearchResults(id) > 0 and api.GetCommoditySearchResultInfo(id, 1)
        return r and r.unitPrice or nil
    end
    local low
    for i = 1, api.GetNumItemSearchResults(key) do
        local r = api.GetItemSearchResultInfo(key, i)
        local buyout = r and r.buyoutAmount
        if buyout and buyout > 0 and (not low or buyout < low) then low = buyout end
    end
    return low
end

-- Everything one can buy, cheapest first, for Shop.lua.
local function readLots(id, key, commodity)
    local api, lots = C_AuctionHouse, {}
    if commodity then
        for i = 1, api.GetNumCommoditySearchResults(id) do
            local r = api.GetCommoditySearchResultInfo(id, i)
            local n = r and r.quantity - (r.numOwnerItems or 0) or 0
            if n > 0 then lots[#lots + 1] = { unit = r.unitPrice, qty = n } end
        end
    else
        for i = 1, api.GetNumItemSearchResults(key) do
            local r = api.GetItemSearchResultInfo(key, i)
            if r and (r.buyoutAmount or 0) > 0 and not r.containsOwnerItem then
                lots[#lots + 1] = { unit = r.buyoutAmount, qty = 1, auctionID = r.auctionID,
                    variant = r.itemKey ~= nil and (r.itemKey.itemSuffix or 0) ~= 0 }
            end
        end
    end
    return lots
end

local step

local function finish(price, failed, lots)
    local a = asking
    if not a then return end
    asking = nil
    if not failed then answer(a.id, price) end
    count(a.run)
    if a.fn then a.fn(lots, a.commodity, failed and "timeout" or nil) end
    step()
end

-- One search at a time, only when the game says it takes one. An item the
-- client doesn't know yet, or a game that never answers, is given up on.
step = function()
    if not asking then
        asking = table.remove(queue, 1)
        if not asking then return end
        asking.at = GetTime()
    end
    local a = asking
    if a.sent then return end
    if not ns.ahOpen then queue, asking, ns.refreshing = {}, nil, nil; return end
    if GetTime() - a.at > 15 then return finish(nil, true) end
    local api = C_AuctionHouse
    local key = api.MakeItemKey(a.id)
    local info = api.GetItemKeyInfo(key)
    if not info or not api.IsThrottledMessageSystemReady() then
        C_Timer.After(0.25, function() if asking == a then step() end end)
        return
    end
    a.commodity, a.sent = info.isCommodity, true
    if not info.isCommodity and info.isEquipment then
        -- A cleared key: every level and suffix of a piece of gear answers it.
        a.key = { itemID = a.id, itemLevel = 0, itemSuffix = 0, battlePetSpeciesID = 0 }
        api.SendSellSearchQuery(a.key, priceSort(true), false)
    else
        a.key = key
        api.SendSearchQuery(key, priceSort(not info.isCommodity), false)
    end
    C_Timer.After(10, function() if asking == a then finish(nil, true) end end)
end

ns.Event("COMMODITY_SEARCH_RESULTS_UPDATED", function(id)
    local a = asking
    if a and a.sent and a.commodity and a.id == id then finish(read(id, nil, true), false, a.fn and readLots(id, nil, true)) end
end)
ns.Event("ITEM_SEARCH_RESULTS_UPDATED", function(key)
    local a = asking
    if a and a.sent and not a.commodity and type(key) == "table" and key.itemID == a.id then
        finish(read(a.id, key, false), false, a.fn and readLots(a.id, key, false))
    end
end)

-- One item's auctions, ahead of a refresh: fn(lots, commodity, reason).
function ns.Search(id, fn)
    table.insert(queue, 1, { id = id, fn = fn })
    step()
end

function ns.Refresh()
    if ns.refreshing or not ns.ahOpen then return end
    local ids = {}
    for _, e in ipairs(ns.List().items) do if not ns.Done(e) then ids[#ids + 1] = e.id end end
    if #ids == 0 then return end
    local run = { done = 0, total = #ids }
    ns.refreshing = run
    local AP = theirs()
    if AP then
        local ok = AP.Request(ids, function(id, price, _, reason)
            if price then live[id] = price
            elseif reason == "none" then live[id] = false end
            count(run)
        end)
        if not ok and ns.refreshing == run then ns.refreshing = nil end
        -- Never stuck on "Prices: 3 / 10" should an answer be lost.
        C_Timer.After(20 + 5 * #ids, function()
            if ns.refreshing == run then ns.refreshing = nil; ns.Changed() end
        end)
    else
        for _, id in ipairs(ids) do queue[#queue + 1] = { id = id, run = run } end
        step()
    end
    ns.Changed()
end

--------------------------------------------------------------------------------
-- The Auction House opens and closes
--------------------------------------------------------------------------------

ns.Event("AUCTION_HOUSE_SHOW", function()
    ns.ahOpen = true
    ns.Changed()
end)

ns.Event("AUCTION_HOUSE_CLOSED", function()
    ns.ahOpen = false
    live, queue = {}, {}
    asking, ns.refreshing, ns.target = nil, nil, nil
    ns.Changed()
end)

-- DaylightUI saw new prices (a scan, a search): its number is newer than ours.
if type(DaylightUI) == "table" and type(DaylightUI.On) == "function" then
    DaylightUI.On("AuctionPricesChanged", function()
        local AP = theirs()
        if AP then
            for id in pairs(live) do
                local price = AP.Last(id)
                if price then live[id] = price end
            end
        end
        ns.Changed()
    end)
end
