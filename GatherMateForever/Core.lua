-- GatherMate Forever: saved data, settings, map math, skills and visibility.
--
-- Nodes are kept per category and per zone map, in that map's 0..1
-- coordinates (the same space as the game's map APIs):
--   GatherMateForeverDB.nodes[category][uiMapID][coordKey] = node name
-- coordKey packs x and y at 1/10000 precision: X * 100000 + Y.
-- Names are the game's own (cast target, item name), in the client's language.
local ADDON, ns = ...
local L = ns.L

GatherMateForever = ns -- for /dump and other addons

local issecret = issecretvalue or function() return false end
ns.issecret = issecret

local DEFAULTS = {
    worldmap = true,
    minimap = true,
    continent = true,
    skillColor = true,
    pinTooltip = true,
    announce = false,
    style = "icon",
    worldSize = 16,
    miniSize = 12,
    worldAlpha = 1,
    miniAlpha = 1,
    fishHover = true,
    showButton = true,
    worldButton = true,
    buttonAngle = 200,
    types = {
        Herb = { collect = true, show = "profession", world = true, mini = true },
        Mine = { collect = true, show = "profession", world = true, mini = true },
        Fish = { collect = true, show = "profession", world = true, mini = true },
        Treasure = { collect = true, show = "always", world = true, mini = true },
    },
}

local function Fill(dst, src)
    for k, v in pairs(src) do
        if type(v) == "table" then
            if type(dst[k]) ~= "table" then dst[k] = {} end
            Fill(dst[k], v)
        elseif dst[k] == nil then
            dst[k] = v
        end
    end
end

local function InitDB()
    GatherMateForeverDB = GatherMateForeverDB or {}
    local db = GatherMateForeverDB
    db.version = 1
    db.settings = db.settings or {}
    Fill(db.settings, DEFAULTS)
    db.nodes = db.nodes or {}
    db.hidden = db.hidden or {}         -- [cat][name] = true: hidden everywhere
    db.hiddenZone = db.hiddenZone or {} -- [cat][mapID][name] = true: hidden in that zone
    for _, cat in ipairs(ns.CATEGORIES) do
        db.nodes[cat] = db.nodes[cat] or {}
        db.hidden[cat] = db.hidden[cat] or {}
        db.hiddenZone[cat] = db.hiddenZone[cat] or {}
    end
    db.fishNames = db.fishNames or {}   -- learned pool name = true
    db.fishIds = db.fishIds or {}       -- pool object ID = learned name
    -- [cat][mapID][key] = weight of a node's position: hover sightings add 1,
    -- a fished pool adds CAST_WEIGHT and marks it confirmed (weight >= CAST_WEIGHT).
    db.weights = db.weights or {}
    for _, cat in ipairs(ns.CATEGORIES) do db.weights[cat] = db.weights[cat] or {} end
    ns.db = db
    ns.S = db.settings
end

--------------------------------------------------------------------------------
-- Coordinates
--------------------------------------------------------------------------------

local floor = math.floor

function ns.Encode(x, y)
    return floor(x * 10000 + 0.5) * 100000 + floor(y * 10000 + 0.5)
end

function ns.Decode(key)
    local X = floor(key / 100000)
    return X / 10000, (key - X * 100000) / 10000
end

-- The map a node is stored on: a cave or building map is folded into its
-- zone, so the zone's world map and minimap show it; dungeons keep their own.
local storeCache = {}
function ns.StoreMap(mapID)
    if not mapID then return end
    local cached = storeCache[mapID]
    if cached ~= nil then return cached or nil end
    local id, info = mapID, C_Map.GetMapInfo(mapID)
    while info and info.mapType == Enum.UIMapType.Micro and info.parentMapID and info.parentMapID ~= 0 do
        id = info.parentMapID
        info = C_Map.GetMapInfo(id)
    end
    storeCache[mapID] = id or false
    return id
end

-- A map's size in yards (width, height), from the world position of three
-- corners; nil when the map has no world position.
local sizeCache = {}
function ns.MapSize(mapID)
    local s = sizeCache[mapID]
    if s ~= nil then
        if s then return s[1], s[2] end
        return
    end
    -- (GetWorldPosFromMapPos returns continentID, position)
    local ok1, _, a = pcall(C_Map.GetWorldPosFromMapPos, mapID, CreateVector2D(0, 0))
    local ok2, _, b = pcall(C_Map.GetWorldPosFromMapPos, mapID, CreateVector2D(1, 0))
    local ok3, _, c = pcall(C_Map.GetWorldPosFromMapPos, mapID, CreateVector2D(0, 1))
    if not (ok1 and ok2 and ok3) or type(a) ~= "table" or type(b) ~= "table" or type(c) ~= "table" then
        sizeCache[mapID] = false
        return
    end
    local ax, ay = a:GetXY()
    local bx, by = b:GetXY()
    local cx, cy = c:GetXY()
    local w = math.sqrt((bx - ax) ^ 2 + (by - ay) ^ 2)
    local h = math.sqrt((cx - ax) ^ 2 + (cy - ay) ^ 2)
    if w == 0 or h == 0 then
        sizeCache[mapID] = false
        return
    end
    sizeCache[mapID] = { w, h }
    return w, h
end

-- The player's store map and position on it; nil when unknown or secret.
function ns.PlayerPosition()
    local best = C_Map.GetBestMapForUnit("player")
    if not best or issecret(best) then return end
    local mapID = ns.StoreMap(best)
    if not mapID then return end
    local pos = C_Map.GetPlayerMapPosition(mapID, "player")
    if not pos then return end
    local x, y = pos:GetXY()
    if not x or issecret(x) or issecret(y) or (x == 0 and y == 0) then return end
    return mapID, x, y
end

-- A point `yards` ahead of the player (where they face), on their map.
function ns.PositionAhead(yards)
    local mapID, x, y = ns.PlayerPosition()
    if not mapID then return end
    local facing = GetPlayerFacing()
    local w, h = ns.MapSize(mapID)
    if facing and not issecret(facing) and w then
        -- facing: 0 = north, counter-clockwise; map x grows east, y grows south
        x = x - math.sin(facing) * yards / w
        y = y - math.cos(facing) * yards / h
    end
    if x < 0 or x > 1 or y < 0 or y > 1 then return end
    return mapID, x, y
end

--------------------------------------------------------------------------------
-- Node catalog: known names, the skill they need and their icon
--------------------------------------------------------------------------------

local catalog = { Herb = {}, Mine = {}, Fish = {}, Treasure = {} }
ns.catalog = catalog
local pendingItems = {}

local function AddHerbItem(itemID)
    local name = C_Item.GetItemNameByID(itemID)
    if not name then
        pendingItems[itemID] = true
        if C_Item.RequestLoadItemDataByID then C_Item.RequestLoadItemDataByID(itemID) end
        return
    end
    pendingItems[itemID] = nil
    catalog.Herb[name] = { skill = ns.HERB_ITEMS[itemID], icon = C_Item.GetItemIconByID(itemID) }
end

local function BuildCatalog()
    for itemID in pairs(ns.HERB_ITEMS) do AddHerbItem(itemID) end
    local fr = GetLocale() == "frFR"
    for _, ore in ipairs(ns.ORES) do
        local name = fr and ore[2] or ore[1]
        catalog.Mine[name] = { skill = ore[3], icon = C_Item.GetItemIconByID(ore[4]) }
    end
    for _, name in ipairs(ns.FISH_SEEDS) do
        catalog.Fish[name] = catalog.Fish[name] or {}
    end
    for name in pairs(ns.db.fishNames) do
        catalog.Fish[name] = catalog.Fish[name] or {}
    end
end

local iconCache = {}
function ns.CategoryIcon(cat)
    local icon = iconCache[cat]
    if icon then return icon end
    icon = ns.CATEGORY_ICON[cat]
    if type(icon) == "number" then icon = C_Item.GetItemIconByID(icon) or "Interface\\Icons\\INV_Misc_QuestionMark" end
    iconCache[cat] = icon
    return icon
end

function ns.NodeIcon(cat, name)
    local entry = catalog[cat][name]
    return entry and entry.icon or ns.CategoryIcon(cat)
end

function ns.NodeSkill(cat, name)
    local entry = catalog[cat][name]
    return entry and entry.skill
end

function ns.IsFishName(name)
    return name and catalog.Fish[name] ~= nil
end

function ns.LearnFishName(name, objectID)
    if not name or name == "" then return end
    if not catalog.Fish[name] then catalog.Fish[name] = {} end
    ns.db.fishNames[name] = true
    if objectID then ns.db.fishIds[objectID] = name end
end

--------------------------------------------------------------------------------
-- Skills and tracking
--------------------------------------------------------------------------------

local skills = {}       -- category = rank, only when the player has it
local tracking = {}     -- category = true while its tracking is on

function ns.UpdateSkills()
    wipe(skills)
    local lineToCat = {}
    for cat, line in pairs(ns.SKILL_LINE) do lineToCat[line] = cat end
    for _, index in pairs({ GetProfessions() }) do
        local _, _, rank, _, _, _, line = GetProfessionInfo(index)
        local cat = line and lineToCat[line]
        if cat then skills[cat] = rank or 0 end
    end
end

function ns.Skill(cat) return skills[cat] end

local trackingSpellCat
function ns.UpdateTracking()
    wipe(tracking)
    if not (C_Minimap and C_Minimap.GetNumTrackingTypes) then return end
    if not trackingSpellCat then
        trackingSpellCat = {}
        for cat, ids in pairs(ns.TRACKING_SPELLS) do
            for _, id in ipairs(ids) do
                trackingSpellCat[id] = cat
                local name = C_Spell.GetSpellName(id)
                if name then trackingSpellCat[name] = cat end
            end
        end
    end
    for i = 1, C_Minimap.GetNumTrackingTypes() do
        local info = C_Minimap.GetTrackingInfo(i)
        if info and info.active then
            local cat = (info.spellID and trackingSpellCat[info.spellID]) or (info.name and trackingSpellCat[info.name])
            if cat then tracking[cat] = true end
        end
    end
end

-- Recipe-like colors for a node: orange until 25 over the need, yellow until
-- 50, green until 100, then grey; red when the skill is too low or missing.
function ns.SkillColor(cat, name)
    local need = ns.NodeSkill(cat, name)
    if not need then return end
    local rank = skills[cat]
    if not rank or rank < need then return 1, 0.13, 0.13, true end
    local over = rank - need
    if over < 25 then return 1, 0.5, 0.25 end
    if over < 50 then return 1, 1, 0 end
    if over < 100 then return 0.25, 0.75, 0.25 end
    return 0.55, 0.55, 0.55
end

-- Whether a category shows at all right now, on "world" or "mini".
function ns.CategoryShown(cat, where)
    local t = ns.S.types[cat]
    if where == "world" and not t.world then return false end
    if where == "mini" and not t.mini then return false end
    local mode = t.show
    if mode == "never" then return false end
    if mode == "always" then return true end
    if mode == "profession" then
        if cat == "Treasure" then return true end
        return skills[cat] ~= nil
    end
    if mode == "tracking" then return tracking[cat] == true end
    return true
end

-- A node name shows unless hidden everywhere or in its zone.
function ns.NodeShown(cat, mapID, name)
    if ns.db.hidden[cat][name] then return false end
    local zone = mapID and ns.db.hiddenZone[cat][mapID]
    return not (zone and zone[name])
end

function ns.ZoneName(mapID)
    local info = C_Map.GetMapInfo(mapID)
    return info and info.name or ("#" .. mapID)
end

-- Zones holding nodes of a category: { { id, name, count }, ... } by name.
function ns.Zones(cat)
    local list = {}
    for mapID, zone in pairs(ns.db.nodes[cat]) do
        local n = 0
        for _ in pairs(zone) do n = n + 1 end
        if n > 0 then list[#list + 1] = { mapID, ns.ZoneName(mapID), n } end
    end
    table.sort(list, function(a, b) return a[2] < b[2] end)
    return list
end

-- Node names in one zone with how many of each: { { name, count }, ... }.
function ns.ZoneNames(cat, mapID)
    local counts, list = {}, {}
    for _, name in pairs(ns.db.nodes[cat][mapID] or {}) do
        if not counts[name] then list[#list + 1] = name end
        counts[name] = (counts[name] or 0) + 1
    end
    table.sort(list, function(a, b)
        local sa, sb = ns.NodeSkill(cat, a) or 999, ns.NodeSkill(cat, b) or 999
        if sa ~= sb then return sa < sb end
        return a < b
    end)
    return list, counts
end

-- Lowercase without accents, for searching ("Région" finds "region").
local ACCENTS = {
    ["à"] = "a", ["â"] = "a", ["ä"] = "a", ["á"] = "a", ["é"] = "e", ["è"] = "e", ["ê"] = "e",
    ["ë"] = "e", ["î"] = "i", ["ï"] = "i", ["í"] = "i", ["ô"] = "o", ["ö"] = "o", ["ó"] = "o",
    ["ù"] = "u", ["û"] = "u", ["ü"] = "u", ["ú"] = "u", ["ç"] = "c", ["œ"] = "oe", ["ñ"] = "n",
    ["À"] = "a", ["Â"] = "a", ["É"] = "e", ["È"] = "e", ["Ê"] = "e", ["Î"] = "i", ["Ô"] = "o",
    ["Ù"] = "u", ["Û"] = "u", ["Ç"] = "c", ["Œ"] = "oe",
}
function ns.Fold(text)
    text = (text or ""):gsub("[\195\197][\128-\191]", ACCENTS)
    return text:lower()
end

--------------------------------------------------------------------------------
-- Adding and removing nodes
--------------------------------------------------------------------------------

-- precision: nil/"hover" = a guess (hovered pool, placed ahead of you);
-- "cast" = where you actually fished. A cast replaces a guess outright; guesses
-- and casts of the same spot are averaged, weighted, so a spot seen many times
-- settles where it really is; a guess never moves a confirmed spot.
local CAST_WEIGHT = 4

function ns.AddNode(cat, mapID, x, y, name, precision)
    if not (cat and mapID and x and y and name) or name == "" then return end
    if issecret(name) then return end
    if not ns.S.types[cat].collect then return end
    local zones = ns.db.nodes[cat]
    local zone = zones[mapID]
    if not zone then
        zone = {}
        zones[mapID] = zone
    end
    local wzones = ns.db.weights[cat]
    local wzone = wzones[mapID]
    if not wzone then
        wzone = {}
        wzones[mapID] = wzone
    end
    local isCast = precision == "cast"
    local weight = isCast and CAST_WEIGHT or 1
    local sumX, sumY, sumW = x * weight, y * weight, weight
    local confirmed = isCast
    -- one node per spot: fold those of the same kind within the merge radius
    local w, h = ns.MapSize(mapID)
    local r = ns.MERGE_YARDS[cat] or 15
    local isNew = true
    for key, old in pairs(zone) do
        local nx, ny = ns.Decode(key)
        local dx, dy
        if w then
            dx, dy = (nx - x) * w, (ny - y) * h
        else
            dx, dy = (nx - x) * 1000, (ny - y) * 1000 -- unknown size: ~a 1000 yard map
        end
        if dx * dx + dy * dy <= r * r then
            if old == name then
                isNew = false
                local ow = wzone[key] or 1
                local oldConfirmed = ow >= CAST_WEIGHT
                if oldConfirmed and not isCast then
                    return true -- a guess never moves a confirmed spot
                end
                if isCast and not oldConfirmed then
                    ow = 0 -- the cast replaces earlier guesses
                end
                sumX, sumY, sumW = sumX + nx * ow, sumY + ny * ow, sumW + ow
                confirmed = confirmed or oldConfirmed
            end
            zone[key] = nil
            wzone[key] = nil
        end
    end
    local key = ns.Encode(sumX / sumW, sumY / sumW)
    zone[key] = name
    -- capped so a confirmed spot can still drift if the first cast was off
    wzone[key] = math.min(sumW, 50)
    if confirmed and wzone[key] < CAST_WEIGHT then wzone[key] = CAST_WEIGHT end
    if cat == "Fish" then ns.LearnFishName(name) end
    if isNew and ns.S.announce then
        print(("|cff33ff99%s|r: " .. L.ADDED):format(L.TITLE, L[cat], name))
    end
    ns.Refresh()
    return true
end

function ns.RemoveNode(cat, mapID, key)
    local zone = ns.db.nodes[cat][mapID]
    if zone then
        zone[key] = nil
        local wzone = ns.db.weights[cat][mapID]
        if wzone then wzone[key] = nil end
        ns.Refresh()
    end
end

function ns.ClearZone(cat, mapID)
    ns.db.nodes[cat][mapID] = nil
    ns.db.weights[cat][mapID] = nil
    ns.Refresh()
end

function ns.ClearAll(cat)
    wipe(ns.db.nodes[cat])
    wipe(ns.db.weights[cat])
    ns.Refresh()
end

-- Every name recorded or known in a category, for the settings lists.
function ns.AllNames(cat)
    local seen, list = {}, {}
    for _, zone in pairs(ns.db.nodes[cat]) do
        for _, name in pairs(zone) do
            if not seen[name] then
                seen[name] = true
                list[#list + 1] = name
            end
        end
    end
    if cat ~= "Fish" then -- pools: only those met, the seeds are English only
        for name in pairs(catalog[cat]) do
            if not seen[name] then
                seen[name] = true
                list[#list + 1] = name
            end
        end
    end
    table.sort(list, function(a, b)
        local sa, sb = ns.NodeSkill(cat, a) or 999, ns.NodeSkill(cat, b) or 999
        if sa ~= sb then return sa < sb end
        return a < b
    end)
    return list
end

function ns.Count(cat, mapID)
    local n = 0
    if mapID then
        for _ in pairs(ns.db.nodes[cat][mapID] or {}) do n = n + 1 end
    else
        for _, zone in pairs(ns.db.nodes[cat]) do
            for _ in pairs(zone) do n = n + 1 end
        end
    end
    return n
end

--------------------------------------------------------------------------------
-- Pin tooltip (world map and minimap)
--------------------------------------------------------------------------------

function ns.ShowPinTooltip(owner, cat, name, mapID, x, y)
    if not ns.S.pinTooltip then return end
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    GameTooltip:AddLine(name, 1, 1, 1)
    GameTooltip:AddLine(L[cat], 0.7, 0.7, 0.7)
    local need = ns.NodeSkill(cat, name)
    if need and L["SKILL_" .. cat] then
        local r, g, b = ns.SkillColor(cat, name)
        GameTooltip:AddLine(L.REQUIRES:format(L["SKILL_" .. cat], need), r or 1, g or 1, b or 1)
    end
    local info = mapID and C_Map.GetMapInfo(mapID)
    if info and x then
        GameTooltip:AddLine(("%s  %.1f, %.1f"):format(info.name or "", x * 100, y * 100), 0.6, 0.6, 0.6)
    end
    GameTooltip:Show()
end

-- Paint a pin's texture: icon or colored dot, by the settings.
function ns.PaintPin(pin, cat, name)
    local S = ns.S
    local r, g, b, tooLow
    if S.skillColor then r, g, b, tooLow = ns.SkillColor(cat, name) end
    if S.style == "dot" then
        if not r then r, g, b = unpack(ns.CATEGORY_COLOR[cat]) end
        pin.tex:SetColorTexture(r, g, b, 1)
        pin.tex:SetDesaturated(false)
        pin.tex:SetTexCoord(0, 1, 0, 1)
        pin.border:Show()
    else
        pin.tex:SetTexture(ns.NodeIcon(cat, name))
        pin.tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        pin.tex:SetVertexColor(1, 1, 1)
        pin.tex:SetDesaturated(tooLow == true)
        pin.border:Show()
    end
    if r and S.style ~= "dot" then
        pin.border:SetVertexColor(r, g, b, 1)
    else
        pin.border:SetVertexColor(0, 0, 0, 1)
    end
end

-- A round pin: a colored ring (border) under a round texture.
function ns.CreatePin(parent)
    local pin = CreateFrame("Frame", nil, parent)
    pin:SetSize(16, 16)
    local border = pin:CreateTexture(nil, "BACKGROUND")
    border:SetPoint("TOPLEFT", -1.5, 1.5)
    border:SetPoint("BOTTOMRIGHT", 1.5, -1.5)
    border:SetTexture("Interface\\Buttons\\WHITE8X8")
    local bmask = pin:CreateMaskTexture()
    bmask:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
    bmask:SetAllPoints(border)
    border:AddMaskTexture(bmask)
    local tex = pin:CreateTexture(nil, "ARTWORK")
    tex:SetAllPoints()
    local mask = pin:CreateMaskTexture()
    mask:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
    mask:SetAllPoints(tex)
    tex:AddMaskTexture(mask)
    pin.tex, pin.border = tex, border
    pin:EnableMouse(true)
    if pin.SetMouseClickEnabled then pin:SetMouseClickEnabled(false) end
    pin:SetScript("OnEnter", function(self)
        ns.ShowPinTooltip(self, self.cat, self.name, self.mapID, self.x, self.y)
    end)
    pin:SetScript("OnLeave", function() GameTooltip:Hide() end)
    return pin
end

--------------------------------------------------------------------------------
-- Refresh: the map and minimap redraw on the next frame (many changes in one
-- frame draw once)
--------------------------------------------------------------------------------

local refreshQueued
function ns.Refresh()
    if refreshQueued then return end
    refreshQueued = true
    C_Timer.After(0, function()
        refreshQueued = false
        if ns.WorldMapRefresh then ns.WorldMapRefresh() end
        if ns.MinimapRefresh then ns.MinimapRefresh() end
        if ns.OptionsRefresh then ns.OptionsRefresh() end
        if ns.MinimapButtonUpdate then ns.MinimapButtonUpdate() end
        if ns.WorldMapButtonUpdate then ns.WorldMapButtonUpdate() end
    end)
end

--------------------------------------------------------------------------------
-- Startup and events
--------------------------------------------------------------------------------

local events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:SetScript("OnEvent", function(self, event, arg1, arg2)
    if event == "ADDON_LOADED" then
        if arg1 ~= ADDON then return end
        self:UnregisterEvent("ADDON_LOADED")
        InitDB()
        BuildCatalog()
        self:RegisterEvent("PLAYER_LOGIN")
        self:RegisterEvent("SKILL_LINES_CHANGED")
        self:RegisterEvent("MINIMAP_UPDATE_TRACKING")
        self:RegisterEvent("ITEM_DATA_LOAD_RESULT")
        if ns.CollectorInit then ns.CollectorInit() end
    elseif event == "PLAYER_LOGIN" then
        ns.UpdateSkills()
        ns.UpdateTracking()
        if ns.WorldMapInit then ns.WorldMapInit() end
        if ns.MinimapInit then ns.MinimapInit() end
        if ns.MinimapButtonInit then ns.MinimapButtonInit() end
        if ns.OptionsInit then ns.OptionsInit() end
        ns.Refresh()
    elseif event == "SKILL_LINES_CHANGED" then
        ns.UpdateSkills()
        ns.Refresh()
    elseif event == "MINIMAP_UPDATE_TRACKING" then
        ns.UpdateTracking()
        ns.Refresh()
    elseif event == "ITEM_DATA_LOAD_RESULT" then
        if arg1 and pendingItems[arg1] then
            if arg2 then AddHerbItem(arg1) else pendingItems[arg1] = nil end
            if not next(pendingItems) then self:UnregisterEvent("ITEM_DATA_LOAD_RESULT") end
            ns.Refresh()
        end
    end
end)

SLASH_GATHERMATEFOREVER1 = "/gmf"
SLASH_GATHERMATEFOREVER2 = "/gatherforever"
SlashCmdList.GATHERMATEFOREVER = function()
    if ns.ToggleOptions then ns.ToggleOptions() end
end

function GatherMateForever_Open()
    if ns.ToggleOptions then ns.ToggleOptions() end
end
