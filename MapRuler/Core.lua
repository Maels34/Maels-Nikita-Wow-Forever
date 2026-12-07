-- Map Ruler (Règle de carte): measure distances on the world map, like
-- Google Maps' "Measure distance".
--
--   * Turn measuring on with the round button on the map (or /regle, or a
--     key binding). Then on the map:
--       left-click   adds a point to the selected measure
--       right-click  takes its last point away
--     Dragging still pans, the wheel still zooms; Ctrl/Shift/Alt-clicks are
--     left to the game and other addons.
--   * Several measures (up to MAX_MEASURES), each in its own colour. The
--     panel's numbered tabs pick the one being edited ("+" makes a new one,
--     right-click deletes one); a left-click on a point of another measure
--     selects that measure too. The others stay drawn, a little fainter.
--     "Clear" deletes the selected measure (the last one is only emptied),
--     and empty measures go when another one is selected.
--   * Hovering a measure's tab, or its line or points on the map, shows its
--     figures and every other measure's length with the difference.
--   * A line joins each measure's points; each point shows the distance so
--     far, and a dashed preview follows the cursor from the selected
--     measure's last point.
--   * A small panel shows the selected measure: total, last leg, distance to
--     the cursor and from you to the last point, travel times, and with
--     "Loop" the closed shape's perimeter and area.
--
-- Points are kept as world positions (continent + yards, from
-- C_Map.GetWorldPosFromMapPos), so distances are the game's yards whatever
-- map they were clicked on, and they show on every map of that continent.
-- They also keep the zone they were clicked in, which is how they are placed
-- on OpenMap's stitched map (through its public OpenMapAPI).
local ADDON, ns = ...

--------------------------------------------------------------------------------
-- Strings
--------------------------------------------------------------------------------

local L
if GetLocale() == "frFR" then
    L = {
        TITLE = "Règle de carte",
        UNIT = "m", SEP = " ",
        ON = "Mesure active", OFF = "Mesure en pause",
        POINTS = "Points", TOTAL = "Distance totale", LAST = "Dernier segment",
        CURSOR = "Jusqu'au curseur", YOU = "De vous au dernier point",
        PERIM = "Périmètre (boucle)", AREA = "Surface",
        WALK = "À pied", MOUNT = "Monture 60 %", EPIC = "Monture 100 %",
        OTHER = "autre continent",
        HINT = "Clic gauche : ajouter · Clic droit : retirer\nClic sur un point d'une autre mesure : la sélectionner",
        HINT_START = "Cliquez sur la carte pour poser le premier point",
        MEASURE = "Mesurer", UNDO = "Annuler", LOOP = "Boucle", CLEAR = "Effacer",
        MEASURE_N = "Mesure %d", NEW = "Nouvelle mesure", COMPARE = "Comparaison",
        FINISH = "Terminer", RESUME = "Reprendre", DONE = "Mesure terminée",
        HINT_DONE = "Mesure terminée. Clic sur la carte : nouvelle mesure\nClic sur une mesure (ou son onglet) : la reprendre",
        FULL = "Règle de carte : 6 mesures au maximum, effacez-en une.",
        BIND_FINISH = "Terminer / reprendre la mesure",
        TAB_TIP = "Clic gauche : modifier cette mesure\nClic droit : la supprimer",
        NOPOS = "Règle de carte : pas de position ici, zoomez sur un continent ou une zone.",
        BTN_LEFT = "Clic gauche : mesure on/off",
        BTN_RIGHT = "Clic droit : effacer la mesure en cours",
        BIND_TOGGLE = "Mesure on/off", BIND_CLEAR = "Effacer la mesure en cours", BIND_NEXT = "Mesure suivante",
        SLASH = "/regle : mesure on/off · /regle effacer · /regle annuler · /regle boucle · /regle nouvelle · /regle 2 (choisir la mesure 2)",
    }
else
    L = {
        TITLE = "Map Ruler",
        UNIT = "yd", SEP = ",",
        ON = "Measuring", OFF = "Measuring paused",
        POINTS = "Points", TOTAL = "Total distance", LAST = "Last leg",
        CURSOR = "To cursor", YOU = "You to last point",
        PERIM = "Perimeter (loop)", AREA = "Area",
        WALK = "On foot", MOUNT = "Mount 60%", EPIC = "Mount 100%",
        OTHER = "other continent",
        HINT = "Left-click: add · Right-click: remove\nClick a point of another measure: select it",
        HINT_START = "Click the map to place the first point",
        MEASURE = "Measure", UNDO = "Undo", LOOP = "Loop", CLEAR = "Clear",
        MEASURE_N = "Measure %d", NEW = "New measure", COMPARE = "Compared with",
        FINISH = "Finish", RESUME = "Resume", DONE = "Measure finished",
        HINT_DONE = "Measure finished. Click the map: new measure\nClick a measure (or its tab): resume it",
        FULL = "Map Ruler: 6 measures at most, clear one first.",
        BIND_FINISH = "Finish / resume the measure",
        TAB_TIP = "Left-click: edit this measure\nRight-click: delete it",
        NOPOS = "Map Ruler: no world position here, zoom in to a continent or a zone.",
        BTN_LEFT = "Left-click: measuring on/off",
        BTN_RIGHT = "Right-click: clear the selected measure",
        BIND_TOGGLE = "Measuring on/off", BIND_CLEAR = "Clear the selected measure", BIND_NEXT = "Next measure",
        SLASH = "/ruler: measuring on/off · /ruler clear · /ruler undo · /ruler loop · /ruler new · /ruler 2 (select measure 2)",
    }
end
ns.L = L

BINDING_HEADER_MAPRULER = L.TITLE
BINDING_NAME_MAPRULER_TOGGLE = L.BIND_TOGGLE
BINDING_NAME_MAPRULER_CLEAR = L.BIND_CLEAR
BINDING_NAME_MAPRULER_NEXT = L.BIND_NEXT
BINDING_NAME_MAPRULER_FINISH = L.BIND_FINISH

local ICON = "Interface\\Icons\\INV_Misc_Spyglass_02"
-- yards per second: running, and the two riding speeds of the vanilla content
local SPEED_WALK, SPEED_MOUNT, SPEED_EPIC = 7, 7 * 1.6, 7 * 2

local MAX_MEASURES = 6
-- each measure's colour (a measure keeps its own when others are deleted)
local COLORS = {
    { 1, 1, 1 },
    { 0.3, 0.8, 1 },
    { 1, 0.55, 0.2 },
    { 1, 0.4, 0.75 },
    { 0.45, 0.95, 0.45 },
    { 0.75, 0.55, 1 },
}
local FAINT = 0.55 -- the measures not being edited

--------------------------------------------------------------------------------
-- State
--------------------------------------------------------------------------------

local db           -- MapRulerDB
local measures     -- db.measures: { { points = { {zone, x, y, cont, wx, wy}, ... }, loop, color }, ... }
local cur = 1      -- the measure being edited
local points = {}  -- measures[cur].points
local active = false

local issecret = issecretvalue or function() return false end
local function Secret(a, b, c)
    return issecret(a) or issecret(b) or issecret(c)
end

local function OM()
    local api = _G.OpenMapAPI
    if type(api) == "table" and api.IsStitched and api.IsStitched() then return api end
end

local function Color(m)
    local c = COLORS[m.color] or COLORS[1]
    return c[1], c[2], c[3]
end

--------------------------------------------------------------------------------
-- Formatting
--------------------------------------------------------------------------------

local function Group(n)
    local s = tostring(math.floor(n + 0.5))
    local out = s:reverse():gsub("(%d%d%d)", "%1" .. L.SEP):reverse()
    if out:sub(1, #L.SEP) == L.SEP then out = out:sub(#L.SEP + 1) end
    return out
end

local function Dist(d)
    return Group(d) .. " " .. L.UNIT
end

local function Area(a)
    return Group(a) .. " " .. L.UNIT .. "²"
end

local function Dur(sec)
    sec = math.floor(sec + 0.5)
    if sec < 60 then return sec .. " s" end
    local m, s = math.floor(sec / 60), sec % 60
    if m < 60 then return string.format("%d min %02d", m, s) end
    return string.format("%d h %02d", math.floor(m / 60), m % 60)
end

--------------------------------------------------------------------------------
-- Map math
--------------------------------------------------------------------------------

-- a point of a uiMap (0..1) in the world: continent, yards; nil when the map
-- has no world position (the Azeroth and cosmic maps) or it is secret
local function WorldPos(zone, x, y)
    local ok, cont, pos = pcall(C_Map.GetWorldPosFromMapPos, zone, CreateVector2D(x, y))
    if not ok or not cont or type(pos) ~= "table" then return end
    local wx, wy = pos:GetXY()
    if not wx or not wy or Secret(cont, wx, wy) then return end
    return cont, wx, wy
end

-- a map's place in the world, as an affine frame: its (0,0) corner and the
-- yards one unit of x and of y moves; false when it has none
local frames = {}
local function MapFrame(mapID)
    local f = frames[mapID]
    if f ~= nil then return f end
    local c0, ax, ay = WorldPos(mapID, 0, 0)
    local c1, bx, by = WorldPos(mapID, 1, 0)
    local c2, cx, cy = WorldPos(mapID, 0, 1)
    f = false
    if c0 and c1 == c0 and c2 == c0 then
        local ux, uy, vx, vy = bx - ax, by - ay, cx - ax, cy - ay
        local det = ux * vy - uy * vx
        if det ~= 0 then f = { cont = c0, ax = ax, ay = ay, ux = ux, uy = uy, vx = vx, vy = vy, det = det } end
    end
    frames[mapID] = f
    return f
end

-- a world position on a uiMap (0..1, and past it); nil on another continent
local function MapFromWorldPos(mapID, cont, wx, wy)
    local f = MapFrame(mapID)
    if not f or f.cont ~= cont then return end
    local dx, dy = wx - f.ax, wy - f.ay
    return (dx * f.vy - dy * f.vx) / f.det, (f.ux * dy - f.uy * dx) / f.det
end

-- the deepest map under a point of a Blizzard map, and the point on it
local function Deepest(mapID, x, y)
    local ok, info = pcall(C_Map.GetMapInfoAtPosition, mapID, x, y)
    if ok and type(info) == "table" and info.mapID and info.mapID ~= mapID then
        local ok2, x0, x1, y0, y1 = pcall(C_Map.GetMapRectOnMap, info.mapID, mapID)
        if ok2 and x0 and x1 and y0 and y1 and x1 > x0 and y1 > y0 then
            return info.mapID, (x - x0) / (x1 - x0), (y - y0) / (y1 - y0)
        end
    end
    return mapID, x, y
end

-- the point under the cursor on the world map, or nil
local function CursorPoint()
    local map = WorldMapFrame
    if not map then return end
    local zone, x, y
    local om = OM()
    if om and om.CursorPosition then
        local u, v = om.CursorPosition()
        if u then
            zone = om.MapAt(u, v)
            if zone then x, y = om.MapFromWorld(zone, u, v) end
        end
    end
    if not x then
        local mapID = map:GetMapID()
        local cx, cy = map:GetNormalizedCursorPosition()
        if not mapID or not cx then return end
        zone, x, y = Deepest(mapID, cx, cy)
    end
    local cont, wx, wy = WorldPos(zone, x, y)
    if not cont and zone ~= map:GetMapID() then
        -- (a zone without a world position: the shown map's own)
        local mapID = map:GetMapID()
        local cx, cy = map:GetNormalizedCursorPosition()
        if mapID and cx then
            zone, x, y = mapID, cx, cy
            cont, wx, wy = WorldPos(zone, x, y)
        end
    end
    if not cont then return end
    return { zone = zone, x = x, y = y, cont = cont, wx = wx, wy = wy }
end

-- where a point lies on the shown map's canvas (0..1 its own map, and past it)
local function ToCanvas(p, mapID, om)
    if om then
        local u, v = om.WorldFromMap(p.zone, p.x, p.y)
        if u then
            local cx, cy = om.MapFromWorld(mapID, u, v)
            if cx then return cx, cy end
        end
        if om.CanvasFromWorldPos then
            local cx, cy = om.CanvasFromWorldPos(p.cont, p.wx, p.wy)
            if cx then return cx, cy end
        end
        return
    end
    if p.zone == mapID then return p.x, p.y end
    return MapFromWorldPos(mapID, p.cont, p.wx, p.wy)
end

local function Between(a, b)
    if not (a and b) or a.cont ~= b.cont then return end
    local dx, dy = a.wx - b.wx, a.wy - b.wy
    return math.sqrt(dx * dx + dy * dy)
end

-- the player in the world: continent, yards; nil when unknown or secret
local function PlayerPos()
    local best = C_Map.GetBestMapForUnit("player")
    if not best or issecret(best) then return end
    local pos = C_Map.GetPlayerMapPosition(best, "player")
    if not pos then return end
    local x, y = pos:GetXY()
    if not x or Secret(x, y) or (x == 0 and y == 0) then return end
    return WorldPos(best, x, y)
end

-- a path: total (only legs on one continent count), the last leg, and
-- whether a leg crossed between continents
local function Measure(pts)
    local total, last, crossed = 0, nil, false
    for i = 2, #pts do
        local d = Between(pts[i - 1], pts[i])
        if d then total = total + d else crossed = true end
        last = d
    end
    return total, last, crossed
end

-- a closed shape: perimeter and area (shoelace); nil unless 3+ points on one continent
local function Shape(pts)
    local n = #pts
    if n < 3 then return end
    local cont = pts[1].cont
    for i = 2, n do if pts[i].cont ~= cont then return end end
    local perim, twice = 0, 0
    for i = 1, n do
        local a, b = pts[i], pts[i % n + 1]
        perim = perim + Between(a, b)
        twice = twice + (a.wx * b.wy - b.wx * a.wy)
    end
    return perim, math.abs(twice) / 2
end

--------------------------------------------------------------------------------
-- Drawing on the map's canvas
--------------------------------------------------------------------------------

local overlay          -- a frame on the canvas holding the lines, dots and labels
local lines, dots, labels = {}, {}, {}
local nLines, nDots, nLabels = 0, 0, 0
local preview = {}     -- the cursor's dashed line and label
local lastCanvas       -- the selected measure's last point on the canvas, { cx, cy }
local posCache = {}    -- [measure index] = { [point index] = { cx, cy } }, from the last Draw
local panel, mapButton

local canvas, cw, ch, scale

local function NewLabel()
    local f = CreateFrame("Frame", nil, overlay)
    f:SetSize(40, 16)
    local bg = f:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(0.05, 0.05, 0.07, 0.82)
    f.text = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    f.text:SetPoint("CENTER")
    return f
end

local function PutLabel(f, cx, cy, text, dx, dy, r, g, b, alpha, levelUp)
    f.text:SetText(text)
    f.text:SetTextColor(r or 1, g or 1, b or 1)
    f:SetSize(f.text:GetStringWidth() + 10, 16)
    f:SetScale(1 / scale)
    f:SetAlpha(alpha or 1)
    f:SetFrameLevel(overlay:GetFrameLevel() + (levelUp or 2))
    f:ClearAllPoints()
    f:SetPoint("BOTTOMLEFT", canvas, "TOPLEFT", cx * cw * scale + (dx or 8), -cy * ch * scale + (dy or 6))
    f:Show()
end

local function Line(x1, y1, x2, y2, r, g, b, a, thick, layer, sub)
    nLines = nLines + 1
    local l = lines[nLines]
    if not l then
        l = overlay:CreateLine(nil, "ARTWORK")
        lines[nLines] = l
    end
    l:SetDrawLayer(layer or "ARTWORK", sub or 0)
    l:SetColorTexture(r, g, b, a)
    l:SetThickness(thick / scale)
    l:SetStartPoint("TOPLEFT", canvas, x1 * cw, -y1 * ch)
    l:SetEndPoint("TOPLEFT", canvas, x2 * cw, -y2 * ch)
    l:Show()
end

-- a leg: a dark edge under a coloured line, so it reads on any map art; the
-- selected measure's on top of the others'
local function Leg(x1, y1, x2, y2, r, g, b, selected)
    local a = selected and 1 or FAINT
    Line(x1, y1, x2, y2, 0, 0, 0, 0.75 * a, 5, "BORDER", selected and 2 or 0)
    Line(x1, y1, x2, y2, r, g, b, a, selected and 2.5 or 2, "ARTWORK", selected and 2 or 0)
end

local function Dot(cx, cy, r, g, b, first, selected)
    nDots = nDots + 1
    local d = dots[nDots]
    if not d then
        d = { edge = overlay:CreateTexture(nil, "OVERLAY"), fill = overlay:CreateTexture(nil, "OVERLAY") }
        -- (the portrait mask: a plain white disc, tinted)
        d.edge:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask")
        d.fill:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask")
        dots[nDots] = d
    end
    local a = selected and 1 or FAINT
    d.edge:SetDrawLayer("OVERLAY", selected and 3 or 1)
    d.fill:SetDrawLayer("OVERLAY", selected and 4 or 2)
    d.edge:SetVertexColor(0, 0, 0, 0.9 * a)
    d.fill:SetVertexColor(r, g, b, a)
    local size = first and 14 or 12
    d.edge:SetSize(size / scale, size / scale)
    d.fill:SetSize((size - 4) / scale, (size - 4) / scale)
    for _, t in ipairs({ d.edge, d.fill }) do
        t:ClearAllPoints()
        t:SetPoint("CENTER", canvas, "TOPLEFT", cx * cw, -cy * ch)
        t:Show()
    end
end

local function HideAll()
    for i = 1, #lines do lines[i]:Hide() end
    for i = 1, #dots do dots[i].edge:Hide() dots[i].fill:Hide() end
    for i = 1, #labels do labels[i]:Hide() end
    nLines, nDots, nLabels = 0, 0, 0
    lastCanvas = nil
    wipe(posCache)
end

local function HidePreview()
    for _, l in ipairs(preview.lines or {}) do l:Hide() end
    if preview.label then preview.label:Hide() end
end

local function Prepare()
    local map = WorldMapFrame
    canvas = map:GetCanvas()
    scale = canvas:GetScale()
    cw, ch = canvas:GetWidth(), canvas:GetHeight()
    if not scale or scale == 0 or not cw or cw == 0 then return end
    local level = canvas:GetFrameLevel() + 35
    local om = OM()
    if om and om.ArtTopLevel then
        local top = om.ArtTopLevel()
        if top and top + 4 > level then level = top + 4 end
    end
    overlay:SetFrameLevel(level)
    return true
end

local UpdatePanel

local function DrawMeasure(i, mapID, om)
    local m = measures[i]
    local pts = m.points
    if #pts == 0 then return end
    local selected = i == cur
    local r, g, b = Color(m)
    local pos = {}
    for k, p in ipairs(pts) do
        local cx, cy = ToCanvas(p, mapID, om)
        if cx then pos[k] = { cx, cy } end
    end
    posCache[i] = pos
    local function Join(k, l)
        local a, c = pos[k], pos[l]
        if a and c and pts[k].cont == pts[l].cont then Leg(a[1], a[2], c[1], c[2], r, g, b, selected) end
    end
    for k = 2, #pts do Join(k - 1, k) end
    if m.loop and #pts >= 3 then Join(#pts, 1) end

    local run = 0
    for k, p in ipairs(pts) do
        if k > 1 then run = run + (Between(pts[k - 1], p) or 0) end
        local c = pos[k]
        if c then
            Dot(c[1], c[2], r, g, b, k == 1, selected)
            if k > 1 and db.labels then
                nLabels = nLabels + 1
                local f = labels[nLabels] or NewLabel()
                labels[nLabels] = f
                PutLabel(f, c[1], c[2], Dist(run), 8, 6, r, g, b, selected and 1 or 0.8, selected and 4 or 2)
            end
        end
    end
    if selected then lastCanvas = pos[#pts] end
end

local function Draw()
    if not overlay then return end
    HideAll()
    HidePreview()
    local map = WorldMapFrame
    local any = false
    for _, m in ipairs(measures) do if #m.points > 0 then any = true end end
    if not map:IsShown() or not any or not Prepare() then
        if UpdatePanel then UpdatePanel() end
        return
    end
    local mapID = map:GetMapID()
    local om = OM()
    for i = 1, #measures do
        if i ~= cur then DrawMeasure(i, mapID, om) end
    end
    DrawMeasure(cur, mapID, om)
    if UpdatePanel then UpdatePanel() end
end
ns.Draw = Draw

-- the measure (not the selected one) with a point under the cursor, or nil
local HIT_PIXELS = 9
local function MeasureUnderCursor()
    if not (canvas and scale and scale > 0) then return end
    local mx, my = WorldMapFrame:GetNormalizedCursorPosition()
    if not mx then return end
    for i, pos in pairs(posCache) do
        if i ~= cur or measures[cur].done then
            for _, c in pairs(pos) do
                local dx, dy = (c[1] - mx) * cw * scale, (c[2] - my) * ch * scale
                if dx * dx + dy * dy <= HIT_PIXELS * HIT_PIXELS then return i end
            end
        end
    end
end

-- the measure whose point or leg is under the cursor (the nearest), or nil;
-- skip: a measure to leave out (the one being edited, while measuring)
local HOVER_PIXELS = 7
local function SegDist2(px, py, ax, ay, bx, by)
    local dx, dy = bx - ax, by - ay
    local l2 = dx * dx + dy * dy
    local t = 0
    if l2 > 0 then t = math.max(0, math.min(1, ((px - ax) * dx + (py - ay) * dy) / l2)) end
    local qx, qy = ax + t * dx - px, ay + t * dy - py
    return qx * qx + qy * qy
end

local function HoveredMeasure(skip)
    if not (canvas and scale and scale > 0) then return end
    local mx, my = WorldMapFrame:GetNormalizedCursorPosition()
    if not mx then return end
    local kx, ky = cw * scale, ch * scale
    local px, py = mx * kx, my * ky
    local best, bestD = nil, HOVER_PIXELS * HOVER_PIXELS
    for i, pos in pairs(posCache) do
        local m = measures[i]
        if m and i ~= skip then
            local pts, n = m.points, #m.points
            for k = 1, n do
                local a = pos[k]
                if a then
                    local nk = k < n and k + 1 or ((m.loop and n >= 3) and 1 or nil)
                    local b = nk and pos[nk]
                    local d
                    if b and pts[k].cont == pts[nk].cont then
                        d = SegDist2(px, py, a[1] * kx, a[2] * ky, b[1] * kx, b[2] * ky)
                    else
                        local dx, dy = a[1] * kx - px, a[2] * ky - py
                        d = dx * dx + dy * dy
                    end
                    if d <= bestD then best, bestD = i, d end
                end
            end
        end
    end
    return best
end

-- the dashed line from the last point to the cursor, and its label
local DASH, GAP = 10, 7
local function DrawPreview(dist, total)
    HidePreview()
    local map = WorldMapFrame
    if not (lastCanvas and canvas and scale and scale > 0) then return end
    if not map.ScrollContainer:IsMouseOver() then return end
    local mx, my = map:GetNormalizedCursorPosition()
    if not mx then return end
    local r, g, b = Color(measures[cur])
    if measures[cur].color == 1 then r, g, b = 1, 0.85, 0.3 end
    preview.lines = preview.lines or {}
    local x1, y1 = lastCanvas[1] * cw, lastCanvas[2] * ch
    local x2, y2 = mx * cw, my * ch
    local len = math.sqrt((x2 - x1) ^ 2 + (y2 - y1) ^ 2)
    local step = (DASH + GAP) / scale
    local count = math.min(math.floor(len / step) + 1, 200)
    for i = 1, count do
        local l = preview.lines[i]
        if not l then
            l = overlay:CreateLine(nil, "ARTWORK", nil, 3)
            preview.lines[i] = l
        end
        local s = (i - 1) * step
        local e = math.min(s + DASH / scale, len)
        if len > 0 then
            local ux, uy = (x2 - x1) / len, (y2 - y1) / len
            l:SetColorTexture(r, g, b, 0.95)
            l:SetThickness(2 / scale)
            l:SetStartPoint("TOPLEFT", canvas, x1 + ux * s, -(y1 + uy * s))
            l:SetEndPoint("TOPLEFT", canvas, x1 + ux * e, -(y1 + uy * e))
            l:Show()
        end
    end
    if dist then
        preview.label = preview.label or NewLabel()
        PutLabel(preview.label, mx, my, "+" .. Dist(dist) .. "  =  " .. Dist(total), 14, -8, r, g, b, 1, 5)
    end
end

--------------------------------------------------------------------------------
-- Measures
--------------------------------------------------------------------------------

local function FreeColor()
    local used = {}
    for _, m in ipairs(measures) do used[m.color or 0] = true end
    for c = 1, #COLORS do if not used[c] then return c end end
    return 1
end

local cursorDist, cursorTotal   -- from the last preview
local youDist
local SetActive

-- empty measures go, except the one kept (the one being selected); returns
-- that one's index once the others moved down
local function Prune(keep)
    for i = #measures, 1, -1 do
        if #measures > 1 and i ~= keep and #measures[i].points == 0 then
            table.remove(measures, i)
            if i < keep then keep = keep - 1 end
        end
    end
    return keep
end

local function Select(i)
    if not measures[i] then return end
    i = Prune(i)
    cur = i
    db.current = i
    points = measures[i].points
    cursorDist, cursorTotal = nil, nil
    Draw()
end

local function NewMeasure()
    if #measures >= MAX_MEASURES then return end
    measures[#measures + 1] = { points = {}, loop = false, color = FreeColor() }
    Select(#measures)
    if not active then SetActive(true) end
end

local function DeleteMeasure(i)
    if not measures[i] then return end
    if #measures == 1 then
        wipe(measures[1].points)
        Select(1)
        return
    end
    table.remove(measures, i)
    local to = cur
    if i < cur or cur > #measures then to = cur - 1 end
    Select(math.max(1, math.min(to, #measures)))
end

-- a finished measure stays drawn but takes no more points: no preview, and
-- a click on the empty map starts a new measure; selecting it resumes it
local function Resume(i)
    if not measures[i] then return end
    measures[i].done = false
    Select(i)
end

local function Finish()
    local m = measures[cur]
    if m.done then
        Resume(cur)
        return
    end
    if #m.points == 0 then return end
    m.done = true
    cursorDist, cursorTotal = nil, nil
    HidePreview()
    Draw()
end

function MapRuler_Finish() if measures then Finish() end end

--------------------------------------------------------------------------------
-- The panel
--------------------------------------------------------------------------------

local function Button(parent, text, w, onClick)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(w, 18)
    b.bg = b:CreateTexture(nil, "BACKGROUND")
    b.bg:SetAllPoints()
    b.bg:SetColorTexture(1, 1, 1, 0.08)
    b.text = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    b.text:SetPoint("CENTER")
    b.text:SetText(text)
    local hl = b:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints()
    hl:SetColorTexture(1, 1, 1, 0.12)
    b:SetScript("OnClick", onClick)
    function b:SetLit(on)
        if on then
            self.bg:SetColorTexture(1, 0.78, 0.25, 0.35)
        else
            self.bg:SetColorTexture(1, 1, 1, 0.08)
        end
    end
    return b
end

-- the tabs: one per measure, in its colour, and "+"
local tabs = {}
local plusTab

-- a measure's length: its loop's perimeter when it is closed, else its path
local function Length(m)
    if m.loop then
        local perim = Shape(m.points)
        if perim then return perim, true end
    end
    return (Measure(m.points)), false
end

local function Signed(d)
    if math.abs(d) < 0.5 then return "=" end
    return (d > 0 and "+" or "-") .. Dist(math.abs(d))
end

-- a measure's figures, and every other measure's length next to it
local function CompareTooltip(owner, anchor, i, footer)
    local m = measures[i]
    if not m then return end
    GameTooltip:SetOwner(owner, anchor)
    local r, g, b = Color(m)
    GameTooltip:AddLine(string.format(L.MEASURE_N, i), r, g, b)
    local len, looped = Length(m)
    local has = #m.points >= 2
    GameTooltip:AddDoubleLine(L.POINTS, tostring(#m.points), 0.75, 0.75, 0.75, 1, 1, 1)
    if has then
        GameTooltip:AddDoubleLine(looped and L.PERIM or L.TOTAL, Dist(len), 0.75, 0.75, 0.75, 1, 1, 1)
        if looped then
            local _, area = Shape(m.points)
            GameTooltip:AddDoubleLine(L.AREA, Area(area), 0.75, 0.75, 0.75, 1, 1, 1)
        end
        GameTooltip:AddDoubleLine(L.WALK, Dur(len / SPEED_WALK), 0.75, 0.75, 0.75, 1, 1, 1)
        GameTooltip:AddDoubleLine(L.EPIC, Dur(len / SPEED_EPIC), 0.75, 0.75, 0.75, 1, 1, 1)
    end
    local header = false
    for j, o in ipairs(measures) do
        if j ~= i and #o.points >= 2 then
            if not header then
                GameTooltip:AddLine(" ")
                GameTooltip:AddLine(L.COMPARE, 1, 0.82, 0)
                header = true
            end
            local olen = Length(o)
            local text = Dist(olen)
            if has then text = text .. "  |cffaaaaaa(" .. Signed(olen - len) .. ")|r" end
            local orr, og, ob = Color(o)
            GameTooltip:AddDoubleLine(string.format(L.MEASURE_N, j), text, orr, og, ob, 1, 1, 1)
        end
    end
    if footer then GameTooltip:AddLine(footer, 0.6, 0.6, 0.6) end
    GameTooltip:Show()
end

local function TabTooltip(self)
    CompareTooltip(self, "ANCHOR_TOP", self.index, L.TAB_TIP)
end

local function RefreshTabs()
    for i = 1, MAX_MEASURES do
        local t = tabs[i]
        local m = measures[i]
        if m then
            t:Show()
            t.stripe:SetColorTexture(Color(m))
            t:SetLit(i == cur)
            t.text:SetTextColor(Color(m))
            t.check:SetShown(m.done and true or false)
        else
            t:Hide()
        end
    end
    plusTab:ClearAllPoints()
    plusTab:SetPoint("LEFT", tabs[#measures], "RIGHT", 3, 0)
    plusTab:SetShown(#measures < MAX_MEASURES)
end

UpdatePanel = function()
    if not panel then return end
    local map = WorldMapFrame
    local any = false
    for _, m in ipairs(measures) do if #m.points > 0 then any = true end end
    if not (map and map:IsShown()) or (not active and not any) then
        panel:Hide()
        return
    end
    panel:Show()
    local m = measures[cur]
    if active and m.done then
        panel.status:SetText(L.DONE)
        panel.status:SetTextColor(0.55, 0.8, 1)
    else
        panel.status:SetText(active and L.ON or L.OFF)
        if active then panel.status:SetTextColor(0.3, 0.9, 0.4) else panel.status:SetTextColor(0.6, 0.6, 0.6) end
    end
    panel.measure:SetLit(active)
    panel.finish.text:SetText(m.done and L.RESUME or L.FINISH)
    panel.finish:SetLit(m.done)
    panel.finish:SetShown(m.done or #m.points > 0)
    panel.loop:SetLit(m.loop)
    RefreshTabs()

    local left, right = {}, {}
    local function Row(a, b)
        left[#left + 1] = a
        right[#right + 1] = b
    end
    local total, last, crossed = Measure(points)
    Row(L.POINTS, tostring(#points))
    if #points >= 2 then
        Row(L.TOTAL, "|cffffffff" .. Dist(total) .. "|r" .. (crossed and " *" or ""))
        Row(L.LAST, last and Dist(last) or "|cff888888" .. L.OTHER .. "|r")
    end
    if active and cursorDist then
        Row("|cffffd84d" .. L.CURSOR .. "|r", "|cffffd84d+" .. Dist(cursorDist) .. "|r")
    end
    local trip = total
    if m.loop then
        local perim, area = Shape(points)
        if perim then
            Row(L.PERIM, Dist(perim))
            Row(L.AREA, Area(area))
            trip = perim
        end
    end
    if youDist then Row(L.YOU, Dist(youDist)) end
    if trip > 0 then
        Row(L.WALK, Dur(trip / SPEED_WALK))
        Row(L.MOUNT, Dur(trip / SPEED_MOUNT))
        Row(L.EPIC, Dur(trip / SPEED_EPIC))
    end
    panel.left:SetText(table.concat(left, "\n"))
    panel.right:SetText(table.concat(right, "\n"))
    if active then
        panel.hint:SetText(m.done and L.HINT_DONE or (#points == 0 and L.HINT_START or L.HINT))
        panel.hint:Show()
    else
        panel.hint:SetText("")
        panel.hint:Hide()
    end
    local h = 52 + panel.left:GetStringHeight() + 8 + 18 + 8 + (active and (panel.hint:GetStringHeight() + 6) or 0)
    panel:SetHeight(h)
end

local function SavePanelPos()
    local sc = WorldMapFrame.ScrollContainer
    local l, b = panel:GetLeft(), panel:GetBottom()
    local sl, sb = sc:GetLeft(), sc:GetBottom()
    if not (l and b and sl and sb) then return end
    db.panelX, db.panelY = l - sl, b - sb
    panel:ClearAllPoints()
    panel:SetPoint("BOTTOMLEFT", sc, "BOTTOMLEFT", db.panelX, db.panelY)
end

local Clear, Undo, ToggleLoop

local function BuildPanel()
    local sc = WorldMapFrame.ScrollContainer
    panel = CreateFrame("Frame", "MapRulerPanel", sc)
    panel:SetSize(270, 120)
    panel:SetFrameStrata("HIGH")
    panel:SetFrameLevel(520)
    panel:SetPoint("BOTTOMLEFT", sc, "BOTTOMLEFT", db.panelX or 12, db.panelY or 12)
    panel:SetClampedToScreen(true)
    panel:EnableMouse(true)
    panel:SetMovable(true)
    panel:RegisterForDrag("LeftButton")
    panel:SetScript("OnDragStart", panel.StartMoving)
    panel:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        SavePanelPos()
    end)

    local bg = panel:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(0.06, 0.06, 0.08, 0.9)
    local edge = panel:CreateTexture(nil, "BORDER")
    edge:SetPoint("TOPLEFT")
    edge:SetPoint("TOPRIGHT")
    edge:SetHeight(2)
    edge:SetColorTexture(1, 0.78, 0.25, 0.9)

    local icon = panel:CreateTexture(nil, "ARTWORK")
    icon:SetSize(16, 16)
    icon:SetPoint("TOPLEFT", 8, -7)
    icon:SetTexture(ICON)
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    local title = panel:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    title:SetPoint("LEFT", icon, "RIGHT", 6, 0)
    title:SetText(L.TITLE)
    panel.status = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    panel.status:SetPoint("TOPRIGHT", -8, -9)

    -- the measure tabs
    for i = 1, MAX_MEASURES do
        local t = Button(panel, tostring(i), 24, nil)
        t.index = i
        t:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        t.stripe = t:CreateTexture(nil, "ARTWORK")
        t.stripe:SetPoint("BOTTOMLEFT")
        t.stripe:SetPoint("BOTTOMRIGHT")
        t.stripe:SetHeight(2)
        -- (a finished measure: a small tick in the corner)
        t.check = t:CreateTexture(nil, "OVERLAY")
        t.check:SetSize(10, 10)
        t.check:SetPoint("TOPRIGHT", 3, 3)
        t.check:SetTexture("Interface\\RaidFrame\\ReadyCheck-Ready")
        if i == 1 then t:SetPoint("TOPLEFT", 8, -28) else t:SetPoint("LEFT", tabs[i - 1], "RIGHT", 3, 0) end
        t:SetScript("OnClick", function(self, mouse)
            if mouse == "RightButton" then
                DeleteMeasure(self.index)
            else
                Resume(self.index)
                if not active then SetActive(true) end
            end
            if self:IsMouseOver() and self:IsShown() then TabTooltip(self) else GameTooltip:Hide() end
        end)
        t:SetScript("OnEnter", TabTooltip)
        t:SetScript("OnLeave", function() GameTooltip:Hide() end)
        tabs[i] = t
    end
    plusTab = Button(panel, "+", 24, function() NewMeasure() end)
    panel.finish = Button(panel, L.FINISH, 62, function() Finish() end)
    panel.finish:SetPoint("TOPRIGHT", -8, -28)
    plusTab:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine(L.NEW, 1, 1, 1)
        GameTooltip:Show()
    end)
    plusTab:SetScript("OnLeave", function() GameTooltip:Hide() end)

    panel.left = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    panel.left:SetPoint("TOPLEFT", 10, -54)
    panel.left:SetJustifyH("LEFT")
    panel.left:SetTextColor(0.75, 0.75, 0.75)
    panel.left:SetSpacing(3)
    panel.right = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    panel.right:SetPoint("TOPRIGHT", -10, -54)
    panel.right:SetJustifyH("RIGHT")
    panel.right:SetSpacing(3)

    local bw = 61
    panel.measure = Button(panel, L.MEASURE, bw, function() SetActive(not active) end)
    panel.undo = Button(panel, L.UNDO, bw, function() Undo() end)
    panel.loop = Button(panel, L.LOOP, bw, function() ToggleLoop() end)
    panel.clear = Button(panel, L.CLEAR, bw, function() Clear() end)
    panel.measure:SetPoint("BOTTOMLEFT", 8, 8)
    panel.undo:SetPoint("LEFT", panel.measure, "RIGHT", 3, 0)
    panel.loop:SetPoint("LEFT", panel.undo, "RIGHT", 3, 0)
    panel.clear:SetPoint("LEFT", panel.loop, "RIGHT", 3, 0)

    panel.hint = panel:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    panel.hint:SetPoint("BOTTOMLEFT", panel.measure, "TOPLEFT", 2, 6)
    panel.hint:SetPoint("RIGHT", -8, 0)
    panel.hint:SetJustifyH("LEFT")

    panel:Hide()
end

--------------------------------------------------------------------------------
-- Actions
--------------------------------------------------------------------------------

local function Changed()
    Draw()
end

SetActive = function(on, quiet)
    active = on and true or false
    if not active then
        cursorDist, cursorTotal = nil, nil
        HidePreview()
    end
    if mapButton then mapButton:SetLit(active) end
    if not quiet then PlaySound(SOUNDKIT and SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON or 856) end
    Draw()
end

-- the selected measure goes (its tab with it); the last one left is emptied
Clear = function()
    cursorDist, cursorTotal = nil, nil
    if #measures > 1 then
        DeleteMeasure(cur)
    else
        wipe(points)
        Changed()
    end
end

Undo = function()
    if #points > 0 then
        table.remove(points)
        Changed()
    end
end

ToggleLoop = function()
    measures[cur].loop = not measures[cur].loop
    Draw()
end

function MapRuler_Toggle()
    local map = WorldMapFrame
    if not (map and map:IsShown()) then
        ToggleWorldMap()
        SetActive(true)
    else
        SetActive(not active)
    end
end

function MapRuler_Clear() Clear() end

function MapRuler_Next()
    if not measures then return end
    Select(cur % #measures + 1)
end

--------------------------------------------------------------------------------
-- Clicks on the map
--------------------------------------------------------------------------------

-- where the button went down (screen pixels), to tell a click from a drag
local downX, downY
local DRAG_PIXELS = 8

local function OnCanvasClick(_, button)
    if not active then return false end
    if IsModifierKeyDown() then return false end -- (Ctrl/Shift/Alt-clicks: the game's and other addons')
    if downX then
        local x, y = GetCursorPosition()
        if math.abs(x - downX) > DRAG_PIXELS or math.abs(y - downY) > DRAG_PIXELS then return false end
    end
    if button == "LeftButton" then
        -- (a point of another measure: that measure becomes the one edited)
        local hit = MeasureUnderCursor()
        if hit then
            Resume(hit)
            return true
        end
        local p = CursorPoint()
        if not p then
            UIErrorsFrame:AddMessage(L.NOPOS, 1, 0.35, 0.3)
            return false
        end
        if measures[cur].done then
            -- (the measure is finished: this click starts the next one)
            if #measures >= MAX_MEASURES then
                UIErrorsFrame:AddMessage(L.FULL, 1, 0.35, 0.3)
                return true
            end
            NewMeasure()
        end
        points[#points + 1] = p
        Changed()
        return true
    elseif button == "RightButton" then
        if #points == 0 or measures[cur].done then return false end
        Undo()
        return true
    end
    return false
end

--------------------------------------------------------------------------------
-- Live updates: the cursor's preview and the player's distance
--------------------------------------------------------------------------------

local tick = 0
local hovered       -- the measure whose tooltip shows, from a hover on the map
local function OnUpdate(_, elapsed)
    tick = tick + elapsed
    local map = WorldMapFrame
    if not map:IsShown() then return end
    if active and lastCanvas and not measures[cur].done then
        -- (the line follows the cursor every frame; its distance a little less often)
        if tick >= 0.05 then
            local p = map.ScrollContainer:IsMouseOver() and CursorPoint()
            local d = p and Between(points[#points], p)
            if d then
                cursorDist = d
                cursorTotal = Measure(points) + d
            else
                cursorDist, cursorTotal = nil, nil
            end
        end
        DrawPreview(cursorDist, cursorTotal)
    elseif preview.label and preview.label:IsShown() then
        HidePreview()
    end
    if tick >= 0.05 then
        tick = 0
        local you
        if #points > 0 then
            local c, x, y = PlayerPos()
            if c then you = Between({ cont = c, wx = x, wy = y }, points[#points]) end
        end
        youDist = you
        UpdatePanel()

        -- hovering a measure on the map: its figures, compared with the others
        local sc = map.ScrollContainer
        local h = sc:IsMouseOver() and not (panel and panel:IsMouseOver())
            and HoveredMeasure((active and not measures[cur].done) and cur or nil)
        if h then
            if h ~= hovered or not GameTooltip:IsOwned(sc) then
                CompareTooltip(sc, "ANCHOR_CURSOR", h)
                hovered = h
            end
        elseif hovered then
            if GameTooltip:IsOwned(sc) then GameTooltip:Hide() end
            hovered = nil
        end
    end
end

--------------------------------------------------------------------------------
-- The round button on the map, under GatherMate Forever's / OneForAll's
--------------------------------------------------------------------------------

local holder

local function Above(sc)
    for _, name in ipairs({ "GMF_WorldMapButton", "OneForAllWorldMapButton" }) do
        local f = _G[name]
        if f and f:IsVisible() and f:GetTop() then return f end
    end
    local cl, ct = sc:GetLeft(), sc:GetTop()
    if not (cl and ct) then return end
    local best
    local function Check(f)
        if f == holder or type(f) ~= "table" or not (f.IsShown and f:IsShown() and f.GetLeft) then return end
        local l, t = f:GetLeft(), f:GetTop()
        local w, h = f:GetWidth() or 0, f:GetHeight() or 0
        if not (l and t) or w < 12 or w > 60 or h < 12 or h > 60 then return end
        if math.abs(l - cl) < 50 and ct - t > -12 and ct - t < 220 then
            if not best or f:GetBottom() < best:GetBottom() then best = f end
        end
    end
    for _, f in ipairs(WorldMapFrame.overlayFrames or {}) do Check(f) end
    for _, f in ipairs({ sc:GetChildren() }) do Check(f) end
    return best
end

local function PlaceButton()
    if not mapButton then return end
    local sc = WorldMapFrame.ScrollContainer
    local above = Above(sc)
    mapButton:ClearAllPoints()
    if above then
        local size = math.floor(math.min(above:GetWidth(), above:GetHeight()) + 0.5)
        if above:GetName() ~= "GMF_WorldMapButton" then size = math.floor(size * 0.8 + 0.5) end
        mapButton:SetSize(size, size)
        mapButton:SetPoint("TOP", above, "BOTTOM", 0, -5)
    else
        mapButton:SetSize(20, 20)
        mapButton:SetPoint("TOPLEFT", sc, "TOPLEFT", 10, -10)
    end
end

local function BuildButton()
    local sc = WorldMapFrame.ScrollContainer
    holder = CreateFrame("Frame", nil, sc)
    holder:SetSize(1, 1)
    holder:SetPoint("TOPLEFT")
    holder:SetFrameStrata("HIGH")
    holder:SetFrameLevel(510)

    local b = CreateFrame("Button", "MapRulerWorldMapButton", holder)
    b:SetSize(20, 20)
    b:SetFrameStrata("HIGH")
    b:SetFrameLevel(511)
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    local ring = b:CreateTexture(nil, "BACKGROUND")
    ring:SetPoint("TOPLEFT", -1, 1)
    ring:SetPoint("BOTTOMRIGHT", 1, -1)
    local icon = b:CreateTexture(nil, "ARTWORK")
    icon:SetPoint("TOPLEFT", 1, -1)
    icon:SetPoint("BOTTOMRIGHT", -1, 1)
    icon:SetTexture(ICON)
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    for _, t in ipairs({ ring, icon }) do
        local m = b:CreateMaskTexture()
        m:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
        m:SetAllPoints(t)
        t:AddMaskTexture(m)
    end
    b:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight", "ADD")
    function b:SetLit(on)
        if on then ring:SetColorTexture(0.3, 0.9, 0.4, 1) else ring:SetColorTexture(0.85, 0.85, 0.85, 1) end
        icon:SetDesaturated(not on)
    end
    b:SetLit(false)
    b:SetScript("OnClick", function(_, mouse)
        if mouse == "RightButton" then Clear() else SetActive(not active) end
    end)
    b:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine(L.TITLE, 1, 0.82, 0)
        GameTooltip:AddLine(L.BTN_LEFT, 1, 1, 1)
        GameTooltip:AddLine(L.BTN_RIGHT, 1, 1, 1)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    mapButton = b
end

--------------------------------------------------------------------------------
-- Setup
--------------------------------------------------------------------------------

local setUp
local function Setup()
    if setUp or not WorldMapFrame or not db then return end
    setUp = true
    local map = WorldMapFrame
    canvas = map:GetCanvas()
    overlay = CreateFrame("Frame", nil, canvas)
    overlay:SetAllPoints(canvas)
    overlay:SetScript("OnUpdate", OnUpdate)

    local provider = CreateFromMixins(MapCanvasDataProviderMixin)
    function provider:RefreshAllData() Draw() end
    function provider:RemoveAllData() HideAll() end
    function provider:OnCanvasScaleChanged() Draw() end
    function provider:OnShow() Draw() end
    function provider:OnHide() HideAll() end
    map:AddDataProvider(provider)

    -- (above Blizzard's waypoint provider, 90, and OpenMap's navigation, -1)
    map:AddCanvasClickHandler(OnCanvasClick, 200)
    map.ScrollContainer:HookScript("OnMouseDown", function() downX, downY = GetCursorPosition() end)

    BuildPanel()
    BuildButton()
    map:HookScript("OnShow", function()
        PlaceButton()
        C_Timer.After(0.5, function() if map:IsShown() then PlaceButton() end end)
    end)
    map:HookScript("OnHide", function()
        if active then SetActive(false, true) end
    end)

    local api = _G.OpenMapAPI
    if type(api) == "table" and api.RegisterCallback then
        local function Redraw() if map:IsShown() then Draw() end end
        pcall(api.RegisterCallback, ns, "OpenMap_ViewChanged", Redraw)
        pcall(api.RegisterCallback, ns, "OpenMap_StitchedChanged", Redraw)
    end
    if type(api) == "table" and api.RegisterMenuToggle then
        pcall(api.RegisterMenuToggle, ADDON, {
            id = "measure",
            label = L.TITLE,
            icon = ICON,
            get = function() return active end,
            set = function(on) SetActive(on) end,
            onRightClick = function() Clear() end,
            rightClickTip = L.BTN_RIGHT,
        })
    end
end

local events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:SetScript("OnEvent", function(_, _, name)
    if name ~= ADDON then return end
    events:UnregisterEvent("ADDON_LOADED")
    MapRulerDB = MapRulerDB or {}
    db = MapRulerDB
    if db.labels == nil then db.labels = true end
    if type(db.measures) ~= "table" or #db.measures == 0 then
        -- (1.0.0 kept a single measure: db.points, db.loop)
        db.measures = { { points = type(db.points) == "table" and db.points or {}, loop = db.loop and true or false, color = 1 } }
    end
    db.points, db.loop = nil, nil
    measures = db.measures
    for i, m in ipairs(measures) do
        if type(m.points) ~= "table" then m.points = {} end
        if not COLORS[m.color or 0] then m.color = i end
    end
    cur = (type(db.current) == "number" and measures[db.current]) and db.current or 1
    cur = Prune(cur)
    db.current = cur
    points = measures[cur].points
    if WorldMapFrame then
        Setup()
    elseif EventUtil and EventUtil.ContinueOnAddOnLoaded then
        EventUtil.ContinueOnAddOnLoaded("Blizzard_WorldMap", Setup)
    end
end)

--------------------------------------------------------------------------------
-- Slash commands
--------------------------------------------------------------------------------

SLASH_MAPRULER1 = "/regle"
SLASH_MAPRULER2 = "/ruler"
SLASH_MAPRULER3 = "/mesure"
SlashCmdList.MAPRULER = function(msg)
    msg = (msg or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
    local n = tonumber(msg)
    if n then
        Select(n)
    elseif msg == "clear" or msg == "effacer" then
        Clear()
    elseif msg == "undo" or msg == "annuler" then
        Undo()
    elseif msg == "loop" or msg == "boucle" then
        ToggleLoop()
    elseif msg == "new" or msg == "nouvelle" then
        NewMeasure()
    elseif msg == "finish" or msg == "done" or msg == "terminer" or msg == "resume" or msg == "reprendre" then
        Finish()
    elseif msg == "next" or msg == "suivante" then
        MapRuler_Next()
    elseif msg == "labels" or msg == "etiquettes" then
        db.labels = not db.labels
        Draw()
    elseif msg == "help" or msg == "aide" or msg == "?" then
        print("|cffffc73f" .. L.TITLE .. "|r " .. L.SLASH)
    else
        MapRuler_Toggle()
    end
end
