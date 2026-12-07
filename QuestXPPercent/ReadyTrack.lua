-- Tracking buttons in DaylightUI's quest journal (the quest list beside the
-- world map), when DaylightUI is loaded; what they do is in Tracking.lua:
--   * in the search box: "track only quests ready to turn in" and "untrack all";
--   * on each zone header: "track every quest of this zone" and "track only
--     this zone's quests in progress" (not the ready ones).
--
-- The buttons are our own frames. The search-box ones sit inside the box's
-- right end, in the room it keeps free for its clear button, and step aside
-- while there's text (the clear button then takes that spot). The zone ones
-- go on the headers after each fill of the list, through me.Hook on the
-- journal's FillList (DaylightUI's API.md, "Daylight UI's internals"). Nothing
-- of DaylightUI is copied or changed, and every reach checks what it uses.

local _, ns = ...
local API = DaylightUI and DaylightUI.API
if not API or API.major ~= 1 or not API.IconButton then return end

local Track = ns.Track
local T = Track.T

local function Button(parent, icon, key, tip, desc, onClick)
    local b = API.IconButton(parent, icon,
        function() return Track.IsActive(key) and T.back or tip end,
        onClick, 16,
        function() return Track.IsActive(key) and T.backD or desc end)
    b.key = key
    b.dot = Track.Dot(b)
    return b
end

-------------------------------------------------------------------------------
-- Search box buttons
-------------------------------------------------------------------------------
local searchButtons = {}

local function MakeSearchButtons(journal)
    local search = journal.list and journal.list.search
    if not search then return false end
    local ready = Button(journal.list, "quest-ready.png", "ready", T.ready, T.readyD, Track.ClickReady)
    ready:SetPoint("RIGHT", search, "RIGHT", -4, 0)
    local none = Button(journal.list, "ui-stop.png", "none", T.none, T.noneD, Track.ClickNone)
    none:SetPoint("RIGHT", ready, "LEFT", -4, 0)
    searchButtons = { ready, none }
    local level = search:GetFrameLevel() + 5
    for _, b in ipairs(searchButtons) do b:SetFrameLevel(level) end
    -- Step aside for the clear button while there's text; keep the dots current.
    ready.since = 0
    ready:SetScript("OnUpdate", function(self, dt)
        self.since = self.since + dt
        if self.since < 0.1 then return end
        self.since = 0
        local empty = (search:GetText() or "") == ""
        for _, b in ipairs(searchButtons) do
            b:SetAlpha(empty and 1 or 0)
            b:EnableMouse(empty)
            b.dot:SetShown(Track.IsActive(b.key))
        end
    end)
    return true
end

-------------------------------------------------------------------------------
-- Zone header buttons
-------------------------------------------------------------------------------
local zoneButtons = {}   -- header frame -> { all = button, active = button }

local function ZoneButton(z, icon, activeOnly, tipOn, descOn)
    local function on() return Track.AllTracked(Track.ZoneSet(z.zone, activeOnly)) end
    local b = API.IconButton(z, icon,
        function() return on() and T.stop or tipOn end,
        function() Track.ToggleSet(Track.ZoneSet(z.zone, activeOnly)) end, 16,
        function() return on() and T.stopD or descOn end)
    b.dot = Track.Dot(b)
    b.activeOnly = activeOnly
    return b
end

local function DressZone(z)
    local pair = zoneButtons[z]
    if not pair then
        pair = {}
        pair.all = ZoneButton(z, "ui-check.png", false, T.all, T.allD)
        pair.all:SetPoint("RIGHT", z, "RIGHT", -20, -1)
        pair.active = ZoneButton(z, "quest-progress.png", true, T.active, T.activeD)
        pair.active:SetPoint("RIGHT", pair.all, "LEFT", -4, 0)
        zoneButtons[z] = pair
    end
    for _, b in pairs(pair) do b.dot:SetShown(Track.AllTracked(Track.ZoneSet(z.zone, b.activeOnly))) end
end

local function DressZones()
    local journal = _G.DaylightUIQuestJournal
    local stack = journal and journal.list and journal.list.stack
    if type(stack) ~= "table" or type(stack.pieces) ~= "table" then return end
    for _, piece in ipairs(stack.pieces) do
        if type(piece) == "table" and piece.chevron and type(piece.zone) == "string" then
            DressZone(piece)
        end
    end
end
Track.OnChange(DressZones)

-------------------------------------------------------------------------------
-- Setup: the journal is built the first time the map opens.
-------------------------------------------------------------------------------
local me = ns.me
local mod = DaylightUI.GetModule and DaylightUI:GetModule("Quests")
local Journal = type(mod) == "table" and type(mod.ns) == "table" and mod.ns.Journal
if me and me.Hook and type(Journal) == "table" and type(Journal.FillList) == "function" then
    me.Hook(Journal, "FillList", DressZones)
end

local ticker
ticker = C_Timer.NewTicker(1, function()
    local journal = _G.DaylightUIQuestJournal
    if journal and MakeSearchButtons(journal) then
        ticker:Cancel()
        DressZones()
    end
end)
