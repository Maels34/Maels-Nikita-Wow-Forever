-- The "Ready to turn in" section of DaylightUI's quest tracker, sorted by the
-- XP each quest gives (most first), and each title followed by a white line
-- naming the zone where the quest is handed in.
--
-- DaylightUI's API.md ("Daylight UI's internals") allows hooking its own
-- functions with me.Wrap; nothing of its code is copied or edited. Those
-- functions aren't promised to stay the same, so every reach below checks
-- what it uses first: after a DaylightUI update that changes them, the sort
-- and the zone line quietly stop and the tracker works as before.

local _, ns = ...
local me, Percent = ns.me, ns.Percent
if not (me and me.Wrap and Percent) then return end

local mod = DaylightUI.GetModule and DaylightUI:GetModule("Quests")
local qns = type(mod) == "table" and mod.ns
if type(qns) ~= "table" then return end
local Layout, Data = qns.Layout, qns.Data

local ZONE_COLOR = "|cffffffff"   -- white, easy to read under the colored title

-------------------------------------------------------------------------------
-- Sort: the ready section's list is the one Layout.Sort gets with "ready
-- quests in their own section" on and nothing but ready quests in it (with
-- that option, the zones' lists hold none). In a fight DaylightUI freezes the
-- order (o.frozen) so nothing moves under the mouse: left alone then.
-------------------------------------------------------------------------------
local function AllReady(quests)
    for _, q in ipairs(quests) do
        if q.state ~= "ready" then return false end
    end
    return true
end

if type(Layout) == "table" and type(Layout.Sort) == "function" then
    me.Wrap(Layout, "Sort", function(original, quests, o, ...)
        original(quests, o, ...)
        if type(quests) ~= "table" or #quests < 2 or type(o) ~= "table" then return end
        if not o.readyLast or o.frozen or not AllReady(quests) then return end
        local xp, at = {}, {}
        for i, q in ipairs(quests) do
            xp[q] = Percent(q.id) or -1
            at[q] = i
        end
        table.sort(quests, function(a, b)
            if xp[a] ~= xp[b] then return xp[a] > xp[b] end
            return at[a] < at[b]
        end)
    end)
end

-------------------------------------------------------------------------------
-- Turn-in zone: where the quest's ender stands (QuestieDB through DaylightUI's
-- Spots, when it's installed), else the game's own waypoint for the quest.
-------------------------------------------------------------------------------
local zoneOf = {}

local function TurnInZone(questID)
    local known = zoneOf[questID]
    if known then return known end
    local map
    local Spots = qns.Spots
    if type(Spots) == "table" and type(Spots.TurnIn) == "function" then
        local ok, spots = pcall(Spots.TurnIn, questID)
        local first = ok and type(spots) == "table" and spots[1]
        if type(first) == "table" and type(first.map) == "number" then map = first.map end
    end
    if not map and C_QuestLog.GetNextWaypoint then
        local m = C_QuestLog.GetNextWaypoint(questID)
        if type(m) == "number" then map = m end
    end
    local info = map and C_Map.GetMapInfo(map)
    local name = type(info) == "table" and type(info.name) == "string" and info.name ~= "" and info.name or nil
    zoneOf[questID] = name
    return name
end

-- The tracker builds its quests with timers (a table, maybe empty); the quest
-- journal builds them without, and keeps its titles as they are.
if type(Data) == "table" and type(Data.Quest) == "function" then
    me.Wrap(Data, "Quest", function(original, questID, timers, ...)
        local q = original(questID, timers, ...)
        if type(q) == "table" and type(timers) == "table" and q.state == "ready" and type(q.title) == "string" then
            local zone = TurnInZone(questID)
            if zone then
                -- Capital titles would turn the color code into capitals too.
                local caps = DaylightUI.API.GetSetting("Quests", "capsTitles") == true
                q.title = q.title .. "\n" .. (caps and zone or (ZONE_COLOR .. zone .. "|r"))
            end
        end
        return q
    end)
end
