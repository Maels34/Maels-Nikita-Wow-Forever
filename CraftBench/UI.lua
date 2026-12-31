--------------------------------------------------------------------------------
-- Craft Bench — main window (search, tabs, page 3: inventory & prices, page 4: missing recipes), minimap button, profession-window button, slash.
--------------------------------------------------------------------------------
local ADDON, ns = ...
local CB = ns.CB
local L = CB.L
local FR = CB.FR
local U = ns.UI
local T = U.T
local db -- CraftBenchDB, set on login
U.dbHooks[#U.dbHooks + 1] = function(v) db = v end
local Money, GuildKnowers, Text, DARK, skinned, IsDark = U.Money, U.GuildKnowers, U.Text, U.DARK, U.skinned, U.IsDark
local Flat, Edges, Accent, SkinButton, SkinCross, CrossButton = U.Flat, U.Edges, U.Accent, U.SkinButton, U.SkinCross, U.CrossButton
local Btn, StockText, CLASS_HEX, StockTip, StockButton, ItemTip = U.Btn, U.StockText, U.CLASS_HEX, U.StockTip, U.StockButton, U.ItemTip
local IconButton, SkinScroll, Scroll, Pool, PaintPanel, Panel = U.IconButton, U.SkinScroll, U.Scroll, U.Pool, U.PaintPanel, U.Panel
local Header, EditPrice, BuildBench, RenderBench, BuildCompare, RenderCompare = U.Header, U.EditPrice, U.BuildBench, U.RenderBench, U.BuildCompare, U.RenderCompare

local frame
local page = 1
local W, H = 1000, 640
local SIDE_W = 180 -- dark skin: width of the side menu (GatherMate style)
local navs = {} -- dark skin: its page buttons

--------------------------------------------------------------------------------
-- Window
--------------------------------------------------------------------------------

local search, sugg, profBtn, atrNote
local pages = {}
local bench, cmp, inv = U.bench, U.cmp, U.inv

local function AddToList(id, n)
    n = n or 1
    for i = #db.list, 1, -1 do if db.list[i].ex then table.remove(db.list, i) end end
    for _, e in ipairs(db.list) do if e.id == id then e.qty = e.qty + n; CB.Changed(); return end end
    table.insert(db.list, { id = id, qty = n })
    CB.Changed()
end
local function InCmp(id) for i, x in ipairs(db.cmp) do if x == id then return i end end end
local function ToggleCmp(id)
    local i = InCmp(id)
    if i then table.remove(db.cmp, i) else table.insert(db.cmp, id) end
    CB.Changed()
end

-- ---------- search with suggestions ----------
local suggRows, suggSel, suggHits = {}, 0, {}

local function ChooseSuggestion(i)
    local hit = suggHits[i]
    if not hit then return end
    if IsControlKeyDown() and not IsShiftKeyDown() then CB.PinRecipe(hit.recipe) return end
    if page == 2 then if not InCmp(hit.recipe.id) then ToggleCmp(hit.recipe.id) end else AddToList(hit.recipe.id) end
    search:SetText("")
    search:ClearFocus()
    sugg:Hide()
end

local function PaintSelection()
    for i, r in ipairs(suggRows) do
        if i == suggSel then r.sel:Show() else r.sel:Hide() end
    end
end

local function UpdateSuggestions()
    local text = search:GetText()
    suggHits = CB.Search(text, db.prof)
    if #CB.Norm(text) < 2 then sugg:Hide(); return end
    CB.ResetMemo()
    for i = 1, 12 do
        local r = suggRows[i]
        local hit = suggHits[i]
        if hit then
            local rec = hit.recipe
            r.icon:SetItem(rec.out)
            r.name:SetText(CB.ColorName(rec.out))
            local en = CB.EnName(rec.out)
            local sub = (CB.PROF_NAMES[rec.prof] or "") .. " " .. rec.skill
            if en and en ~= CB.Name(rec.out) then sub = "|cff9d9d9d" .. en .. "|r  ·  " .. sub end
            if hit.via then sub = sub .. "  ·  " .. (FR and "utilise " or "uses ") .. CB.Name(hit.via) end
            r.sub:SetText(sub)
            local c, miss = CB.RecipeUnitCost(rec)
            r.cost:SetText(Money(c, miss > 0))
            r:Show()
        else
            r:Hide()
        end
    end
    if #suggHits == 0 then
        suggRows[1]:Show()
        suggRows[1].icon.itemID = nil
        suggRows[1].icon.tex:SetTexture(134400)
        suggRows[1].name:SetText("|cff9d9d9d" .. (FR and "Aucune recette ne correspond." or "No matching recipe.") .. "|r")
        suggRows[1].sub:SetText(""); suggRows[1].cost:SetText("")
        sugg:SetHeight(46)
        suggSel = 0
    else
        sugg:SetHeight(#suggHits * 38 + 8)
        suggSel = 1
    end
    PaintSelection()
    sugg:Show()
end

local function BuildSearch(parent)
    search = CreateFrame("EditBox", nil, parent, "SearchBoxTemplate")
    search:SetSize(360, 24)
    search:SetPoint("TOPLEFT", 78, -32)
    search:SetAutoFocus(false)
    if search.Instructions then search.Instructions:SetText(T.SEARCH) end
    search:HookScript("OnTextChanged", function(self, user)
        if user then UpdateSuggestions() elseif self:GetText() == "" then sugg:Hide() end
    end)
    search:HookScript("OnEditFocusGained", UpdateSuggestions)
    search:HookScript("OnEditFocusLost", function() C_Timer.After(0.2, function() if not search:HasFocus() then sugg:Hide() end end) end)
    search:SetScript("OnEnterPressed", function() ChooseSuggestion(suggSel) end)
    search:SetScript("OnEscapePressed", function(self) self:ClearFocus(); sugg:Hide() end)
    search:SetScript("OnArrowPressed", function(_, key)
        if not sugg:IsShown() or #suggHits == 0 then return end
        if key == "DOWN" then suggSel = math.min(#suggHits, suggSel + 1) elseif key == "UP" then suggSel = math.max(1, suggSel - 1) end
        PaintSelection()
    end)
    search:SetAltArrowKeyMode(false)

    sugg = Panel(parent)
    sugg:SetFrameStrata("DIALOG")
    sugg:SetPoint("TOPLEFT", search, "BOTTOMLEFT", -6, -2)
    sugg:SetWidth(520)
    sugg:Hide()
    for i = 1, 12 do
        local r = CreateFrame("Button", nil, sugg)
        r:SetSize(508, 36)
        r:SetPoint("TOPLEFT", 6, -4 - (i - 1) * 38)
        r.sel = r:CreateTexture(nil, "BACKGROUND")
        r.sel:SetAllPoints()
        r.sel:SetColorTexture(1, 0.82, 0, 0.15)
        r:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
        r.icon = IconButton(r, 30)
        r.icon:SetPoint("LEFT", 2, 0)
        r.icon:EnableMouse(false)
        r.name = Text(r, "GameFontHighlight")
        r.name:SetPoint("TOPLEFT", 40, -3)
        r.name:SetWidth(330)
        r.sub = Text(r, "GameFontHighlightSmall")
        r.sub:SetPoint("BOTTOMLEFT", 40, 3)
        r.sub:SetWidth(330)
        r.sub:SetTextColor(0.75, 0.68, 0.55)
        r.cost = Text(r, "GameFontHighlight", "RIGHT")
        r.cost:SetPoint("RIGHT", -6, 0)
        r:SetScript("OnClick", function() ChooseSuggestion(i) end)
        r:SetScript("OnEnter", function() suggSel = i; PaintSelection() end)
        suggRows[i] = r
    end
end

-- ---------- profession selector ----------
local function SetProf(id)
    db.prof = id
    CB.Preload(id)
    profBtn:SetText(CB.PROF_NAMES[id] or tostring(id))
    if search:GetText() ~= "" then UpdateSuggestions() end
    CB.Changed()
end

local function ProfIds()
    local ids = {}
    for id in pairs(CB.byProf) do if CB.PROF_NAMES[id] then ids[#ids + 1] = id end end
    table.sort(ids, function(a, b) return CB.PROF_NAMES[a] < CB.PROF_NAMES[b] end)
    return ids
end

-- the choice of the profession, opened from a button
local function ProfMenu(owner)
    local ids = ProfIds()
    if MenuUtil and MenuUtil.CreateContextMenu then
        MenuUtil.CreateContextMenu(owner, function(_, root)
            for _, id in ipairs(ids) do
                local n = #CB.byProf[id]
                root:CreateRadio(CB.PROF_NAMES[id] .. " (" .. n .. ")", function() return db.prof == id end, function() SetProf(id) end)
            end
        end)
    else
        local nextId = ids[1]
        for i, id in ipairs(ids) do if id == db.prof then nextId = ids[i % #ids + 1] end end
        SetProf(nextId)
    end
end

local function BuildProfButton(parent)
    profBtn = Btn(parent, "", 150, 24)
    profBtn:SetPoint("LEFT", search, "RIGHT", 12, 0)
    profBtn:SetScript("OnClick", ProfMenu)
end
--------------------------------------------------------------------------------
-- Page 3: inventory & prices
--------------------------------------------------------------------------------

local function MakeCharRow(parent)
    local r = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
    r:SetSize(24, 24)
    r.name = Text(r, "GameFontHighlight")
    r.name:SetPoint("TOPLEFT", r, "TOPRIGHT", 2, -1)
    r.info = Text(r, "GameFontDisableSmall")
    r.info:SetPoint("TOPLEFT", r.name, "BOTTOMLEFT", 0, -1)
    return r
end

local function MakePriceRow(parent)
    local r = CreateFrame("Frame", nil, parent)
    r:SetSize(600, 30)
    r.bg = r:CreateTexture(nil, "BACKGROUND")
    r.bg:SetAllPoints()
    r.icon = IconButton(r, 24)
    r.icon:SetPoint("LEFT", 4, 0)
    r.name = Text(r, "GameFontHighlight")
    r.name:SetPoint("TOPLEFT", 34, -2); r.name:SetWidth(230)
    r.en = Text(r, "GameFontDisableSmall")
    r.en:SetPoint("BOTTOMLEFT", 34, 2); r.en:SetWidth(230)
    r.price = CreateFrame("Button", nil, r)
    r.price:SetSize(120, 28)
    r.price:SetPoint("LEFT", 270, 0)
    r.price.text = Text(r.price, "GameFontHighlight", "RIGHT")
    r.price.text:SetPoint("TOPRIGHT", 0, -2)
    r.price.src = Text(r.price, "GameFontDisableSmall", "RIGHT")
    r.price.src:SetPoint("BOTTOMRIGHT", 0, 2)
    r.price:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
    r.stock = StockButton(r, 70)
    r.stock:SetPoint("LEFT", 396, 0)
    r.used = Text(r, "GameFontDisableSmall", "RIGHT")
    r.used:SetPoint("LEFT", 470, 0); r.used:SetWidth(110)
    return r
end

local function BuildInventory(p)
    local left = Panel(p)
    left:SetPoint("TOPLEFT", 6, -4)
    left:SetSize(330, 520)
    local h = Header(left, T.CHARS)
    h:SetPoint("TOPLEFT", 12, -10)
    inv.help = Text(left, "GameFontHighlightSmall")
    inv.help:SetPoint("TOPLEFT", 12, -34)
    inv.help:SetWidth(306)
    inv.help:SetWordWrap(true)
    inv.help:SetTextColor(0.75, 0.68, 0.55)
    inv.help:SetText(T.CHARS_HELP)
    inv.charScroll = Scroll(left, 300, 400)
    inv.charScroll:SetPoint("TOPLEFT", 10, -90)
    inv.charPool = Pool(MakeCharRow)
    inv.atr = Text(left, "GameFontRedSmall")
    inv.atr:SetPoint("BOTTOMLEFT", 12, 10)
    inv.atr:SetWidth(306)
    inv.atr:SetWordWrap(true)

    local right = Panel(p)
    right:SetPoint("TOPLEFT", left, "TOPRIGHT", 6, 0)
    right:SetSize(640, 520)
    local h2 = Header(right, T.PRICES)
    h2:SetPoint("TOPLEFT", 12, -10)
    -- whose reagents (the window's own button is hidden on this page)
    inv.prof = Btn(right, "", 130, 22)
    inv.prof:SetPoint("TOPLEFT", 184, -7)
    inv.prof:SetScript("OnClick", ProfMenu)
    inv.filter = CreateFrame("EditBox", nil, right, "SearchBoxTemplate")
    inv.filter:SetSize(106, 20)
    inv.filter:SetPoint("TOPLEFT", 326, -8)
    inv.filter:SetAutoFocus(false)
    if inv.filter.Instructions then inv.filter.Instructions:SetText(T.FILTER) end
    inv.filter:HookScript("OnTextChanged", function() CB.Changed() end)
    local reset = Btn(right, T.RESET_MANUAL, 190, 22)
    reset:SetPoint("TOPRIGHT", -10, -7)
    reset:SetScript("OnClick", function() wipe(db.manual); CB.Changed() end)
    inv.priceScroll = Scroll(right, 600, 470)
    inv.priceScroll:SetPoint("TOPLEFT", 8, -40)
    inv.pricePool = Pool(MakePriceRow)
end

local function RenderInventory()
    inv.charPool:Reset(); inv.pricePool:Reset()
    local keys = {}
    for k in pairs(db.chars) do keys[#keys + 1] = k end
    table.sort(keys)
    local y = 0
    for _, k in ipairs(keys) do
        local c = db.chars[k]
        local r = inv.charPool:Get(inv.charScroll.child)
        r:SetPoint("TOPLEFT", 0, y)
        r:SetChecked(db.selChars[k] ~= false)
        r:SetScript("OnClick", function(self) if self:GetChecked() then db.selChars[k] = nil else db.selChars[k] = false end; CB.Changed() end)
        r.name:SetText(CLASS_HEX(c.class) .. k .. "|r")
        local n = 0
        for _, src in ipairs({ c.bags, c.bank }) do for _, v in pairs(src or {}) do n = n + v end end
        local skills = {}
        for prof, s in pairs(c.skills or {}) do if CB.PROF_NAMES[prof] then skills[#skills + 1] = T.SKILL:format(CB.PROF_NAMES[prof], s[1]) end end
        r.info:SetText(T.ITEMS:format(n) .. "  ·  " .. (c.bankAt and T.BANK_SEEN:format(date("%d/%m", c.bankAt)) or T.BANK_NEVER)
            .. (#skills > 0 and ("\n" .. table.concat(skills, ", ")) or ""))
        y = y - 46
    end
    inv.charScroll.child:SetHeight(math.max(10, -y))
    inv.atr:SetText(CB.HasAuctionPrices() and "" or T.NO_ATR)

    -- reagents of the selected profession
    inv.prof:SetText(CB.PROF_NAMES[db.prof] or "?")
    local own = CB.Owned()
    local seen, ids = {}, {}
    for _, rec in ipairs(CB.byProf[db.prof] or {}) do
        for _, x in ipairs(rec.re) do if not seen[x[1]] then seen[x[1]] = true; ids[#ids + 1] = x[1] end end
    end
    local f = CB.Norm(inv.filter:GetText())
    local list = {}
    for _, id in ipairs(ids) do
        if f == "" or CB.Norm(CB.Name(id)):find(f, 1, true) or CB.Norm(CB.EnName(id) or ""):find(f, 1, true) then list[#list + 1] = id end
    end
    table.sort(list, function(a, b) return CB.Norm(CB.Name(a)) < CB.Norm(CB.Name(b)) end)
    local py = 0
    for i, id in ipairs(list) do
        local r = inv.pricePool:Get(inv.priceScroll.child)
        r:SetPoint("TOPLEFT", 0, py)
        r.bg:SetColorTexture(1, 0.85, 0.5, i % 2 == 0 and 0.05 or 0)
        r.icon:SetItem(id)
        r.name:SetText(CB.ColorName(id))
        local en = CB.EnName(id)
        r.en:SetText(en and en ~= CB.Name(id) and en or "")
        local price, src = CB.Price(id)
        r.price.text:SetText(Money(price))
        local s = CB.SourceName(src, id)
        if src == "ah" then
            local age = CB.AuctionAge(id)
            if age then s = s .. " · " .. (age == 0 and T.AGE0 or T.AGE:format(age)) end
        end
        r.price.src:SetText(s)
        r.price:SetScript("OnClick", function() EditPrice(id) end)
        r.stock.text:SetText(own[id] and StockText(id) or "")
        r.stock:SetScript("OnEnter", function(self) StockTip(self, id) end)
        local users = 0
        for _, u in ipairs(CB.users[id] or {}) do if u.prof == db.prof then users = users + 1 end end
        r.used:SetText(T.USED_IN:format(users))
        py = py - 32
    end
    inv.priceScroll.child:SetHeight(math.max(10, -py))
end

--------------------------------------------------------------------------------
-- Page 4: the recipes this character has not learned, of the crafting list
-- (default) or of the whole selected profession (db.missAll)
--------------------------------------------------------------------------------

local miss = { rows = {}, list = {}, source = "all", mySkill = false }
local MISS_ROW, MISS_VIEW = 32, 440
local MISS_SOURCES = { "trainer", "vendor", "drop", "world", "quest" }

-- a line for the next rank of a profession (CB.NextRank), above the recipes
local function RankTip(owner, rank)
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    GameTooltip:AddLine(T.RANK_NAME:format(T.RANKS[rank.rank]) .. " - " .. (CB.PROF_NAMES[rank.prof] or "?"))
    GameTooltip:AddLine(T.RANK_TIP:format(rank.cap - 75), 1, 1, 1, true)
    if rank.level then GameTooltip:AddLine(T.RANK_LEVEL:format(rank.level), 0.7, 0.7, 0.7) end
    GameTooltip:AddLine(" ")
    GameTooltip:AddDoubleLine(T.RANK_WHO, rank.kind and U.SRC_TYPES[rank.kind] or T.MISS_OTHER, 1, 0.82, 0, 1, 1, 1)
    for _, p in ipairs(rank.people) do
        GameTooltip:AddDoubleLine("  " .. p.name, (p.zone or T.SRC_NOWHERE) .. (p.x and (" (%.1f, %.1f)"):format(p.x, p.y) or ""), 1, 1, 1, 0.7, 0.7, 0.7)
    end
    if rank.place then GameTooltip:AddLine(" "); GameTooltip:AddLine(T.PIN_TIP, 0.31, 0.71, 1) end
    GameTooltip:Show()
end

local function PaintRank(r, rank)
    r.icon:SetItem(-rank.spell)
    r.name:SetText("|cffffd100" .. T.RANK_NAME:format(T.RANKS[rank.rank]) .. "|r")
    local sub = T.RANK_SUB:format(CB.PROF_NAMES[rank.prof] or "?", rank.cap)
    if rank.level then
        local short = (UnitLevel("player") or 0) < rank.level
        sub = sub .. " · " .. (short and "|cffff5b3a" or "") .. T.RANK_LEVEL:format(rank.level) .. (short and "|r" or "")
    end
    r.en:SetText(sub)
    r.skill:SetText(((CB.Skill(rank.prof) or 0) >= rank.skill and "|cff5fe04a" or "|cffff5b3a") .. rank.skill .. "|r")
    local p = rank.best
    r.src:SetText((rank.kind and U.SRC_TYPES[rank.kind] or T.MISS_OTHER) .. (p and (" : " .. p.name) or ""))
    r.who:SetText(p and ((p.zone or T.SRC_NOWHERE) .. (p.x and (" (%.1f, %.1f)"):format(p.x, p.y) or "")
        .. (#rank.people > 1 and (" " .. T.MISS_OTHERS:format(#rank.people - 1)) or "")) or "")
    r.pattern = nil
    r.price:ClearAllPoints()
    r.price:SetPoint("LEFT", 582, 0)
    r.price:SetText(rank.cost and rank.kind ~= "quest" and ("|cff9d9d9d" .. (rank.kind == "vendor" and T.MISS_P_VENDOR or T.MISS_P_TRAINER) .. "|r " .. Money(rank.cost)) or "|cff7f7f7f-|r")
    r.price2:SetText("")
    r.buy:Hide(); r.add:Hide()
    r.map:SetShown(rank.place ~= nil)
end

local function MakeMissRow(parent)
    local r = CreateFrame("Frame", nil, parent)
    r:SetSize(940, MISS_ROW - 2)
    r.bg = r:CreateTexture(nil, "BACKGROUND")
    r.bg:SetAllPoints()
    r.icon = IconButton(r, 24)
    r.icon:SetPoint("LEFT", 4, 0)
    r.name = Text(r, "GameFontHighlight")
    r.name:SetPoint("TOPLEFT", 34, -2); r.name:SetWidth(270)
    r.en = Text(r, "GameFontDisableSmall")
    r.en:SetPoint("BOTTOMLEFT", 34, 2); r.en:SetWidth(270)
    -- over the name and the source: where to learn it, and the clicks of any recipe
    r.hover = CreateFrame("Button", nil, r)
    r.hover:SetPoint("TOPLEFT", 32, 0); r.hover:SetSize(550, MISS_ROW - 2)
    r.hover:SetScript("OnEnter", function(self)
        if not r.rec then return end
        if r.rec.rank then RankTip(self, r.rec) else U.RecipeSourceTip(self, r.rec) end
    end)
    r.hover:SetScript("OnLeave", function() GameTooltip:Hide() end)
    r.hover:SetScript("OnClick", function()
        if not r.rec then return end
        if not r.rec.rank then CB.RecipeClick(r.rec, r.rec.min) elseif IsControlKeyDown() then CB.PinRank(r.rec) end
    end)
    r.skill = Text(r, "GameFontHighlight", "RIGHT")
    r.skill:SetPoint("LEFT", 310, 0); r.skill:SetWidth(44)
    r.src = Text(r, "GameFontHighlightSmall")
    r.src:SetPoint("TOPLEFT", 370, -3); r.src:SetWidth(210)
    r.who = Text(r, "GameFontDisableSmall")
    r.who:SetPoint("BOTTOMLEFT", 370, 3); r.who:SetWidth(210)
    r.price = Text(r, "GameFontHighlightSmall", "RIGHT")
    r.price:SetWidth(122)
    r.price2 = Text(r, "GameFontHighlightSmall", "RIGHT")
    r.price2:SetPoint("BOTTOMLEFT", 582, 3); r.price2:SetWidth(122)
    local function button(label, w, tip, fn)
        local b = Btn(r, label, w, 22)
        b:SetScript("OnClick", function() if r.rec then fn(r) end end)
        b:HookScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_TOP"); GameTooltip:AddLine(tip, 1, 1, 1, true); GameTooltip:Show()
        end)
        b:HookScript("OnLeave", function() GameTooltip:Hide() end)
        return b
    end
    r.add = button(T.PW_BENCH, 80, T.TO_BENCH, function(x) AddToList(x.rec.id) end)
    r.add:SetPoint("RIGHT", -4, 0)
    r.map = button(T.MISS_MAP, 60, T.MISS_MAP_TIP, function(x) if x.rec.rank then CB.PinRank(x.rec) else CB.PinRecipe(x.rec) end end)
    r.map:SetPoint("RIGHT", r.add, "LEFT", -4, 0)
    r.buy = button(T.BUY_ALL, 78, T.MISS_BUY_TIP, function(x) CB.SendToBuyList({ { x.pattern, 1 } }) end)
    r.buy:SetPoint("RIGHT", r.map, "LEFT", -4, 0)
    return r
end

-- Only the rows in view exist (a profession can miss hundreds of recipes): they
-- are filled again as the list scrolls.
local function PaintMissing()
    local child = miss.scroll.child
    local first = math.floor((miss.scroll:GetVerticalScroll() or 0) / MISS_ROW)
    for i = 1, math.ceil(MISS_VIEW / MISS_ROW) + 1 do
        local rec = miss.list[first + i]
        local r = miss.rows[i]
        if rec and not r then r = MakeMissRow(child); miss.rows[i] = r end
        if r then
            r:SetShown(rec ~= nil)
            r.rec = rec
        end
        if rec then
            local n = first + i
            r:ClearAllPoints()
            r:SetPoint("TOPLEFT", 0, -(n - 1) * MISS_ROW)
            r.bg:SetColorTexture(1, 0.85, 0.5, rec.rank and 0.12 or n % 2 == 0 and 0.05 or 0)
        end
        if rec and rec.rank then
            PaintRank(r, rec)
        elseif rec then
            r.map:Show()
            r.icon:SetItem(rec.out)
            r.icon.chatRecipe = function() return rec, rec.min end
            r.name:SetText(CB.ColorName(rec.out))
            local en = CB.EnName(rec.out)
            en = en and en ~= CB.Name(rec.out) and en or ""
            -- the list mixes professions: say which
            if not db.missAll then en = (CB.PROF_NAMES[rec.prof] or "?") .. (en ~= "" and (" · " .. en) or "") end
            local alts = CB.KnownBy(rec.id)
            if #alts > 0 then en = "|cff5fe04a" .. T.ST_ALT:format(table.concat(alts, ", ")) .. "|r" .. (en ~= "" and (" · " .. en) or "") end
            r.en:SetText(en)
            local ok = (CB.Skill(rec.prof) or 0) >= rec.skill
            r.skill:SetText(rec.skill == 0 and "|cff9d9d9d?|r" or (ok and "|cff5fe04a" or "|cffff5b3a") .. rec.skill .. "|r")
            local kind, detail, pattern = CB.SourceBrief(rec)
            local label = kind and (U.SRC_TYPES[kind] or kind) or T.MISS_OTHER
            -- a trainer or a vendor: who, and where below
            local who, others
            if kind == "trainer" or kind == "vendor" then who, others = CB.SourcePerson(rec) end
            if who then
                r.src:SetText(label .. " : " .. who.name)
                r.who:SetText((who.zone or T.SRC_NOWHERE) .. (who.x and (" (%.1f, %.1f)"):format(who.x, who.y) or "")
                    .. (others > 0 and (" " .. T.MISS_OTHERS:format(others)) or ""))
            else
                r.src:SetText(label)
                r.who:SetText(detail or "")
            end
            r.pattern = pattern
            local price = pattern and CB.AuctionPrice(pattern)
            -- the trainer's or the vendor's price, then the pattern's at the Auction House
            local learn, lines = CB.LearnPrices(rec), {}
            local function line(l, text) lines[#lines + 1] = "|cff9d9d9d" .. l .. "|r " .. text end
            if learn.trainer then line(T.MISS_P_TRAINER, Money(learn.trainer)) end
            if learn.vendor then line(T.MISS_P_VENDOR, Money(learn.vendor))
            elseif learn.favor then line(T.MISS_P_VENDOR, T.MISS_FAVOR:format(learn.favor)) end
            if price then line(T.MISS_P_AH, Money(price)) end
            r.price:ClearAllPoints()
            if #lines > 1 then r.price:SetPoint("TOPLEFT", 582, -3) else r.price:SetPoint("LEFT", 582, 0) end
            r.price:SetText(lines[1] or "|cff7f7f7f-|r")
            r.price2:SetText(lines[2] or "")
            r.buy:SetShown(pattern ~= nil and CB.HasBuyList())
            -- nothing to add from the list itself, nor for an enchant
            r.add:SetShown(db.missAll and not rec.spell or false)
        end
    end
end

local function BuildMissing(p)
    local box = Panel(p)
    box:SetPoint("TOPLEFT", 6, -4)
    box:SetSize(976, 520)
    miss.head = Header(box, "")
    miss.head:SetPoint("TOPLEFT", 12, -10)
    miss.mode = Btn(box, "", 150, 22)
    miss.mode:SetPoint("LEFT", miss.head, "RIGHT", 12, 0)
    miss.mode:SetScript("OnClick", function() db.missAll = not db.missAll or nil; miss.top = true; CB.Changed() end)
    miss.mode:HookScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP"); GameTooltip:AddLine(T.MISS_MODE_TIP, 1, 1, 1, true); GameTooltip:Show()
    end)
    miss.mode:HookScript("OnLeave", function() GameTooltip:Hide() end)
    -- the list mixes professions: all by level, grouped, or one of them. The whole
    -- of a profession: which one (the window's own button is hidden on this page)
    miss.profs = Btn(box, "", 150, 22)
    miss.profs:SetPoint("LEFT", miss.mode, "RIGHT", 6, 0)
    miss.profs:SetScript("OnClick", function(self)
        if db.missAll then ProfMenu(self) return end
        if not (MenuUtil and MenuUtil.CreateContextMenu) then return end
        MenuUtil.CreateContextMenu(self, function(_, root)
            local function add(label, only, group)
                root:CreateRadio(label, function() return miss.only == only and (only ~= nil or (db.missGroup or false) == group) end, function()
                    miss.only = only
                    if not only then db.missGroup = group or nil end
                    miss.top = true; CB.Changed()
                end)
            end
            add(T.MISS_PROFS, nil, false)
            add(T.MISS_GROUP, nil, true)
            for _, prof in ipairs(miss.inList or {}) do add(CB.PROF_NAMES[prof] or "?", prof) end
        end)
    end)
    miss.count = Text(box, "GameFontDisableSmall", "RIGHT")
    miss.count:SetPoint("BOTTOMRIGHT", -12, 5)
    miss.unread = Text(box, "GameFontDisableSmall")
    miss.unread:SetPoint("BOTTOMLEFT", 12, 5)
    miss.from = Btn(box, "", 150, 22)
    miss.from:SetPoint("TOPRIGHT", -12, -7)
    miss.from:SetScript("OnClick", function(self)
        if not (MenuUtil and MenuUtil.CreateContextMenu) then return end
        MenuUtil.CreateContextMenu(self, function(_, root)
            local function add(key, label)
                root:CreateRadio(label, function() return miss.source == key end, function() miss.source = key; miss.top = true; CB.Changed() end)
            end
            add("all", T.MISS_ALL)
            for _, k in ipairs(MISS_SOURCES) do add(k, U.SRC_TYPES[k]) end
            add("other", T.MISS_OTHER)
        end)
    end)
    miss.filter = CreateFrame("EditBox", nil, box, "SearchBoxTemplate")
    miss.filter:SetSize(140, 20)
    miss.filter:SetPoint("RIGHT", miss.from, "LEFT", -12, 0)
    miss.filter:SetAutoFocus(false)
    if miss.filter.Instructions then miss.filter.Instructions:SetText(T.FILTER) end
    miss.filter:HookScript("OnTextChanged", function(_, user) if user then miss.top = true end; CB.Changed() end)
    miss.check = CreateFrame("CheckButton", nil, box, "UICheckButtonTemplate")
    miss.check:SetSize(24, 24)
    miss.check:SetPoint("RIGHT", miss.filter, "LEFT", -100, 0)
    miss.check.label = Text(miss.check, "GameFontHighlightSmall")
    miss.check.label:SetPoint("LEFT", miss.check, "RIGHT", 2, 0)
    miss.check.label:SetText(T.MISS_SKILL)
    miss.check:SetScript("OnClick", function(self) miss.mySkill = self:GetChecked() and true or false; miss.top = true; CB.Changed() end)
    miss.check:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP"); GameTooltip:AddLine(T.MISS_SKILL_TIP, 1, 1, 1, true); GameTooltip:Show()
    end)
    miss.check:SetScript("OnLeave", function() GameTooltip:Hide() end)
    local function col(label, x, w, justify)
        local t = Text(box, "GameFontNormalSmall", justify)
        t:SetPoint("TOPLEFT", 8 + x, -40); t:SetWidth(w); t:SetText(label)
    end
    col(T.MISS_NAME, 34, 270); col(T.MISS_LEVEL, 304, 50, "RIGHT"); col(T.MISS_SRC, 370, 210); col(T.MISS_PRICE, 582, 122, "RIGHT")
    miss.scroll = Scroll(box, 940, MISS_VIEW)
    miss.scroll:SetPoint("TOPLEFT", 8, -60)
    miss.scroll:HookScript("OnVerticalScroll", function() PaintMissing() end)
    miss.note = Text(box, "GameFontHighlight", "CENTER")
    miss.note:SetPoint("TOP", 0, -200)
    miss.note:SetWidth(600)
    miss.note:SetWordWrap(true)
end

local function RenderMissing()
    local name = CB.PROF_NAMES[db.prof] or "?"
    local skill = CB.Skill(db.prof)
    local all, unread, size
    if db.missAll then all = CB.MissingRecipes(db.prof) else all, unread, size = CB.MissingInList() end
    miss.head:SetText(T.MISS_HEAD)
    miss.mode:SetText(db.missAll and T.MISS_MODE_ALL or T.MISS_MODE_LIST)
    miss.count:SetText(not all and "" or db.missAll and T.MISS_COUNT:format(#all, #(CB.byProf[db.prof] or {})) or T.MISS_COUNT_LIST:format(#all))
    local profs = {}
    for prof in pairs(unread or {}) do profs[#profs + 1] = CB.PROF_NAMES[prof] or "?" end
    table.sort(profs)
    miss.unread:SetText(#profs > 0 and T.MISS_LIST_UNREAD:format(table.concat(profs, ", ")) or "")
    miss.from:SetText(miss.source == "all" and T.MISS_ALL or miss.source == "other" and T.MISS_OTHER or U.SRC_TYPES[miss.source])
    miss.check:SetChecked(miss.mySkill)
    local present, inList = {}, {}
    if not db.missAll then
        for _, rec in ipairs(all) do
            if not present[rec.prof] then present[rec.prof] = true; inList[#inList + 1] = rec.prof end
        end
        table.sort(inList, function(a, b) return (CB.PROF_NAMES[a] or "") < (CB.PROF_NAMES[b] or "") end)
        if miss.only and not present[miss.only] then miss.only = nil end
    end
    miss.inList = inList
    miss.profs:SetText(db.missAll and name or miss.only and CB.PROF_NAMES[miss.only] or db.missGroup and T.MISS_GROUP or T.MISS_PROFS)
    local f = CB.Norm(miss.filter:GetText())
    local list = {}
    for _, rec in ipairs(all or {}) do
        local ok = not miss.mySkill or (CB.Skill(rec.prof) or 0) >= rec.skill
        if ok and miss.only and not db.missAll then ok = rec.prof == miss.only end
        if ok and miss.source ~= "all" then
            local kind = CB.SourceBrief(rec)
            local known = false
            for _, k in ipairs(MISS_SOURCES) do if k == kind then known = true end end
            if miss.source == "other" then ok = not known else ok = kind == miss.source end
        end
        if ok and f ~= "" then
            ok = CB.Norm(CB.Name(rec.out)):find(f, 1, true) or CB.Norm(CB.EnName(rec.out) or ""):find(f, 1, true)
        end
        if ok then list[#list + 1] = rec end
    end
    -- lowest level first, inside each profession when grouped
    local group = db.missGroup and not db.missAll
    table.sort(list, function(a, b)
        if group and a.prof ~= b.prof then return (CB.PROF_NAMES[a.prof] or "") < (CB.PROF_NAMES[b.prof] or "") end
        if a.skill ~= b.skill then return a.skill < b.skill end
        return a.id < b.id
    end)
    miss.list = list
    local note = ""
    if not all then note = (skill and T.MISS_UNREAD or T.MISS_NOT_YOURS):format(name)
    elseif size == 0 then note = T.MISS_LIST_EMPTY
    elseif size and #all == 0 then note = #profs == 0 and T.MISS_LIST_OK or ""
    elseif #list == 0 then note = T.MISS_EMPTY end
    miss.note:SetText(note)
    -- on top, the next rank of the professions shown: of the crafting list, or the chosen one
    local ranks, done = {}, {}
    local function rankOf(prof)
        if done[prof] or (miss.only and not db.missAll and prof ~= miss.only) then return end
        done[prof] = true
        local k = CB.NextRank(prof)
        if not k or (miss.mySkill and (CB.Skill(prof) or 0) < k.skill) then return end
        if miss.source ~= "all" and miss.source ~= (k.kind or "other") then return end
        if f ~= "" and not CB.Norm(T.RANK_NAME:format(T.RANKS[k.rank]) .. " " .. (CB.PROF_NAMES[prof] or "")):find(f, 1, true) then return end
        ranks[#ranks + 1] = k
    end
    if db.missAll then rankOf(db.prof)
    else for _, e in ipairs(db.list) do local rec = CB.recipes[e.id]; if rec and not e.ex then rankOf(rec.prof) end end end
    table.sort(ranks, function(a, b) return (CB.PROF_NAMES[a.prof] or "") < (CB.PROF_NAMES[b.prof] or "") end)
    for i, k in ipairs(ranks) do table.insert(list, i, k) end
    miss.scroll.child:SetHeight(math.max(10, #list * MISS_ROW))
    if miss.top or miss.prof ~= db.prof then miss.top, miss.prof = nil, db.prof; miss.scroll:SetVerticalScroll(0) end
    PaintMissing()
end

--------------------------------------------------------------------------------
-- Frame + tabs
--------------------------------------------------------------------------------

local function SetPage(i)
    page = i
    PanelTemplates_SetTab(frame, i)
    if CB.ApplySkin then CB.ApplySkin() end
    for k, pg in ipairs(pages) do pg:SetShown(k == i) end
    -- the prices and the missing recipes have their own filter and profession button
    search:SetShown(i < 3)
    profBtn:SetShown(i < 3)
    if i >= 3 then search:SetText(""); search:ClearFocus(); sugg:Hide() end
    if search and search.Instructions then
        search.Instructions:SetText(i == 2 and (FR and "Ajouter au comparateur…" or "Add to comparison…") or T.SEARCH)
    end
    CB.Refresh()
end

local function Build()
    if frame then return end
    frame = CreateFrame("Frame", "CraftBenchFrame", UIParent, "ButtonFrameTemplate")
    U.frame = frame
    frame:SetSize(W, H)
    frame:SetPoint("CENTER")
    frame:SetFrameStrata("HIGH")
    frame:SetToplevel(true)
    frame:SetMovable(true)
    frame:SetClampedToScreen(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
    if frame.SetTitle then frame:SetTitle(L.TITLE) elseif frame.TitleText then frame.TitleText:SetText(L.TITLE) end
    local portrait = frame.PortraitContainer and frame.PortraitContainer.portrait or frame.portrait
    if portrait then portrait:SetTexture("Interface\\Icons\\Trade_Tailoring") end
    tinsert(UISpecialFrames, "CraftBenchFrame")
    frame:Hide()

    BuildSearch(frame)
    BuildProfButton(frame)
    atrNote = Text(frame, "GameFontDisableSmall", "RIGHT")
    atrNote:SetPoint("TOPRIGHT", -16, -38)

    for i = 1, 4 do
        local pg = CreateFrame("Frame", nil, frame)
        pg:SetPoint("TOPLEFT", 10, -66)
        pg:SetPoint("BOTTOMRIGHT", -10, 30)
        pages[i] = pg
    end
    BuildBench(pages[1])
    BuildCompare(pages[2])
    BuildInventory(pages[3])
    BuildMissing(pages[4])

    local labels = { T.TAB_BENCH, T.TAB_CMP, T.TAB_INV, T.TAB_MISS }
    for i = 1, 4 do
        local tab = CreateFrame("Button", "CraftBenchFrameTab" .. i, frame, "PanelTabButtonTemplate")
        tab:SetID(i)
        tab:SetText(labels[i])
        if i == 1 then tab:SetPoint("TOPLEFT", frame, "BOTTOMLEFT", 12, 2)
        else tab:SetPoint("LEFT", _G["CraftBenchFrameTab" .. (i - 1)], "RIGHT", -14, 0) end
        tab:SetScript("OnClick", function() SetPage(i) end)
        skinned.tabs[i] = tab
        if PanelTemplates_TabResize then PanelTemplates_TabResize(tab, 0) end
    end
    PanelTemplates_SetNumTabs(frame, 4)

    -- dark chrome (GatherMate's look): own background, an accent line across the
    -- top and a side menu with the addon's name and the pages; the game's
    -- frame art and bottom tabs are hidden, the content moves right by SIDE_W
    local chrome = CreateFrame("Frame", nil, frame)
    chrome:SetAllPoints()
    chrome:SetFrameLevel(frame:GetFrameLevel())
    chrome.bg = Flat(chrome, DARK.window, "BACKGROUND")
    chrome.bg:SetAllPoints()
    chrome.line = chrome:CreateTexture(nil, "ARTWORK")
    chrome.line:SetPoint("TOPLEFT", 1, -1); chrome.line:SetPoint("TOPRIGHT", -1, -1)
    chrome.line:SetHeight(2)
    Accent(chrome.line, true)
    chrome.edge = Edges(chrome, DARK.cardLine)
    local side = CreateFrame("Frame", nil, chrome)
    side:SetPoint("TOPLEFT", 1, -3); side:SetPoint("BOTTOMLEFT", 1, 1)
    side:SetWidth(SIDE_W)
    Flat(side, DARK.side, "BORDER"):SetAllPoints()
    local sideLine = Flat(side, DARK.cardLine, "ARTWORK")
    sideLine:SetPoint("TOPRIGHT"); sideLine:SetPoint("BOTTOMRIGHT"); sideLine:SetWidth(1)
    local logo = side:CreateTexture(nil, "ARTWORK")
    logo:SetSize(34, 34)
    logo:SetPoint("TOPLEFT", 16, -18)
    logo:SetTexture("Interface\\Icons\\Trade_Tailoring")
    logo:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    local name1 = Text(side, "GameFontHighlightLarge")
    name1:SetPoint("TOPLEFT", logo, "TOPRIGHT", 10, 0)
    name1:SetText(T.SIDE_NAME1)
    name1:SetTextColor(DARK.text[1], DARK.text[2], DARK.text[3])
    local name2 = Text(side, "GameFontNormal")
    name2:SetPoint("TOPLEFT", name1, "BOTTOMLEFT", 0, -2)
    local version = C_AddOns and C_AddOns.GetAddOnMetadata and C_AddOns.GetAddOnMetadata(ADDON, "Version")
    name2:SetText(T.SIDE_NAME2 .. (version and ("  |cff9a9ca8v" .. version .. "|r") or ""))
    name2:SetTextColor(DARK.accentB[1], DARK.accentB[2], DARK.accentB[3])
    local icons = { "Interface\\Icons\\INV_Hammer_20", "Interface\\Icons\\INV_Misc_Spyglass_03", "Interface\\Icons\\INV_Misc_Bag_08", "Interface\\Icons\\INV_Scroll_03" }
    for i = 1, 4 do
        local b = CreateFrame("Button", nil, side)
        b:SetSize(SIDE_W - 24, 32)
        b:SetPoint("TOPLEFT", 12, -74 - (i - 1) * 36)
        b.sel = Flat(b, { 1, 1, 1, 0.07 }, "BACKGROUND"); b.sel:SetAllPoints()
        b.hl = Flat(b, { 1, 1, 1, 0.05 }, "BACKGROUND", 1); b.hl:SetAllPoints(); b.hl:Hide()
        b.bar = b:CreateTexture(nil, "ARTWORK")
        b.bar:SetPoint("TOPLEFT"); b.bar:SetPoint("BOTTOMLEFT"); b.bar:SetWidth(3)
        Accent(b.bar, false)
        b.icon = b:CreateTexture(nil, "ARTWORK")
        b.icon:SetSize(18, 18)
        b.icon:SetPoint("LEFT", 14, 0)
        b.icon:SetTexture(icons[i])
        b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        b.text = Text(b, "GameFontHighlight")
        b.text:SetPoint("LEFT", b.icon, "RIGHT", 10, 0)
        b.count = Text(b, "GameFontHighlightSmall", "RIGHT")
        b.count:SetPoint("RIGHT", -10, 0)
        b:SetScript("OnEnter", function() b.hl:Show() end)
        b:SetScript("OnLeave", function() b.hl:Hide() end)
        b:SetScript("OnClick", function() SetPage(i) end)
        navs[i] = b
    end
    frame.cbChrome = chrome
    frame.cbArt = {}
    for _, k in ipairs({ "NineSlice", "Bg", "TopTileStreaks", "Inset", "PortraitContainer", "portrait", "PortraitFrame" }) do
        if frame[k] then frame.cbArt[#frame.cbArt + 1] = frame[k] end
    end

    -- dark close button: our own button with a plain cross that turns red on
    -- hover; the game's red button is hidden while the dark skin is on (fading
    -- its textures did not work: the game repaints them)
    local x = CreateFrame("Button", nil, frame)
    x:SetSize(26, 26)
    x:SetPoint("TOPRIGHT", 0, 0)
    x:SetFrameLevel(frame:GetFrameLevel() + 20)
    x.hl = Flat(x, { 1, 0.36, 0.3, 0.15 }, "BACKGROUND")
    x.hl:SetAllPoints()
    x.hl:Hide()
    x.lines = {}
    for i, rot in ipairs({ math.pi / 4, -math.pi / 4 }) do
        local t = x:CreateTexture(nil, "ARTWORK")
        t:SetColorTexture(1, 1, 1, 1)
        t:SetSize(13, 2)
        t:SetPoint("CENTER")
        t:SetRotation(rot)
        x.lines[i] = t
    end
    local function PaintX(hover)
        local c = hover and { 1, 0.36, 0.3 } or DARK.dim
        for _, t in ipairs(x.lines) do t:SetVertexColor(c[1], c[2], c[3]) end
        x.hl:SetShown(hover)
    end
    PaintX(false)
    x:SetScript("OnEnter", function() PaintX(true) end)
    x:SetScript("OnLeave", function() PaintX(false) end)
    x:SetScript("OnClick", function() frame:Hide() end)
    frame.cbClose = x
    frame.cbBlizzClose = frame.CloseButton or _G.CraftBenchFrameCloseButton

    local skinBtn = Btn(frame, "", 150, 22)
    skinBtn:SetPoint("TOPRIGHT", -16, -35)
    skinBtn:SetScript("OnClick", function()
        db.skin = IsDark() and "classic" or "dark"
        CB.ApplySkin()
    end)
    skinBtn:HookScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOMRIGHT"); GameTooltip:AddLine(T.SKIN_TIP, 1, 1, 1, true); GameTooltip:Show()
    end)
    skinBtn:HookScript("OnLeave", function() GameTooltip:Hide() end)
    frame.cbSkinBtn = skinBtn
    local trackBtn = Btn(frame, "", 150, 22)
    trackBtn:SetPoint("RIGHT", skinBtn, "LEFT", -8, 0)
    trackBtn:SetScript("OnClick", function() CB.ToggleTracker() end)
    trackBtn:SetText((db.tracker and db.tracker.shown) and T.TR_HIDE or T.TR_SHOW)
    frame.cbTrackBtn = trackBtn
    atrNote:ClearAllPoints()
    atrNote:SetPoint("RIGHT", trackBtn, "LEFT", -10, 0)

    CB.ApplySkin()
    frame:SetScript("OnShow", function() CB.Changed() end)
end

function CB.ApplySkin()
    local dark = IsDark()
    for _, f in ipairs(skinned.panels) do PaintPanel(f) end
    for _, b in ipairs(skinned.buttons) do SkinButton(b) end
    for _, sf in ipairs(skinned.scrolls) do SkinScroll(sf) end
    for _, c in ipairs(skinned.crosses) do SkinCross(c) end
    if not frame then return end
    frame.cbClose:SetShown(dark)
    if frame.cbBlizzClose then frame.cbBlizzClose:SetShown(not dark) end
    for _, a in ipairs(frame.cbArt) do a:SetShown(not dark) end
    frame.cbChrome:SetShown(dark)
    local title = frame.TitleContainer and frame.TitleContainer.TitleText or frame.TitleText
    if title then title:SetShown(not dark) end
    for _, tab in ipairs(skinned.tabs) do tab:SetShown(not dark) end
    for i, b in ipairs(navs) do
        local on = i == page
        b.sel:SetShown(on); b.bar:SetShown(on)
        local c = on and DARK.text or DARK.dim
        b.text:SetTextColor(c[1], c[2], c[3])
        b.count:SetTextColor(DARK.dim[1], DARK.dim[2], DARK.dim[3])
        b.icon:SetDesaturated(not on)
    end
    -- dark: no portrait, the side menu takes the left; classic: the game's frame
    local off = dark and SIDE_W or 0
    -- dark: even margins around the fixed-size page panels (no bottom tabs to
    -- leave room for, the side menu replaces the portrait)
    frame:SetSize(W + off + 13, dark and H - 35 or H)
    search:ClearAllPoints()
    search:SetPoint("TOPLEFT", dark and (off + 18) or 78, -32)
    for _, pg in ipairs(pages) do
        pg:ClearAllPoints()
        pg:SetPoint("TOPLEFT", 10 + off, -66)
        pg:SetPoint("BOTTOMRIGHT", -10, dark and 12 or 30)
    end
    frame.cbSkinBtn:SetText(T.SKIN:format(T.SKINS[dark and "dark" or "classic"]))
end

function CB.IsShown() return frame and frame:IsShown() end

function CB.Refresh()
    if CB.RefreshTracker then CB.RefreshTracker() end
    if not (frame and frame:IsShown()) then return end
    CB.ResetMemo()
    local lacking
    if db.missAll then lacking = CB.MissingRecipes(db.prof) else lacking = CB.MissingInList() end
    lacking = lacking and #lacking or 0
    local tabs = { T.TAB_BENCH .. " (" .. #U.BenchList() .. ")", T.TAB_CMP .. " (" .. #db.cmp .. ")", T.TAB_INV,
        T.TAB_MISS .. (lacking > 0 and (" (" .. lacking .. ")") or "") }
    for i = 1, 4 do
        local tab = _G["CraftBenchFrameTab" .. i]
        tab:SetText(tabs[i])
        if PanelTemplates_TabResize then PanelTemplates_TabResize(tab, 0) end
    end
    local labels, counts = { T.TAB_BENCH, T.TAB_CMP, T.TAB_INV, T.TAB_MISS }, { #U.BenchList(), #db.cmp, 0, lacking }
    for i, b in ipairs(navs) do
        b.text:SetText(labels[i])
        b.count:SetText(counts[i] and counts[i] > 0 and counts[i] or "")
    end
    atrNote:SetText(CB.HasAuctionPrices() and "" or T.NO_ATR)
    if page == 1 then RenderBench() elseif page == 2 then RenderCompare() elseif page == 3 then RenderInventory() else RenderMissing() end
end

function CraftBench_Toggle()
    if not CB.LoadRecipes() then return end
    Build()
    if frame:IsShown() then frame:Hide(); return end
    if not CB.byProf[db.prof] then db.prof = 197 end
    SetProf(db.prof)
    frame:Show()
    SetPage(page)
end

-- open on a recipe (from the profession window)
local function OpenOnRecipe(recipeID)
    if not CB.LoadRecipes() then return end
    Build()
    local rec = recipeID and CB.recipes[recipeID]
    if rec then
        if rec.prof ~= db.prof then db.prof = rec.prof end
        AddToList(rec.id)
    end
    SetProf(db.prof)
    frame:Show()
    SetPage(1)
end
--------------------------------------------------------------------------------
-- Profession window button (side tab, above ForeverRecipeBook's)
--------------------------------------------------------------------------------

local function SelectedRecipe()
    local pf = rawget(_G, "ProfessionsFrame")
    local form = pf and pf.CraftingPage and pf.CraftingPage.SchematicForm
    if form then
        local ok, info = pcall(function() return form.GetRecipeInfo and form:GetRecipeInfo() or form.currentRecipeInfo end)
        if ok and info and info.recipeID then return info.recipeID end
    end
end

function CB.AttachProfessionButton()
    if InCombatLockdown() then return end
    for _, name in ipairs({ "ProfessionsFrame", "TradeSkillFrame" }) do
        local parent = rawget(_G, name)
        if parent and not parent.craftBenchButton then
            local ok, b = pcall(CreateFrame, "Frame", nil, parent, "LargeSideTabButtonTemplate")
            if ok and b then
                parent.craftBenchButton = b
                b:SetFrameLevel(parent:GetFrameLevel() + 30)
                b:EnableMouse(true)
                if b.SetFillToInterior then b:SetFillToInterior(true) end
                if b.SetChecked then b:SetChecked(false) end
                -- ForeverRecipeBook sits at y = 82, Blizzard's training tab below it
                b:SetPoint("BOTTOMLEFT", parent, "BOTTOMRIGHT", 0, 130)
                if b.Icon then b.Icon:SetTexture("Interface\\Icons\\INV_Misc_Coin_02") end
                if b.SetCustomOnMouseUpHandler then
                    b:SetCustomOnMouseUpHandler(function(self, button, upInside)
                        if self.SetChecked then self:SetChecked(false) end
                        if button == "LeftButton" and upInside then OpenOnRecipe(SelectedRecipe()) end
                    end)
                else
                    b:SetScript("OnMouseUp", function() OpenOnRecipe(SelectedRecipe()) end)
                end
                b:HookScript("OnEnter", function(self)
                    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                    GameTooltip:AddLine("|cff4fb5ff" .. L.TITLE .. "|r |cffffd100by Maels Nikita|r")
                    GameTooltip:AddLine(T.PROF_TIP, 1, 1, 1)
                    GameTooltip:Show()
                end)
                b:HookScript("OnLeave", function() GameTooltip:Hide() end)
                b:Show()
            end
        end
    end
    CB.AttachRecipeButtons()
end

-- "+ Bench" and "+ List" on the profession window, for the selected recipe:
-- they add it to the bench list (as many crafts as the window's quantity box
-- says), "+ List" also pins it to the on-screen list
local function WindowCrafts()
    local pf = rawget(_G, "ProfessionsFrame")
    local box = pf and pf.CraftingPage and pf.CraftingPage.CreateMultipleInputBox
    local ok, v = pcall(function() return box and box.GetValue and box:GetValue() end)
    return math.max(1, ok and tonumber(v) or 1)
end

-- Where the buttons go: Daylight UI's craft window (right of its Favorite /
-- Track links), else the game's profession window (bottom right of the recipe,
-- above the Track box). Returns the frame to sit in, how to place them, and the
-- selected recipe id; nil when neither window shows a recipe.
local function RecipeHost()
    local dui = rawget(_G, "DaylightUI")
    local craft = dui and type(dui.Craft) == "table" and dui.Craft
    local win = craft and craft.Window
    local f = win and win.frame
    if f and f:IsShown() and craft.Recipe and craft.Recipe.acts and craft.Recipe.acts:IsVisible() then
        local ok, id = pcall(win.Picked)
        return craft.Recipe.acts, "dui", ok and id or nil
    end
    local pf = rawget(_G, "ProfessionsFrame")
    local form = pf and pf:IsShown() and pf.CraftingPage and pf.CraftingPage.SchematicForm
    if form and form:IsVisible() then return form, "game", SelectedRecipe() end
end

local function AddFromWindow(track, id, crafts)
    if not CB.LoadRecipes() then return end
    local rec = CB.recipes[id or 0]
    if not rec then print("|cff4fb5ff" .. L.TITLE .. "|r " .. T.PW_NONE) return end
    local qty = (crafts or 1) * rec.min
    AddToList(rec.id, qty)
    if track then
        for _, e in ipairs(db.list) do if e.id == rec.id then e.track = true end end
        CB.ToggleTracker(true)
    end
    print("|cff4fb5ff" .. L.TITLE .. "|r " .. (track and T.PW_TRACKED or T.PW_ADDED):format(CB.ColorName(rec.out), qty))
end

local recipeHolder
function CB.AttachRecipeButtons()
    if recipeHolder then return end
    CB.LoadRecipes()
    local holder = CreateFrame("Frame", nil, UIParent)
    holder:SetSize(168, 22)
    holder:Hide()
    recipeHolder = holder
    local function Make(text, tip, track)
        local b = Btn(holder, text, 80, 20)
        b:SetScript("OnClick", function()
            local _, kind, id = RecipeHost()
            AddFromWindow(track, id, kind == "game" and WindowCrafts() or 1)
        end)
        b:HookScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:AddLine("|cff4fb5ff" .. L.TITLE .. "|r |cffffd100by Maels Nikita|r")
            GameTooltip:AddLine(tip, 1, 1, 1, true)
            GameTooltip:Show()
        end)
        b:HookScript("OnLeave", function() GameTooltip:Hide() end)
        return b
    end
    local add = Make(T.PW_BENCH, T.PW_BENCH_TIP, false)
    add:SetPoint("LEFT")
    local pin = Make(T.PW_TRACK, T.PW_TRACK_TIP, true)
    pin:SetPoint("LEFT", add, "RIGHT", 8, 0)
    -- a watcher (its own frame, never hidden) follows whichever window is open
    -- a few times a second; the buttons move into it and leave when it closes
    local watch, wait, lastHost = CreateFrame("Frame"), 0, nil
    watch:SetScript("OnUpdate", function(_, dt)
        wait = wait - dt
        if wait > 0 then return end
        wait = 0.25
        local host, kind, id = RecipeHost()
        if not host then holder:Hide(); lastHost = nil; return end
        if host ~= lastHost then
            lastHost = host
            holder:SetParent(host)
            holder:SetFrameLevel(host:GetFrameLevel() + 20)
        end
        holder:ClearAllPoints()
        if kind == "dui" then
            holder:SetPoint("RIGHT", host, "RIGHT", -4, 0)
        else
            local cb = host.TrackRecipeCheckbox
            local y = 10
            if cb and cb:IsShown() and cb:GetTop() and host:GetBottom() then
                local top = cb:GetTop() - host:GetBottom()
                if top < host:GetHeight() / 2 then y = top + 6 end -- the box sits low: go above it
            end
            holder:SetPoint("BOTTOMRIGHT", host, "BOTTOMRIGHT", -10, y)
        end
        local ok = CB.loaded and CB.recipes[id or 0] ~= nil
        add:SetEnabled(ok); pin:SetEnabled(ok)
        holder:Show()
    end)
end

--------------------------------------------------------------------------------
-- Minimap button (same look as the author's other addons)
--------------------------------------------------------------------------------

local mm
local function PlaceButton()
    local angle = math.rad(db.minimap.angle or 200)
    local r = (Minimap:GetWidth() / 2) + 5
    mm:ClearAllPoints()
    mm:SetPoint("CENTER", Minimap, "CENTER", math.cos(angle) * r, math.sin(angle) * r)
end

local function DragButton()
    local mx, my = Minimap:GetCenter()
    local cx, cy = GetCursorPosition()
    local scale = Minimap:GetEffectiveScale()
    db.minimap.angle = math.deg(math.atan2(cy / scale - my, cx / scale - mx)) % 360
    PlaceButton()
end

local function CreateMinimapButton()
    if mm or not Minimap then return end
    mm = CreateFrame("Button", "CraftBench_MinimapButton", Minimap)
    mm:SetSize(31, 31)
    mm:SetFrameStrata("MEDIUM")
    mm:SetFrameLevel(8)
    mm:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    mm:RegisterForDrag("LeftButton")
    mm:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
    local bg = mm:CreateTexture(nil, "BACKGROUND")
    bg:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
    bg:SetSize(20, 20)
    bg:SetPoint("TOPLEFT", 7, -5)
    local icon = mm:CreateTexture(nil, "ARTWORK")
    icon:SetTexture("Interface\\Icons\\Trade_Tailoring")
    icon:SetSize(19, 19)
    icon:SetPoint("TOPLEFT", 6, -5)
    icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    local border = mm:CreateTexture(nil, "OVERLAY")
    border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    border:SetSize(53, 53)
    border:SetPoint("TOPLEFT")
    mm:SetScript("OnClick", function(_, btn) if btn == "RightButton" then CB.ToggleTracker() else CraftBench_Toggle() end end)
    mm:SetScript("OnDragStart", function(self) self:SetScript("OnUpdate", DragButton) end)
    mm:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
    mm:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:AddLine("|cff4fb5ff" .. L.TITLE .. "|r |cffffd100by Maels Nikita|r")
        for _, row in ipairs(T.TIP_LINES) do GameTooltip:AddDoubleLine(row[1], row[2], 0.8, 0.8, 0.8, 1, 1, 1) end
        GameTooltip:Show()
    end)
    mm:SetScript("OnLeave", function() GameTooltip:Hide() end)
    PlaceButton()
    mm:SetShown(not db.minimap.hide)
end

--------------------------------------------------------------------------------
-- Entry points
--------------------------------------------------------------------------------

SLASH_CRAFTBENCH1 = "/etabli"
SLASH_CRAFTBENCH2 = "/craftbench"
SlashCmdList.CRAFTBENCH = function(msg)
    msg = (msg or ""):lower():match("^%s*(.-)%s*$")
    if msg == "suivi" or msg == "liste" or msg == "tracker" or msg == "list" then CB.ToggleTracker(); return end
    if msg == "skin" or msg == "apparence" then
        db.skin = db.skin == "dark" and "classic" or "dark"
        if CB.ApplySkin then CB.ApplySkin() end
        return
    end
    if msg == "bouton" or msg == "button" then
        db.minimap.hide = not db.minimap.hide
        if mm then mm:SetShown(not db.minimap.hide) end
        return
    end
    CraftBench_Toggle()
end

function CB.OnLogin()
    for _, set in ipairs(U.dbHooks) do set(CraftBenchDB) end
    CreateMinimapButton()
    CB.AttachProfessionButton()
    CB.HookOneForAll()
    -- 1.5.0: the on-screen list shows pinned recipes; pin what it showed before
    if not db.trackInit then
        if db.tracker and db.tracker.shown then for _, e in ipairs(db.list) do e.track = true end end
        db.trackInit = true
    end
    if db.tracker and db.tracker.shown then C_Timer.After(1, function() CB.ToggleTracker(true) end) end
end


U.AddToList = AddToList
U.InCmp = InCmp
U.ToggleCmp = ToggleCmp
U.Build = Build
U.SetPage = SetPage
U.SetProf = SetProf
