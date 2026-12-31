-- Item names: what the player types, Shift-clicks or drops, turned into items.

local _, ns = ...
local T = ns.T

local GetInfo = (C_Item and C_Item.GetItemInfo) or GetItemInfo
local GetInstant = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant

-- DaylightUI's Auction House module, when it runs (its files, not a promised API).
function ns.DaylightAH()
    local DUI = DaylightUI
    if type(DUI) ~= "table" or type(DUI.GetModule) ~= "function" or type(DUI.AuctionPrices) ~= "table" then return nil end
    local mod = DUI:GetModule("AuctionHouse")
    return mod and type(mod.ns) == "table" and mod.ns or nil
end

--------------------------------------------------------------------------------
-- What the client knows of an item
--------------------------------------------------------------------------------

-- Lower case and without accents, to compare names: the game writes "Etoffe de
-- lin" and "Rouleau d'étoffe de soie", the player either way.
local PLAIN = {}
for plain, list in pairs({ a = "àâäáãÀÂÄÁÃ", c = "çÇ", e = "éèêëÉÈÊË", i = "îïíìÎÏÍÌ", n = "ñÑ", o = "ôöóòõÔÖÓÒÕ",
    u = "ûüùúÛÜÙÚ", oe = "œŒ", ["'"] = "’" }) do
    for char in list:gmatch("[\194-\244][\128-\191]*") do PLAIN[char] = plain end
end
function ns.Fold(name) return (name:gsub("[\194-\244][\128-\191]*", PLAIN):lower()) end

local waiting = {}

-- name, quality, icon. The name is nil until the client has the item; it is
-- asked for, and the pages repaint once it's there.
function ns.Info(id)
    local name, _, quality = GetInfo(id)
    local _, _, _, _, icon = GetInstant(id)
    if not name and not waiting[id] then
        waiting[id] = true
        if C_Item and C_Item.RequestLoadItemDataByID then C_Item.RequestLoadItemDataByID(id) end
    end
    return name, quality, icon
end

function ns.Name(id) return (ns.Info(id)) or T.ITEM_N:format(id) end

local function arrived(id)
    if not waiting[id] then return end
    waiting[id] = nil
    ns.Changed()
end
ns.Event("GET_ITEM_INFO_RECEIVED", arrived)
ns.Event("ITEM_DATA_LOAD_RESULT", arrived)

function ns.QualityColor(quality)
    if quality and C_Item and C_Item.GetItemQualityColor then
        local r, g, b = C_Item.GetItemQualityColor(quality)
        if r then return r, g, b end
    end
    return 1, 1, 1
end

-- Bind on pickup and quest items are never on sale.
local function unsellable(id)
    local bind = select(14, GetInfo(id))
    return bind == 1 or bind == 4
end

-- Adds an item for the player and says so.
function ns.AddFor(id, qty, max)
    if unsellable(id) then return ns.Say(T.SOULBOUND:format(ns.Name(id)), "WARN") end
    ns.Add(id, qty, max)
    ns.Say(T.ADDED:format(ns.Name(id), ns.List().name), "GOOD")
end

--------------------------------------------------------------------------------
-- A name to its item
--------------------------------------------------------------------------------

-- Without asking the server: an itemID, an item the client holds, one already
-- on a list, or one DaylightUI's scans have seen.
function ns.KnownID(name)
    name = ns.Trim(name)
    if name == "" then return nil end
    if name:match("^%d+$") then name = tonumber(name) end
    local id = GetInstant(name) or type(name) == "string" and GetInstant(ns.Fold(name))
    if type(id) == "number" then return id end
    if type(name) == "number" then return nil end
    local plain = ns.Fold(name)
    for _, list in ipairs(ns.Lists()) do
        for _, e in ipairs(list.items) do
            local known = GetInfo(e.id)
            if known and ns.Fold(known) == plain then return e.id end
        end
    end
    local AH = ns.DaylightAH()
    if AH and AH.BuyPage and AH.BuyPage.IndexFind then
        local ok, found = pcall(AH.BuyPage.IndexFind, name)
        if ok and type(found) == "number" then return found end
        ok, found = pcall(AH.BuyPage.IndexFind, plain)
        if ok and type(found) == "number" then return found end
    end
end

-- The names the Auction House has for some words: done(list of { id, name }),
-- done(nil) when it didn't answer.
local browsing
local function nameOfKey(itemKey)
    local info = C_AuctionHouse.GetItemKeyInfo(itemKey)
    return info and info.itemName or GetInfo(itemKey.itemID)
end

-- The results are item numbers: the client asks for the names it doesn't hold
-- and gets them a moment later. Read at once, an item never seen this session
-- was dropped, and looked like it wasn't on sale.
local NAME_WAIT = 3   -- seconds
local collect
collect = function(rows, words, done, since)
    if not rows then return done(nil) end
    since = since or GetTime()
    local late = GetTime() - since >= NAME_WAIT
    local out, seen, missing, exact = {}, {}, false, false
    for _, r in ipairs(rows or {}) do
        local key = r.itemKey
        if key and not seen[key.itemID] then
            seen[key.itemID] = true
            local name = nameOfKey(key)
            if name then
                exact = exact or ns.Fold(name) == words
                out[#out + 1] = { id = key.itemID, name = name }
            else
                missing = true
                ns.Info(key.itemID)   -- asks for it
                if late then out[#out + 1] = { id = key.itemID, name = ns.Name(key.itemID) } end
            end
        end
    end
    if missing and not exact and not late then
        return C_Timer.After(0.2, function() collect(rows, words, done, since) end)
    end
    done(out)
end

local function browseEnd(failed)
    local b = browsing
    if not b then return end
    browsing = nil
    collect(not failed and C_AuctionHouse.GetBrowseResults() or nil, b.words, b.done)
end
ns.Event("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED", function() browseEnd() end)
ns.Event("AUCTION_HOUSE_BROWSE_FAILURE", function() browseEnd(true) end)

-- As the game's own window asks: every quality ticked. Without them the server
-- finds nothing at all.
local QUALITIES = { PoorQuality = 6, CommonQuality = 7, UncommonQuality = 8, RareQuality = 9,
    EpicQuality = 10, LegendaryQuality = 11, ArtifactQuality = 12 }
local function queryOf(text)
    local filter, order = Enum and Enum.AuctionHouseFilter or {}, Enum and Enum.AuctionHouseSortOrder
    local q = { searchString = text, sorts = {}, filters = {} }
    for name, value in pairs(QUALITIES) do q.filters[#q.filters + 1] = filter[name] or value end
    table.sort(q.filters)
    if order and order.Price then q.sorts[1] = { sortOrder = order.Price, reverseSort = false } end
    return q
end

local function browse(text, done)
    local AH = ns.DaylightAH()
    if AH and AH.Browse and AH.Browse.Query then
        AH.Browse.Query(queryOf(text), function(rows) collect(rows, ns.Fold(text), done) end, "shoppinglist")
        return
    end
    local b = { done = done, words = ns.Fold(text) }
    browsing = b
    C_AuctionHouse.SendBrowseQuery(queryOf(text))
    C_Timer.After(10, function() if browsing == b then browseEnd(true) end end)
end

ns.PICK_MOST = 12

-- Adds what the player typed ("20 Linen Cloth"). choose(list, pick) lets them
-- pick when several names match; done(ok) says when the box can be emptied.
function ns.AddTyped(text, choose, done)
    local p = ns.ParseLine(text)
    if not p then return end
    done = done or function() end
    local id, qty = p.id, p.qty
    if not id then
        id = ns.KnownID(p.raw)
        if id then qty = 1 else id = ns.KnownID(p.name) end
    end
    if id then
        ns.AddFor(id, qty, p.max)
        return done(true)
    end
    if not ns.ahOpen then return ns.Say(T.AH_CLOSED, "WARN") end
    ns.Say(T.LOOKING:format(p.name))
    local plain = ns.Fold(p.name)
    local answered
    answered = function(list)
        if not list then return ns.Say(T.SEARCH_FAILED, "WARN") end
        -- Nothing with the accents typed: once more without them.
        if #list == 0 and plain ~= p.name:lower() and answered then
            local again = answered
            answered = nil
            return browse(plain, again)
        end
        for _, x in ipairs(list) do
            if ns.Fold(x.name) == plain then list = { x }; break end
        end
        if #list == 0 then return ns.Say(T.NOT_FOUND:format(p.name), "WARN") end
        if #list == 1 then
            ns.AddFor(list[1].id, qty, p.max)
            return done(true)
        end
        for i = #list, ns.PICK_MOST + 1, -1 do list[i] = nil end
        ns.Say(T.PICK_ONE)
        choose(list, function(x)
            ns.AddFor(x.id, qty, p.max)
            done(true)
        end)
    end
    browse(p.name, answered)
end

--------------------------------------------------------------------------------
-- Shift-click and drag, while a list page is on screen
--------------------------------------------------------------------------------

local pages = {}   -- the list pages (one per Auction House window)

local function onScreen()
    for _, p in ipairs(pages) do if p:IsVisible() then return true end end
    return false
end

local function chatOpen()
    if ChatFrameUtil and ChatFrameUtil.GetActiveWindow then return ChatFrameUtil.GetActiveWindow() ~= nil end
    return ChatEdit_GetActiveWindow ~= nil and ChatEdit_GetActiveWindow() ~= nil
end

if type(HandleModifiedItemClick) == "function" then
    hooksecurefunc("HandleModifiedItemClick", function(link)
        if type(link) ~= "string" or (issecretvalue and issecretvalue(link)) then return end
        if not onScreen() or not IsModifiedClick("CHATLINK") or chatOpen() then return end
        local id = tonumber(link:match("item:(%d+)"))
        if not id then return end
        ns.AddFor(id, 1)
        -- Shift-click also opens the game's stack splitter on a bag stack.
        C_Timer.After(0, function()
            if StackSplitFrame and StackSplitFrame:IsShown() then StackSplitFrame:Hide() end
        end)
    end)
end

-- Lays a catcher over a list page while the cursor holds an item. It is a child
-- of UIParent, not of the page: DaylightUI sends an item let go over its own
-- window to its Sell page.
function ns.DropZone(page)
    pages[#pages + 1] = page
    local zone = CreateFrame("Button", nil, UIParent)
    zone:SetAllPoints(page)
    zone:Hide()
    zone:RegisterForClicks("LeftButtonUp")
    local lit = zone:CreateTexture(nil, "OVERLAY")
    lit:SetAllPoints(zone)
    lit:SetColorTexture(1, 1, 1, 0.06)
    local function take()
        local kind, id = GetCursorInfo()
        if kind ~= "item" or type(id) ~= "number" then return end
        ClearCursor()
        zone:Hide()
        ns.AddFor(id, 1)
    end
    zone:SetScript("OnReceiveDrag", take)
    zone:SetScript("OnClick", take)
    local function sync()
        local on = page:IsVisible() and GetCursorInfo() == "item"
        if on then
            zone:SetFrameStrata(page:GetFrameStrata())
            zone:SetFrameLevel(math.min(9000, page:GetFrameLevel() + 200))
        end
        zone:SetShown(on)
    end
    ns.Event("CURSOR_CHANGED", sync)
    page:HookScript("OnShow", sync)
    page:HookScript("OnHide", sync)
end
