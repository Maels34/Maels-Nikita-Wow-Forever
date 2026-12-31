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
--------------------------------------------------------------------------------

local tr -- the window
local TR_W, TR_MAXH = 350, 440

local function TrackerSearch(text)
    local out, seen = {}, {}
    local function take(prof)
        for _, h in ipairs(CB.Search(text, prof)) do
            if not seen[h.recipe.id] and #out < 8 then seen[h.recipe.id] = true; out[#out + 1] = h end
        end
    end
    take(db.prof)
    for prof in pairs(CB.byProf) do if prof ~= db.prof and #out < 8 then take(prof) end end
    return out
end

local function TrackerAdd(rec)
    U.AddToList(rec.id)
    for _, e in ipairs(db.list) do if e.id == rec.id then e.track = true end end
    tr.search:SetText("")
    tr.search:ClearFocus()
    tr.sugg:Hide()
end

local function TrackerSuggest()
    local text = tr.search:GetText()
    if not CB.LoadRecipes() or #CB.Norm(text) < 2 then tr.sugg:Hide(); return end
    tr.hits = TrackerSearch(text)
    for i = 1, 8 do
        local r, h = tr.suggRows[i], tr.hits[i]
        if h then
            r.icon:SetItem(h.recipe.out)
            r.name:SetText(CB.ColorName(h.recipe.out) .. "  |cff9d9d9d" .. (CB.PROF_NAMES[h.recipe.prof] or "") .. " " .. h.recipe.skill .. "|r")
            r:SetScript("OnClick", function()
                if IsControlKeyDown() and not IsShiftKeyDown() then CB.PinRecipe(h.recipe) else TrackerAdd(h.recipe) end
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
    r.line = r:CreateTexture(nil, "ARTWORK")
    r.line:SetPoint("BOTTOMLEFT"); r.line:SetPoint("BOTTOMRIGHT"); r.line:SetHeight(1)
    r.line:SetColorTexture(0.75, 0.6, 0.3, 0.5)
    function r:Kind(kind, depth)
        local isHead, isRec, isMat = kind == "head", kind == "rec", kind == "mat"
        self.head:SetShown(isHead); self.headR:SetShown(isHead); self.line:SetShown(isHead)
        self.icon:SetShown(not isHead); self.name:SetShown(not isHead); self.link:SetShown(not isHead)
        self.minus:SetShown(isRec); self.play:SetShown(isRec); self.plus:SetShown(isRec); self.qty:SetShown(isRec); self.del:SetShown(isRec)
        self.val:SetShown(isMat)
        self.check:Hide()
        local x = (depth or 0) * 16
        self.icon:ClearAllPoints(); self.icon:SetPoint("LEFT", 2 + x, 0)
        self.name:ClearAllPoints(); self.name:SetPoint("LEFT", 24 + x, 0)
        local w = self:GetWidth()
        self.name:SetWidth(isRec and (w - 24 - x - 124) or (w - 24 - x - 74))
        self.check:ClearAllPoints(); self.check:SetPoint("RIGHT", self.icon, "LEFT", -1, 0)
    end
    return r
end

function CB.RefreshTracker()
    if not (tr and tr:IsShown()) then return end
    if not CB.LoadRecipes() then return end
    CB.ResetMemo()
    -- folded: the title bar only, with how many recipes and how many can be
    -- crafted right now
    local folded = db.tracker and db.tracker.folded
    tr.fold:SetText(folded and "+" or "-")
    tr.search:SetShown(not folded); tr.scroll:SetShown(not folded)
    if folded then
        local n, ready = 0, 0
        for _, e in ipairs(db.list) do
            local rec = e.track and CB.recipes[e.id]
            if rec then
                n = n + 1
                if CB.CraftableNow(rec) > 0 and CB.KnownHere(rec) ~= false then ready = ready + 1 end
            end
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
    local tracked = {}
    for _, e in ipairs(db.list) do if e.track then tracked[#tracked + 1] = e end end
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
            local name = CB.ColorName(a.id)
            if a.craft > 0 then name = name .. "  |cff3d9cff" .. T.CRAFT .. " " .. a.craft .. "|r" end
            -- under a crafted material: what the ones you own already hold counts on
            -- both sides (40 bolts of 78 owned: 160 cloth done out of 312)
            local need, done = a.need, not a.direct and plan.done[a.id] or 0
            if done > 0 then
                have, need = have + done, need + done
                name = name .. "  |cff9d9d9d" .. T.TR_DONE:format(done) .. "|r"
            end
            r.name:SetText(name)
            local ok = have >= need
            r.val:SetText((ok and "|cff5fe04a" or (have > 0 and "|cffffd100" or "|cffff5b3a")) .. have .. "|r |cff9d9d9d/|r " .. need)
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
        return CB.RefreshTracker() -- lay the rows out again at the other width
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

local function SaveTrackerPos()
    local p, _, rp, x, y = tr:GetPoint(1)
    db.tracker = db.tracker or {}
    db.tracker.point = { p, rp, x, y }
end

local function BuildTracker()
    if tr then return end
    tr = Panel(UIParent)
    tr:SetSize(TR_W, 200)
    tr:SetFrameStrata("MEDIUM")
    tr:SetClampedToScreen(true)
    tr:SetMovable(true)
    tr:EnableMouse(true)
    tr:RegisterForDrag("LeftButton")
    tr:SetScript("OnDragStart", tr.StartMoving)
    tr:SetScript("OnDragStop", function(self) self:StopMovingOrSizing(); SaveTrackerPos() end)
    local pt = db.tracker and db.tracker.point
    if pt then tr:SetPoint(pt[1], UIParent, pt[2], pt[3], pt[4]) else tr:SetPoint("RIGHT", UIParent, "RIGHT", -80, 60) end

    tr.title = CreateFrame("Button", nil, tr)
    tr.title:SetPoint("TOPLEFT", 10, -6)
    tr.title:SetSize(TR_W - 80, 20)
    tr.title.text = Text(tr.title, "GameFontNormal")
    tr.title.text:SetPoint("LEFT")
    tr.title.text:SetText("|TInterface\\Icons\\Trade_Tailoring:14:14:0:0:64:64:5:59:5:59|t " .. L.TITLE)
    tr.title:RegisterForDrag("LeftButton")
    tr.title:SetScript("OnDragStart", function() tr:StartMoving() end)
    tr.title:SetScript("OnDragStop", function() tr:StopMovingOrSizing(); SaveTrackerPos() end)
    tr.title:SetScript("OnClick", function() if not (U.frame and U.frame:IsShown()) then CraftBench_Toggle() end end)
    tr.title:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP"); GameTooltip:AddLine(T.TR_TIP, 1, 1, 1, true); GameTooltip:Show()
    end)
    tr.title:SetScript("OnLeave", function() GameTooltip:Hide() end)
    tr.close = CrossButton(tr, 20)
    tr.close:SetPoint("TOPRIGHT", -6, -6)
    tr.close:SetScript("OnClick", function() CB.ToggleTracker(false) end)
    -- fold / unfold to the title bar
    tr.fold = Btn(tr, "-", 20, 18)
    tr.fold:SetPoint("RIGHT", tr.close, "LEFT", -4, 0)
    tr.fold:SetScript("OnClick", function()
        db.tracker = db.tracker or {}
        db.tracker.folded = not db.tracker.folded or nil
        CB.RefreshTracker()
    end)
    tr.fold:HookScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP"); GameTooltip:AddLine(db.tracker and db.tracker.folded and T.TR_UNFOLD or T.TR_FOLD); GameTooltip:Show()
    end)
    tr.fold:HookScript("OnLeave", function() GameTooltip:Hide() end)
    tr.sum = Text(tr, "GameFontHighlightSmall", "RIGHT")
    tr.sum:SetPoint("RIGHT", tr.fold, "LEFT", -8, 0)
    tr.sum:SetTextColor(0.6, 0.61, 0.66)
    tr.sum:Hide()

    tr.search = CreateFrame("EditBox", nil, tr, "SearchBoxTemplate")
    tr.search:SetSize(TR_W - 26, 20)
    tr.search:SetPoint("TOPLEFT", 14, -30)
    tr.search:SetAutoFocus(false)
    if tr.search.Instructions then tr.search.Instructions:SetText(T.TR_ADD) end
    tr.search:HookScript("OnTextChanged", function(_, user) if user then TrackerSuggest() end end)
    tr.search:SetScript("OnEnterPressed", function(self)
        if tr.hits and tr.hits[1] and tr.sugg:IsShown() then TrackerAdd(tr.hits[1].recipe) else self:ClearFocus() end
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
end

function CB.ToggleTracker(show)
    if not CB.LoadRecipes() then return end
    BuildTracker()
    if show == nil then show = not tr:IsShown() end
    db.tracker = db.tracker or {}
    db.tracker.shown = show and true or false
    tr:SetShown(show)
    if U.frame and U.frame.cbTrackBtn then U.frame.cbTrackBtn:SetText(show and T.TR_HIDE or T.TR_SHOW) end
    if show then CB.RefreshTracker() end
end

