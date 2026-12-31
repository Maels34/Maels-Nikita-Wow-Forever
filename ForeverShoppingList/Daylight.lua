-- The "List" tab of DaylightUI's Auction House, left of Buy, and the bar under
-- the Buy tab's results that walks through the list.
--
-- No DaylightUI file is changed: the page is made of its own window pieces, so
-- it looks and moves like the tabs beside it. It reaches past the documented
-- API, so an update can break it. What it uses:
--   DaylightUI:GetModule("AuctionHouse").ns   Window (TABS, Build, ShowTab, frame),
--     BuyPage (page, state, Run, Opened, SetAmount, PaintFooter, RowMenu, Suggest)
--   DaylightUI.Win (Parts: Stack, Table, Footer, Rule, ItemIcon), Style, Widgets
-- When one is missing the tab stays away and the rest of the addon works.

local ADDON, ns = ...
local T = ns.T

local DUI = DaylightUI
if type(DUI) ~= "table" or type(DUI.API) ~= "table" or type(DUI.GetModule) ~= "function" then return end
local module = DUI:GetModule("AuctionHouse")
local AH = module and module.ns
local Win, Style, W = DUI.Win, DUI.Style, DUI.Widgets
local Parts = Win and Win.Parts
if not (type(AH) == "table" and AH.Window and AH.Window.TABS and AH.Window.Build and AH.BuyPage and AH.BuyPage.state
    and Style and W and Parts and Parts.Table and Parts.Stack and Parts.Footer) then return end
local me = DUI.API.For(ADDON)
if not (me and me.Hook and me.Wrap) then return end

local Main, BP = AH.Window, AH.BuyPage
local S = BP.state
local INK = Style.INK

local TAB = "shoppinglist"
local LEFT_W = 250        -- the Buy tab's left pane is as wide
local ICON, ICON_X = 28, 44
local BAR_H = 30
local CHECK = "|TInterface\\RaidFrame\\ReadyCheck-Ready:13|t "

table.insert(Main.TABS, 1, { id = TAB, text = T.TAB })

local page, bar

local function money(copper) return W.Money(copper, { pad = true }) end
local function icon(name) return DUI.MEDIA .. name end

--------------------------------------------------------------------------------
-- Buying: the Buy tab opens on the item, its own buttons do the rest
--------------------------------------------------------------------------------

local ours = false   -- our own search is starting, not the player's

local function openItem(id)
    local name = ns.Info(id)
    if not (name and ns.ahOpen and Main.frame) then return end
    ns.target = id
    Main.ShowTab("buy")
    BP.page.box:SetText(name)
    ours = true
    BP.Run({ text = name }, id)
    ours = false
    ns.Changed()
end

local function openNext(after)
    local e = ns.NextAfter(after)
    if e then openItem(e.id) end
end

-- The player searched something else: the walk through the list is over.
-- "Search again" and a changed filter run the same words: it goes on.
me.Hook(BP, "Run", function(q)
    if not ours and ns.target and not (q and q.text == ns.Info(ns.target)) then
        ns.target = nil
        ns.Changed()
    end
end)

-- The amount box starts at what the list still wants, up to what is on sale at
-- the max price. It follows as more price pages come in, until the player
-- types an amount of their own.
local preset
me.Hook(BP, "Opened", function(d)
    if S.open ~= d or not d.commodity or d.itemID ~= ns.target then return end
    local e = ns.Find(d.itemID)
    if not e or ns.Done(e) then return end
    if S.amountSet and not (preset and preset.d == d and preset.n == S.amount) then return end
    local n = 0
    for _, s in ipairs(d.steps or {}) do
        if not e.max or (s.unit and s.unit <= e.max) then n = n + math.max(0, s.qty - (s.own or 0)) end
    end
    n = math.min(n, ns.Left(e))
    if n < 1 then return end
    BP.SetAmount(n)
    preset = { d = d, n = S.amount }
end)

--------------------------------------------------------------------------------
-- The bar over the Buy tab's footer
--------------------------------------------------------------------------------

local function filtersOn()
    local f = S.filters
    return f.minLevel or f.maxLevel or f.usable or f.maxPrice or BP.FiltersChanged() > 0
end

local function buildBar()
    local right, foot = BP.page.right, BP.page.foot.frame
    bar = CreateFrame("Frame", nil, right)
    bar:SetPoint("BOTTOMLEFT", foot, "TOPLEFT", 0, 12)
    bar:SetPoint("BOTTOMRIGHT", foot, "TOPRIGHT", 0, 12)
    bar:SetHeight(BAR_H - 4)
    bar.line = Parts.Rule(bar)
    bar.line:SetPoint("TOPLEFT", 0, 0)
    bar.line:SetPoint("TOPRIGHT", 0, 0)
    bar.back = W.Link(bar, Style.SIZE.small)
    bar.back.SetLabel(T.BAR_BACK)
    bar.back:SetPoint("RIGHT", 0, 0)
    bar.back:SetScript("OnClick", function() Main.ShowTab(TAB) end)
    bar.next = W.Link(bar, Style.SIZE.small)
    bar.next.SetLabel(T.BAR_NEXT)
    bar.next:SetPoint("RIGHT", bar.back, "LEFT", -18, 0)
    bar.next:SetScript("OnClick", function() openNext(bar.id) end)
    bar.add = W.Link(bar, Style.SIZE.small)
    bar.add.SetLabel(T.BAR_ADD)
    bar.add:SetPoint("RIGHT", bar.back, "LEFT", -18, 0)
    bar.add:SetScript("OnClick", function() if bar.id then ns.AddFor(bar.id, 1) end end)
    bar.text = Style.Text(bar, Style.SIZE.small, "LEFT")
    bar.text:SetWordWrap(false)
    bar.text:SetPoint("LEFT", 0, 0)
    bar:Hide()
end

local function paintBar()
    if not (BP.page and BP.page.foot and BP.page.table) then return end
    if not bar then buildBar() end
    local open = S.open
    local id = open and open.itemID or ns.target
    if type(id) ~= "number" then id = nil end
    ns.openItem = id
    local shown = id ~= nil
    if shown ~= bar:IsShown() then
        bar:SetShown(shown)
        BP.page.table:Place(0, BP.FOOT + (shown and BAR_H or 0))   -- the results end above the bar
    end
    if not shown then return end
    bar.id = id
    local e = ns.Find(id)
    local text = Parts.Hex(INK.VALUE) .. ns.Name(id) .. "|r  "
    local role = "LABEL"
    if not e then
        text = text .. T.BAR_NOT_IN:format(ns.List().name)
    elseif ns.Done(e) then
        text, role = text .. T.BAR_DONE, "GOOD"
    else
        text = text .. T.BAR_LEFT:format(ns.Left(e), e.want)
        local price = open and open.unit or ns.Price(id)
        if e.max and price and price > e.max then
            text, role = text .. "  \194\183  " .. T.BAR_ABOVE, "WARN"
        elseif not open and not S.running and #S.rows == 0 and filtersOn() then
            text, role = text .. "  \194\183  " .. T.BAR_FILTERS, "WARN"
        end
    end
    bar.text:SetText(text)
    Style.InkText(bar.text, role)
    bar.add:SetShown(not e)
    local more = e ~= nil and ns.NextAfter(id) ~= nil
    bar.next:SetShown(more)
    bar.text:SetPoint("RIGHT", not e and bar.add or more and bar.next or bar.back, "LEFT", -12, 0)
end
me.Hook(BP, "PaintFooter", paintBar)

-- A result's right-click menu gets "Add to the list" under the favorites.
local menuRow
me.Wrap(BP, "RowMenu", function(original, d, owner)
    menuRow = type(d.itemID) == "number" and d.itemID or nil
    original(d, owner)
    menuRow = nil
end)
me.Wrap(W, "OpenMenu", function(original, owner, keys, values, current, onPick, ...)
    local id = menuRow
    if not id then return original(owner, keys, values, current, onPick, ...) end
    menuRow = nil
    local k, v = {}, { [ADDON] = T.BAR_ADD }
    for i, key in ipairs(keys) do k[i], v[key] = key, values[key] end
    k[#k + 1] = ADDON
    return original(owner, k, v, current, function(key)
        if key == ADDON then ns.AddFor(id, 1) elseif onPick then onPick(key) end
    end, ...)
end)

--------------------------------------------------------------------------------
-- Left pane: the lists and the tools
--------------------------------------------------------------------------------

local function listMenu(i, owner)
    local again = ns.Lists()[i].recurring
    W.OpenMenu(owner, again and { "rename", "export", "recurring", "reset", "delete" } or { "rename", "export", "recurring", "delete" },
        { rename = T.RENAME, export = T.EXPORT, recurring = again and T.MAKE_SIMPLE or T.MAKE_RECURRING,
            reset = T.RESET_RUNS, delete = T.DELETE }, nil, function(key)
            if key == "rename" then ns.AskRename(true, i)
            elseif key == "export" then ns.ShowExport(true, i)
            elseif key == "recurring" then ns.SetRecurring(i, not again)
            elseif key == "reset" then ns.ResetRuns(i)
            elseif key == "delete" then ns.DeleteList(i) end
        end, nil, { atCursor = true, confirm = { delete = true, reset = true } })
end

local function fillLeft()
    local stack = page.stack
    local at = stack:Scrolled()
    stack:Begin()
    stack:Section(T.MY_LISTS, { value = tostring(#ns.Lists()) })
    page.listRows = {}
    for i, list in ipairs(ns.Lists()) do
        local left = ns.LeftIn(list)
        local on = i == ns.Current()
        local row = stack:Row({ id = "list:" .. i, color = on and { Style.Pop() } or INK.TEXT,
            text = list.name .. (left > 0 and ("  " .. Parts.Hex(INK.LABEL) .. left .. "|r") or "")
                .. (list.recurring and ("  " .. Parts.Hex(INK.GOOD) .. "\195\151" .. (list.runs or 0) .. "|r") or ""),
            icon = list.recurring and icon("ui-reset.png") or nil, iconColor = INK.LABEL,
            onClick = function() ns.PickList(i) end,
            onRightClick = function(b) listMenu(i, b) end })
        page.listRows[i] = row
        row.picked = on
        row.Lit(false)
    end
    local function tool(id, text, picture, onClick)
        local row = stack:Row({ id = id, text = text, icon = picture and icon(picture), iconColor = INK.LABEL, onClick = onClick })
        row.picked = false
        row.Lit(false)
    end
    tool("new", T.NEW_LIST, "ui-plus.png", function() ns.AskNewList(true) end)
    tool("newagain", T.NEW_RECURRING, "ui-reset.png", function() ns.AskNewList(true, true) end)
    stack:Section(T.TOOLS)
    if ns.HasBench() then tool("bench", T.IMPORT_BENCH, nil, ns.ImportBench) end
    tool("import", T.IMPORT_TEXT, nil, function() ns.AskImport(true) end)
    tool("export", T.EXPORT, nil, function() ns.ShowExport(true) end)
    tool("rename", T.RENAME, nil, function() ns.AskRename(true, ns.Current()) end)
    stack:End()
    stack:ScrollTo(at)
end

--------------------------------------------------------------------------------
-- Right pane: the entries
--------------------------------------------------------------------------------

local COLS = {
    { id = "name", text = T.COL_ITEM, fill = true },
    { id = "want", text = T.COL_WANT, width = 52, justify = "RIGHT" },
    { id = "got", text = T.COL_GOT, width = 46, justify = "RIGHT" },
    { id = "own", text = T.COL_OWN, width = 48, justify = "RIGHT" },
    { id = "unit", text = T.COL_UNIT, width = 92, justify = "RIGHT" },
    { id = "max", text = T.COL_MAX, width = 98, justify = "RIGHT" },
    { id = "total", text = T.COL_TOTAL, width = 96, justify = "RIGHT" },
    { id = "drop", text = "", width = 22, justify = "RIGHT" },
}
local CELLS = { "got", "own", "unit", "total" }

-- A box in a row: Enter or leaving it saves, Escape puts back what was there.
local function rowBox(b, opts, save)
    local e = W.Input(b, opts)
    e:SetFrameLevel(b:GetFrameLevel() + 3)
    e:SetScript("OnEscapePressed", function(self)
        self:SetText(self.was or "")
        self:ClearFocus()
    end)
    e:HookScript("OnEditFocusLost", function(self)
        local text = self:GetText() or ""
        if self.entry and text ~= self.was then save(self, self.entry, text) end
    end)
    return e
end

local function setBox(e, entry, text)
    if e.entry ~= entry then
        if e:HasFocus() then e:ClearFocus() end   -- saves to the entry it was on
        e.entry = entry
    elseif e:HasFocus() then
        return
    end
    e.was = text
    e:SetText(text)
end

local function makeRow(b)
    ns.Draggable(b, function() return page.listRows, page.left end)
    Parts.ItemIcon(b, ICON)
    b.name = Style.Text(b, Style.SIZE.body, "LEFT")
    b.name:SetWordWrap(false)
    b.cells = {}
    for _, id in ipairs(CELLS) do
        local fs = Style.Text(b, Style.SIZE.body, "RIGHT")
        fs:SetWordWrap(false)
        b.cells[id] = fs
    end
    b.want = rowBox(b, { numeric = true, justify = "CENTER", maxLetters = 5, height = 24 }, function(_, entry, text)
        ns.SetWant(entry, text)
        ns.Changed()
    end)
    b.max = rowBox(b, { justify = "RIGHT", height = 24, hint = "\226\128\147" }, function(_, entry, text)
        local copper = ns.ReadMoney(text)
        if ns.Trim(text) ~= "" and not copper then ns.Say(T.BAD_PRICE, "WARN") else ns.SetMax(entry, copper) end
        ns.Changed()
    end)
    b.max:HookScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(T.COL_MAX)
        GameTooltip:AddLine(T.MAX_HELP, 1, 1, 1, true)
        GameTooltip:AddLine(T.MAX_FORMAT, 0.7, 0.7, 0.7, true)
        GameTooltip:Show()
    end)
    b.max:HookScript("OnLeave", function() GameTooltip:Hide() end)
    b.drop = W.IconButton(b, "ui-close.png", T.REMOVE, function() ns.Remove(b.entry.id) end)
    b.drop:SetFrameLevel(b:GetFrameLevel() + 3)
end

local function place(b, region, col)
    region:ClearAllPoints()
    region:SetPoint("RIGHT", b, "LEFT", col.x + col.w, 0)
    region:SetWidth(math.max(1, col.w))
end

local function fillRow(b, d, cols)
    local e = d.entry
    b.entry = e
    b.drop:ClearAllPoints()
    b.drop:SetPoint("RIGHT", b, "LEFT", cols.drop.x + cols.drop.w, 0)
    if Parts.PickLine then Parts.PickLine(b, ns.Shopping() == e.id) end   -- the one being bought
    local done = ns.Done(e)
    local name, quality, picture = ns.Info(e.id)
    local c = cols.name
    b.edge:ClearAllPoints()
    b.edge:SetPoint("LEFT", b, "LEFT", c.x + 4, 0)
    Parts.FitItemIcon(b)
    local r, g, bl = Parts.SetItemIcon(b, picture, quality)
    b.icon:SetDesaturated(done)
    b.name:ClearAllPoints()
    b.name:SetPoint("LEFT", b, "LEFT", c.x + ICON_X, 0)
    b.name:SetWidth(math.max(1, c.w - ICON_X))
    b.name:SetText((done and CHECK or "") .. (name or T.ITEM_N:format(e.id)))
    if done or not name then Style.InkText(b.name, "OFF") else b.name:SetTextColor(r, g, bl) end

    for _, id in ipairs(CELLS) do place(b, b.cells[id], cols[id]) end
    place(b, b.want, cols.want)
    place(b, b.max, cols.max)
    setBox(b.want, e, tostring(e.want))
    setBox(b.max, e, e.max and ns.PlainMoney(e.max) or "")

    local x = b.cells
    x.got:SetText(tostring(e.got))
    Style.InkText(x.got, done and "GOOD" or e.got > 0 and "VALUE" or "LABEL")
    x.own:SetText(tostring(ns.Owned(e.id)))
    Style.InkText(x.own, "LABEL")
    local unit, none = ns.Price(e.id)
    x.unit:SetText(unit and money(unit) or none and T.NONE_UP or "\226\128\147")
    if done then Style.InkText(x.unit, "OFF")
    elseif unit and e.max then Style.InkText(x.unit, unit <= e.max and "GOOD" or "BAD")
    else Style.InkText(x.unit, unit and "VALUE" or "LABEL") end
    -- The coins' digits come colored: a price judged against a max shows plain
    -- digits in the verdict's own color.
    if unit and e.max and not done then x.unit:SetText(W.Money(unit, { pad = true, color = false })) end
    x.total:SetText(unit and not done and money(unit * ns.Left(e)) or "")
    Style.InkText(x.total, "VALUE")
end

local function rowMenu(e, owner)
    local done = ns.Done(e)
    W.OpenMenu(owner, done and { "search", "done", "remove" } or { "buy", "search", "done", "remove" }, { buy = T.BUY_ITEM, search = T.SEARCH_ITEM,
        done = done and T.MARK_TODO or T.MARK_DONE, remove = T.REMOVE }, nil, function(key)
            if key == "buy" then ns.ShopStart(e.id, page.right, openItem)
            elseif key == "search" then openItem(e.id)
            elseif key == "done" then ns.SetDone(e, not done)
            elseif key == "remove" then ns.Remove(e.id) end
        end, nil, { atCursor = true })
end

-- "20 lin": the count is kept, the name after it is completed.
local function suggest(text)
    local before, rest = text:match("^(%s*%d+%s*[xX]?%s+)(.+)$")
    local list = rest and BP.Suggest(rest)
    if not (list and #list > 0) then return BP.Suggest(text) end
    for _, s in ipairs(list) do s.from, s.to = s.from + #before, #text end
    return list
end

local function submit(box)
    ns.AddTyped(box:GetText() or "", function(list, pick)
        local keys, values = {}, {}
        for i, x in ipairs(list) do keys[i], values[i] = i, x.name end
        W.OpenMenu(box, keys, values, nil, function(i) pick(list[i]) end)
    end, function() box:SetText("") end)
end

local function build(p)
    page = p
    local left = CreateFrame("Frame", nil, p)
    left:SetPoint("TOPLEFT", 0, 0)
    left:SetPoint("BOTTOMLEFT", 0, 0)
    left:SetWidth(LEFT_W)
    local rule = Parts.Rule(left, true)
    rule:SetPoint("TOPLEFT", left, "TOPRIGHT", 0, -12)
    rule:SetPoint("BOTTOMLEFT", left, "BOTTOMRIGHT", 0, 12)
    local right = CreateFrame("Frame", nil, p)
    right:SetPoint("TOPLEFT", LEFT_W + 1, 0)
    right:SetPoint("BOTTOMRIGHT", 0, 0)
    p.left, p.right = left, right
    right:SetScript("OnHide", ns.ShopCancel)   -- a held price would block the Buy tab
    p.stack = Parts.Stack(left, { top = 12, bottom = 12 })

    local box = W.Input(right, { search = true, hint = T.ADD_HINT })
    box:SetPoint("TOPLEFT", Parts.EDGE, -BP.BOX_TOP)
    -- Click again to confirm, as everywhere in DaylightUI.
    p.clear = W.Button(right, T.CLEAR_ALL, 26)
    W.Confirm(p.clear, T.CLEAR_ALL, ns.ClearAll)
    p.clear.FitWidth(90)
    p.clear:SetPoint("RIGHT", right, "TOPRIGHT", -Parts.EDGE, -BP.BOX_TOP - 13)
    box:SetPoint("RIGHT", p.clear, "LEFT", -10, 0)
    -- Before W.Complete: with its list open Enter fills the name in, then adds.
    box:SetScript("OnEnterPressed", submit)
    p.box, p.complete = box, W.Complete(box, suggest)

    p.table = Parts.Table(right, { head = COLS, top = BP.FILTER_TOP, bottom = BP.FOOT,
        rowHeight = { line = Parts.LINE }, make = { line = makeRow }, fill = { line = fillRow },
        onClick = function(row, d, _, button)
            if button == "RightButton" then rowMenu(d.entry, row)
            elseif ns.Done(d.entry) then openItem(d.entry.id)
            else ns.ShopStart(d.entry.id, page.right, openItem) end
        end,
        onEnter = function(row, d)
            GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
            GameTooltip:SetItemByID(d.entry.id)
            GameTooltip:Show()
        end,
        onLeave = function(row) if GameTooltip:IsOwned(row) then GameTooltip:Hide() end end,
        padMore = function(d) return function(row) rowMenu(d.entry, row) end end,
    })

    p.foot = Parts.Footer(right)
    p.stat = Style.Text(p.foot.frame, Style.SIZE.small, "CENTER")
    p.stat:SetWordWrap(false)
    p.note = Style.Text(right, Style.SIZE.body, "CENTER")
    Style.InkText(p.note, "LABEL")
    p.note:SetPoint("CENTER", p.table.view, "CENTER", 0, 0)
    p.note:SetWidth(420)
    p.note:SetText(T.EMPTY)
    ns.DropZone(p)
end

local function fillFoot()
    local sum, unknown, left = ns.Total()
    local total = #ns.List().items
    local run = ns.refreshing
    page.clear.SetOff(total == 0)
    local label, on, words, tone = ns.ShopLook(money)
    if label then
        local _, free, walk = ns.Shopping()
        local slots = { { text = label, primary = true, off = not on, onClick = ns.ShopClick },
            { text = T.STOP, beside = true, off = not free, onClick = ns.ShopCancel } }
        if walk then slots[3] = { text = T.SKIP, beside = true, off = not free, onClick = ns.ShopSkip } end
        -- Footer:Set places the last button first: hung on the one before it while
        -- that one still hangs on it (the idle layout), the game refuses.
        for _, b in ipairs(page.foot.buttons) do b:ClearAllPoints() end
        page.foot:Set(slots)
        local said, role = ns.Said()
        page.stat:ClearAllPoints()
        page.stat:SetPoint("LEFT", page.foot.buttons[#slots], "RIGHT", 10, 0)
        page.stat:SetPoint("RIGHT", 0, 0)
        page.stat:SetText(said or words)
        return Style.InkText(page.stat, said and role or tone or "VALUE")
    end
    local started = false
    for _, e in ipairs(ns.List().items) do started = started or e.got > 0 end
    page.foot:Set({
        { text = T.BUY_NEXT, primary = true, off = left == 0 or not ns.ahOpen, onClick = function() ns.ShopStart(nil, page.right, openItem) end },
        { text = run and T.REFRESHING:format(run.done, run.total) or T.REFRESH,
            off = run ~= nil or left == 0 or not ns.ahOpen, onClick = ns.Refresh },
        -- A recurring list keeps its items: they go back to "to buy" instead.
        ns.List().recurring and { text = T.RESTART, off = not started, onClick = ns.Restart }
            or { text = T.CLEAR_DONE, off = left == total, onClick = ns.ClearDone },
    })
    local text, role = ns.Said()
    if not text and total > 0 then
        if left == 0 then text, role = ns.List().recurring and ns.RunsText(ns.List()) or T.ALL_DONE, "GOOD"
        elseif unknown > 0 then text = T.LEFT_PARTIAL:format(money(sum), unknown)
        else text = T.LEFT_TOTAL:format(money(sum)) end
    end
    local buttons = page.foot.buttons
    page.stat:ClearAllPoints()
    page.stat:SetPoint("LEFT", buttons[1], "RIGHT", 10, 0)
    page.stat:SetPoint("RIGHT", buttons[2], "LEFT", -10, 0)
    page.stat:SetText(text or "")
    Style.InkText(page.stat, role or "LABEL")
end

local function fill()
    if not page then return end
    fillLeft()
    local rows = {}
    for i, e in ipairs(ns.Rows()) do rows[i] = { kind = "line", entry = e } end
    page.table:SetRows(rows, true)
    page.note:SetShown(#rows == 0)
    fillFoot()
end

--------------------------------------------------------------------------------
-- Joining the window
--------------------------------------------------------------------------------

-- DaylightUI makes an empty page for every tab it finds; ours is filled in once
-- the window is there.
me.Hook(Main, "Build", function()
    local f = Main.frame
    if page or not (f and f.pages[TAB] and f.defs[TAB]) then return end
    build(f.pages[TAB])
    f.defs[TAB].Fill = fill
end)

ns.On("Changed", function()
    if page and page:IsVisible() then fill() end
    if BP.page and BP.page:IsVisible() then paintBar() end
end)
ns.Event("BAG_UPDATE_DELAYED", function() if page and page:IsVisible() then ns.Changed() end end)
