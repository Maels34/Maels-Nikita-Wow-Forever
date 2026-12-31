--------------------------------------------------------------------------------
-- Craft Bench — on-screen list
--------------------------------------------------------------------------------

local ADDON, ns = ...
local CB = ns.CB
local L = CB.L
local FR = CB.FR
local U = ns.UI
local T = U.T
local db -- CraftBenchDB, set on login
U.dbHooks[#U.dbHooks + 1] = function(v) db = v end
local Text, CrossButton, Btn, IconButton, Scroll, Pool = U.Text, U.CrossButton, U.Btn, U.IconButton, U.Scroll, U.Pool
local Panel = U.Panel


--------------------------------------------------------------------------------
-- On-screen list: a small movable window that stays up while you play. It shows
-- the bench list (recipes with - qty + and remove) and the materials with what
-- you own against what is needed; recipes can be added from its own search.
-- A profession can be given a window of its own (the button in the title bar):
-- its recipes and materials then leave the main window. All show and hide together.
--------------------------------------------------------------------------------

local wins = {} -- the windows built so far: [0] = the main one, [professionID] = its own
local TR_W, TR_MAXH = 400, 440

-- saved settings of a window: { point, folded }; the main one's hold split =
-- { [professionID] = settings of its window }
local function Conf(tr)
    db.tracker = db.tracker or {}
    return tr.prof and db.tracker.split and db.tracker.split[tr.prof] or db.tracker
end
local function IsSplit(prof) return db.tracker and db.tracker.split and db.tracker.split[prof] and true or false end

-- the pinned recipes a window shows
local function Tracked(tr)
    local out = {}
    for _, e in ipairs(db.list) do
        local rec = e.track and CB.recipes[e.id]
        if rec and (tr.prof == rec.prof or (not tr.prof and not IsSplit(rec.prof))) then out[#out + 1] = e end
    end
    return out
end

local function TrackerSearch(text, only)
    local out, seen = {}, {}
    local function take(prof)
        for _, h in ipairs(CB.Search(text, prof)) do
            if not seen[h.recipe.id] and #out < 8 then seen[h.recipe.id] = true; out[#out + 1] = h end
        end
    end
    if only then take(only) return out end
    take(db.prof)
    for prof in pairs(CB.byProf) do if prof ~= db.prof and #out < 8 then take(prof) end end
    return out
end

local function TrackerAdd(tr, rec)
    U.AddToList(rec.id)
    for _, e in ipairs(db.list) do if e.id == rec.id then e.track = true end end
    tr.search:SetText("")
    tr.search:ClearFocus()
    tr.sugg:Hide()
end

local function TrackerSuggest(tr)
    local text = tr.search:GetText()
    if not CB.LoadRecipes() or #CB.Norm(text) < 2 then tr.sugg:Hide(); return end
    tr.hits = TrackerSearch(text, tr.prof)
    for i = 1, 8 do
        local r, h = tr.suggRows[i], tr.hits[i]
        if h then
            r.icon:SetItem(h.recipe.out)
            r.name:SetText(CB.ColorName(h.recipe.out) .. "  |cff9d9d9d" .. (CB.PROF_NAMES[h.recipe.prof] or "") .. " " .. h.recipe.skill .. "|r")
            r:SetScript("OnClick", function()
                if IsControlKeyDown() and not IsShiftKeyDown() then CB.PinRecipe(h.recipe) else TrackerAdd(tr, h.recipe) end
            end)
            r:Show()
        else
            r:Hide()
        end
    end
    tr.sugg:SetHeight(math.max(1, #tr.hits) * 22 + 6)
    tr.sugg:SetShown(#tr.hits > 0)
end

local function TrRow(parent)
    local r = CreateFrame("Frame", nil, parent)
    r:SetSize(TR_W - 34, 22) -- same width as the scroll child, or the right side is clipped
    r.check = r:CreateTexture(nil, "ARTWORK")
    r.check:SetSize(14, 14)
    r.check:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
    r.icon = IconButton(r, 18)
    r.name = Text(r, "GameFontHighlightSmall")
    -- the name acts like the icon: tooltip on hover, shift-click links it in chat
    r.link = CreateFrame("Button", nil, r)
    r.link:SetAllPoints(r.name)
    r.link:SetScript("OnEnter", function() local f = r.icon:GetScript("OnEnter"); if f then f(r.icon) end end)
    r.link:SetScript("OnLeave", function() GameTooltip:Hide() end)
    r.link:SetScript("OnClick", function() r.icon:GetScript("OnClick")(r.icon) end)
    r.val = Text(r, "GameFontHighlightSmall", "RIGHT")
    r.val:SetPoint("RIGHT", -2, 0)
    -- hovering the count: where the stock is, character by character
    r.valHover = CreateFrame("Button", nil, r)
    r.valHover:SetPoint("RIGHT"); r.valHover:SetSize(100, 22)
    r.valHover:SetScript("OnEnter", function(self) if r.icon.itemID then U.StockTip(self, r.icon.itemID, 0) end end)
    r.valHover:SetScript("OnLeave", function() GameTooltip:Hide() end)
    r.del = CrossButton(r, 18); r.del:SetPoint("RIGHT", 0, 0)
    r.plus = Btn(r, "+", 18, 18); r.plus:SetPoint("RIGHT", r.del, "LEFT", -2, 0)
    r.qty = Text(r, "GameFontHighlightSmall", "CENTER"); r.qty:SetWidth(30); r.qty:SetPoint("RIGHT", r.plus, "LEFT", -2, 0)
    r.minus = Btn(r, "-", 18, 18); r.minus:SetPoint("RIGHT", r.qty, "LEFT", -2, 0)
    -- play: crafts the recipe (as many as the list asks and the bags allow)
    r.play = Btn(r, "", 18, 18); r.play:SetPoint("RIGHT", r.minus, "LEFT", -6, 0)
    r.play.arrow = r.play:CreateTexture(nil, "OVERLAY")
    r.play.arrow:SetTexture("Interface\\ChatFrame\\ChatFrameExpandArrow")
    r.play.arrow:SetSize(12, 12)
    r.play.arrow:SetPoint("CENTER", 1, 0)
    r.play:SetScript("OnLeave", function() GameTooltip:Hide() end)
    r.head = Text(r, "GameFontNormal")
    r.head:SetPoint("LEFT", 2, 0)
    r.headR = Text(r, "GameFontDisableSmall", "RIGHT")
    r.headR:SetPoint("RIGHT", -2, 0)
    -- on the materials' header: everything missing, to Forever - Shopping List
    r.buy = Btn(r, T.BUY_ALL, 70, 18)
    r.buy:SetPoint("LEFT", r.head, "RIGHT", 10, 1)
    r.buy:HookScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP"); GameTooltip:AddLine(T.BUY_ALL_TIP, 1, 1, 1, true); GameTooltip:Show()
    end)
    r.buy:HookScript("OnLeave", function() GameTooltip:Hide() end)
    r.line = r:CreateTexture(nil, "ARTWORK")
    r.line:SetPoint("BOTTOMLEFT"); r.line:SetPoint("BOTTOMRIGHT"); r.line:SetHeight(1)
    r.line:SetColorTexture(0.75, 0.6, 0.3, 0.5)
    function r:Kind(kind, depth)
        local isHead, isRec, isMat = kind == "head", kind == "rec", kind == "mat"
        self.head:SetShown(isHead); self.headR:SetShown(isHead); self.line:SetShown(isHead)
        self.buy:Hide()
        self.icon:SetShown(not isHead); self.name:SetShown(not isHead); self.link:SetShown(not isHead)
        self.minus:SetShown(isRec); self.play:SetShown(isRec); self.plus:SetShown(isRec); self.qty:SetShown(isRec); self.del:SetShown(isRec)
        self.val:SetShown(isMat); self.valHover:SetShown(isMat)
        self.check:Hide()
        local x = (depth or 0) * 16
        self.icon:ClearAllPoints(); self.icon:SetPoint("LEFT", 2 + x, 0)
        self.name:ClearAllPoints(); self.name:SetPoint("LEFT", 24 + x, 0)
        local w = self:GetWidth()
        self.name:SetWidth(isRec and (w - 24 - x - 124) or (w - 24 - x - 104))
        self.check:ClearAllPoints(); self.check:SetPoint("RIGHT", self.icon, "LEFT", -1, 0)
    end
    return r
end

local function RefreshWindow(tr)
    if not tr:IsShown() then return end
    -- folded: the title bar only, with how many recipes and how many can be
    -- crafted right now
    local folded = Conf(tr).folded
    local tracked = Tracked(tr)
    tr.fold:SetText(folded and "+" or "-")
    tr.search:SetShown(not folded); tr.scroll:SetShown(not folded)
    if folded then
        local n, ready = #tracked, 0
        for _, e in ipairs(tracked) do
            local rec = CB.recipes[e.id]
            if CB.CraftableNow(rec) > 0 and CB.KnownHere(rec) ~= false then ready = ready + 1 end
        end
        tr.sum:SetText(T.TR_SUM:format(n) .. (ready > 0 and ("  |cff5fe04a" .. T.TR_READY:format(ready) .. "|r") or ""))
        tr.sum:Show(); tr.empty:Hide(); tr.sugg:Hide()
        tr:SetHeight(32)
        return
    end
    tr.sum:Hide()
    tr.pool:Reset()
    local sc = tr.scroll.child
    local y = 0
    -- the scroll bar only shows when the list is longer than the window allows;
    -- it then gets its room on the right (and above / below for its arrows)
    local rowW = tr.scrolling and (TR_W - 58) or (TR_W - 34)
    local function row(kind, depth)
        local r = tr.pool:Get(sc)
        r:SetWidth(rowW)
        r:ClearAllPoints()
        r:SetPoint("TOPLEFT", 0, y)
        r:Kind(kind, depth)
        y = y - 22
        return r
    end
    tr.empty:SetShown(#tracked == 0)
    if #tracked > 0 then
        local h = row("head"); h.head:SetText(T.TR_PLANNED); h.headR:SetText("")
        for _, e in ipairs(tracked) do
            local rec = CB.recipes[e.id]
            if rec then
                local r = row("rec")
                r.icon:SetItem(rec.out)
                r.icon.chatRecipe = function() return rec, e.qty end
                r.name:SetText(CB.ColorName(rec.out))
                r.qty:SetText(e.qty)
                r.minus:SetScript("OnClick", function() e.qty = math.max(1, e.qty - 1); e.ex = nil; CB.Changed() end)
                r.plus:SetScript("OnClick", function() e.qty = e.qty + 1; e.ex = nil; CB.Changed() end)
                -- the cross takes it off this list only; it stays on the bench
                r.del:SetScript("OnClick", function() e.track = nil; CB.Changed() end)
                local ready, n, why = CB.CraftCheck(rec, e.qty)
                r.play:SetEnabled(ready)
                r.play.arrow:SetVertexColor(ready and 0.37 or 0.45, ready and 0.88 or 0.45, ready and 0.29 or 0.45)
                r.play:SetScript("OnClick", function()
                    local res = CB.Craft(rec, n)
                    local msg = T["MAKE_" .. res] or T.MAKE_fail
                    print("|cff4fb5ff" .. L.TITLE .. "|r " .. msg:format(CB.ColorName(rec.out), n))
                end)
                r.play:SetScript("OnEnter", function(self)
                    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
                    if ready then GameTooltip:AddLine(T.PLAY_TIP:format(n * rec.min), 1, 1, 1)
                    else GameTooltip:AddLine(T["WHY_" .. why]:format(CB.PROF_NAMES[rec.prof] or "", rec.skill), 1, 0.82, 0, true) end
                    GameTooltip:Show()
                end)
            end
        end
        y = y - 4
        h = row("head"); h.head:SetText(T.TR_MATS); h.headR:SetText(T.TR_HAVE)
        local missing = {} -- { {id, how many}, ... } to buy, but what vendors sell
        h.buy:SetShown(CB.HasBuyList())
        h.buy:SetScript("OnClick", function() CB.SendToBuyList(missing) end)
        -- materials: direct reagents, with what a crafted one is made of underneath
        local plan = CB.Plan(tracked, db.useInv)
        for id, a in pairs(plan.agg) do a.id = id end
        local function order(list)
            table.sort(list, function(p, q)
                if (p.craft > 0) ~= (q.craft > 0) then return p.craft > 0 end
                return p.id < q.id
            end)
            return list
        end
        local placed = {}
        local function add(a, depth)
            if placed[a.id] then return end
            placed[a.id] = true
            local r = row("mat", depth)
            r.icon:SetItem(a.id)
            local d = CB.OwnedDetail(a.id)
            local have = d.here + d.other
            r.icon.missing = math.max(0, a.need - have)
            if a.craft == 0 and have < a.need and a.how ~= "vendor" then missing[#missing + 1] = { a.id, a.need - have } end
            local name = CB.ColorName(a.id)
            if a.craft > 0 then name = name .. "  |cff3d9cff" .. T.CRAFT .. " " .. a.craft .. "|r"
            -- need is what the crafts left to do take (owned bolts are deducted):
            -- say how many are still to find
            elseif have < a.need then name = name .. "  |cffff9d3a" .. T.TR_LEFT:format(a.need - have) .. "|r" end
            -- not enough in the bags: say where the rest is (this character's bank, another character)
            local ok = d.here >= a.need
            if not ok and d.other > 0 then
                local bank = 0
                for _, c in ipairs(d.rows) do if c.current then bank = c.bank end end
                if bank > 0 then name = name .. "  |cff6fc3ff" .. T.TR_BANK .. "|r" end
                if d.other > bank then name = name .. "  |cffc79bff" .. T.TR_ALT .. "|r" end
            end
            r.name:SetText(name)
            -- "0 (4) / 1": in the bags, (bank + other characters), needed; green =
            -- enough in the bags, yellow = enough or some elsewhere, red = none at all
            r.val:SetText((ok and "|cff5fe04a" or (have > 0 and "|cffffd100" or "|cffff5b3a")) .. d.here .. "|r"
                .. (d.other > 0 and (" |cffb0a080(" .. d.other .. ")|r") or "") .. " |cff9d9d9d/|r " .. a.need)
            r.check:SetShown(ok and depth == 0)
            if depth >= 2 then return end
            local kids = {}
            for _, k in pairs(plan.agg) do
                if not k.direct and k.parents[a.id] and not placed[k.id] then kids[#kids + 1] = k end
            end
            if a.craft > 0 then for _, k in ipairs(order(kids)) do add(k, depth + 1) end end
        end
        local tops = {}
        for _, a in pairs(plan.agg) do if a.direct then tops[#tops + 1] = a end end
        for _, a in ipairs(order(tops)) do add(a, 0) end
    end
    local contentH = -y
    local scrolling = contentH > TR_MAXH
    if scrolling ~= (tr.scrolling or false) then
        tr.scrolling = scrolling
        return RefreshWindow(tr) -- lay the rows out again at the other width
    end
    sc:SetHeight(math.max(10, contentH))
    sc:SetWidth(rowW)
    local bar = tr.scroll.ScrollBar
    if bar then bar:SetShown(scrolling) end
    tr.scroll:ClearAllPoints()
    tr.scroll:SetPoint("TOPLEFT", 12, scrolling and -74 or -56)
    tr.scroll:SetWidth(rowW)
    local viewH = scrolling and TR_MAXH or math.max(contentH, 40)
    tr.scroll:SetHeight(viewH)
    tr:SetHeight(viewH + (scrolling and 100 or 66))
    if not scrolling then tr.scroll:SetVerticalScroll(0) end
end

function CB.RefreshTracker()
    if not (wins[0] and wins[0]:IsShown()) then return end
    if not CB.LoadRecipes() then return end
    CB.ResetMemo()
    for _, tr in pairs(wins) do RefreshWindow(tr) end
end

local function SaveTrackerPos(tr)
    local p, _, rp, x, y = tr:GetPoint(1)
    Conf(tr).point = { p, rp, x, y }
end

local ShowWindows -- defined below

-- gives a profession its own window, or puts it back in the main one
local function SetSplit(prof, on)
    db.tracker = db.tracker or {}
    db.tracker.split = db.tracker.split or {}
    db.tracker.split[prof] = on and (db.tracker.split[prof] or {}) or nil
    ShowWindows()
end

-- the title bar button of the main window: tick the professions that get their own
local function SplitMenu(owner)
    local ids = {}
    for id in pairs(CB.byProf) do if CB.PROF_NAMES[id] then ids[#ids + 1] = id end end
    table.sort(ids, function(a, b) return CB.PROF_NAMES[a] < CB.PROF_NAMES[b] end)
    if not (MenuUtil and MenuUtil.CreateContextMenu) then return end
    MenuUtil.CreateContextMenu(owner, function(_, root)
        root:CreateTitle(T.TR_SPLIT)
        for _, id in ipairs(ids) do
            root:CreateCheckbox(CB.PROF_NAMES[id], function() return IsSplit(id) end, function() SetSplit(id, not IsSplit(id)) end)
        end
    end)
end

-- first place of a profession's window: beside the main one, each a bit lower
local function PlaceBeside(tr)
    local main, n = wins[0], 0
    for prof, w in pairs(wins) do if prof ~= 0 and w ~= tr and w:IsShown() then n = n + 1 end end
    local left, top = main:GetLeft(), main:GetTop()
    if not (left and top) then tr:SetPoint("CENTER", UIParent, "CENTER", 0, -30 * n) return end
    local x = left - TR_W - 8
    if x < 0 then x = left + TR_W + 8 end
    tr:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x, top - 40 * n)
    SaveTrackerPos(tr)
end

-- prof: nil for the main window
local function BuildTracker(prof)
    if wins[prof or 0] then
        local w = wins[prof or 0]
        -- put back in the main window then split again: it stays where it was
        if not Conf(w).point and w:GetPoint(1) and prof then SaveTrackerPos(w) end
        return w
    end
    local tr = Panel(UIParent)
    tr.prof = prof
    if prof then CB.Preload(prof) end -- names in the client's language, for its search
    wins[prof or 0] = tr
    tr:SetSize(TR_W, 200)
    tr:SetFrameStrata("MEDIUM")
    tr:SetClampedToScreen(true)
    tr:SetMovable(true)
    tr:EnableMouse(true)
    tr:RegisterForDrag("LeftButton")
    tr:SetScript("OnDragStart", tr.StartMoving)
    tr:SetScript("OnDragStop", function(self) self:StopMovingOrSizing(); SaveTrackerPos(tr) end)
    local pt = Conf(tr).point
    if pt then tr:SetPoint(pt[1], UIParent, pt[2], pt[3], pt[4]) elseif prof then PlaceBeside(tr) else tr:SetPoint("RIGHT", UIParent, "RIGHT", -80, 60) end

    tr.title = CreateFrame("Button", nil, tr)
    tr.title:SetPoint("TOPLEFT", 10, -6)
    tr.title:SetSize(TR_W - 104, 20)
    tr.title.text = Text(tr.title, "GameFontNormal")
    tr.title.text:SetPoint("LEFT")
    local icon = prof and C_TradeSkillUI and C_TradeSkillUI.GetTradeSkillTexture and C_TradeSkillUI.GetTradeSkillTexture(prof)
    tr.title.text:SetText("|T" .. (icon or "Interface\\Icons\\Trade_Tailoring") .. ":14:14:0:0:64:64:5:59:5:59|t " .. (prof and CB.PROF_NAMES[prof] or L.TITLE))
    tr.title:RegisterForDrag("LeftButton")
    tr.title:SetScript("OnDragStart", function() tr:StartMoving() end)
    tr.title:SetScript("OnDragStop", function() tr:StopMovingOrSizing(); SaveTrackerPos(tr) end)
    tr.title:SetScript("OnClick", function() if not (U.frame and U.frame:IsShown()) then CraftBench_Toggle() end end)
    tr.title:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP"); GameTooltip:AddLine(T.TR_TIP, 1, 1, 1, true); GameTooltip:Show()
    end)
    tr.title:SetScript("OnLeave", function() GameTooltip:Hide() end)
    tr.close = CrossButton(tr, 20)
    tr.close:SetPoint("TOPRIGHT", -6, -6)
    -- the main window's cross hides the list; a profession's puts it back in the main one
    tr.close:SetScript("OnClick", function()
        GameTooltip:Hide()
        if prof then SetSplit(prof, false) else CB.ToggleTracker(false) end
    end)
    if prof then
        -- both skins' crosses (the game's sits on top of ours in the classic one)
        for _, b in ipairs({ tr.close, tr.close.blizz }) do
            b:HookScript("OnEnter", function(self)
                GameTooltip:SetOwner(self, "ANCHOR_TOP"); GameTooltip:AddLine(T.TR_MERGE); GameTooltip:Show()
            end)
            b:HookScript("OnLeave", function() GameTooltip:Hide() end)
        end
    end
    -- fold / unfold to the title bar
    tr.fold = Btn(tr, "-", 20, 18)
    tr.fold:SetPoint("RIGHT", tr.close, "LEFT", -4, 0)
    tr.fold:SetScript("OnClick", function()
        Conf(tr).folded = not Conf(tr).folded or nil
        CB.RefreshTracker()
    end)
    tr.fold:HookScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP"); GameTooltip:AddLine(Conf(tr).folded and T.TR_UNFOLD or T.TR_FOLD); GameTooltip:Show()
    end)
    tr.fold:HookScript("OnLeave", function() GameTooltip:Hide() end)
    if not prof then
        -- a window of its own for a profession; drawn as two small windows
        tr.split = Btn(tr, "", 20, 18)
        tr.split:SetPoint("RIGHT", tr.fold, "LEFT", -4, 0)
        for i = 1, 2 do
            local t = tr.split:CreateTexture(nil, "OVERLAY", nil, i)
            t:SetSize(7, 6)
            t:SetPoint("CENTER", i == 1 and -2 or 2, i == 1 and 2 or -2)
            if i == 1 then t:SetColorTexture(0.6, 0.5, 0.25, 1) else t:SetColorTexture(1, 0.82, 0, 1) end
        end
        tr.split:SetScript("OnClick", function(self) GameTooltip:Hide(); SplitMenu(self) end)
        tr.split:HookScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_TOP"); GameTooltip:AddLine(T.TR_SPLIT); GameTooltip:Show()
        end)
        tr.split:HookScript("OnLeave", function() GameTooltip:Hide() end)
    end
    tr.sum = Text(tr, "GameFontHighlightSmall", "RIGHT")
    tr.sum:SetPoint("RIGHT", tr.split or tr.fold, "LEFT", -8, 0)
    tr.sum:SetTextColor(0.6, 0.61, 0.66)
    tr.sum:Hide()

    tr.search = CreateFrame("EditBox", nil, tr, "SearchBoxTemplate")
    tr.search:SetSize(TR_W - 26, 20)
    tr.search:SetPoint("TOPLEFT", 14, -30)
    tr.search:SetAutoFocus(false)
    if tr.search.Instructions then tr.search.Instructions:SetText(T.TR_ADD) end
    tr.search:HookScript("OnTextChanged", function(_, user) if user then TrackerSuggest(tr) end end)
    tr.search:SetScript("OnEnterPressed", function(self)
        if tr.hits and tr.hits[1] and tr.sugg:IsShown() then TrackerAdd(tr, tr.hits[1].recipe) else self:ClearFocus() end
    end)
    tr.search:SetScript("OnEscapePressed", function(self) self:SetText(""); self:ClearFocus(); tr.sugg:Hide() end)
    tr.search:HookScript("OnEditFocusLost", function() C_Timer.After(0.2, function() if tr.sugg:IsShown() and not tr.sugg:IsMouseOver() then tr.sugg:Hide() end end) end)

    tr.sugg = Panel(tr)
    tr.sugg:SetFrameStrata("DIALOG")
    tr.sugg:SetPoint("TOPLEFT", tr.search, "BOTTOMLEFT", -6, -2)
    tr.sugg:SetWidth(TR_W - 14)
    tr.sugg:Hide()
    tr.suggRows = {}
    for i = 1, 8 do
        local r = CreateFrame("Button", nil, tr.sugg)
        r:SetSize(TR_W - 26, 22)
        r:SetPoint("TOPLEFT", 6, -3 - (i - 1) * 22)
        r:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
        r.icon = IconButton(r, 18); r.icon:SetPoint("LEFT", 2, 0); r.icon:EnableMouse(false)
        r.name = Text(r, "GameFontHighlightSmall"); r.name:SetPoint("LEFT", 24, 0); r.name:SetWidth(TR_W - 56)
        tr.suggRows[i] = r
    end

    tr.scroll = Scroll(tr, TR_W - 34, 100)
    tr.scroll:SetPoint("TOPLEFT", 12, -56)
    tr.scroll.child:SetWidth(TR_W - 34)
    tr.pool = Pool(TrRow)
    tr.empty = Text(tr, "GameFontDisableSmall", "CENTER")
    tr.empty:SetPoint("TOP", 0, -66)
    tr.empty:SetWidth(TR_W - 30)
    tr.empty:SetWordWrap(true)
    tr.empty:SetText(T.TR_EMPTY)
    tr:Hide()
    return tr
end

-- shows or hides every window as the settings say
function ShowWindows()
    local shown = db.tracker and db.tracker.shown or false
    BuildTracker():SetShown(shown)
    if shown then for prof in pairs(db.tracker.split or {}) do BuildTracker(prof) end end
    for prof, tr in pairs(wins) do if prof ~= 0 then tr:SetShown(shown and IsSplit(prof)) end end
    CB.RefreshTracker()
end

function CB.ToggleTracker(show)
    if not CB.LoadRecipes() then return end
    if show == nil then show = not BuildTracker():IsShown() end
    db.tracker = db.tracker or {}
    db.tracker.shown = show and true or false
    ShowWindows()
    if U.frame and U.frame.cbTrackBtn then U.frame.cbTrackBtn:SetText(show and T.TR_HIDE or T.TR_SHOW) end
end

