-- The "List" tab of Blizzard's Auction House, after the game's tabs and
-- Auctionator's, and the bar over the window that walks through the list.
--
-- The tab button goes through LibAHTab when an addon brought it (Auctionator
-- does), so every added tab lines up and only one shows as picked. Without it
-- the same is done here.

local ADDON, ns = ...
local T = ns.T

local TAB_ID = ADDON .. "Tab"
local ROW_H, LIST_H = 28, 20
local CHECK = "|TInterface\\RaidFrame\\ReadyCheck-Ready:13|t "
local DASH = "\226\128\147"

-- x from the row's left, width
local COL = { want = { 186, 38 }, got = { 226, 38 }, own = { 266, 38 }, unit = { 306, 86 }, max = { 400, 80 }, total = { 484, 84 }, drop = { 572, 18 } }
local HEAD = { { "want", T.COL_WANT }, { "got", T.COL_GOT }, { "own", T.COL_OWN }, { "unit", T.COL_UNIT },
    { "max", T.COL_MAX }, { "total", T.COL_TOTAL } }

local page, bar, tab
local ah   -- AuctionHouseFrame

local function money(copper)
    local coins = C_CurrencyInfo and C_CurrencyInfo.GetCoinTextureString or GetCoinTextureString
    return coins(copper)
end

local function text(parent, font, justify)
    local fs = parent:CreateFontString(nil, "OVERLAY", font or "GameFontHighlightSmall")
    fs:SetJustifyH(justify or "LEFT")
    fs:SetWordWrap(false)
    return fs
end

local function button(parent, label, onClick)
    local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    b:SetHeight(22)
    b:SetText(label)
    b:SetWidth(math.max(80, b:GetFontString():GetStringWidth() + 24))
    b:SetScript("OnClick", onClick)
    return b
end

-- entries: { { text, fn } }
local function menu(owner, title, entries)
    MenuUtil.CreateContextMenu(owner, function(_, root)
        if title then root:CreateTitle(title) end
        for _, x in ipairs(entries) do root:CreateButton(x[1], x[2]) end
    end)
end

--------------------------------------------------------------------------------
-- Buying: the game's own buy page opens on the item
--------------------------------------------------------------------------------

local function openItem(id, tries)
    if not (ah and ns.ahOpen) then return end
    tries = tries or 0
    local key = C_AuctionHouse.MakeItemKey(id)
    local info = C_AuctionHouse.GetItemKeyInfo(key)
    if not info then   -- asked for just now: it comes in a moment
        if tries < 10 then C_Timer.After(0.2, function() openItem(id, tries + 1) end) end
        return
    end
    ns.target = id
    if info.isCommodity then
        ah:SelectBrowseResult({ itemKey = key, minPrice = ns.Price(id) or 0 })
    else
        -- Gear goes by level and suffix: its name lists them all.
        ah:SetDisplayMode(AuctionHouseFrameDisplayMode.Buy)
        ah.SearchBar:SetSearchText(info.itemName)
        ah.SearchBar:StartSearch()
    end
    ns.Changed()
end

local function openNext(after)
    local e = ns.NextAfter(after)
    if e then openItem(e.id) end
end

local function shownItem()
    local c, i = ah.CommoditiesBuyFrame, ah.ItemBuyFrame
    if c and c:IsShown() and c.GetItemID then return c:GetItemID() end
    if i and i:IsShown() and i.ItemDisplay and i.ItemDisplay.GetItemKey then
        local key = i.ItemDisplay:GetItemKey()
        return key and key.itemID
    end
end

-- The amount box starts at what the list still wants, up to what is on sale at
-- the max price, once the item's prices are in.
local filled   -- the item whose amount was set, so a typed amount stays
ns.Event("COMMODITY_SEARCH_RESULTS_UPDATED", function(id)
    C_Timer.After(0, function()
        if not (ah and ah:IsVisible()) or id ~= ns.target or filled == id or shownItem() ~= id then return end
        local e = ns.Find(id)
        if not e or ns.Done(e) then return end
        local n = 0
        for i = 1, C_AuctionHouse.GetNumCommoditySearchResults(id) do
            local r = C_AuctionHouse.GetCommoditySearchResultInfo(id, i)
            if r and (not e.max or r.unitPrice <= e.max) then n = n + r.quantity - (r.numOwnerItems or 0) end
        end
        n = math.min(n, ns.Left(e))
        local display = ah.CommoditiesBuyFrame.BuyDisplay
        if n > 0 and display and display.SetQuantitySelected then
            filled = id
            display:SetQuantitySelected(n)
        end
    end)
end)

--------------------------------------------------------------------------------
-- The bar over the window
--------------------------------------------------------------------------------

local function buildBar()
    bar = CreateFrame("Frame", nil, ah, "TooltipBackdropTemplate")
    bar:SetPoint("BOTTOMLEFT", ah, "TOPLEFT", 60, 0)
    bar:SetPoint("BOTTOMRIGHT", ah, "TOPRIGHT", 0, 0)
    bar:SetHeight(32)
    bar.back = button(bar, T.BAR_BACK, function() tab:Click() end)
    bar.back:SetPoint("RIGHT", -6, 0)
    bar.next = button(bar, T.BAR_NEXT, function() openNext(bar.id) end)
    bar.next:SetPoint("RIGHT", bar.back, "LEFT", -4, 0)
    bar.add = button(bar, T.BAR_ADD, function() if bar.id then ns.AddFor(bar.id, 1) end end)
    bar.add:SetPoint("RIGHT", bar.back, "LEFT", -4, 0)
    bar.text = text(bar, "GameFontHighlight")
    bar.text:SetPoint("LEFT", 12, 0)
    bar:Hide()
end

local function paintBar()
    local open = shownItem()
    local browsing = ah.BrowseResultsFrame and ah.BrowseResultsFrame:IsShown()
    local id = open or browsing and ns.target or nil
    if ah:IsVisible() and id then ns.openItem = id end
    if not id or page:IsShown() then return bar:Hide() end
    bar.id = id
    local e = ns.Find(id)
    local words, color = ns.Name(id) .. "  |cffffd100", nil
    if not e then
        words = words .. T.BAR_NOT_IN:format(ns.List().name)
    elseif ns.Done(e) then
        words = ns.Name(id) .. "  |cff40ff40" .. T.BAR_DONE
    else
        words = words .. T.BAR_LEFT:format(ns.Left(e), e.want)
        local price = ns.Price(id)
        if e.max and price and price > e.max then color = "|r  |cffff5040" .. T.BAR_ABOVE end
    end
    bar.text:SetText(words .. (color or "") .. "|r")
    bar.add:SetShown(not e)
    local more = e ~= nil and ns.NextAfter(id) ~= nil
    bar.next:SetShown(more)
    bar.text:SetPoint("RIGHT", not e and bar.add or more and bar.next or bar.back, "LEFT", -8, 0)
    bar:Show()
end

--------------------------------------------------------------------------------
-- The lists, on the left
--------------------------------------------------------------------------------

-- A scrolling column of pooled rows. fill(row, item, i) paints one.
local function column(parent, rowH, make)
    local sf = CreateFrame("ScrollFrame", nil, parent, "UIPanelScrollFrameTemplate")
    local child = CreateFrame("Frame", nil, sf)
    child:SetSize(1, 1)
    sf:SetScrollChild(child)
    local c = { frame = sf, rows = {} }
    function c.Set(items, fill)
        local width = sf:GetWidth()
        child:SetSize(width, math.max(1, #items * rowH))
        for i, item in ipairs(items) do
            local r = c.rows[i]
            if not r then
                r = make(child)
                r:SetHeight(rowH)
                r:SetPoint("TOPLEFT", 0, -(i - 1) * rowH)
                c.rows[i] = r
            end
            r:SetWidth(width)
            fill(r, item, i)
            r:Show()
        end
        for i = #items + 1, #c.rows do c.rows[i]:Hide() end
    end
    return c
end

local function rowButton(parent)
    local r = CreateFrame("Button", nil, parent)
    r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    r:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
    return r
end

local function makeList(parent)
    local r = rowButton(parent)
    r.picked = r:CreateTexture(nil, "BACKGROUND")
    r.picked:SetAllPoints()
    r.picked:SetColorTexture(1, 0.82, 0, 0.18)
    r.text = text(r, "GameFontHighlightSmall")
    r.text:SetPoint("LEFT", 6, 0)
    r.text:SetPoint("RIGHT", -4, 0)
    r:SetScript("OnClick", function(self, mouse)
        local i = self.index
        if mouse ~= "RightButton" then return ns.PickList(i) end
        local again = ns.Lists()[i].recurring
        local entries = {
            { T.RENAME, function() ns.AskRename(false, i) end },
            { T.EXPORT, function() ns.ShowExport(false, i) end },
            { again and T.MAKE_SIMPLE or T.MAKE_RECURRING, function() ns.SetRecurring(i, not again) end },
        }
        if again then entries[#entries + 1] = { T.RESET_RUNS, function() ns.ResetRuns(i) end } end
        entries[#entries + 1] = { T.DELETE, function()
            StaticPopup_Show("FOREVERSHOPPINGLIST_DELETE", ns.Lists()[i].name, nil, i)
        end }
        menu(self, ns.Lists()[i].name, entries)
    end)
    return r
end

StaticPopupDialogs.FOREVERSHOPPINGLIST_DELETE = {
    text = T.DELETE_ASK, button1 = YES, button2 = NO,
    timeout = 0, whileDead = true, hideOnEscape = true,
    OnAccept = function(_, i) ns.DeleteList(i) end,
}

StaticPopupDialogs.FOREVERSHOPPINGLIST_CLEAR = {
    text = T.CLEAR_ASK, button1 = YES, button2 = NO,
    timeout = 0, whileDead = true, hideOnEscape = true,
    OnAccept = function() ns.ClearAll() end,
}

local function fillList(r, list, i)
    local left = ns.LeftIn(list)
    r.index = i
    r.picked:SetShown(i == ns.Current())
    r.text:SetText(list.name .. (left > 0 and ("  |cffffd100" .. left .. "|r") or "")
        .. (list.recurring and ("  |cff40ff40\195\151" .. (list.runs or 0) .. "|r") or ""))
end

--------------------------------------------------------------------------------
-- The entries, on the right
--------------------------------------------------------------------------------

local function rowBox(r, col, save)
    local e = CreateFrame("EditBox", nil, r, "InputBoxTemplate")
    e:SetAutoFocus(false)
    e:SetHeight(18)
    e:SetFontObject("GameFontHighlightSmall")
    e:SetJustifyH("RIGHT")
    e:SetPoint("LEFT", col[1], 0)
    e:SetWidth(col[2])
    e:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    e:SetScript("OnEscapePressed", function(self)
        self:SetText(self.was or "")
        self:ClearFocus()
    end)
    e:HookScript("OnEditFocusLost", function(self)
        local typed = self:GetText() or ""
        if self.entry and typed ~= self.was then
            save(self.entry, typed)
            ns.Changed()
        end
    end)
    return e
end

local function setBox(e, entry, value)
    if e.entry ~= entry then
        if e:HasFocus() then e:ClearFocus() end   -- saves to the entry it was on
        e.entry = entry
    elseif e:HasFocus() then
        return
    end
    e.was = value
    e:SetText(value)
    e:SetCursorPosition(0)
end

local function makeRow(parent)
    local r = rowButton(parent)
    ns.Draggable(r, function() return page.lists.rows, page.lists.frame end)
    r.icon = r:CreateTexture(nil, "ARTWORK")
    r.icon:SetSize(22, 22)
    r.icon:SetPoint("LEFT", 4, 0)
    r.name = text(r, "GameFontHighlight")
    r.name:SetPoint("LEFT", 32, 0)
    r.name:SetWidth(COL.want[1] - 42)
    r.cells = {}
    for _, id in ipairs({ "got", "own", "unit", "total" }) do
        local fs = text(r, "GameFontHighlightSmall", "RIGHT")
        fs:SetPoint("LEFT", COL[id][1], 0)
        fs:SetWidth(COL[id][2])
        r.cells[id] = fs
    end
    r.want = rowBox(r, COL.want, ns.SetWant)
    r.want:SetNumeric(true)
    r.want:SetMaxLetters(5)
    r.max = rowBox(r, COL.max, function(entry, typed)
        local copper = ns.ReadMoney(typed)
        if ns.Trim(typed) ~= "" and not copper then ns.Say(T.BAD_PRICE, "WARN") else ns.SetMax(entry, copper) end
    end)
    r.max:HookScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(T.COL_MAX)
        GameTooltip:AddLine(T.MAX_HELP, 1, 1, 1, true)
        GameTooltip:AddLine(T.MAX_FORMAT, 0.7, 0.7, 0.7, true)
        GameTooltip:Show()
    end)
    r.max:HookScript("OnLeave", function() GameTooltip:Hide() end)
    r.drop = CreateFrame("Button", nil, r, "UIPanelCloseButton")
    r.drop:SetSize(18, 18)
    r.drop:SetPoint("LEFT", COL.drop[1], 0)
    r.drop:SetScript("OnClick", function() ns.Remove(r.entry.id) end)
    r.shop = r:CreateTexture(nil, "BACKGROUND")   -- the one being bought
    r.shop:SetAllPoints()
    r.shop:SetColorTexture(1, 0.82, 0, 0.18)
    r:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetItemByID(self.entry.id)
        GameTooltip:Show()
    end)
    r:SetScript("OnLeave", function() GameTooltip:Hide() end)
    r:SetScript("OnClick", function(self, mouse)
        local e = self.entry
        local done = ns.Done(e)
        if mouse ~= "RightButton" then
            if done then return openItem(e.id) end
            return ns.ShopStart(e.id, page, openItem)
        end
        menu(self, ns.Name(e.id), {
            { T.SEARCH_ITEM, function() openItem(e.id) end },
            { done and T.MARK_TODO or T.MARK_DONE, function() ns.SetDone(e, not done) end },
            { T.REMOVE, function() ns.Remove(e.id) end },
        })
    end)
    return r
end

local function fillRow(r, e)
    local done = ns.Done(e)
    local name, quality, picture = ns.Info(e.id)
    r.entry = e
    r.shop:SetShown(ns.Shopping() == e.id)
    r.icon:SetTexture(picture)
    r.icon:SetDesaturated(done)
    r.name:SetText((done and CHECK or "") .. (name or T.ITEM_N:format(e.id)))
    if done or not name then r.name:SetTextColor(0.5, 0.5, 0.5) else r.name:SetTextColor(ns.QualityColor(quality)) end
    setBox(r.want, e, tostring(e.want))
    setBox(r.max, e, e.max and ns.PlainMoney(e.max) or "")
    local x = r.cells
    x.got:SetText(e.got)
    if done then x.got:SetTextColor(0.25, 1, 0.25) else x.got:SetTextColor(1, 1, 1) end
    x.own:SetText(ns.Owned(e.id))
    local unit, none = ns.Price(e.id)
    x.unit:SetText(unit and money(unit) or none and T.NONE_UP or DASH)
    if unit and e.max and not done then
        if unit <= e.max then x.unit:SetTextColor(0.25, 1, 0.25) else x.unit:SetTextColor(1, 0.3, 0.25) end
    else
        x.unit:SetTextColor(1, 1, 1)
    end
    x.total:SetText(unit and not done and money(unit * ns.Left(e)) or "")
end

--------------------------------------------------------------------------------
-- The page
--------------------------------------------------------------------------------

local function build()
    page = CreateFrame("Frame", ADDON .. "Page", ah)
    page:SetPoint("TOPLEFT", 4, -26)
    page:SetPoint("BOTTOMRIGHT", -4, 4)
    page:Hide()

    local left = CreateFrame("Frame", nil, page, "InsetFrameTemplate")
    left:SetPoint("TOPLEFT", 0, -46)
    left:SetPoint("BOTTOMLEFT", 0, 26)
    left:SetWidth(168)
    page.lists = column(left, LIST_H, makeList)
    page.lists.frame:SetPoint("TOPLEFT", 6, -6)

    local above
    local function tool(label, onClick)
        local b = button(left, label, onClick)
        b:SetPoint("LEFT", 6, 0)
        b:SetPoint("RIGHT", -6, 0)
        if above then b:SetPoint("BOTTOM", above, "TOP", 0, 2) else b:SetPoint("BOTTOM", 0, 6) end
        above = b
    end
    tool(T.EXPORT, function() ns.ShowExport(false) end)
    tool(T.IMPORT_TEXT, function() ns.AskImport(false) end)
    if ns.HasBench() then tool(T.IMPORT_BENCH, ns.ImportBench) end
    tool(T.NEW_RECURRING, function() ns.AskNewList(false, true) end)
    tool(T.NEW_LIST, function() ns.AskNewList(false) end)
    page.lists.frame:SetPoint("BOTTOMRIGHT", left, "BOTTOMRIGHT", -26, ns.HasBench() and 132 or 108)

    local box = CreateFrame("EditBox", nil, page, "SearchBoxTemplate")
    box:SetHeight(22)
    box:SetPoint("TOPLEFT", 74, -10)
    page.empty = button(page, T.CLEAR_ALL, function() StaticPopup_Show("FOREVERSHOPPINGLIST_CLEAR", ns.List().name) end)
    page.empty:SetPoint("TOPRIGHT", -6, -10)
    box:SetPoint("RIGHT", page.empty, "LEFT", -8, 0)
    if box.Instructions then box.Instructions:SetText(T.ADD_HINT) end
    box:SetScript("OnEnterPressed", function(self)
        ns.AddTyped(self:GetText() or "", function(list, pick)
            local entries = {}
            for i, x in ipairs(list) do entries[i] = { x.name, function() pick(x) end } end
            menu(self, T.PICK_ONE, entries)
        end, function() self:SetText("") end)
    end)
    page.box = box

    local right = CreateFrame("Frame", nil, page, "InsetFrameTemplate")
    right:SetPoint("TOPLEFT", left, "TOPRIGHT", 2, 0)
    right:SetPoint("BOTTOMRIGHT", 0, 26)
    local item = text(right, "GameFontNormalSmall")
    item:SetPoint("TOPLEFT", 38, -8)
    item:SetText(T.COL_ITEM)
    for _, h in ipairs(HEAD) do
        local fs = text(right, "GameFontNormalSmall", "RIGHT")
        local col = COL[h[1]]
        fs:SetPoint("TOPRIGHT", right, "TOPLEFT", 6 + col[1] + col[2], -8)
        fs:SetText(h[2])
    end
    page.rows = column(right, ROW_H, makeRow)
    page.rows.frame:SetPoint("TOPLEFT", 6, -24)
    page.rows.frame:SetPoint("BOTTOMRIGHT", -26, 6)
    page.note = text(right, "GameFontDisable", "CENTER")
    page.note:SetWordWrap(true)
    page.note:SetWidth(380)
    page.note:SetPoint("CENTER")
    page.note:SetText(T.EMPTY)

    -- The game's money box takes the bottom left corner.
    page.clear = button(page, T.CLEAR_DONE, function()
        if ns.List().recurring then ns.Restart() else ns.ClearDone() end
    end)
    page.clear:SetPoint("BOTTOMRIGHT", 0, 1)
    page.refresh = button(page, T.REFRESH, ns.Refresh)
    page.refresh:SetPoint("RIGHT", page.clear, "LEFT", -2, 0)
    page.buy = button(page, T.BUY_NEXT, function()
        if ns.Shopping() then ns.ShopClick() else ns.ShopStart(nil, page, openItem) end
    end)
    page.buy:SetPoint("RIGHT", page.refresh, "LEFT", -2, 0)
    -- They take the two others' place while something is being bought.
    page.stop = button(page, T.STOP, ns.ShopCancel)
    page.stop:SetPoint("BOTTOMRIGHT", 0, 1)
    page.skip = button(page, T.SKIP, ns.ShopSkip)
    page.skip:SetPoint("RIGHT", page.stop, "LEFT", -2, 0)
    page.stat = text(page, "GameFontHighlightSmall")
    page.stat:SetPoint("TOPLEFT", 76, -33)
    page.stat:SetPoint("RIGHT", -14, 0)
    page:SetScript("OnShow", ns.Changed)
    page:SetScript("OnHide", ns.ShopCancel)   -- a held price would block the game's own buying
    ns.DropZone(page)
end

local COLORS = { GOOD = { 0.25, 1, 0.25 }, WARN = { 1, 0.6, 0.2 } }

local function fill()
    page.lists.Set(ns.Lists(), fillList)
    local rows = ns.Rows()
    page.rows.Set(rows, fillRow)
    page.note:SetShown(#rows == 0)
    local sum, unknown, left = ns.Total()
    local run = ns.refreshing
    local label, on, offer, tone = ns.ShopLook(money)
    local _, free, walk = ns.Shopping()
    local busy = label ~= nil
    page.buy:SetText(label or T.BUY_NEXT)
    page.buy:SetWidth(math.max(120, page.buy:GetFontString():GetStringWidth() + 24))
    page.buy:SetEnabled(busy and on or not busy and left > 0)
    page.buy:ClearAllPoints()
    page.buy:SetPoint("RIGHT", busy and (walk and page.skip or page.stop) or page.refresh, "LEFT", -2, 0)
    page.refresh:SetShown(not busy)
    page.clear:SetShown(not busy)
    page.stop:SetShown(busy)
    page.stop:SetEnabled(free == true)
    page.skip:SetShown(busy and walk)
    page.skip:SetEnabled(free == true)
    page.empty:SetEnabled(#rows > 0)
    page.refresh:SetEnabled(left > 0 and not run)
    page.refresh:SetText(run and T.REFRESHING:format(run.done, run.total) or T.REFRESH)
    -- A recurring list keeps its items: they go back to "to buy" instead.
    local again, started = ns.List().recurring, false
    for _, e in ipairs(rows) do started = started or e.got > 0 end
    page.clear:SetText(again and T.RESTART or T.CLEAR_DONE)
    page.clear:SetWidth(math.max(80, page.clear:GetFontString():GetStringWidth() + 24))
    page.clear:SetEnabled(again and started or not again and left < #rows)
    local words, role = ns.Said()
    if not words and busy then words, role = offer, tone end
    if not words and #rows > 0 then
        if left == 0 then words, role = again and ns.RunsText(ns.List()) or T.ALL_DONE, "GOOD"
        elseif unknown > 0 then words = T.LEFT_PARTIAL:format(money(sum), unknown)
        else words = T.LEFT_TOTAL:format(money(sum)) end
    end
    local c = COLORS[role] or { 1, 1, 1 }
    page.stat:SetText(words or "")
    page.stat:SetTextColor(c[1], c[2], c[3])
end

--------------------------------------------------------------------------------
-- The tab
--------------------------------------------------------------------------------

local function ownTab()
    tab = CreateFrame("Button", TAB_ID, ah, "AuctionHouseFrameDisplayModeTabTemplate")
    tab:SetText(T.TAB)
    PanelTemplates_TabResize(tab, 20, nil, 70)
    tab:SetPoint("TOPLEFT", ah.Tabs[#ah.Tabs], "TOPRIGHT", 3, 0)
    PanelTemplates_DeselectTab(tab)
    tab:SetScript("OnClick", function()
        -- An empty mode hides every page of the game's; nil lets any be picked next.
        ah:SetDisplayMode({})
        ah.displayMode = nil
        for _, t in ipairs(ah.Tabs) do PanelTemplates_DeselectTab(t) end
        PanelTemplates_SelectTab(tab)
        ah:SetTitle(T.TITLE)
        page:Show()
    end)
end

local function join()
    if page or not (AuctionHouseFrame and AuctionHouseFrame.Tabs and AuctionHouseFrameDisplayMode) then return end
    ah = AuctionHouseFrame
    build()
    local lib = LibStub and LibStub("LibAHTab-1-0", true)
    if lib then
        lib:CreateTab(TAB_ID, page, T.TAB, T.TITLE)
        tab = lib:GetButton(TAB_ID)
    else
        ownTab()
    end
    buildBar()
    hooksecurefunc(ah, "SetDisplayMode", function(_, mode)
        if mode and #mode > 0 then
            page:Hide()
            if not lib then PanelTemplates_DeselectTab(tab) end
        end
        filled = nil
        ns.Changed()
    end)
end

-- Next frame: the game's window is made and Auctionator has added its tabs.
ns.Event("AUCTION_HOUSE_SHOW", function() C_Timer.After(0, function() join(); ns.Changed() end) end)

ns.On("Changed", function()
    if not page then return end
    if page:IsVisible() then fill() end
    paintBar()
end)
ns.Event("BAG_UPDATE_DELAYED", function() if page and page:IsVisible() then ns.Changed() end end)
