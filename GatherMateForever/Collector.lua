-- GatherMate Forever: recording nodes as you gather.
--
-- Herbs and ores: casting the gather spell on a node gives its name as the
--   cast's target (UNIT_SPELLCAST_SENT); recorded at once where you stand.
--   A node your skill is too low for ("Requires Herbalism 150") is recorded
--   from the tooltip under the mouse.
-- Fishing pools: a pool the mouse is over when you cast is recorded 15 yards
--   ahead of you and its name learned. Without a name, the loot tells: a
--   catch that comes from a game object other than the bobber came from a
--   pool. Hovering a known pool name records it too (estimated position).
-- Treasure: an opened object whose loot holds no quest item.
--
-- World object tooltips can be secret under the client's restrictions:
-- those are skipped, never compared.
local _, ns = ...
local issecret = ns.issecret

local spellCat = {}     -- gather spell ID or name = category
local skillNames = {}   -- category = localized skill/spell name, for UI errors

local lastObject = { name = nil, time = 0, objectID = nil }
local pending          -- { cat, name, mapID, x, y, time } until the loot opens
local lastHover = {}   -- pool name = time it was last recorded from a hover
local bobberNames = {} -- the bobber's name(s), never a pool

local function ObjectIDFromGUID(guid)
    if type(guid) ~= "string" or issecret(guid) then return end
    local kind, _, _, _, _, id = strsplit("-", guid)
    if kind == "GameObject" then return tonumber(id) end
end

-- The world object under the mouse, if its tooltip is up now.
local function HoveredObject()
    if not lastObject.name or not GameTooltip:IsShown() then return end
    local fs = _G.GameTooltipTextLeft1
    local now = fs and fs:GetText()
    if not now or issecret(now) or now ~= lastObject.name then return end
    return lastObject.name, lastObject.objectID
end

local function LooksLikePool(name)
    for _, pattern in ipairs(ns.FISH_PATTERNS) do
        if name:find(pattern) then return true end
    end
end

local function OnObjectTooltip(tooltip, data)
    if tooltip ~= GameTooltip then return end
    local fs = _G.GameTooltipTextLeft1
    local name = fs and fs:GetText()
    if not name or issecret(name) or name == "" then return end
    lastObject.name = name
    lastObject.time = GetTime()
    lastObject.objectID = data and ObjectIDFromGUID(data.guid) or nil
    if lastObject.objectID == ns.BOBBER_OBJECT then bobberNames[name] = true end
    -- a known pool, hovered: record it where it likely is
    local S = ns.S
    if not (S and S.fishHover and S.types.Fish.collect) then return end
    local id = lastObject.objectID
    if id and ns.db.fishIds[id] then name = ns.db.fishIds[id] end
    if not ns.IsFishName(name) then
        if bobberNames[name] or id == ns.BOBBER_OBJECT or not ns.Skill("Fish") or not LooksLikePool(name) then return end
        ns.LearnFishName(name, id)
    end
    local now = GetTime()
    if lastHover[name] and now - lastHover[name] < 15 then return end
    lastHover[name] = now
    local mapID, x, y = ns.PositionAhead(ns.FISH_CAST_YARDS)
    if mapID then ns.AddNode("Fish", mapID, x, y, name) end
end

local function OnSpellSent(unit, target, castGUID, spellID)
    if unit ~= "player" or issecret(spellID) then return end
    local cat = spellCat[spellID]
    if not cat then
        local name = C_Spell.GetSpellName(spellID)
        cat = name and spellCat[name]
    end
    if not cat then
        pending = nil
        return
    end
    if target and (issecret(target) or target == "") then target = nil end
    if cat == "Herb" or cat == "Mine" then
        target = target or HoveredObject()
        local mapID, x, y = ns.PlayerPosition()
        if mapID and target then ns.AddNode(cat, mapID, x, y, target) end
        pending = nil
    elseif cat == "Fish" then
        local name, objectID = HoveredObject()
        if objectID == ns.BOBBER_OBJECT or (name and bobberNames[name]) then name, objectID = nil, nil end
        local mapID, x, y = ns.PositionAhead(ns.FISH_CAST_YARDS)
        if not mapID then return end
        if objectID and ns.db.fishIds[objectID] then name = ns.db.fishIds[objectID] end
        if name then
            ns.LearnFishName(name, objectID)
            ns.AddNode("Fish", mapID, x, y, name, "cast")
            pending = nil
        else
            pending = { cat = "Fish", mapID = mapID, x = x, y = y, time = GetTime() }
        end
    elseif cat == "Treasure" then
        target = target or HoveredObject()
        local mapID, x, y = ns.PlayerPosition()
        if mapID and target then
            pending = { cat = "Treasure", name = target, mapID = mapID, x = x, y = y, time = GetTime() }
        end
    end
end

local function LootHasQuestItem()
    for i = 1, GetNumLootItems() do
        local isQuestItem = select(7, GetLootSlotInfo(i))
        if isQuestItem then return true end
    end
end

local function OnLootOpened()
    local p = pending
    pending = nil
    if not p or GetTime() - p.time > 40 then return end
    if p.cat == "Treasure" then
        if not LootHasQuestItem() then ns.AddNode("Treasure", p.mapID, p.x, p.y, p.name) end
    elseif p.cat == "Fish" then
        local guid = GetLootSourceInfo and GetLootSourceInfo(1)
        local id = ObjectIDFromGUID(guid)
        if not id or id == ns.BOBBER_OBJECT then return end -- open water (or unknown)
        local name = ns.db.fishIds[id] or ns.L.FISH_POOL
        ns.AddNode("Fish", p.mapID, p.x, p.y, name, "cast")
    end
end

local function OnUIError(_, msg)
    if not msg or issecret(msg) then return end
    local name = HoveredObject()
    if not name then return end
    for _, cat in ipairs({ "Herb", "Mine" }) do
        for _, skill in ipairs(skillNames[cat]) do
            if msg:find(skill, 1, true) then
                local mapID, x, y = ns.PlayerPosition()
                if mapID then ns.AddNode(cat, mapID, x, y, name) end
                return
            end
        end
    end
end

function ns.CollectorInit()
    for cat, ids in pairs(ns.GATHER_SPELLS) do
        for _, id in ipairs(ids) do
            spellCat[id] = cat
            local name = C_Spell.GetSpellName(id)
            if name then spellCat[name] = cat end
        end
    end
    -- "Requires <skill> 150": the skill's name as the spell or the profession
    for cat, spellID in pairs({ Herb = 2366, Mine = 2575 }) do
        skillNames[cat] = { ns.L["SKILL_" .. cat] }
        local spell = C_Spell.GetSpellName(spellID)
        if spell and spell ~= skillNames[cat][1] then table.insert(skillNames[cat], spell) end
    end

    if TooltipDataProcessor and Enum.TooltipDataType and Enum.TooltipDataType.Object then
        TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Object, OnObjectTooltip)
    end

    local f = CreateFrame("Frame")
    f:RegisterUnitEvent("UNIT_SPELLCAST_SENT", "player")
    f:RegisterUnitEvent("UNIT_SPELLCAST_FAILED", "player")
    f:RegisterEvent("LOOT_OPENED")
    f:RegisterEvent("UI_ERROR_MESSAGE")
    f:SetScript("OnEvent", function(_, event, ...)
        if event == "UNIT_SPELLCAST_SENT" then
            OnSpellSent(...)
        elseif event == "LOOT_OPENED" then
            OnLootOpened()
        elseif event == "UI_ERROR_MESSAGE" then
            OnUIError(...)
        elseif event == "UNIT_SPELLCAST_FAILED" then
            if pending and pending.cat == "Treasure" then pending = nil end
        end
    end)
end
