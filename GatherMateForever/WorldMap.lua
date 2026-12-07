-- GatherMate Forever: icons on the world map.
--
-- A data provider on WorldMapFrame tells us when the map changes, zooms or
-- refreshes; the icons themselves are our own frames on the map's canvas,
-- kept the same size on screen at any zoom.
--
-- Where a zone's nodes go on the map shown:
--   * Blizzard's map: the zone itself (0..1), or its rectangle on a continent
--     (C_Map.GetMapRectOnMap);
--   * OpenMap's stitched map (when installed and on): through its public API
--     (OpenMapAPI.WorldFromMap / MapFromWorld), which gives canvas positions
--     on the map the stitched view sits on, so icons show across it.
local _, ns = ...

local MAX_PINS = 4000

local pool, active = {}, {}
local provider
local rectCache = {}

local function OpenMap()
    local api = _G.OpenMapAPI
    if type(api) == "table" and api.IsStitched and api.IsStitched() then return api end
end

local function MapType(mapID)
    local info = C_Map.GetMapInfo(mapID)
    return info and info.mapType
end

-- x0, x1, y0, y1: where a zone's 0..1 square lies on the shown map's canvas.
local function ZoneRect(zoneID, mapID, om)
    local key = (om and "s" or "b") .. zoneID .. ":" .. mapID
    local r = rectCache[key]
    if r ~= nil then
        if r then return r[1], r[2], r[3], r[4] end
        return
    end
    local x0, x1, y0, y1
    if om then
        local u0, v0 = om.WorldFromMap(zoneID, 0, 0)
        local u1, v1 = om.WorldFromMap(zoneID, 1, 1)
        if u0 and u1 then
            local cx0, cy0 = om.MapFromWorld(mapID, u0, v0)
            local cx1, cy1 = om.MapFromWorld(mapID, u1, v1)
            if cx0 and cx1 then x0, x1, y0, y1 = cx0, cx1, cy0, cy1 end
        end
        -- (not part of the stitched world, or not built yet: asked again next time)
        if not x0 then return end
    else
        if zoneID == mapID then
            x0, x1, y0, y1 = 0, 1, 0, 1
        else
            local ok, a, b, c, d = pcall(C_Map.GetMapRectOnMap, zoneID, mapID)
            if ok and a and b and c and d and b > a and d > c then x0, x1, y0, y1 = a, b, c, d end
        end
    end
    rectCache[key] = x0 and { x0, x1, y0, y1 } or false
    return x0, x1, y0, y1
end

local function Acquire(canvas)
    local pin = table.remove(pool)
    if not pin then pin = ns.CreatePin(canvas) end
    pin:SetParent(canvas)
    active[#active + 1] = pin
    return pin
end

local function HideAll()
    for i = #active, 1, -1 do
        local pin = active[i]
        pin:Hide()
        pin:ClearAllPoints()
        pool[#pool + 1] = pin
        active[i] = nil
    end
end

local function Place()
    local map = WorldMapFrame
    if not map or #active == 0 then return end
    local canvas = map:GetCanvas()
    local scale = canvas:GetScale()
    if not scale or scale == 0 then return end
    local cw, ch = canvas:GetWidth(), canvas:GetHeight()
    local S = ns.S
    local size = S.worldSize
    local level = canvas:GetFrameLevel() + 30
    local om = OpenMap()
    if om and om.ArtTopLevel then
        local top = om.ArtTopLevel()
        if top and top + 2 > level then level = top + 2 end
    end
    for _, pin in ipairs(active) do
        pin:SetScale(1 / scale)
        pin:SetSize(size, size)
        pin:SetAlpha(S.worldAlpha)
        pin:SetFrameLevel(level)
        pin:ClearAllPoints()
        pin:SetPoint("CENTER", canvas, "TOPLEFT", pin.cx * cw * scale, -pin.cy * ch * scale)
        pin:Show()
    end
end

local function Draw()
    HideAll()
    local map = WorldMapFrame
    local S = ns.S
    if not (map and S and S.worldmap and map:IsShown()) then return end
    local mapID = map:GetMapID()
    if not mapID then return end
    local om = OpenMap()
    local mtype = MapType(mapID)
    if mtype == Enum.UIMapType.Cosmic or (mtype == Enum.UIMapType.World and not om) then return end
    if not S.continent and (mtype == Enum.UIMapType.Continent or mtype == Enum.UIMapType.World) then return end
    local lo, hi = 0, 1
    if om then lo, hi = -0.5, 1.5 end -- the stitched view shows past its map

    local canvas = map:GetCanvas()
    local count = 0
    for _, cat in ipairs(ns.CATEGORIES) do
        if ns.CategoryShown(cat, "world") then
            for zoneID, zone in pairs(ns.db.nodes[cat]) do
                local x0, x1, y0, y1 = ZoneRect(zoneID, mapID, om)
                if x0 then
                    for key, name in pairs(zone) do
                        if ns.NodeShown(cat, zoneID, name) then
                            local nx, ny = ns.Decode(key)
                            local cx, cy = x0 + nx * (x1 - x0), y0 + ny * (y1 - y0)
                            if cx >= lo and cx <= hi and cy >= lo and cy <= hi then
                                local pin = Acquire(canvas)
                                pin.cat, pin.name, pin.mapID, pin.x, pin.y = cat, name, zoneID, nx, ny
                                pin.cx, pin.cy = cx, cy
                                ns.PaintPin(pin, cat, name)
                                count = count + 1
                                if count >= MAX_PINS then
                                    Place()
                                    return
                                end
                            end
                        end
                    end
                end
            end
        end
    end
    Place()
end

function ns.WorldMapRefresh()
    if WorldMapFrame and WorldMapFrame:IsShown() then Draw() end
end

local function Setup()
    if provider or not WorldMapFrame then return end
    provider = CreateFromMixins(MapCanvasDataProviderMixin)
    function provider:RefreshAllData() Draw() end
    function provider:RemoveAllData() HideAll() end
    function provider:OnCanvasScaleChanged() Place() end
    function provider:OnShow() Draw() end
    function provider:OnHide() HideAll() end
    WorldMapFrame:AddDataProvider(provider)
    if ns.WorldMapButtonInit then ns.WorldMapButtonInit() end

    local api = _G.OpenMapAPI
    if type(api) == "table" and api.RegisterCallback then
        local function Redraw() if WorldMapFrame:IsShown() then Draw() end end
        pcall(api.RegisterCallback, ns, "OpenMap_ViewChanged", Redraw)
        pcall(api.RegisterCallback, ns, "OpenMap_StitchedChanged", function()
            wipe(rectCache)
            Redraw()
        end)
    end
end

function ns.WorldMapInit()
    if WorldMapFrame then
        Setup()
    elseif EventUtil and EventUtil.ContinueOnAddOnLoaded then
        EventUtil.ContinueOnAddOnLoaded("Blizzard_WorldMap", Setup)
    end
end
