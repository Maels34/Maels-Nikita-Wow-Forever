-- GatherMate Forever: the settings window (/gmf, the minimap button, the
-- AddOns compartment, or Options > AddOns > GatherMate Forever).
--
-- Our own look: a dark window with a side menu of pages, each page a column
-- of cards holding rows (label on the left, control on the right): switches,
-- sliders with their value, and drop-down menus. Every widget here is drawn
-- from plain textures; no game template is needed besides the close key.
local ADDON, ns = ...
local L = ns.L

--------------------------------------------------------------------------------
-- Palette and sizes
--------------------------------------------------------------------------------

local C = {
    window = { 0.063, 0.065, 0.078, 0.97 },
    side = { 0.047, 0.049, 0.059, 1 },
    card = { 0.098, 0.100, 0.120, 1 },
    cardLine = { 0.18, 0.18, 0.22, 1 },
    rowLine = { 1, 1, 1, 0.05 },
    field = { 0.06, 0.062, 0.075, 1 },
    text = { 0.92, 0.92, 0.94 },
    dim = { 0.60, 0.61, 0.66 },
    off = { 0.27, 0.27, 0.31, 1 },
    hover = { 1, 1, 1, 0.05 },
    selected = { 1, 1, 1, 0.07 },
    accentA = { 0.29, 0.78, 0.50 },   -- leaf green
    accentB = { 0.96, 0.76, 0.29 },   -- ore gold
}

local W, H = 900, 620
local SIDE_W = 200
local PAD = 22
local CONTENT_W = W - SIDE_W - PAD * 2
local GAP = 14
local COL_W = (CONTENT_W - GAP) / 2
local ROW_H = 34
local FONT = STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"
local ROUND = "Interface\\CharacterFrame\\TempPortraitAlphaMask"

--------------------------------------------------------------------------------
-- Drawing helpers
--------------------------------------------------------------------------------

local function Tex(parent, color, layer)
    local t = parent:CreateTexture(nil, layer or "BACKGROUND")
    t:SetColorTexture(color[1], color[2], color[3], color[4] or 1)
    return t
end

local function Fill(frame, color, layer)
    local t = Tex(frame, color, layer)
    t:SetAllPoints()
    return t
end

-- A 1-pixel frame around `frame`; returns its four edges (for recoloring).
local function Border(frame, color)
    local edges = {}
    for i, p in ipairs({ { "TOPLEFT", "TOPRIGHT", 0, 1 }, { "BOTTOMLEFT", "BOTTOMRIGHT", 0, 1 },
        { "TOPLEFT", "BOTTOMLEFT", 1, 0 }, { "TOPRIGHT", "BOTTOMRIGHT", 1, 0 } }) do
        local t = Tex(frame, color, "BORDER")
        t:SetPoint(p[1])
        t:SetPoint(p[2])
        if p[3] == 1 then t:SetWidth(1) else t:SetHeight(1) end
        edges[i] = t
    end
    function edges:SetColor(r, g, b, a)
        for _, t in ipairs(self) do t:SetColorTexture(r, g, b, a or 1) end
    end
    return edges
end

local function Gradient(t, horizontal)
    t:SetColorTexture(1, 1, 1, 1)
    local a, b = C.accentA, C.accentB
    t:SetGradient(horizontal and "HORIZONTAL" or "VERTICAL", CreateColor(a[1], a[2], a[3], 1), CreateColor(b[1], b[2], b[3], 1))
end

local function Round(parent, size, layer)
    local t = parent:CreateTexture(nil, layer or "ARTWORK")
    t:SetSize(size, size)
    local m = parent:CreateMaskTexture()
    m:SetTexture(ROUND, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
    m:SetAllPoints(t)
    t:AddMaskTexture(m)
    return t
end

local function Font(parent, size, color, layer)
    local fs = parent:CreateFontString(nil, layer or "ARTWORK")
    fs:SetFont(FONT, size, "")
    fs:SetTextColor(color[1], color[2], color[3])
    fs:SetJustifyH("LEFT")
    fs:SetWordWrap(true)
    return fs
end

local function Click()
    if PlaySound and SOUNDKIT then PlaySound(SOUNDKIT.U_CHAT_SCROLL_BUTTON) end
end

--------------------------------------------------------------------------------
-- Controls. Each returns a frame with :Refresh() that reads its value again.
--------------------------------------------------------------------------------

-- On/off switch: a pill with a round knob.
local function Switch(parent, get, set)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(36, 18)
    local left = Round(b, 18, "BACKGROUND")
    left:SetPoint("LEFT")
    local right = Round(b, 18, "BACKGROUND")
    right:SetPoint("RIGHT")
    local mid = b:CreateTexture(nil, "BACKGROUND")
    mid:SetPoint("TOPLEFT", 9, 0)
    mid:SetPoint("BOTTOMRIGHT", -9, 0)
    local knob = Round(b, 14, "OVERLAY")
    knob:SetColorTexture(1, 1, 1, 1)
    local function Paint(on)
        local c = on and C.accentA or C.off
        for _, t in ipairs({ left, right, mid }) do t:SetColorTexture(c[1], c[2], c[3], 1) end
        knob:ClearAllPoints()
        knob:SetPoint("CENTER", b, on and "RIGHT" or "LEFT", on and -9 or 9, 0)
        knob:SetVertexColor(on and 1 or 0.78, on and 1 or 0.76, on and 1 or 0.70)
    end
    b:SetScript("OnClick", function()
        Click()
        set(not get())
        Paint(get())
        ns.Refresh()
    end)
    function b:Refresh() Paint(get() and true or false) end
    return b
end

-- Slider with a filled track and its value in a box.
local function Slider(parent, min, max, step, get, set, fmt)
    local f = CreateFrame("Frame", nil, parent)
    f:SetSize(186, 24)
    local box = CreateFrame("Frame", nil, f)
    box:SetSize(58, 24)
    box:SetPoint("RIGHT")
    Fill(box, C.field)
    Border(box, C.cardLine)
    local value = Font(box, 12, C.text)
    value:SetPoint("CENTER")
    value:SetJustifyH("CENTER")

    local s = CreateFrame("Slider", nil, f)
    s:SetOrientation("HORIZONTAL")
    s:SetSize(112, 16)
    s:SetPoint("RIGHT", box, "LEFT", -12, 0)
    local track = Tex(s, C.off)
    track:SetPoint("LEFT")
    track:SetPoint("RIGHT")
    track:SetHeight(4)
    local fill = s:CreateTexture(nil, "ARTWORK")
    fill:SetPoint("LEFT", track, "LEFT")
    fill:SetHeight(4)
    Gradient(fill, true)
    local thumb = Round(s, 14, "OVERLAY")
    thumb:SetColorTexture(1, 1, 1, 1)
    s:SetThumbTexture(thumb)
    s:SetMinMaxValues(min, max)
    s:SetValueStep(step)
    s:SetObeyStepOnDrag(true)

    local function Show(v)
        value:SetText(fmt(v))
        fill:SetWidth(math.max(1, (v - min) / (max - min) * s:GetWidth()))
    end
    s:SetScript("OnValueChanged", function(_, v, userInput)
        v = math.floor(v / step + 0.5) * step
        Show(v)
        if userInput then
            set(v)
            ns.Refresh()
        end
    end)
    function f:Refresh()
        s:SetValue(get())
        Show(get())
    end
    return f
end

-- Drop-down list: our own popup on TOOLTIP strata. The game's MenuUtil menu
-- opened behind the settings window (both live on FULLSCREEN_DIALOG), so the
-- click looked like it did nothing.
local popup
local function ClosePopup() if popup then popup:Hide() end end
local function OpenPopup(owner, options, get, choose)
    if not popup then
        popup = CreateFrame("Frame", nil, UIParent)
        popup:SetFrameStrata("TOOLTIP")
        popup:SetClampedToScreen(true)
        Fill(popup, { 0.09, 0.09, 0.12, 0.98 })
        Border(popup, C.accentA)
        popup.rows = {}
        popup:SetScript("OnEvent", function(self)
            if not self:IsMouseOver() and not (self.owner and self.owner:IsMouseOver()) then self:Hide() end
        end)
        popup:SetScript("OnShow", function(self) self:RegisterEvent("GLOBAL_MOUSE_DOWN") end)
        popup:SetScript("OnHide", function(self) self:UnregisterEvent("GLOBAL_MOUSE_DOWN"); self.owner = nil end)
    end
    if popup:IsShown() and popup.owner == owner then popup:Hide() return end
    popup.owner = owner
    local w = owner:GetWidth()
    for i, o in ipairs(options) do
        local r = popup.rows[i]
        if not r then
            r = CreateFrame("Button", nil, popup)
            r:SetHeight(24)
            r.hl = r:CreateTexture(nil, "BACKGROUND")
            r.hl:SetAllPoints()
            r.hl:SetColorTexture(C.accentA[1], C.accentA[2], C.accentA[3], 0.18)
            r.hl:Hide()
            r.text = Font(r, 12, C.text)
            r.text:SetPoint("LEFT", 10, 0)
            r.text:SetPoint("RIGHT", -10, 0)
            r.text:SetJustifyH("LEFT")
            r:SetScript("OnEnter", function(self) self.hl:Show() end)
            r:SetScript("OnLeave", function(self) self.hl:Hide() end)
            popup.rows[i] = r
        end
        r:ClearAllPoints()
        r:SetPoint("TOPLEFT", 1, -1 - (i - 1) * 24)
        r:SetPoint("TOPRIGHT", -1, -1 - (i - 1) * 24)
        r.text:SetText(o[2])
        if get() == o[1] then
            r.text:SetTextColor(C.accentA[1], C.accentA[2], C.accentA[3])
        else
            r.text:SetTextColor(unpack(C.text))
        end
        local value = o[1]
        r:SetScript("OnClick", function() Click(); popup:Hide(); choose(value) end)
        r:Show()
    end
    for i = #options + 1, #popup.rows do popup.rows[i]:Hide() end
    popup:SetSize(w, #options * 24 + 2)
    popup:ClearAllPoints()
    popup:SetPoint("TOPLEFT", owner, "BOTTOMLEFT", 0, -2)
    popup:Show()
end

local function Dropdown(parent, options, get, set)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(190, 26)
    Fill(b, C.field)
    local edge = Border(b, C.cardLine)
    local text = Font(b, 12, C.text)
    text:SetPoint("LEFT", 10, 0)
    text:SetPoint("RIGHT", -24, 0)
    text:SetWordWrap(false)
    local arrow = Font(b, 12, C.dim)
    arrow:SetPoint("RIGHT", -10, 0)
    arrow:SetText("v")
    local function LabelOf(v)
        for _, o in ipairs(options) do if o[1] == v then return o[2] end end
        return tostring(v)
    end
    local function Choose(v)
        set(v)
        text:SetText(LabelOf(v))
        ns.Refresh()
    end
    b:SetScript("OnEnter", function() edge:SetColor(C.accentA[1], C.accentA[2], C.accentA[3], 1) end)
    b:SetScript("OnLeave", function() edge:SetColor(unpack(C.cardLine)) end)
    b:SetScript("OnClick", function(self)
        Click()
        OpenPopup(self, options, get, Choose)
    end)
    b:SetScript("OnHide", function(self) if popup and popup.owner == self then ClosePopup() end end)
    function b:Refresh() text:SetText(LabelOf(get())) end
    return b
end

-- Flat button with an accent edge on hover.
local function FlatButton(parent, label, width, onClick)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(width, 26)
    Fill(b, { 0.15, 0.15, 0.19, 1 })
    local edge = Border(b, C.cardLine)
    local text = Font(b, 12, C.text)
    text:SetPoint("CENTER")
    text:SetJustifyH("CENTER")
    text:SetText(label)
    b.text = text
    b:SetScript("OnEnter", function() edge:SetColor(C.accentA[1], C.accentA[2], C.accentA[3], 1) end)
    b:SetScript("OnLeave", function() edge:SetColor(unpack(C.cardLine)) end)
    b:SetScript("OnClick", function(...)
        Click()
        onClick(...)
    end)
    return b
end

--------------------------------------------------------------------------------
-- Pages and cards
--------------------------------------------------------------------------------

-- A page scrolls; cards go in two columns, a wide card spans both.
local function NewPage(parent)
    local sf = CreateFrame("ScrollFrame", nil, parent)
    sf:SetPoint("TOPLEFT", PAD, -96)
    sf:SetPoint("BOTTOMRIGHT", -PAD, PAD)
    local child = CreateFrame("Frame", nil, sf)
    child:SetSize(CONTENT_W, 1)
    sf:SetScrollChild(child)
    sf:EnableMouseWheel(true)
    sf:SetScript("OnMouseWheel", function(self, delta)
        local max = math.max(0, child:GetHeight() - self:GetHeight())
        self:SetVerticalScroll(math.min(max, math.max(0, self:GetVerticalScroll() - delta * 48)))
    end)
    sf:Hide()
    local page = { frame = sf, child = child, y = { 0, 0 }, cards = {}, refreshers = {} }
    return page
end

local function PageHeight(page)
    local h = math.max(page.y[1], page.y[2])
    page.child:SetHeight(math.max(1, h))
end

-- A card: title (and an optional line under it), then rows. Call :Done()
-- once its rows are added, to place it.
local function NewCard(page, title, desc, wide)
    local card = CreateFrame("Frame", nil, page.child)
    card:SetWidth(wide and CONTENT_W or COL_W)
    Fill(card, C.card)
    Border(card, C.cardLine)
    local t = Font(card, 15, C.text)
    t:SetPoint("TOPLEFT", 16, -14)
    t:SetText(title)
    card.title = t
    card.top = 42
    if desc then
        local d = Font(card, 11, C.dim)
        d:SetPoint("TOPLEFT", t, "BOTTOMLEFT", 0, -4)
        d:SetPoint("RIGHT", card, "RIGHT", -16, 0)
        d:SetText(desc)
        card.desc = d
        card.top = 60
    end
    card.rows = 0
    card.page = page
    card.wide = wide

    -- a row: label left, control right (the control's :Refresh runs on refresh)
    function card:Row(label, control)
        local y = -(self.top + self.rows * ROW_H)
        if self.rows > 0 then
            local line = Tex(self, C.rowLine, "BORDER")
            line:SetPoint("TOPLEFT", 12, y)
            line:SetPoint("TOPRIGHT", -12, y)
            line:SetHeight(1)
        end
        local fs = Font(self, 13, C.text)
        fs:SetPoint("LEFT", self, "TOPLEFT", 16, y - ROW_H / 2)
        fs:SetWidth(self:GetWidth() - control:GetWidth() - 44)
        if fs.SetMaxLines then fs:SetMaxLines(2) end
        fs:SetText(label)
        control:SetParent(self)
        control:ClearAllPoints()
        control:SetPoint("RIGHT", self, "TOPRIGHT", -16, y - ROW_H / 2)
        if control.Refresh then table.insert(page.refreshers, function() control:Refresh() end) end
        self.rows = self.rows + 1
        return fs
    end

    function card:SetBodyHeight(h)
        self:SetHeight(self.top + h + 10)
    end

    function card:Done()
        if not self:GetHeight() or self:GetHeight() < 2 then
            self:SetHeight(self.top + self.rows * ROW_H + 8)
        end
        local col, y
        if self.wide then
            col, y = 1, math.max(page.y[1], page.y[2])
        else
            col = page.y[2] < page.y[1] and 2 or 1
            y = page.y[col]
        end
        self:ClearAllPoints()
        self:SetPoint("TOPLEFT", page.child, "TOPLEFT", (col - 1) * (COL_W + GAP), -y)
        local bottom = y + self:GetHeight() + GAP
        if self.wide then page.y[1], page.y[2] = bottom, bottom else page.y[col] = bottom end
        self.placedY = y
        PageHeight(page)
    end
    return card
end

local function RefreshPage(page)
    for _, fn in ipairs(page.refreshers) do fn() end
end

--------------------------------------------------------------------------------
-- The pages
--------------------------------------------------------------------------------

local function Px(v) return ("%d px"):format(v) end
local function Pct(v) return ("%d%%"):format(v * 100 + 0.5) end

local function BuildGeneral(page)
    local S = ns.S
    local function SW(key) return Switch(nil, function() return S[key] end, function(v) S[key] = v end) end

    local maps = NewCard(page, L.CARD_MAPS)
    maps:Row(L.SHOW_WORLDMAP, SW("worldmap"))
    maps:Row(L.SHOW_MINIMAP, SW("minimap"))
    maps:Row(L.SHOW_CONTINENT, SW("continent"))
    maps:Row(L.SHOW_BUTTON, SW("showButton"))
    maps:Row(L.WORLD_BUTTON, SW("worldButton"))
    maps:Done()

    local icons = NewCard(page, L.CARD_ICONS)
    icons:Row(L.STYLE, Dropdown(nil, { { "icon", L.STYLE_icon }, { "dot", L.STYLE_dot } },
        function() return S.style end, function(v) S.style = v end))
    icons:Row(L.SKILL_COLOR, SW("skillColor"))
    icons:Row(L.PIN_TOOLTIP, SW("pinTooltip"))
    icons:Row(L.ANNOUNCE, SW("announce"))
    icons:Done()

    local size = NewCard(page, L.CARD_SIZE, nil, true)
    for _, row in ipairs({
        { L.WORLD_SIZE, 8, 32, 1, "worldSize", Px }, { L.WORLD_ALPHA, 0.2, 1, 0.05, "worldAlpha", Pct },
        { L.MINI_SIZE, 6, 24, 1, "miniSize", Px }, { L.MINI_ALPHA, 0.2, 1, 0.05, "miniAlpha", Pct },
    }) do
        local key = row[5]
        size:Row(row[1], Slider(nil, row[2], row[3], row[4], function() return S[key] end, function(v) S[key] = v end, row[6]))
    end
    size:Done()
end

-- The node list, by zone: on the left a zone search and the zones holding
-- nodes ("All zones" first, your current zone in the accent color); on the
-- right the nodes of the chosen zone, each with how many there are, the
-- skill it needs and a switch. In "All zones" a switch hides a node
-- everywhere; in a zone, only there.
local ZONE_W, ZONE_ROW = 232, 28

local function NodeList(page, cat)
    local hidden = ns.db.hidden[cat]
    local hiddenZone = ns.db.hiddenZone[cat]
    local card = NewCard(page, L.NODES, L.NODES_DESC, true)
    local selected          -- 0: all zones; else a uiMapID
    local lastHere          -- the zone you were in at the last refresh
    local shownNames = {}   -- names listed on the right now

    local function ZoneTable(create)
        local zh = hiddenZone[selected]
        if not zh and create then
            zh = {}
            hiddenZone[selected] = zh
        end
        return zh
    end

    local none = FlatButton(card, L.UNCHECK_ALL, 130, function()
        for _, name in ipairs(shownNames) do
            if selected == 0 then hidden[name] = true else ZoneTable(true)[name] = true end
        end
        ns.Refresh()
    end)
    none:SetPoint("TOPRIGHT", -16, -14)
    local all = FlatButton(card, L.CHECK_ALL, 130, function()
        for _, name in ipairs(shownNames) do
            if selected == 0 then hidden[name] = nil else
                local zh = ZoneTable(false)
                if zh then zh[name] = nil end
            end
        end
        ns.Refresh()
    end)
    all:SetPoint("RIGHT", none, "LEFT", -8, 0)
    card.desc:SetPoint("RIGHT", all, "LEFT", -12, 0)

    -- search box
    local search = CreateFrame("EditBox", nil, card)
    search:SetSize(ZONE_W, 26)
    search:SetPoint("TOPLEFT", 16, -card.top)
    search:SetAutoFocus(false)
    search:SetFont(FONT, 12, "")
    search:SetTextColor(C.text[1], C.text[2], C.text[3])
    search:SetTextInsets(26, 8, 0, 0)
    search:SetMaxLetters(40)
    Fill(search, C.field)
    local searchEdge = Border(search, C.cardLine)
    local glass = search:CreateTexture(nil, "OVERLAY")
    glass:SetTexture("Interface\\Common\\UI-Searchbox-Icon")
    glass:SetSize(14, 14)
    glass:SetPoint("LEFT", 7, -1)
    glass:SetVertexColor(C.dim[1], C.dim[2], C.dim[3])
    local hint = Font(search, 12, C.dim)
    hint:SetPoint("LEFT", 26, 0)
    hint:SetText(L.SEARCH_ZONE)

    -- divider between the two panes
    local divider = Tex(card, C.rowLine, "BORDER")
    divider:SetPoint("TOPLEFT", 16 + ZONE_W + GAP / 2, -card.top)
    divider:SetWidth(1)

    local rightX = 16 + ZONE_W + GAP
    local rightW = CONTENT_W - rightX - 16
    local zoneTitle = Font(card, 13, C.accentB)
    zoneTitle:SetPoint("TOPLEFT", rightX, -card.top - 5)
    zoneTitle:SetWidth(rightW)
    zoneTitle:SetWordWrap(false)
    local empty = Font(card, 12, C.dim)
    empty:SetPoint("TOPLEFT", rightX, -card.top - 34)
    empty:SetWidth(rightW)
    empty:SetText(L.NO_NODES)

    -- zone rows (left)
    local zoneRows = {}
    local Populate
    local function ZoneRow(i)
        local row = zoneRows[i]
        if row then return row end
        row = CreateFrame("Button", nil, card)
        row:SetSize(ZONE_W, ZONE_ROW - 2)
        local sel = Fill(row, C.selected)
        local hl = Fill(row, C.hover)
        hl:Hide()
        local bar = row:CreateTexture(nil, "ARTWORK")
        bar:SetPoint("TOPLEFT")
        bar:SetPoint("BOTTOMLEFT")
        bar:SetWidth(3)
        Gradient(bar, false)
        local count = Font(row, 12, C.dim)
        count:SetPoint("RIGHT", -8, 0)
        count:SetJustifyH("RIGHT")
        local name = Font(row, 13, C.text)
        name:SetPoint("LEFT", 12, 0)
        name:SetPoint("RIGHT", count, "LEFT", -6, 0)
        name:SetWordWrap(false)
        row.sel, row.bar, row.label, row.count = sel, bar, name, count
        row:SetScript("OnEnter", function() hl:Show() end)
        row:SetScript("OnLeave", function() hl:Hide() end)
        row:SetScript("OnClick", function(self)
            Click()
            selected = self.zoneID
            Populate()
        end)
        zoneRows[i] = row
        return row
    end

    -- node cells (right)
    local cells = {}
    local function Cell(i)
        local cell = cells[i]
        if cell then return cell end
        cell = CreateFrame("Frame", nil, card)
        cell:SetSize(rightW, ROW_H)
        local hl = Fill(cell, C.hover)
        hl:Hide()
        cell:EnableMouse(true)
        cell:SetScript("OnEnter", function() hl:Show() end)
        cell:SetScript("OnLeave", function() hl:Hide() end)
        local icon = cell:CreateTexture(nil, "ARTWORK")
        icon:SetSize(20, 20)
        icon:SetPoint("LEFT", 6, 0)
        icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        local need = Font(cell, 12, C.dim)
        need:SetPoint("RIGHT", cell, "RIGHT", -52, 0)
        need:SetJustifyH("RIGHT")
        local name = Font(cell, 13, C.text)
        name:SetPoint("LEFT", icon, "RIGHT", 8, 0)
        name:SetPoint("RIGHT", need, "LEFT", -6, 0)
        name:SetWordWrap(false)
        cell.icon, cell.label, cell.need = icon, name, need
        cell.switch = Switch(cell, function()
            if selected == 0 then return not hidden[cell.nodeName] end
            local zh = ZoneTable(false)
            return not (zh and zh[cell.nodeName])
        end, function(v)
            if selected == 0 then
                hidden[cell.nodeName] = (not v) or nil
            elseif v then
                local zh = ZoneTable(false)
                if zh then zh[cell.nodeName] = nil end
            else
                ZoneTable(true)[cell.nodeName] = true
            end
        end)
        cell.switch:SetPoint("RIGHT", -6, 0)
        cells[i] = cell
        return cell
    end

    Populate = function()
        local zones = ns.Zones(cat)
        local here = ns.PlayerPosition()
        local known = { [0] = true }
        local total = 0
        local hereEntry
        for _, z in ipairs(zones) do
            known[z[1]] = true
            total = total + z[3]
            if z[1] == here then hereEntry = z end
        end
        -- the zone you are in: listed even before its first node, and chosen
        -- again whenever you have moved to another zone since
        if here and not hereEntry then
            hereEntry = { here, ns.ZoneName(here), 0 }
            known[here] = true
        end
        if here ~= lastHere then
            lastHere = here
            selected = nil
        end
        if selected == nil then selected = here or 0 end
        if not known[selected] then selected = 0 end

        -- left: all zones, then your zone, then the others matching the search
        local query = ns.Fold(search:GetText())
        local function Match(z) return query == "" or ns.Fold(z[2]):find(query, 1, true) end
        local list = { { 0, L.ALL_ZONES, total } }
        if hereEntry and Match(hereEntry) then list[#list + 1] = hereEntry end
        for _, z in ipairs(zones) do
            if z ~= hereEntry and Match(z) then list[#list + 1] = z end
        end
        for i, z in ipairs(list) do
            local row = ZoneRow(i)
            row.zoneID = z[1]
            row.label:SetText(z[2])
            local isHere = z[1] ~= 0 and z[1] == here
            local color = isHere and C.accentA or C.text
            row.label:SetTextColor(color[1], color[2], color[3])
            row.count:SetText(z[3])
            row.sel:SetShown(z[1] == selected)
            row.bar:SetShown(z[1] == selected)
            row:ClearAllPoints()
            row:SetPoint("TOPLEFT", 16, -(card.top + 34 + (i - 1) * ZONE_ROW))
            row:Show()
        end
        for i = #list + 1, #zoneRows do zoneRows[i]:Hide() end

        -- right: the nodes of the chosen zone (or all of them)
        local names, counts
        if selected == 0 then
            names, counts = ns.AllNames(cat), nil
            zoneTitle:SetText(L.ALL_ZONES)
        else
            names, counts = ns.ZoneNames(cat, selected)
            zoneTitle:SetText(ns.ZoneName(selected))
        end
        shownNames = names
        for i, nodeName in ipairs(names) do
            local cell = Cell(i)
            cell.nodeName = nodeName
            cell.icon:SetTexture(ns.NodeIcon(cat, nodeName))
            local label = nodeName
            if counts then label = ("%s  |cff9a9ca8x%d|r"):format(nodeName, counts[nodeName]) end
            if selected ~= 0 and hidden[nodeName] then
                label = label .. "  |cffff6060(" .. L.HIDDEN_EVERYWHERE .. ")|r"
            end
            cell.label:SetText(label)
            local skill = ns.NodeSkill(cat, nodeName)
            if skill then
                local r, g, b = ns.SkillColor(cat, nodeName)
                cell.need:SetText(skill)
                cell.need:SetTextColor(r or C.dim[1], g or C.dim[2], b or C.dim[3])
            else
                cell.need:SetText("")
            end
            cell:ClearAllPoints()
            cell:SetPoint("TOPLEFT", rightX, -(card.top + 30 + (i - 1) * ROW_H))
            cell.switch:Refresh()
            cell:Show()
        end
        for i = #names + 1, #cells do cells[i]:Hide() end
        empty:SetShown(#names == 0)

        local leftH = 34 + #list * ZONE_ROW
        local rightH = 30 + math.max(1, #names) * ROW_H
        local body = math.max(leftH, rightH)
        divider:SetHeight(body)
        card:SetBodyHeight(body)
        -- the list is the page's last card: the page grows with it
        if card.placedY then
            page.y[1] = card.placedY + card:GetHeight() + GAP
            page.y[2] = page.y[1]
            PageHeight(page)
        end
    end

    search:SetScript("OnTextChanged", function(self)
        hint:SetShown(self:GetText() == "" and not self:HasFocus())
        Populate()
    end)
    search:SetScript("OnEditFocusGained", function()
        hint:Hide()
        searchEdge:SetColor(C.accentA[1], C.accentA[2], C.accentA[3], 1)
    end)
    search:SetScript("OnEditFocusLost", function(self)
        hint:SetShown(self:GetText() == "")
        searchEdge:SetColor(unpack(C.cardLine))
    end)
    search:SetScript("OnEscapePressed", function(self)
        if self:GetText() ~= "" then self:SetText("") else self:ClearFocus() end
    end)
    search:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)

    Populate()
    card:Done()
    table.insert(page.refreshers, Populate)
end

local function BuildCategory(page, cat)
    local S = ns.S
    local T = S.types[cat]
    local function SW(get, set) return Switch(nil, get, set) end

    local rec = NewCard(page, L.CARD_RECORD)
    rec:Row(L.COLLECT, SW(function() return T.collect end, function(v) T.collect = v end))
    if cat == "Fish" then
        rec:Row(L.FISH_HOVER, SW(function() return S.fishHover end, function(v) S.fishHover = v end))
    end
    rec:Done()

    local show = NewCard(page, L.CARD_DISPLAY)
    show:Row(L.SHOW_WHEN, Dropdown(nil, {
        { "always", L.SHOW_always }, { "profession", L.SHOW_profession },
        { "tracking", L.SHOW_tracking }, { "never", L.SHOW_never },
    }, function() return T.show end, function(v) T.show = v end))
    show:Row(L.ON_WORLDMAP, SW(function() return T.world end, function(v) T.world = v end))
    show:Row(L.ON_MINIMAP, SW(function() return T.mini end, function(v) T.mini = v end))
    show:Done()

    NodeList(page, cat)
end

StaticPopupDialogs.GATHERMATEFOREVER_CONFIRM = {
    text = "%s",
    button1 = L.YES,
    button2 = L.NO,
    OnAccept = function(_, data) if data then data() end end,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
    preferredIndex = 3,
}

local function Confirm(text, fn)
    StaticPopup_Show("GATHERMATEFOREVER_CONFIRM", text, nil, fn)
end

local function BuildData(page)
    local card = NewCard(page, L.CARD_DATA, nil, true)
    for _, cat in ipairs(ns.CATEGORIES) do
        local buttons = CreateFrame("Frame")
        buttons:SetSize(344, 26)
        local allBtn = FlatButton(buttons, L.CLEAR_ALL, 140, function()
            Confirm(L.CONFIRM_CLEAR_ALL:format(L[cat]), function() ns.ClearAll(cat) end)
        end)
        allBtn:SetPoint("RIGHT")
        local zoneBtn = FlatButton(buttons, L.CLEAR_ZONE, 196, function()
            local mapID = ns.PlayerPosition()
            if not mapID then return end
            local info = C_Map.GetMapInfo(mapID)
            Confirm(L.CONFIRM_CLEAR_ZONE:format(L[cat], info and info.name or L.ZONE_UNKNOWN), function()
                ns.ClearZone(cat, mapID)
            end)
        end)
        zoneBtn:SetPoint("RIGHT", allBtn, "LEFT", -8, 0)
        local label = card:Row("", buttons)
        table.insert(page.refreshers, function()
            local text = ("%s  |cffffffff%d|r"):format(L[cat], ns.Count(cat))
            local mapID = ns.PlayerPosition()
            local info = mapID and C_Map.GetMapInfo(mapID)
            if info then
                text = text .. ("   |cff9a9ca8" .. L.ZONE_COUNT .. "|r"):format(ns.Count(cat, mapID), info.name or "")
            end
            label:SetText(text)
        end)
    end
    card:Done()
end

--------------------------------------------------------------------------------
-- Window
--------------------------------------------------------------------------------

local win, pages, navs, current, heading, subheading

local function ShowPage(i)
    current = i
    for j, p in ipairs(pages) do
        p.frame:SetShown(j == i)
        navs[j]:SetSelected(j == i)
    end
    heading:SetText(pages[i].title)
    subheading:SetText(pages[i].desc)
    RefreshPage(pages[i])
end

local function NavButton(parent, text, icon, index)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(SIDE_W - 28, 32)
    local sel = Fill(b, C.selected)
    local hl = Fill(b, C.hover)
    hl:Hide()
    local bar = b:CreateTexture(nil, "ARTWORK")
    bar:SetPoint("TOPLEFT")
    bar:SetPoint("BOTTOMLEFT")
    bar:SetWidth(3)
    Gradient(bar, false)
    local ic = b:CreateTexture(nil, "ARTWORK")
    ic:SetSize(18, 18)
    ic:SetPoint("LEFT", 14, 0)
    ic:SetTexture(icon)
    ic:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    local fs = Font(b, 13, C.text)
    fs:SetPoint("LEFT", ic, "RIGHT", 10, 0)
    fs:SetText(text)
    function b:SetSelected(on)
        sel:SetShown(on)
        bar:SetShown(on)
        fs:SetTextColor(unpack(on and C.text or C.dim))
        ic:SetDesaturated(not on)
    end
    b:SetScript("OnEnter", function() hl:Show() end)
    b:SetScript("OnLeave", function() hl:Hide() end)
    b:SetScript("OnClick", function()
        Click()
        ShowPage(index)
    end)
    return b
end

local function Build()
    if win then return end
    win = CreateFrame("Frame", "GatherMateForeverOptions", UIParent)
    win:SetSize(W, H)
    win:SetPoint("CENTER")
    win:SetFrameStrata("FULLSCREEN_DIALOG") -- above the world map, opened from it
    win:SetToplevel(true)
    win:EnableMouse(true)
    win:SetMovable(true)
    win:SetClampedToScreen(true)
    win:RegisterForDrag("LeftButton")
    win:SetScript("OnDragStart", win.StartMoving)
    win:SetScript("OnDragStop", win.StopMovingOrSizing)
    win:Hide()
    table.insert(UISpecialFrames, "GatherMateForeverOptions")
    Fill(win, C.window)
    Border(win, C.cardLine)

    -- the accent line across the top
    local top = win:CreateTexture(nil, "ARTWORK")
    top:SetPoint("TOPLEFT", 1, -1)
    top:SetPoint("TOPRIGHT", -1, -1)
    top:SetHeight(2)
    Gradient(top, true)

    -- side menu
    local side = CreateFrame("Frame", nil, win)
    side:SetPoint("TOPLEFT", 1, -3)
    side:SetPoint("BOTTOMLEFT", 1, 1)
    side:SetWidth(SIDE_W)
    Fill(side, C.side)
    local sideLine = Tex(side, C.cardLine, "BORDER")
    sideLine:SetPoint("TOPRIGHT")
    sideLine:SetPoint("BOTTOMRIGHT")
    sideLine:SetWidth(1)

    local logo = Round(side, 34)
    logo:SetTexture(ns.CategoryIcon("Herb"))
    logo:SetPoint("TOPLEFT", 18, -20)
    local name1 = Font(side, 16, C.text)
    name1:SetPoint("TOPLEFT", logo, "TOPRIGHT", 10, 1)
    name1:SetText("GatherMate")
    local name2 = Font(side, 13, C.accentB)
    name2:SetPoint("TOPLEFT", name1, "BOTTOMLEFT", 0, -2)
    local version = C_AddOns and C_AddOns.GetAddOnMetadata and C_AddOns.GetAddOnMetadata(ADDON, "Version")
    name2:SetText("Forever" .. (version and ("  |cff9a9ca8v" .. version .. "|r") or ""))

    -- page title and its line
    heading = Font(win, 22, C.text)
    heading:SetPoint("TOPLEFT", SIDE_W + PAD, -22)
    subheading = Font(win, 12, C.dim)
    subheading:SetPoint("TOPLEFT", heading, "BOTTOMLEFT", 0, -6)
    local sep = Tex(win, C.cardLine, "BORDER")
    sep:SetPoint("TOPLEFT", SIDE_W + PAD, -82)
    sep:SetPoint("TOPRIGHT", -PAD, -82)
    sep:SetHeight(1)

    local close = CreateFrame("Button", nil, win)
    close:SetSize(28, 28)
    close:SetPoint("TOPRIGHT", -8, -8)
    local x = Font(close, 18, C.dim)
    x:SetPoint("CENTER")
    x:SetText("x")
    close:SetScript("OnEnter", function() x:SetTextColor(1, 1, 1) end)
    close:SetScript("OnLeave", function() x:SetTextColor(unpack(C.dim)) end)
    close:SetScript("OnClick", function() win:Hide() end)

    -- pages
    local defs = { { "General", L.TAB_GENERAL, "Interface\\Icons\\INV_Misc_Map_01", BuildGeneral } }
    for _, cat in ipairs(ns.CATEGORIES) do
        defs[#defs + 1] = { cat, cat == "Fish" and L.SKILL_Fish or L[cat], ns.CategoryIcon(cat),
            function(page) BuildCategory(page, cat) end }
    end
    defs[#defs + 1] = { "Data", L.TAB_DATA, "Interface\\Icons\\INV_Misc_Book_09", BuildData }

    pages, navs = {}, {}
    for i, def in ipairs(defs) do
        local page = NewPage(win)
        page.frame:SetPoint("TOPLEFT", SIDE_W + PAD, -96)
        page.title = def[2]
        page.desc = L["DESC_" .. def[1]] or ""
        def[4](page)
        pages[i] = page
        local nav = NavButton(side, def[2], def[3], i)
        nav:SetPoint("TOPLEFT", 14, -78 - (i - 1) * 36)
        navs[i] = nav
    end

    win:SetScript("OnShow", function() ShowPage(current or 1) end)
end

function ns.ToggleOptions()
    Build()
    win:SetShown(not win:IsShown())
end

function ns.OptionsRefresh()
    if win and win:IsShown() and current then RefreshPage(pages[current]) end
end

-- An entry in the game's Options > AddOns, with a button to the window.
function ns.OptionsInit()
    if not (Settings and Settings.RegisterCanvasLayoutCategory) then return end
    local panel = CreateFrame("Frame")
    local t = Font(panel, 18, C.text)
    t:SetPoint("TOPLEFT", 16, -16)
    t:SetText(L.TITLE)
    local b = FlatButton(panel, "/gmf", 160, function()
        if SettingsPanel and SettingsPanel:IsShown() then HideUIPanel(SettingsPanel) end
        Build()
        win:Show()
    end)
    b:SetPoint("TOPLEFT", t, "BOTTOMLEFT", 0, -12)
    pcall(function()
        local category = Settings.RegisterCanvasLayoutCategory(panel, L.TITLE)
        Settings.RegisterAddOnCategory(category)
    end)
end
