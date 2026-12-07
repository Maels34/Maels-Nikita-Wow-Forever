-- What the quest journal buttons do, shared by the DaylightUI journal
-- (ReadyTrack.lua) and Blizzard's quest log (BlizzardJournal.lua):
--   * "track only quests ready to turn in" replaces the tracked list, most XP
--     first; clicking it again while active puts back the tracking from
--     before;
--   * "untrack all" clears everything;
--   * per zone, "track every quest" and "track the quests in progress" add to
--     what's tracked (several zones at once), and take their quests off again
--     when all are tracked.

local _, ns = ...
local Percent, IsReady = ns.Percent, ns.IsReady
local QL = C_QuestLog

local FR = GetLocale() == "frFR"
local T = FR and {
    ready   = "Suivre seulement les quêtes à rendre",
    readyD  = "Suit toutes les quêtes prêtes à être rendues, celles qui rapportent le plus d'XP en premier, et retire les autres du suivi.",
    none    = "Ne plus suivre aucune quête",
    noneD   = "Retire toutes les quêtes du suivi.",
    all     = "Suivre toute la zone",
    allD    = "Ajoute au suivi toutes les quêtes de cette zone. Les autres quêtes suivies restent.",
    active  = "Suivre les quêtes en cours de la zone",
    activeD = "Ajoute au suivi les quêtes de cette zone pas encore prêtes à être rendues. Les autres quêtes suivies restent.",
    stop    = "Ne plus suivre ces quêtes",
    stopD   = "Retire du suivi ces quêtes de la zone. Les autres restent suivies.",
    back    = "Remettre le suivi d'avant",
    backD   = "Suit de nouveau les quêtes suivies avant le premier clic.",
} or {
    ready   = "Track only quests ready to turn in",
    readyD  = "Tracks every quest ready to turn in, most XP first, and untracks the others.",
    none    = "Untrack every quest",
    noneD   = "Removes every quest from tracking.",
    all     = "Track the whole zone",
    allD    = "Adds every quest of this zone to tracking. Other tracked quests stay.",
    active  = "Track this zone's quests in progress",
    activeD = "Adds this zone's quests not ready to turn in yet to tracking. Other tracked quests stay.",
    stop    = "Untrack these quests",
    stopD   = "Removes these quests of the zone from tracking. The others stay tracked.",
    back    = "Restore previous tracking",
    backD   = "Tracks again the quests tracked before the first click.",
}

local Track = { T = T }
ns.Track = Track

local saved   -- questIDs tracked before the first click; nil = nothing to go back to
local mode    -- key of the button whose list is tracked now
local listeners = {}   -- functions run after every change (re-dot the buttons)

function Track.OnChange(fn) listeners[#listeners + 1] = fn end

local function Changed()
    for _, fn in ipairs(listeners) do fn() end
end

-- True while `key`'s list is tracked and a click would put back the old one.
function Track.IsActive(key) return saved ~= nil and mode == key end

local function MaxWatches()
    return type(MAX_QUEST_WATCHES) == "number" and MAX_QUEST_WATCHES or 25
end

function Track.Watched()
    local list = {}
    for i = 1, QL.GetNumQuestWatches() or 0 do
        local id = QL.GetQuestIDForQuestWatchIndex(i)
        if id then list[#list + 1] = id end
    end
    return list
end

-- Tracks exactly the questIDs of `list`, in that order, up to the game's
-- limit. Everything is taken off first so the order is the list's (the
-- tracker shows quests in the order they were added).
local function TrackList(list)
    for _, id in ipairs(Track.Watched()) do QL.RemoveQuestWatch(id) end
    for _, id in ipairs(list) do
        if (QL.GetNumQuestWatches() or 0) >= MaxWatches() then break end
        if QL.GetLogIndexForQuestID(id) then QL.AddQuestWatch(id) end   -- still in the log
    end
end

-- Quests of the log the journal lists: no headers, tasks or hidden ones,
-- bounties only when ready. zone = the header they sit under (nil before any).
local function EachQuest(fn)
    local zone
    for i = 1, QL.GetNumQuestLogEntries() or 0 do
        local info = QL.GetInfo(i)
        if type(info) == "table" then
            if info.isHeader then
                zone = info.title
            elseif info.questID and not info.isTask and not info.isHidden then
                local ready = IsReady(info.questID)
                if not info.isBounty or ready then fn(info.questID, zone, ready) end
            end
        end
    end
end

-- Ready quests, most XP first (log order between equals).
local function ReadyList()
    local list, xp, at = {}, {}, {}
    EachQuest(function(id, _, ready)
        if ready then
            list[#list + 1] = id
            xp[id], at[id] = Percent(id) or -1, #list
        end
    end)
    table.sort(list, function(a, b)
        if xp[a] ~= xp[b] then return xp[a] > xp[b] end
        return at[a] < at[b]
    end)
    return list
end

function Track.ZoneSet(zone, activeOnly)
    local set = {}
    EachQuest(function(id, z, ready)
        if z == zone and not (activeOnly and (ready or QL.IsFailed(id))) then set[id] = true end
    end)
    return set
end

-- "Track only ready quests": a second click while active puts back the old list.
function Track.ClickReady()
    if mode == "ready" and saved then
        local back = saved
        saved, mode = nil, nil
        TrackList(back)
    else
        if not saved then saved = Track.Watched() end
        mode = "ready"
        TrackList(ReadyList())
    end
    Changed()
end

-- "Untrack all": a clean start, nothing tracked and nothing to go back to.
function Track.ClickNone()
    saved, mode = nil, nil
    TrackList({})
    Changed()
end

function Track.AllTracked(set)
    if next(set) == nil then return false end
    local watched = {}
    for _, id in ipairs(Track.Watched()) do watched[id] = true end
    for id in pairs(set) do
        if not watched[id] then return false end
    end
    return true
end

-- Zone buttons: add the set to what's tracked, or take it off when all of it is.
function Track.ToggleSet(set)
    if Track.AllTracked(set) then
        for id in pairs(set) do QL.RemoveQuestWatch(id) end
    else
        for id in pairs(set) do
            if (QL.GetNumQuestWatches() or 0) >= MaxWatches() then break end
            QL.AddQuestWatch(id)
        end
    end
    Changed()
end

-- A gold dot under a button whose list is tracked.
function Track.Dot(button)
    local dot = button:CreateTexture(nil, "OVERLAY")
    dot:SetColorTexture(1, 0.82, 0.2, 1)
    dot:SetSize(4, 4)
    dot:SetPoint("TOP", button, "BOTTOM", 0, 1)
    dot:Hide()
    return dot
end
