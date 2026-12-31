--------------------------------------------------------------------------------
-- Craft Bench — shared widgets, the two skins (classic / dark) and the price popup
--------------------------------------------------------------------------------

local ADDON, ns = ...
local CB = ns.CB
local L = CB.L
local FR = CB.FR
local U = ns.UI
local T = U.T
local db -- CraftBenchDB, set on login
U.dbHooks[#U.dbHooks + 1] = function(v) db = v end

--------------------------------------------------------------------------------
-- Small helpers
--------------------------------------------------------------------------------

local function Money(c, missing)
    if c == nil then return "|cffff5b3a?|r" end
    local s = GetMoneyString(math.floor(c + 0.5), true)
    if missing then s = s .. " |cffff5b3a+?|r" end
    return s
end

-- Guild members who know a recipe, from OneForAll's recipe sharing (it swaps
-- known recipes between OneForAll users of the guild). Nil without OneForAll.
local PROF_EN = { [197] = "Tailoring", [171] = "Alchemy", [164] = "Blacksmithing", [333] = "Enchanting",
    [202] = "Engineering", [165] = "Leatherworking", [185] = "Cooking", [129] = "First Aid" }
local function GuildKnowers(rec)
    local ofa = rawget(_G, "OneForAll")
    local fn = type(ofa) == "table" and ofa.GetGuildRecipeKnowers
    local prof = PROF_EN[rec.prof]
    if type(fn) ~= "function" or not prof then return nil end
    local ok, list = pcall(fn, prof, rec.id)
    return ok and type(list) == "table" and list or nil
end

local function Text(parent, font, justify)
    local t = parent:CreateFontString(nil, "OVERLAY", font or "GameFontHighlight")
    t:SetJustifyH(justify or "LEFT")
    t:SetWordWrap(false)
    return t
end

--------------------------------------------------------------------------------
-- Skins: "classic" (the game's own frames, parchment gold) or "dark" (flat dark
-- look of GatherMate Forever's settings window: dark cards, 1-pixel borders,
-- green-to-gold accent). Every skinnable piece registers itself here when it
-- is created, so switching repaints the whole window without a /reload.
--------------------------------------------------------------------------------

local DARK = {
    window = { 0.063, 0.065, 0.078, 0.97 },
    side = { 0.047, 0.049, 0.059, 1 },
    card = { 0.098, 0.100, 0.120, 0.97 },
    cardLine = { 0.18, 0.18, 0.22, 1 },
    field = { 0.13, 0.135, 0.16, 1 },
    text = { 0.92, 0.92, 0.94 },
    dim = { 0.60, 0.61, 0.66 },
    accentA = { 0.29, 0.78, 0.50 },   -- leaf green
    accentB = { 0.96, 0.76, 0.29 },   -- ore gold
}
local skinned = { panels = {}, buttons = {}, tabs = {}, scrolls = {}, crosses = {} }
local function IsDark() return db and db.skin == "dark" end

local function Flat(parent, color, layer, sub)
    local t = parent:CreateTexture(nil, layer or "BACKGROUND", nil, sub)
    t:SetColorTexture(color[1], color[2], color[3], color[4] or 1)
    return t
end

-- 1-pixel frame; returns the four edges with :SetColor and :SetShown
local function Edges(frame, color)
    local e = {}
    for i, p in ipairs({ { "TOPLEFT", "TOPRIGHT", 0 }, { "BOTTOMLEFT", "BOTTOMRIGHT", 0 },
        { "TOPLEFT", "BOTTOMLEFT", 1 }, { "TOPRIGHT", "BOTTOMRIGHT", 1 } }) do
        local t = Flat(frame, color, "BORDER")
        t:SetPoint(p[1]); t:SetPoint(p[2])
        if p[3] == 1 then t:SetWidth(1) else t:SetHeight(1) end
        e[i] = t
    end
    function e:SetColor(c, a) for _, t in ipairs(self) do t:SetColorTexture(c[1], c[2], c[3], a or c[4] or 1) end end
    function e:SetShown(v) for _, t in ipairs(self) do t:SetShown(v) end end
    return e
end

local function Accent(t, horizontal)
    t:SetColorTexture(1, 1, 1, 1)
    local a, b = DARK.accentA, DARK.accentB
    if t.SetGradient and CreateColor then
        t:SetGradient(horizontal and "HORIZONTAL" or "VERTICAL", CreateColor(a[1], a[2], a[3], 1), CreateColor(b[1], b[2], b[3], 1))
    else
        t:SetColorTexture(a[1], a[2], a[3], 1)
    end
end

local function SkinButton(b)
    local dark = IsDark()
    if not b.cbFill then
        b.cbFill = Flat(b, DARK.field, "BACKGROUND", 1)
        b.cbFill:SetAllPoints()
        b.cbEdge = Edges(b, DARK.cardLine)
        b.cbArt = {}
        for _, k in ipairs({ "Left", "Middle", "Right" }) do if b[k] then b.cbArt[#b.cbArt + 1] = b[k] end end
        for _, fn in ipairs({ "GetNormalTexture", "GetPushedTexture", "GetDisabledTexture", "GetHighlightTexture" }) do
            local t = b[fn] and b[fn](b)
            if t then b.cbArt[#b.cbArt + 1] = t end
        end
        b:HookScript("OnEnter", function(self) if IsDark() then self.cbEdge:SetColor(DARK.accentA) end end)
        b:HookScript("OnLeave", function(self) if IsDark() then self.cbEdge:SetColor(DARK.cardLine) end end)
    end
    for _, t in ipairs(b.cbArt) do t:SetAlpha(dark and 0 or 1) end
    b.cbFill:SetShown(dark)
    b.cbEdge:SetShown(dark)
    b.cbEdge:SetColor(DARK.cardLine)
    local fs = b:GetFontString()
    if fs then
        if dark then fs:SetTextColor(DARK.text[1], DARK.text[2], DARK.text[3])
        else fs:SetTextColor(NORMAL_FONT_COLOR.r, NORMAL_FONT_COLOR.g, NORMAL_FONT_COLOR.b) end
    end
end

-- A remove/close cross: the game's red button in the classic skin, a flat
-- grey cross (red on hover) in the dark one. Scripts go on the returned button;
-- the game's button, shown on top in the classic skin, just clicks it.
local function SkinCross(b)
    local dark = IsDark()
    b.blizz:SetShown(not dark)
    for _, t in ipairs(b.lines) do t:SetShown(dark) end
    b.hl:Hide()
end

local function CrossButton(parent, size)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(size, size)
    b.hl = Flat(b, { 1, 0.36, 0.3, 0.15 }, "BACKGROUND")
    b.hl:SetAllPoints()
    b.lines = {}
    for i, rot in ipairs({ math.pi / 4, -math.pi / 4 }) do
        local t = b:CreateTexture(nil, "ARTWORK")
        t:SetColorTexture(1, 1, 1, 1)
        t:SetSize(size * 0.5, 2)
        t:SetPoint("CENTER")
        t:SetRotation(rot)
        t:SetVertexColor(DARK.dim[1], DARK.dim[2], DARK.dim[3])
        b.lines[i] = t
    end
    local function Paint(hover)
        if not IsDark() then return end
        local c = hover and { 1, 0.36, 0.3 } or DARK.dim
        for _, t in ipairs(b.lines) do t:SetVertexColor(c[1], c[2], c[3]) end
        b.hl:SetShown(hover)
    end
    b:SetScript("OnEnter", function() Paint(true) end)
    b:SetScript("OnLeave", function() Paint(false) end)
    b.blizz = CreateFrame("Button", nil, b, "UIPanelCloseButton")
    b.blizz:SetAllPoints()
    b.blizz:SetScript("OnClick", function() b:Click() end)
    skinned.crosses[#skinned.crosses + 1] = b
    if db then SkinCross(b) end
    return b
end

local function Btn(parent, label, w, h)
    local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    b:SetSize(w or 80, h or 22)
    b:SetText(label)
    skinned.buttons[#skinned.buttons + 1] = b
    if db then SkinButton(b) end
    return b
end

-- "36 (30)": in this character's bags, then (bank + other characters)
local function StockText(id)
    local d = CB.OwnedDetail(id)
    if d.here + d.other == 0 then return "|cff7f7f7f0|r" end
    local t = d.here > 0 and ("|cff5fe04a" .. d.here .. "|r") or "|cff7f7f7f0|r"
    if d.other > 0 then t = t .. " |cffb0a080(" .. d.other .. ")|r" end
    return t
end

local CLASS_HEX = function(cls)
    local c = cls and RAID_CLASS_COLORS and RAID_CLASS_COLORS[cls]
    return c and c.colorStr and ("|c" .. c.colorStr) or "|cffffffff"
end

local function StockTip(owner, id, used)
    local d = CB.OwnedDetail(id)
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    GameTooltip:AddLine(T.STOCK_TIP .. " : " .. CB.ColorName(id))
    if #d.rows == 0 then GameTooltip:AddLine(T.NONE_OWNED, 0.6, 0.6, 0.6) end
    for _, r in ipairs(d.rows) do
        local who = CLASS_HEX(r.class) .. r.name .. "|r" .. (r.current and (" |cff9d9d9d(" .. T.YOU .. ")|r") or "")
        local parts = {}
        if r.bags > 0 then parts[#parts + 1] = T.BAGS .. " " .. r.bags end
        if r.bank > 0 then parts[#parts + 1] = T.BANK .. " " .. r.bank end
        GameTooltip:AddDoubleLine(who, table.concat(parts, "  ·  "), 1, 1, 1, 1, 1, 1)
    end
    if used and used > 0 then GameTooltip:AddLine(" "); GameTooltip:AddLine(T.USED:format(used), 0.37, 0.88, 0.29) end
    GameTooltip:Show()
end

local function StockButton(parent, w)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(w, 30)
    b.text = Text(parent, "GameFontHighlight", "RIGHT")
    b.text:SetAllPoints(b)
    b:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    return b
end

local function ItemTip(owner, id)
    owner:SetScript("OnEnter", function(self)
        if not self.itemID then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        if self.itemID < 0 then GameTooltip:SetSpellByID(-self.itemID) -- an enchant (see CB.LoadRecipes)
        else GameTooltip:SetItemByID(self.itemID) end
        local en = CB.EnName(self.itemID)
        if en and en ~= CB.Name(self.itemID) then GameTooltip:AddLine(en, 0.6, 0.6, 0.6) end
        if self.chatRecipe and not CB.KnownHere((self.chatRecipe())) then GameTooltip:AddLine(T.PIN_TIP, 0.31, 0.71, 1) end
        if self.chatRecipe and CB.HasBuyList() then GameTooltip:AddLine(T.BUY_TIP_REC, 0.31, 0.71, 1) end
        if self.missing and CB.HasBuyList() then GameTooltip:AddLine(T.BUY_TIP, 0.31, 0.71, 1) end
        GameTooltip:Show()
    end)
    owner:SetScript("OnLeave", function() GameTooltip:Hide() end)
end

local function IconButton(parent, size)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(size, size)
    b.tex = b:CreateTexture(nil, "ARTWORK")
    b.tex:SetAllPoints()
    b.tex:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    b.border = b:CreateTexture(nil, "OVERLAY")
    b.border:SetTexture("Interface\\Common\\WhiteIconFrame")
    b.border:SetAllPoints()
    ItemTip(b)
    -- shift-click: link in chat; on a recipe (chatRecipe = function returning
    -- rec, qty, set after SetItem) Ctrl+Shift-click sends it with its materials
    -- and Ctrl-click pins on the map where it is learned
    b:SetScript("OnClick", function(self)
        if self.chatRecipe then CB.RecipeClick(self.chatRecipe())
        elseif self.missing then CB.MaterialClick(self.itemID, self.missing)
        else CB.InsertLink(self.itemID) end
    end)
    -- missing: on a material, how many are to buy (set after SetItem)
    function b:SetItem(id)
        self.itemID = id
        self.chatRecipe, self.missing = nil, nil
        self.tex:SetTexture(CB.Icon(id))
        local c = ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[CB.Quality(id)]
        if c then self.border:SetVertexColor(c.r, c.g, c.b) else self.border:SetVertexColor(1, 1, 1) end
    end
    return b
end

-- Dark skin: the game's scroll bar (arrows, track, thumb) is swapped for a thin
-- flat thumb that only shows when there is something to scroll; the mouse
-- wheel and dragging the thumb still work.
local function SkinScroll(sf)
    local bar = sf.ScrollBar
    if not bar then return end
    local dark = IsDark()
    if not bar.cbThumb then
        local thumb = bar.GetThumbTexture and bar:GetThumbTexture()
        bar.cbArt = {}
        for _, r in ipairs({ bar:GetRegions() }) do
            if r:IsObjectType("Texture") then bar.cbArt[#bar.cbArt + 1] = r end
        end
        bar.cbArrows = {}
        for _, k in ipairs({ "ScrollUpButton", "ScrollDownButton" }) do
            if bar[k] then bar.cbArrows[#bar.cbArrows + 1] = bar[k] end
        end
        bar.cbTrack = Flat(bar, { 1, 1, 1, 0.05 }, "BACKGROUND", 2)
        bar.cbTrack:SetPoint("TOP", bar, "TOP")
        bar.cbTrack:SetPoint("BOTTOM", bar, "BOTTOM")
        bar.cbTrack:SetWidth(4)
        bar.cbThumb = bar:CreateTexture(nil, "OVERLAY")
        bar.cbThumb:SetColorTexture(DARK.dim[1], DARK.dim[2], DARK.dim[3], 0.7)
        if thumb then
            bar.cbThumb:SetPoint("TOP", thumb, "TOP", 0, -2)
            bar.cbThumb:SetPoint("BOTTOM", thumb, "BOTTOM", 0, 2)
        end
        bar.cbThumb:SetWidth(4)
        bar:HookScript("OnEnter", function() if IsDark() then bar.cbThumb:SetColorTexture(DARK.accentA[1], DARK.accentA[2], DARK.accentA[3], 1) end end)
        bar:HookScript("OnLeave", function() bar.cbThumb:SetColorTexture(DARK.dim[1], DARK.dim[2], DARK.dim[3], 0.7) end)
        sf:HookScript("OnScrollRangeChanged", function(self) SkinScroll(self) end)
    end
    local need = (sf:GetVerticalScrollRange() or 0) > 0.5
    for _, t in ipairs(bar.cbArt) do t:SetAlpha(dark and 0 or 1) end
    for _, a in ipairs(bar.cbArrows) do a:SetAlpha(dark and 0 or 1); a:EnableMouse(not dark) end
    bar.cbTrack:SetShown(dark and need)
    bar.cbThumb:SetShown(dark and need)
end

local function Scroll(parent, w, h)
    local sf = CreateFrame("ScrollFrame", nil, parent, "UIPanelScrollFrameTemplate")
    sf:SetSize(w, h)
    local child = CreateFrame("Frame", nil, sf)
    child:SetSize(w, 10)
    sf:SetScrollChild(child)
    sf.child = child
    skinned.scrolls[#skinned.scrolls + 1] = sf
    if db then SkinScroll(sf) end
    return sf
end

-- row pools: rows are reused between renders
local function Pool(make)
    local p = { used = 0, rows = {} }
    function p:Reset() for _, r in ipairs(self.rows) do r:Hide() end; self.used = 0 end
    function p:Get(parent)
        self.used = self.used + 1
        local r = self.rows[self.used]
        if not r then r = make(parent); self.rows[self.used] = r end
        r:Show()
        return r
    end
    return p
end

local CLASSIC_BACKDROP = {
    bgFile = "Interface\\Buttons\\WHITE8x8",
    edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 14,
    insets = { left = 3, right = 3, top = 3, bottom = 3 },
}
local DARK_BACKDROP = { bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1 }

-- highlight: nil, or "best" for the cheapest comparison card
local function PaintPanel(f)
    local mode = IsDark() and "dark" or "classic"
    if f.cbMode ~= mode then f:SetBackdrop(mode == "dark" and DARK_BACKDROP or CLASSIC_BACKDROP); f.cbMode = mode end
    if mode == "dark" then
        local c = DARK.card
        f:SetBackdropColor(c[1], c[2], c[3], c[4])
        local e = f.cbHighlight == "best" and DARK.accentB or DARK.cardLine
        f:SetBackdropBorderColor(e[1], e[2], e[3], 1)
    else
        local c = f.cbBg or { 0.06, 0.04, 0.02, 0.85 }
        f:SetBackdropColor(c[1], c[2], c[3], c[4])
        if f.cbHighlight == "best" then f:SetBackdropBorderColor(1, 0.82, 0, 1)
        else f:SetBackdropBorderColor(0.75, 0.6, 0.3, 1) end
    end
end

local function Panel(parent, bg)
    local f = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    f.cbBg = bg
    skinned.panels[#skinned.panels + 1] = f
    PaintPanel(f)
    return f
end

local function Header(parent, text)
    local t = Text(parent, "GameFontNormalLarge")
    t:SetText(text)
    return t
end

--------------------------------------------------------------------------------
-- Price popup
--------------------------------------------------------------------------------

local function ParseMoney(s)
    s = CB.Norm(s or ""):gsub(",", ".")
    if s == "" then return nil, true end
    if s:match("^%d+%.?%d*$") then return math.floor(tonumber(s) * 10000 + 0.5) end
    local c, any = 0, false
    for v, u in s:gmatch("(%d+%.?%d*)%s*(%a+)") do
        v = tonumber(v)
        if u == "po" or u == "g" or u == "or" then c = c + v * 10000; any = true
        elseif u == "pa" or u == "s" or u == "a" then c = c + v * 100; any = true
        elseif u == "pc" or u == "c" or u == "cu" then c = c + v; any = true end
    end
    if any then return math.floor(c + 0.5) end
end

local function PlainMoney(c)
    local g, s, k = math.floor(c / 10000), math.floor(c % 10000 / 100), math.floor(c % 100)
    local parts = {}
    if g > 0 then parts[#parts + 1] = g .. (FR and "po" or "g") end
    if s > 0 then parts[#parts + 1] = s .. (FR and "pa" or "s") end
    if k > 0 or #parts == 0 then parts[#parts + 1] = k .. (FR and "pc" or "c") end
    return table.concat(parts, " ")
end

StaticPopupDialogs.CRAFTBENCH_PRICE = {
    text = "%s",
    button1 = OKAY, button2 = CANCEL,
    hasEditBox = true, editBoxWidth = 180,
    enterClicksFirstButton = true, hideOnEscape = true, timeout = 0, whileDead = true,
    OnShow = function(self, data)
        local eb = self.GetEditBox and self:GetEditBox() or self.editBox
        local c = data and CB.Price(data)
        eb:SetText(c and PlainMoney(c) or "")
        eb:HighlightText()
        eb:SetFocus()
    end,
    OnAccept = function(self, data)
        local eb = self.GetEditBox and self:GetEditBox() or self.editBox
        local c, empty = ParseMoney(eb:GetText())
        if empty then db.manual[data] = nil elseif c then db.manual[data] = c end
        CB.Changed()
    end,
    EditBoxOnEscapePressed = function(eb) eb:GetParent():Hide() end,
}

local function EditPrice(id)
    StaticPopup_Show("CRAFTBENCH_PRICE", T.PRICE_POPUP:format(CB.Name(id)), nil, id)
end

U.Money = Money
U.GuildKnowers = GuildKnowers
U.Text = Text
U.DARK = DARK
U.skinned = skinned
U.IsDark = IsDark
U.Flat = Flat
U.Edges = Edges
U.Accent = Accent
U.SkinButton = SkinButton
U.SkinCross = SkinCross
U.CrossButton = CrossButton
U.Btn = Btn
U.StockText = StockText
U.CLASS_HEX = CLASS_HEX
U.StockTip = StockTip
U.StockButton = StockButton
U.ItemTip = ItemTip
U.IconButton = IconButton
U.SkinScroll = SkinScroll
U.Scroll = Scroll
U.Pool = Pool
U.PaintPanel = PaintPanel
U.Panel = Panel
U.Header = Header
U.EditPrice = EditPrice
