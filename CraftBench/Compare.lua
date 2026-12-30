--------------------------------------------------------------------------------
-- Craft Bench — page 2: compare recipes side by side
--------------------------------------------------------------------------------

local ADDON, ns = ...
local CB = ns.CB
local L = CB.L
local FR = CB.FR
local U = ns.UI
local T = U.T
local db -- CraftBenchDB, set on login
U.dbHooks[#U.dbHooks + 1] = function(v) db = v end
local Money, Text, Btn, StockText, StockTip, ItemTip = U.Money, U.Text, U.Btn, U.StockText, U.StockTip, U.ItemTip
local IconButton, Scroll, Pool, PaintPanel, Panel, ResaleLine = U.IconButton, U.Scroll, U.Pool, U.PaintPanel, U.Panel, U.ResaleLine
local cmp = U.cmp

--------------------------------------------------------------------------------
-- Page 2: compare
--------------------------------------------------------------------------------

local PAL = { { 0.91, 0.71, 0.22 }, { 0.24, 0.61, 1 }, { 0.71, 0.36, 1 }, { 0.12, 1, 0 }, { 1, 0.5, 0 },
    { 1, 0.36, 0.23 }, { 0.25, 0.78, 0.92 }, { 0.96, 0.55, 0.73 }, { 0.78, 0.61, 0.43 }, { 0.62, 0.62, 0.62 } }

local function MakeCmpBlock(parent)
    local b = Panel(parent, { 0.12, 0.08, 0.04, 0.9 })
    b:SetWidth(920)
    b.icon = IconButton(b, 40)
    b.icon:SetPoint("TOPLEFT", 10, -10)
    b.name = Text(b, "GameFontNormalLarge")
    b.name:SetPoint("TOPLEFT", 58, -10)
    b.name:SetWidth(420)
    b.sub = Text(b, "GameFontHighlightSmall")
    b.sub:SetPoint("TOPLEFT", 58, -32)
    b.sub:SetWidth(420)
    b.sub:SetTextColor(0.75, 0.68, 0.55)
    b.cost = Text(b, "GameFontHighlightLarge", "RIGHT")
    b.cost:SetPoint("TOPRIGHT", -200, -12)
    b.total = Text(b, "GameFontHighlight", "RIGHT")
    b.total:SetPoint("TOPRIGHT", -200, -33)

    b.best = b:CreateTexture(nil, "OVERLAY")
    b.best:SetTexture("Interface\\GroupFrame\\UI-Group-LeaderIcon")
    b.best:SetSize(18, 18)
    b.best:SetPoint("RIGHT", b.cost, "LEFT", -6, 0)
    -- remove cross in the corner (like the bench cards), then + Bench / + List
    b.rm = U.CrossButton(b, 24)
    b.rm:SetSize(24, 24)
    b.rm:SetPoint("TOPRIGHT", -4, -4)
    b.track = Btn(b, T.PW_TRACK, 70, 22)
    b.track:SetPoint("TOPRIGHT", -34, -8)
    b.add = Btn(b, T.PW_BENCH, 80, 22)
    b.add:SetPoint("RIGHT", b.track, "LEFT", -4, 0)
    b.qty = CreateFrame("EditBox", nil, b, "InputBoxTemplate")
    -- under the icon (the cost lines take the right side)
    b.qty:SetSize(34, 18)
    b.qty:SetPoint("TOPLEFT", 16, -72)
    b.qty:SetAutoFocus(false)
    b.qty:SetNumeric(true)
    b.qty:SetJustifyH("CENTER")
    b.qtyLbl = Text(b, "GameFontNormalSmall", "CENTER")
    b.qtyLbl:SetPoint("TOP", b.qty, "TOP", -3, 14)
    b.qtyLbl:SetWidth(54)
    b.barBg = b:CreateTexture(nil, "ARTWORK")
    b.barBg:SetColorTexture(0, 0, 0, 0.5)
    b.barBg:SetPoint("TOPLEFT", 58, -58)
    b.barBg:SetSize(840, 12)
    b.segs, b.lines = {}, {}
    local function hdr(label, x, w)
        local t = Text(b, "GameFontNormalSmall", "RIGHT")
        t:SetPoint("TOPLEFT", 58 + x, -76); t:SetWidth(w); t:SetText(label)
        return t
    end
    b.hNeed, b.hStock, b.hShort = hdr(T.COL_NEED, 400, 50), hdr(T.COL_STOCK, 460, 90), hdr(T.COL_SHORT, 560, 110)
    b.hCost = hdr(T.COL_COST, 730, 110)
    b.info = Text(b, "GameFontHighlightSmall")
    b.info:SetTextColor(0.8, 0.75, 0.65)
    b.resale = Text(b, "GameFontHighlightSmall")
    return b
end

local function BuildCompare(p)
    local lbl = Text(p, "GameFontNormal")
    lbl:SetPoint("TOPLEFT", 10, -10)
    lbl:SetText(T.QTY)
    cmp.qty = CreateFrame("EditBox", nil, p, "InputBoxTemplate")
    cmp.qty:SetSize(50, 20)
    cmp.qty:SetPoint("LEFT", lbl, "RIGHT", 10, 0)
    cmp.qty:SetAutoFocus(false)
    cmp.qty:SetNumeric(true)
    cmp.qty:SetJustifyH("CENTER")
    local function setQty(self)
        local v = math.max(1, math.min(9999, tonumber(self:GetText()) or 1))
        self:ClearFocus()
        -- the global quantity applies to every recipe (own quantities are dropped)
        if v ~= db.cmpQty or next(db.cmpQtys or {}) then db.cmpQty = v; db.cmpQtys = {}; CB.Changed() end
    end
    cmp.qty:SetScript("OnEnterPressed", setQty)
    cmp.qty:SetScript("OnEditFocusLost", setQty)
    -- empties the comparison
    local clear = Btn(p, T.CMP_CLEAR, 110, 22)
    clear:SetPoint("TOPRIGHT", -16, -6)
    clear:SetScript("OnClick", function() wipe(db.cmp); db.cmpQtys = {}; CB.Changed() end)
    local hint = Text(p, "GameFontDisableSmall")
    hint:SetPoint("LEFT", cmp.qty, "RIGHT", 16, 0)
    hint:SetPoint("RIGHT", clear, "LEFT", -12, 0)
    hint:SetWordWrap(true)
    hint:SetText(T.QTY_HINT .. "   " .. T.BAR_HINT)
    cmp.scroll = Scroll(p, 930, 486)
    cmp.scroll:SetPoint("TOPLEFT", 6, -36)
    cmp.pool = Pool(MakeCmpBlock)
    cmp.empty = Text(p, "GameFontDisable", "CENTER")
    cmp.empty:SetPoint("CENTER")
    cmp.empty:SetWordWrap(true)
    cmp.empty:SetText(T.EMPTY_CMP)
end

local function RenderCompare()
    cmp.pool:Reset()
    cmp.empty:SetShown(#db.cmp == 0)
    local own = CB.Owned()
    local qty = db.cmpQty or 1
    if not cmp.qty:HasFocus() then cmp.qty:SetText(tostring(qty)) end
    local res = {}
    for _, id in ipairs(db.cmp) do
        local rec = CB.recipes[id]
        if rec then
            local q = (db.cmpQtys and db.cmpQtys[id]) or qty
            local full = CB.Plan({ { id = id, qty = q } }, false)
            local withInv = CB.Plan({ { id = id, qty = q } }, true)
            local unitCost, miss = CB.RecipeUnitCost(rec)
            res[#res + 1] = { rec = rec, qty = q, unit = unitCost, total = full.total, inv = withInv.total, root = full.roots[1], miss = miss }
        end
    end
    local best
    for _, x in ipairs(res) do if x.miss == 0 and (not best or x.unit < best) then best = x.unit end end
    local child = cmp.scroll.child
    local y = 0
    for _, x in ipairs(res) do
        local b = cmp.pool:Get(child)
        b:SetPoint("TOPLEFT", 0, y)
        local rec = x.rec
        local qty = x.qty
        local own_q = db.cmpQtys and db.cmpQtys[rec.id]
        b.qtyLbl:SetText(own_q and ("|cffffd100" .. T.QTY_OWN .. "|r") or T.QTY_SHORT)
        if not b.qty:HasFocus() then b.qty:SetText(tostring(qty)) end
        local function setOwn(self)
            local v = math.max(1, math.min(9999, tonumber(self:GetText()) or 1))
            self:ClearFocus()
            db.cmpQtys = db.cmpQtys or {}
            local nv = (v ~= (db.cmpQty or 1)) and v or nil
            if db.cmpQtys[rec.id] ~= nv then db.cmpQtys[rec.id] = nv; CB.Changed() end
        end
        b.qty:SetScript("OnEnterPressed", setOwn)
        b.qty:SetScript("OnEditFocusLost", setOwn)
        b.icon:SetItem(rec.out)
        b.icon.chatRecipe = function() return rec, qty end
        b.name:SetText(CB.ColorName(rec.out))
        local en = CB.EnName(rec.out)
        local who = CB.KnownBy(rec.id)
        b.sub:SetText((en and en ~= CB.Name(rec.out) and ("|cff9d9d9d" .. en .. "|r  ·  ") or "") .. (CB.PROF_NAMES[rec.prof] or "") .. " " .. rec.skill
            .. (#who > 0 and ("  ·  |cff5fe04a" .. T.KNOWN .. "|r") or "") .. (x.miss > 0 and ("  ·  |cffff5b3a" .. T.PRICES_MISSING:format(x.miss) .. "|r") or ""))
        -- big line: left to buy (stock deducted); small line: total without stock
        local totalTxt = "|cffb0a080" .. T.TOTAL_X:format(qty) .. "|r " .. Money(x.total, x.miss > 0)
        if db.useInv then
            b.cost:SetText("|cffb0a080" .. T.TO_SPEND .. "|r " .. Money(x.inv, x.miss > 0))
            b.total:SetText(totalTxt)
        else
            b.cost:SetText(totalTxt)
            b.total:SetText("")
        end
        local isBest = best and x.miss == 0 and x.unit == best and #res > 1
        b.best:SetShown(isBest)
        local delta = ""
        if isBest then delta = "|cffffd100" .. T.BEST .. "|r"
        elseif best and x.unit > best then delta = "|cffff5b3a" .. T.MORE:format(GetMoneyString(math.floor((x.unit - best) * qty + 0.5), true)) .. "|r" end
        -- the gap goes on the "total" line, so nothing sits on top of the bar
        if db.useInv then b.total:SetText(totalTxt .. (delta ~= "" and ("   " .. delta) or ""))
        else b.total:SetText(delta) end
        b.cbHighlight = isBest and "best" or nil
        PaintPanel(b)
        b.rm:SetScript("OnClick", function() U.ToggleCmp(rec.id) end)
        b.add:SetScript("OnClick", function() U.AddToList(rec.id, qty) end)
        b.add:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_LEFT"); GameTooltip:AddLine(T.TO_BENCH_TIP:format(qty), 1, 1, 1, true); GameTooltip:Show()
        end)
        b.add:SetScript("OnLeave", function() GameTooltip:Hide() end)
        b.track:SetScript("OnClick", function()
            U.AddToList(rec.id, qty)
            for _, e in ipairs(db.list) do if e.id == rec.id then e.track = true end end
            CB.ToggleTracker(true)
        end)
        b.track:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_LEFT"); GameTooltip:AddLine(T.CMP_TRACK_TIP:format(qty), 1, 1, 1, true); GameTooltip:Show()
        end)
        b.track:SetScript("OnLeave", function() GameTooltip:Hide() end)
        -- stacked bar + legend
        for _, s in ipairs(b.segs) do s:Hide() end
        for _, l in ipairs(b.lines) do l:Hide() end
        local tot = (x.root and x.root.cost > 0) and x.root.cost or 1
        local bx = 0
        local kids = x.root and x.root.kids or {}
        -- legend = table of reagents; crafted ones (bolts…) list their own materials below, indented
        local rows = {}
        for i, k in ipairs(kids) do
            local col = PAL[(i - 1) % #PAL + 1]
            local sg = b.segs[i]
            if not sg then sg = b:CreateTexture(nil, "OVERLAY"); b.segs[i] = sg end
            local w = 840 * k.cost / tot
            sg:ClearAllPoints()
            sg:SetPoint("TOPLEFT", b.barBg, "TOPLEFT", bx, 0)
            sg:SetSize(math.max(0.01, w), 12)
            sg:SetColorTexture(col[1], col[2], col[3], 1)
            sg:SetShown(w > 0)
            bx = bx + w
            rows[#rows + 1] = { k = k, col = col, depth = 0 }
            if k.how == "craft" then
                for _, kk in ipairs(k.kids or {}) do rows[#rows + 1] = { k = kk, depth = 1 } end
            end
        end
        for i, row in ipairs(rows) do
            local l = b.lines[i]
            if not l then
                l = CreateFrame("Frame", nil, b)
                l:SetSize(840, 18)
                l:EnableMouse(true)
                l.sw = l:CreateTexture(nil, "ARTWORK"); l.sw:SetSize(10, 10)
                l.icon = IconButton(l, 16)
                l.text = Text(l, "GameFontHighlightSmall")
                l.need = Text(l, "GameFontHighlightSmall", "RIGHT"); l.need:SetPoint("LEFT", 400, 0); l.need:SetWidth(50)
                l.stock = Text(l, "GameFontHighlightSmall", "RIGHT"); l.stock:SetPoint("LEFT", 460, 0); l.stock:SetWidth(90)
                l.short = Text(l, "GameFontHighlightSmall", "RIGHT"); l.short:SetPoint("LEFT", 560, 0); l.short:SetWidth(110)
                l.cost = Text(l, "GameFontHighlightSmall", "RIGHT"); l.cost:SetPoint("RIGHT")
                l:SetScript("OnLeave", function() GameTooltip:Hide() end)
                b.lines[i] = l
            end
            local k, ind = row.k, row.depth * 22
            l:ClearAllPoints()
            l:SetPoint("TOPLEFT", 58, -92 - (i - 1) * 18)
            l.sw:ClearAllPoints(); l.sw:SetPoint("LEFT", ind, 0)
            if row.col then l.sw:SetColorTexture(row.col[1], row.col[2], row.col[3], 1); l.sw:Show() else l.sw:Hide() end
            l.icon:ClearAllPoints(); l.icon:SetPoint("LEFT", ind + 14, 0)
            l.icon:SetItem(k.id)
            l.text:ClearAllPoints(); l.text:SetPoint("LEFT", ind + 34, 0); l.text:SetWidth(360 - ind)
            l.text:SetText((row.depth > 0 and "|cff9d9d9d" or "") .. k.qty .. "×|r " .. CB.ColorName(k.id) .. (k.how == "craft" and ("  |cff3d9cff" .. T.CRAFT .. "|r") or ""))
            l.need:SetText(k.qty)
            local d = CB.OwnedDetail(k.id)
            local have = d.here + d.other
            l.stock:SetText(StockText(k.id))
            local short = k.qty - have
            if short > 0 then l.short:SetText("|cffff5b3a" .. T.SHORT:format(short) .. "|r")
            else l.short:SetText("|cff5fe04a" .. T.ENOUGH .. "|r") end
            l.cost:SetText(row.depth > 0 and "" or Money(k.missing and k.cost == 0 and nil or k.cost, k.missing and k.cost > 0))
            l:SetScript("OnEnter", function(self) StockTip(self, k.id) end)
            l:Show()
        end
        b.hNeed:SetShown(#rows > 0); b.hStock:SetShown(#rows > 0); b.hShort:SetShown(#rows > 0); b.hCost:SetShown(#rows > 0)
        local legendH = #rows * 18 + 14
        b.info:ClearAllPoints()
        b.info:SetPoint("TOPLEFT", 58, -84 - legendH)
        local sell = CB.SellPrice(rec.out)
        b.info:SetText((qty > 1 and (Money(x.unit, x.miss > 0) .. " " .. T.PER_UNIT .. "     ") or "")
            .. T.VENDOR_SELL .. " : " .. Money(sell and sell * qty)
            .. "     " .. T.IN_BAGS .. " : " .. (own[rec.out] or 0))
        b.resale:ClearAllPoints()
        b.resale:SetPoint("TOPLEFT", 58, -102 - legendH)
        local resale, profit = ResaleLine(rec.out, qty, x.total, x.miss > 0)
        b.resale:SetText(resale .. "        " .. profit)
        local hgt = 124 + legendH
        b:SetHeight(hgt)
        y = y - hgt - 8
    end
    child:SetHeight(math.max(10, -y))
end


U.BuildCompare = BuildCompare
U.RenderCompare = RenderCompare
