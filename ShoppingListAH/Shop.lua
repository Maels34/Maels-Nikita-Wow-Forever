-- Buying an entry without leaving the list.
--
-- The addon looks the item up and works out an offer (how many, for how much,
-- never over the entry's max price). The player's first click asks the game to
-- hold that price, the second one confirms the total shown: nothing is ever
-- bought without those two clicks. Once an item is bought the next one is
-- looked up, ready for the player's click.
--
--   ns.ShopStart(id, page, open)   id nil: the first entry left, then the next
--       ones. page: the frame it is bought from, open(id): shows the item's own
--       auctions, for gear that comes in several suffixes.
--   ns.ShopClick()   the main button, whatever it says at the time
--   ns.ShopSkip(), ns.ShopCancel()
--   ns.ShopLook(money) -> button text, button on, words, role   nil when idle
--
-- Phases: "search" -> "ready" -> "quoting" -> "quoted" -> "buying".

local _, ns = ...
local T = ns.T

local GAP = 0.4      -- seconds a new offer or total shows before it takes a click
local JUMP = 5       -- % the game's price may be over the one shown, as in the game's own window

local s              -- the offer under way

local function set(phase)
    s.phase, s.at = phase, GetTime()
    ns.Changed()
end

--------------------------------------------------------------------------------
-- Through DaylightUI's module when it runs the Auction House (it keeps one
-- request out at a time), else straight to the game.
-- search(id, fn(lots, commodity, reason)); lots: { unit, qty, auctionID, variant }
--------------------------------------------------------------------------------

local function daylight()
    local AH = ns.DaylightAH()
    if AH and AH.AH and AH.AH.IsOpen and AH.AH.IsOpen() and AH.Search and AH.Search.Item
        and AH.Buy and AH.Buy.Commodity and AH.Buy.Confirm and AH.Buy.Item and AH.Buy.Cancel then return AH end
end

local function search(id, fn)
    local AH = daylight()
    if not AH then return ns.Search(id, fn) end
    AH.Search.Item(id, function(_, reason, auctions)
        if not auctions then return fn(nil, nil, reason or "error") end
        local lots = {}
        for _, a in ipairs(auctions) do
            local n = (a.qty or 0) - (a.own or 0)
            if n > 0 and (a.unit or 0) > 0 then
                lots[#lots + 1] = { unit = a.unit, qty = n, auctionID = a.auctionID,
                    variant = type(a.key) == "string" and a.key:find(":", 1, true) ~= nil }
            end
        end
        fn(lots, auctions.commodity == true)
    end, { priority = true, refresh = AH.Search.Last and AH.Search.Last(id) ~= nil })
end

local onQuote, onDone

-- The game's answers, when nobody else handles them.
local function mine(...)
    if not (s and s.own) then return false end
    for i = 1, select("#", ...) do if s.phase == select(i, ...) then return true end end
    return false
end
ns.Event("COMMODITY_PRICE_UPDATED", function(_, total)
    if mine("quoting", "quoted") and s.commodity then onQuote(s, total) end
end)
ns.Event("COMMODITY_PRICE_UNAVAILABLE", function()
    if mine("quoting", "quoted") and s.commodity then onDone(s, false, "unavailable") end
end)
ns.Event("COMMODITY_PURCHASE_SUCCEEDED", function()
    if mine("buying") and s.commodity then onDone(s, true) end
end)
ns.Event("COMMODITY_PURCHASE_FAILED", function()
    if mine("buying") and s.commodity then onDone(s, false, "failed") end
end)
ns.Event("AUCTION_HOUSE_PURCHASE_COMPLETED", function(auctionID)
    if mine("buying") and s.auctionID == auctionID then onDone(s, true) end
end)
ns.Event("AUCTION_HOUSE_SHOW_ERROR", function()
    if mine("quoting", "buying") then onDone(s, false, "failed") end
end)

-- An answer that never comes: the offer isn't left hanging.
local function watch(me, phase, reason)
    C_Timer.After(12, function()
        if s == me and me.own and me.phase == phase then onDone(me, false, reason) end
    end)
end

local function drop(me)
    if not me.held then return end
    me.held = false
    if me.own then C_AuctionHouse.CancelCommoditiesPurchase() else
        local AH = ns.DaylightAH()
        if AH then AH.Buy.Cancel() end
    end
end

--------------------------------------------------------------------------------
-- The offer
--------------------------------------------------------------------------------

local begin

local function stop()
    local me = s
    s = nil
    if me and me.phase ~= "buying" then drop(me) end
    ns.Changed()
end

-- The next entry of a walk through the list, past the ones that couldn't be bought.
local function advance(me)
    local items, from = ns.List().items, 0
    for i, e in ipairs(items) do if e.id == me.id then from = i end end
    for k = 1, #items do
        local e = items[(from + k - 1) % #items + 1]
        if not ns.Done(e) and not me.passed[e.id] then return begin(e.id, me.page, me.open, me) end
    end
    stop()
    if #me.missed > 0 then ns.Say(T.PASSED:format(table.concat(me.missed, ", ")), "WARN") end
end

local function pass(me, why)
    if not me.walk then
        stop()
        return ns.Say(ns.Name(me.id) .. " : " .. why, "WARN")
    end
    me.passed[me.id] = true
    me.missed[#me.missed + 1] = ns.Name(me.id) .. " (" .. why .. ")"
    advance(me)
end

local function found(me, lots, commodity, reason)
    if s ~= me then return end
    if not lots then return pass(me, reason == "closed" and T.SHOP_CLOSED or T.NO_ANSWER) end
    if #lots == 0 then return pass(me, T.NONE_FOR_SALE) end
    local e = me.entry
    me.commodity, me.qty, me.total = commodity, 0, 0
    if commodity then
        for _, lot in ipairs(lots) do
            local n = math.min(lot.qty, me.left - me.qty)
            if n < 1 or e.max and lot.unit > e.max then break end
            me.qty, me.total = me.qty + n, me.total + n * lot.unit
        end
    else
        local best
        for _, lot in ipairs(lots) do
            -- Which suffix to get is the player's choice, on the item's own page.
            if lot.variant then
                local open = me.open
                stop()
                return open(me.id)
            end
            if not best or lot.unit < best.unit then best = lot end
        end
        if not e.max or best.unit <= e.max then
            me.qty, me.total, me.auctionID = 1, best.unit, best.auctionID
        end
    end
    if me.qty < 1 then return pass(me, T.BAR_ABOVE) end
    local AH = daylight()
    if AH and AH.Buy.Check then
        local high, pct = AH.Buy.Check(tostring(me.id), me.total / me.qty)
        me.dear = high and pct or nil
    end
    ns.said = nil   -- the words under the list are the offer's now
    set("ready")
end

begin = function(id, page, open, walk)
    local e = ns.Find(id)
    if not e then return stop() end
    local me = { id = id, entry = e, left = ns.Left(e), max = e.max, page = page, open = open,
        walk = walk and true or false, passed = walk and walk.passed or {}, missed = walk and walk.missed or {} }
    s = me
    set("search")
    search(id, function(...) found(me, ...) end)
end

local function again(me) begin(me.id, me.page, me.open, me.walk and me or nil) end

onQuote = function(me, total)
    if s ~= me then return end
    me.held = true
    if total * 100 > me.total * (100 + JUMP) or me.max and total > me.max * me.qty then
        drop(me)
        again(me)
        return ns.Say(T.PRICE_ROSE, "WARN")
    end
    if me.phase == "quoted" and me.quote == total then return end
    me.quote = total
    set("quoted")
end

onDone = function(me, ok, reason)
    if s ~= me then return end
    if ok then
        me.held = false
        ns.Say(T.BOUGHT:format(me.qty, ns.Name(me.id)), "GOOD")
        -- Next frame: by then the purchase is counted on the list.
        C_Timer.After(0, function()
            if s ~= me then return end
            if not me.page:IsVisible() then return stop() end
            if ns.Find(me.id) == me.entry and not ns.Done(me.entry) and ns.Left(me.entry) < me.left then again(me)
            elseif me.walk then
                me.passed[me.id] = true
                advance(me)
            else stop() end
        end)
        return
    end
    if reason == "canceled" then me.held = false return stop() end
    -- The purchase went out and nothing came back: it may have gone through.
    if me.phase == "buying" and (reason == "timeout" or reason == "closed" or reason == "error") then
        me.held = false
        stop()
        return ns.Say(T.LOST, "WARN")
    end
    drop(me)
    if reason == "closed" or not me.page:IsVisible() then return stop() end
    if reason == "timeout" then
        stop()
        return ns.Say(T.NO_ANSWER, "WARN")
    end
    again(me)
    ns.Say(reason == "expired" and T.EXPIRED or T.GONE, "WARN")
end

--------------------------------------------------------------------------------
-- The player's clicks
--------------------------------------------------------------------------------

function ns.ShopStart(id, page, open)
    if not ns.ahOpen or s and s.phase == "buying" then return end
    stop()
    if id then return begin(id, page, open) end
    for _, e in ipairs(ns.List().items) do
        if not ns.Done(e) then return begin(e.id, page, open, { passed = {}, missed = {} }) end
    end
end

local function afford(copper)
    local have = GetMoney()
    if issecretvalue and issecretvalue(have) then return true end
    return have >= copper
end

local function refused(why)
    if why == "expired" then return end   -- onDone has told already
    ns.Say(why == "gold" and T.NO_GOLD or T.BUSY, "WARN")
end

function ns.ShopClick()
    local me = s
    if not me or GetTime() - me.at < GAP then return end
    local AH = daylight()
    if me.phase == "ready" then
        if not afford(me.total) then return refused("gold") end
        -- Gear has a fixed price: nothing to hold, the second click buys.
        if not me.commodity then
            me.quote = me.total
            return set("quoted")
        end
        local unit = math.ceil(me.total / me.qty)
        me.own = AH == nil
        if AH then
            me.held = true
            set("quoting")
            local ok, why = AH.Buy.Commodity(me.id, me.qty, unit,
                function(_, total) onQuote(me, total) end,
                function(ok, reason) onDone(me, ok, reason) end)
            if not ok and s == me then
                me.held = false
                set("ready")
                refused(why)
            end
        else
            if not C_AuctionHouse.IsThrottledMessageSystemReady() then return refused("busy") end
            me.held = true
            set("quoting")
            watch(me, "quoting", "timeout")
            C_AuctionHouse.StartCommoditiesPurchase(me.id, me.qty, unit)
        end
    elseif me.phase == "quoted" then
        if not afford(me.quote) then return refused("gold") end
        ns.openItem = me.id   -- what Track counts gear on when the auction doesn't say
        me.own = AH == nil
        if AH then
            set("buying")
            local ok, why
            if me.commodity then ok, why = AH.Buy.Confirm(me.quote)
            else ok, why = AH.Buy.Item(me.auctionID, me.quote, function(done, reason) onDone(me, done, reason) end) end
            if not ok and s == me then
                if why == "noquote" then return again(me) end
                set("quoted")
                refused(why)
            end
        else
            if not C_AuctionHouse.IsThrottledMessageSystemReady() then return refused("busy") end
            if me.commodity then
                local left = C_AuctionHouse.GetQuoteDurationRemaining and C_AuctionHouse.GetQuoteDurationRemaining()
                if type(left) == "number" and left <= 0 then return onDone(me, false, "expired") end
            end
            set("buying")
            watch(me, "buying", "timeout")
            if me.commodity then C_AuctionHouse.ConfirmCommoditiesPurchase(me.id, me.qty)
            else C_AuctionHouse.PlaceBid(me.auctionID, me.quote) end
        end
    end
end

function ns.ShopSkip()
    local me = s
    if not me or me.phase == "buying" then return end
    s = nil
    drop(me)
    me.passed[me.id] = true
    advance(me)
end

function ns.ShopCancel()
    if s and s.phase ~= "buying" then stop() end
end

--------------------------------------------------------------------------------
-- What the list shows of it
--------------------------------------------------------------------------------

-- id, and whether a skip or a cancel would do something.
function ns.Shopping()
    if s then return s.id, s.phase ~= "buying", s.walk end
end

function ns.ShopLook(money)
    if not s then return end
    local name = ns.Name(s.id)
    local p = s.phase
    if p == "search" then return T.SHOP_SEARCH, false, name end
    if p == "quoting" then return T.SHOP_QUOTING, false, name end
    if p == "buying" then return T.SHOP_BUYING, false, name end
    local words, role = name .. " x" .. s.qty .. "  \194\183  " .. T.EACH:format(money(math.ceil((s.quote or s.total) / s.qty))), nil
    if s.dear then words, role = name .. "  \194\183  " .. T.DEAR:format(s.dear), "WARN" end
    if p == "ready" then return T.SHOP_BUY:format(s.qty, money(s.total)), true, words, role end
    return T.SHOP_CONFIRM:format(money(s.quote)), true, words, role
end

-- The list changed under the offer: removed, another list, another amount or
-- max price. The offer follows, or goes.
ns.On("Changed", function()
    if not s or s.phase == "buying" then return end
    if ns.Find(s.id) ~= s.entry or ns.Done(s.entry) then return stop() end
    if ns.Left(s.entry) ~= s.left or s.entry.max ~= s.max then
        local me = s
        drop(me)
        again(me)
    end
end)

ns.Event("AUCTION_HOUSE_CLOSED", function()
    if s and s.phase ~= "buying" then s = nil elseif s and s.own then s = nil end
end)
