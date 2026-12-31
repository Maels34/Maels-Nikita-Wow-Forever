--------------------------------------------------------------------------------
-- Forever - Shopping List, by Maels Nikita
--
-- Named shopping lists inside the Auction House window, for WoW Forever.
--   Core.lua      the lists (saved account-wide), money and text formats
--   Names.lua     item names: resolving what the player types or drops
--   Prices.lua    unit prices (DaylightUI, Auctionator, or our own searches)
--   Track.lua     counts what is bought, whatever window it is bought from
--   Shop.lua      buying an entry from the list itself
--   Dialog.lua    the small text window (list name, import, export)
--   Drag.lua      dragging an entry onto another list
--   Daylight.lua  the "List" tab of DaylightUI's Auction House
--   Blizzard.lua  the "List" tab of Blizzard's Auction House
--
-- An entry is { id, want, got, max }: want = how many to buy (on top of what
-- is already owned), got = how many were bought since, max = the most to pay
-- for one, in copper (nil = no limit).
--
-- A recurring list (raid supplies) keeps its entries: recurring = true, runs =
-- times it was bought in full, last = when, counted = this round is in runs.
--------------------------------------------------------------------------------

local ADDON, ns = ...
local T = ns.T

--------------------------------------------------------------------------------
-- Callbacks between the files
--------------------------------------------------------------------------------

local callbacks = {}

function ns.On(name, fn)
    callbacks[name] = callbacks[name] or {}
    table.insert(callbacks[name], fn)
end

function ns.Fire(name, ...)
    for _, fn in ipairs(callbacks[name] or {}) do fn(...) end
end

-- Something shown changed: one repaint a frame, however many changes.
local pending = false
function ns.Changed()
    if pending then return end
    pending = true
    C_Timer.After(0, function()
        pending = false
        ns.Fire("Changed")
    end)
end

-- A sentence for the player, on whichever list page is open.
-- role: "GOOD", "WARN" or nil.
function ns.Say(text, role)
    ns.said = { text = text, role = role, at = GetTime() }
    ns.Changed()
    C_Timer.After(ns.SAY_FOR + 0.1, ns.Changed)
end
ns.SAY_FOR = 6

function ns.Said()
    local s = ns.said
    if s and GetTime() - s.at < ns.SAY_FOR then return s.text, s.role end
end

--------------------------------------------------------------------------------
-- Events
--------------------------------------------------------------------------------

local events = CreateFrame("Frame")
local handlers = {}
events:SetScript("OnEvent", function(_, event, ...)
    for _, fn in ipairs(handlers[event] or {}) do fn(...) end
end)

function ns.Event(event, fn)
    if not handlers[event] then
        handlers[event] = {}
        events:RegisterEvent(event)
    end
    table.insert(handlers[event], fn)
end

--------------------------------------------------------------------------------
-- Saved lists
--------------------------------------------------------------------------------

local db

local function newList(name) return { name = name, items = {} } end

function ns.LoadDB()
    -- The addon was called ShoppingListAH up to 1.2.3: its lists are taken over
    -- once, when that folder is still there to load them.
    if type(ForeverShoppingListDB) ~= "table" then
        local old = rawget(_G, "ShoppingListAHDB")
        ForeverShoppingListDB = type(old) == "table" and CopyTable(old) or {}
    end
    db = ForeverShoppingListDB
    db.lists = type(db.lists) == "table" and db.lists or {}
    db.prices = type(db.prices) == "table" and db.prices or {}
    if #db.lists == 0 then db.lists[1] = newList(T.FIRST_LIST) end
    if not db.lists[db.current or 0] then db.current = 1 end
    ns.db = db
end

ns.Event("ADDON_LOADED", function(name)
    if name == ADDON then ns.LoadDB() end
end)

function ns.Lists() return db.lists end
function ns.List() return db.lists[db.current] end
function ns.Current() return db.current end

function ns.PickList(i)
    if not db.lists[i] then return end
    db.current = i
    ns.target = nil
    ns.Changed()
end

local function trim(s) return (tostring(s or ""):gsub("^%s+", ""):gsub("%s+$", "")) end
ns.Trim = trim

function ns.AddList(name, recurring)
    name = trim(name)
    if name == "" then name = T.NEW_LIST end
    db.lists[#db.lists + 1] = newList(name)
    if recurring then ns.SetRecurring(#db.lists, true) end
    ns.PickList(#db.lists)
    return db.lists[#db.lists]
end

function ns.RenameList(i, name)
    name = trim(name)
    if name == "" or not db.lists[i] then return end
    db.lists[i].name = name
    ns.Changed()
end

function ns.SetRecurring(i, on)
    local list = db.lists[i]
    if not list then return end
    list.recurring = on or nil
    list.runs = list.runs or 0
    -- What is already bought when it becomes one isn't a round.
    list.counted = on and #list.items > 0 and ns.LeftIn(list) == 0 or nil
    ns.Changed()
end

function ns.ResetRuns(i)
    local list = db.lists[i]
    if not list then return end
    list.runs, list.last = 0, nil
    ns.Changed()
end

-- Everything is to buy again. A round counts when its last item is bought, not here.
function ns.Restart()
    local list = ns.List()
    for _, e in ipairs(list.items) do e.got = 0 end
    list.counted = nil
    ns.Changed()
end

-- Entries still to buy.
function ns.LeftIn(list)
    local n = 0
    for _, e in ipairs(list.items) do if not ns.Done(e) then n = n + 1 end end
    return n
end

-- The last item of a recurring list is in: once a round, whatever is added or
-- unticked after that.
local function countRun(list)
    if not list.recurring or list.counted or #list.items == 0 or ns.LeftIn(list) > 0 then return end
    list.counted, list.runs, list.last = true, (list.runs or 0) + 1, time()
end

-- "bought 3 times, last on 31/12/2026" for a recurring list.
function ns.RunsText(list)
    if (list.runs or 0) == 0 then return T.RUNS_NONE end
    return T.RUNS:format(list.runs, date(ns.FR and "%d/%m/%Y" or "%Y-%m-%d", list.last))
end

-- An entry goes to another list. There already: the amounts add up.
function ns.SendTo(e, i, copy)
    local to = db.lists[i]
    local mine, at = ns.Find(e.id)
    if not to or to == ns.List() or mine ~= e then return end
    if ns.Find(e.id, to) then
        ns.Add(e.id, ns.Done(e) and e.want or ns.Left(e), nil, false, to)
    else
        table.insert(to.items, { id = e.id, want = e.want, got = 0, max = e.max })
    end
    if not copy then
        table.remove(ns.List().items, at)
        if ns.target == e.id then ns.target = nil end
    end
    ns.Say((copy and T.COPIED or T.MOVED):format(ns.Name(e.id), to.name), "GOOD")
end

-- There is always one list left to add to.
function ns.DeleteList(i)
    if not db.lists[i] then return end
    table.remove(db.lists, i)
    if #db.lists == 0 then db.lists[1] = newList(T.FIRST_LIST) end
    if db.current > i or db.current > #db.lists then db.current = math.max(1, db.current - 1) end
    ns.target = nil
    ns.Changed()
end

--------------------------------------------------------------------------------
-- Entries of the current list
--------------------------------------------------------------------------------

function ns.Left(e) return math.max(0, e.want - e.got) end
function ns.Done(e) return e.got >= e.want end

function ns.Find(id, list)
    for i, e in ipairs((list or ns.List()).items) do
        if e.id == id then return e, i end
    end
end

-- qty more to buy. An item already bought in full starts over.
-- exact: qty is what's left to buy (a Craft Bench import), not an addition, so
-- importing twice doesn't double the list.
function ns.Add(id, qty, max, exact, list)
    if type(id) ~= "number" or id <= 0 then return end
    qty = math.max(1, math.floor(tonumber(qty) or 1))
    list = list or ns.List()
    local e = ns.Find(id, list)
    if not e then
        e = { id = id, want = qty, got = 0 }
        table.insert(list.items, e)
    elseif exact then
        e.want = e.got + qty
    elseif ns.Done(e) and not list.recurring then
        e.want, e.got = qty, 0
    else
        e.want = e.want + qty
    end
    if max then e.max = max end
    ns.Changed()
    return e
end

function ns.Remove(id)
    local _, i = ns.Find(id)
    if not i then return end
    table.remove(ns.List().items, i)
    if ns.target == id then ns.target = nil end
    ns.Changed()
end

function ns.SetWant(e, n)
    n = tonumber(n)
    if not n or n < 1 then return end
    e.want = math.floor(n)
    ns.Changed()
end

function ns.SetMax(e, copper)
    e.max = copper and copper > 0 and copper or nil
    ns.Changed()
end

function ns.SetDone(e, done)
    e.got = done and math.max(e.got, e.want) or 0
    countRun(ns.List())
    ns.Changed()
end

function ns.ClearDone()
    local items = ns.List().items
    for i = #items, 1, -1 do if ns.Done(items[i]) then table.remove(items, i) end end
    ns.Changed()
end

function ns.ClearAll()
    ns.List().items = {}
    ns.target = nil
    ns.Changed()
end

-- What's left first, what's done under it, each in the order it was added.
function ns.Rows()
    local out, done = {}, {}
    for _, e in ipairs(ns.List().items) do
        if ns.Done(e) then done[#done + 1] = e else out[#out + 1] = e end
    end
    for _, e in ipairs(done) do out[#out + 1] = e end
    return out
end

-- The next entry to buy after `id` (from the top without one), going round.
function ns.NextAfter(id)
    local items, from = ns.List().items, 0
    for i, e in ipairs(items) do if e.id == id then from = i end end
    for k = 1, #items do
        local e = items[(from + k - 1) % #items + 1]
        if e.id ~= id and not ns.Done(e) then return e end
    end
end

-- What was bought counts on the list being shopped.
function ns.Bought(id, qty)
    local e = ns.Find(id)
    if not e then return end
    e.got = e.got + qty
    countRun(ns.List())
    ns.Changed()
end

-- What is left to pay, and how many entries have no price.
function ns.Total()
    local sum, unknown, left = 0, 0, 0
    for _, e in ipairs(ns.List().items) do
        local n = ns.Left(e)
        if n > 0 then
            left = left + 1
            local unit = ns.Price(e.id)
            if unit then sum = sum + unit * n else unknown = unknown + 1 end
        end
    end
    return sum, unknown, left
end

-- How many of an item are owned: bags, bank and shared banks.
function ns.Owned(id)
    local count = C_Item and C_Item.GetItemCount or GetItemCount
    local n = count and count(id, true, false, true, true)
    if issecretvalue and issecretvalue(n) then return 0 end
    return tonumber(n) or 0
end

--------------------------------------------------------------------------------
-- Money, typed and written as plain letters: "1po 20pa", "1g20s", "35s"
--------------------------------------------------------------------------------

local COINS = {
    g = 10000, gp = 10000, gold = 10000, o = 10000, po = 10000, ["or"] = 10000,
    s = 100, sp = 100, silver = 100, a = 100, ag = 100, ar = 100, pa = 100, argent = 100,
    c = 1, cp = 1, cu = 1, copper = 1, pc = 1, cuivre = 1, b = 1, pb = 1, bronze = 1,
}

-- nil when it isn't a price. A lone number is gold; one after a coin is the
-- coin under it ("1g20" = 1 gold 20 silver). Without coins the numbers are gold,
-- silver, copper in that order, whatever is between them: "3.2.1", "3,2,1", "3 2 1".
function ns.ReadMoney(text)
    text = trim(text):lower():gsub(",", ".")
    if text == "" then return nil end
    if text:match("^[%d%.%s]+$") then
        local sum, worth = 0, 10000
        for n in text:gmatch("%d+") do
            if worth < 1 then return nil end
            sum, worth = sum + tonumber(n) * worth, worth / 100
        end
        return worth < 10000 and math.floor(sum + 0.5) or nil
    end
    local sum, last, rest = 0, nil, text
    while rest ~= "" do
        local num, unit, after = rest:match("^(%d+%.?%d*)%s*(%a*)%s*(.*)$")
        local n = tonumber(num)
        if not n then return nil end
        local worth
        if unit ~= "" then worth = COINS[unit]
        elseif last then worth = last / 100
        else worth = 10000 end
        if not worth or worth < 1 then return nil end
        sum, last, rest = sum + n * worth, worth, after
    end
    return math.floor(sum + 0.5)
end

function ns.PlainMoney(copper)
    copper = math.floor(copper or 0)
    local g, s, c = math.floor(copper / 10000), math.floor(copper / 100) % 100, copper % 100
    local out = {}
    if g > 0 then out[#out + 1] = g .. (ns.FR and "po" or "g") end
    if s > 0 then out[#out + 1] = s .. (ns.FR and "pa" or "s") end
    if c > 0 or #out == 0 then out[#out + 1] = c .. (ns.FR and "pc" or "c") end
    return table.concat(out, " ")
end

--------------------------------------------------------------------------------
-- A list as text, to share it. One line per item: "20 x Name [itemID] max 1po"
--------------------------------------------------------------------------------

function ns.Export(list)
    list = list or ns.List()
    local out = { "# " .. list.name }
    for _, e in ipairs(list.items) do
        local n = ns.Left(e)
        local line = string.format("%d x %s [%d]", n > 0 and n or e.want, ns.Name(e.id), e.id)
        if e.max then line = line .. " max " .. ns.PlainMoney(e.max) end
        out[#out + 1] = line
    end
    return table.concat(out, "\n")
end

-- { raw, name, id, qty, max } of one typed line. raw is the line whole: an
-- item's own name can start with a number ("10 Pound Mud Snapper"), so it is
-- looked up first.
function ns.ParseLine(line)
    line = trim(line):gsub("\195\151", "x")
    if line == "" then return nil end
    local out = { raw = line, qty = 1 }
    local before, price = line:match("^(.-)%s+[mM][aA][xX]%s+([%d][%w%s%.,]*)$")
    if before then
        local max = ns.ReadMoney(price)
        if max then line, out.max = before, max end
    end
    out.id = tonumber(line:match("item:(%d+)") or line:match("%[(%d+)%]"))
    line = trim(line:gsub("%s*%[%d+%]", ""))
    local qty, name = line:match("^(%d+)%s*[xX]?%s+(.+)$")
    if not qty then name, qty = line:match("^(.-)%s+[xX]%s*(%d+)$") end
    if qty then line, out.qty = trim(name), math.max(1, tonumber(qty)) end
    out.name = line
    return out
end

function ns.ParseList(text)
    local out = { lines = {} }
    for line in tostring(text or ""):gmatch("[^\r\n]+") do
        local title = line:match("^%s*#%s*(.-)%s*$")
        if title then
            if title ~= "" then out.name = title end
        else
            out.lines[#out.lines + 1] = ns.ParseLine(line)
        end
    end
    return out
end

-- Makes a new list from a text. Lines naming an item nobody knows are said.
function ns.Import(text)
    local parsed = ns.ParseList(text)
    if #parsed.lines == 0 then return 0 end
    local list, n, missed = newList(parsed.name or T.IMPORTED), 0, {}
    for _, p in ipairs(parsed.lines) do
        local id, qty = p.id, p.qty
        if not id then
            id = ns.KnownID(p.raw)
            if id then qty = 1 else id = ns.KnownID(p.name) end
        end
        if id then
            ns.Add(id, qty, p.max, false, list)
            n = n + 1
        else
            missed[#missed + 1] = p.name
        end
    end
    if n > 0 then
        db.lists[#db.lists + 1] = list
        ns.PickList(#db.lists)
    end
    if #missed > 0 then ns.Say(T.IMPORT_MISSED:format(table.concat(missed, ", ")), "WARN")
    else ns.Say(T.IMPORT_DONE:format(n), "GOOD") end
    return n
end

--------------------------------------------------------------------------------
-- Craft Bench: the materials its crafting list still misses
--------------------------------------------------------------------------------

function ns.HasBench()
    return type(CraftBench) == "table" and type(CraftBench.Plan) == "function" and type(CraftBenchDB) == "table"
end

function ns.ImportBench()
    if not ns.HasBench() then return 0 end
    local CB, saved, n = CraftBench, CraftBenchDB, 0
    local ok, plan = pcall(function()
        if not CB.LoadRecipes() then return nil end
        local entries = {}
        for _, e in ipairs(saved.list or {}) do
            local r = CB.recipes[e.id]
            -- The bench shows one profession's crafts in that mode: same here.
            if r and (saved.listMode ~= "prof" or r.prof == saved.prof) then entries[#entries + 1] = e end
        end
        return CB.Plan(entries, saved.useInv)
    end)
    if ok and plan then
        local ids = {}
        for id, need in pairs(plan.agg) do
            if id > 0 and need.buy > 0 and need.how ~= "vendor" then ids[#ids + 1] = id end
        end
        table.sort(ids)
        for _, id in ipairs(ids) do ns.Add(id, math.ceil(plan.agg[id].buy), nil, true) end
        n = #ids
    end
    if n > 0 then ns.Say(T.IMPORT_DONE:format(n), "GOOD") else ns.Say(T.BENCH_NONE, "WARN") end
    return n
end

--------------------------------------------------------------------------------
-- For other addons (Craft Bench's on-screen list sends its materials here)
--------------------------------------------------------------------------------

ForeverShoppingList = {}
ShoppingListAH = ForeverShoppingList   -- its former name, which Craft Bench 1.18 calls

-- Sets what is left to buy of an item in the current list to qty (sending it
-- twice doesn't double it). Returns the list's name, or nil when it can't.
function ForeverShoppingList.Add(id, qty)
    if not db or not ns.Add(id, qty, nil, true) then return nil end
    return ns.List().name
end
