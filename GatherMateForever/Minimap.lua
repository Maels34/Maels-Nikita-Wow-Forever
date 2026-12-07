-- GatherMate Forever: icons on the minimap.
--
-- The nodes of the zone you are in, placed from the yards between you and
-- them (map coordinates times the zone's size), turned with the minimap when
-- it rotates, and hidden past its edge. Updated ten times a second, and only
-- while you move, turn or zoom.
local _, ns = ...
local issecret = ns.issecret

local UPDATE = 0.1

-- yards across the minimap at each zoom, outdoors and indoors (the game's
-- standard view sizes), used when the client cannot tell its view radius
local DIAMETER = {
    outdoor = { [0] = 466 + 2 / 3, 400, 333 + 1 / 3, 266 + 2 / 3, 200, 133 + 1 / 3 },
    indoor = { [0] = 300, 240, 180, 120, 80, 50 },
}

local pool, active = {}, {}
local zoneNodes = {}      -- the current zone's visible nodes: { cat, name, x, y }
local zoneID, dirty = nil, true
local last = {}           -- what the last placement used, to skip idle updates

local function ViewRadius()
    if C_Minimap and C_Minimap.GetViewRadius then
        local r = C_Minimap.GetViewRadius()
        if r and not issecret(r) and r > 0 then return r end
    end
    local zoom = Minimap:GetZoom() or 0
    local t = IsIndoors() and DIAMETER.indoor or DIAMETER.outdoor
    return (t[zoom] or t[0]) / 2
end

local function IsSquare()
    local shape = GetMinimapShape and GetMinimapShape()
    return shape == "SQUARE"
end

local function Release()
    for i = #active, 1, -1 do
        local pin = active[i]
        pin:Hide()
        pool[#pool + 1] = pin
        active[i] = nil
    end
end

-- Rebuild the list of nodes to consider for the current zone.
local function Collect()
    dirty = false
    wipe(zoneNodes)
    local S = ns.S
    if not (S and S.minimap) or not zoneID then return end
    for _, cat in ipairs(ns.CATEGORIES) do
        if ns.CategoryShown(cat, "mini") then
            local zone = ns.db.nodes[cat][zoneID]
            if zone then
                for key, name in pairs(zone) do
                    if ns.NodeShown(cat, zoneID, name) then
                        local x, y = ns.Decode(key)
                        zoneNodes[#zoneNodes + 1] = { cat, name, x, y }
                    end
                end
            end
        end
    end
end

local function Update(force)
    local mapID, px, py = ns.PlayerPosition()
    if mapID ~= zoneID then
        zoneID = mapID
        dirty = true
    end
    if dirty then
        Collect()
        force = true
    end
    if not mapID or #zoneNodes == 0 then
        Release()
        return
    end
    local w, h = ns.MapSize(mapID)
    if not w then
        Release()
        return
    end

    local rotate = GetCVar("rotateMinimap") == "1"
    local facing = rotate and GetPlayerFacing() or 0
    if not facing or issecret(facing) then facing = 0 end
    local radius = ViewRadius()
    local mw, mh = Minimap:GetWidth(), Minimap:GetHeight()
    if not force and last.x == px and last.y == py and last.f == facing and last.r == radius and last.w == mw then
        return
    end
    last.x, last.y, last.f, last.r, last.w = px, py, facing, radius, mw

    Release()
    local S = ns.S
    local size = S.miniSize
    local perYard = (mw / 2) / radius
    local square = IsSquare()
    local edge = radius - (size / 2) / perYard -- keep the icon inside the edge
    local cosF, sinF = math.cos(facing), math.sin(facing)
    local level = Minimap:GetFrameLevel() + 5
    for _, n in ipairs(zoneNodes) do
        local east = (n[3] - px) * w
        local south = (n[4] - py) * h
        if rotate then
            east, south = east * cosF - south * sinF, east * sinF + south * cosF
        end
        local inside
        if square then
            inside = math.abs(east) <= edge and math.abs(south) <= edge
        else
            inside = east * east + south * south <= edge * edge
        end
        if inside then
            local pin = table.remove(pool) or ns.CreatePin(Minimap)
            active[#active + 1] = pin
            pin.cat, pin.name, pin.mapID, pin.x, pin.y = n[1], n[2], mapID, n[3], n[4]
            ns.PaintPin(pin, n[1], n[2])
            pin:SetSize(size, size)
            pin:SetAlpha(S.miniAlpha)
            pin:SetFrameLevel(level)
            pin:ClearAllPoints()
            pin:SetPoint("CENTER", Minimap, "CENTER", east * perYard, -south * perYard)
            pin:Show()
        end
    end
end

function ns.MinimapRefresh()
    dirty = true
    if Minimap then Update(true) end
end

function ns.MinimapInit()
    if not Minimap then return end
    local f = CreateFrame("Frame")
    local elapsed = 0
    f:SetScript("OnUpdate", function(_, dt)
        elapsed = elapsed + dt
        if elapsed < UPDATE then return end
        elapsed = 0
        if Minimap:IsVisible() then Update(false) else Release() end
    end)
    f:RegisterEvent("ZONE_CHANGED_NEW_AREA")
    f:RegisterEvent("ZONE_CHANGED")
    f:RegisterEvent("ZONE_CHANGED_INDOORS")
    f:RegisterEvent("MINIMAP_UPDATE_ZOOM")
    f:SetScript("OnEvent", function() ns.MinimapRefresh() end)
end
