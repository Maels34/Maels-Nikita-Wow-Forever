-- Tracking buttons in Blizzard's quest log (the quest list beside the world
-- map), so they work without DaylightUI; what they do is in Tracking.lua:
--   * inside the search box's right end: "track only quests ready to turn
--     in" and "untrack all" (they step aside while there's text, for the
--     box's clear button);
--   * on each zone header: "track every quest of this zone" and "track only
--     this zone's quests in progress".
--
-- Taint rules (WoW 12.x): our buttons are our own frames, parented to
-- Blizzard's; no Lua field is written on Blizzard's frames (our state lives in
-- weak tables here), and the list is re-dressed from a hooksecurefunc on
-- QuestLogQuests_Update, Blizzard's own rebuild of the list.

local _, ns = ...
local Track = ns.Track
local T = Track.T

local ICONS = {
    ready  = { atlas = "QuestTurnin",           file = "Interface\\GossipFrame\\ActiveQuestIcon" },
    none   = { atlas = "common-icon-redx",      file = "Interface\\Buttons\\UI-GroupLoot-Pass-Up" },
    all    = { atlas = "common-icon-checkmark", file = "Interface\\Buttons\\UI-CheckBox-Check" },
    active = { atlas = "QuestNormal",           file = "Interface\\GossipFrame\\AvailableQuestIcon" },
}

local function ShowTip(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText(self.tip(), 1, 0.82, 0)
    GameTooltip:AddLine(self.desc(), 1, 1, 1, true)
    GameTooltip:Show()
end

-- A 16px icon button; tip() and desc() give the tooltip at hover time.
local function IconButton(parent, icon, tip, desc, onClick)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(16, 16)
    local tex = b:CreateTexture(nil, "ARTWORK")
    tex:SetAllPoints()
    if not (C_Texture.GetAtlasInfo(icon.atlas) and tex:SetAtlas(icon.atlas)) then
        tex:SetTexture(icon.file)
    end
    local hl = b:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints()
    hl:SetTexture("Interface\\Buttons\\ButtonHilight-Square")
    hl:SetBlendMode("ADD")
    b.tip, b.desc = tip, desc
    b:SetScript("OnClick", function(self)
        PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON)
        onClick()
        if GameTooltip:IsOwned(self) then ShowTip(self) end
    end)
    b:SetScript("OnEnter", ShowTip)
    b:SetScript("OnLeave", GameTooltip_Hide)
    b.dot = Track.Dot(b)
    return b
end

-------------------------------------------------------------------------------
-- Search box buttons
-------------------------------------------------------------------------------
local searchButtons

local function MakeSearchButtons()
    local search = QuestScrollFrame and QuestScrollFrame.SearchBox
    if not search or searchButtons then return end
    local parent = search:GetParent()
    local function Make(key, onClick)
        local b = IconButton(parent, ICONS[key],
            function() return Track.IsActive(key) and T.back or T[key] end,
            function() return Track.IsActive(key) and T.backD or T[key .. "D"] end,
            onClick)
        b.key = key
        b:SetFrameLevel(search:GetFrameLevel() + 5)
        return b
    end
    local ready = Make("ready", Track.ClickReady)
    ready:SetPoint("RIGHT", search, "RIGHT", -4, 0)
    local none = Make("none", Track.ClickNone)
    none:SetPoint("RIGHT", ready, "LEFT", -4, 0)
    searchButtons = { ready, none }
    -- Step aside for the clear button while there's text; keep the dots current.
    local since = 0
    ready:SetScript("OnUpdate", function(_, dt)
        since = since + dt
        if since < 0.1 then return end
        since = 0
        local text = search:GetText()
        local empty = (text == nil or text == "") and search:IsEnabled()
        for _, b in ipairs(searchButtons) do
            b:SetAlpha(empty and 1 or 0)
            b:EnableMouse(empty)
            b.dot:SetShown(empty and Track.IsActive(b.key))
        end
    end)
end

-------------------------------------------------------------------------------
-- Zone header buttons
-------------------------------------------------------------------------------
local zoneButtons = setmetatable({}, { __mode = "k" })   -- header -> { all, active }

-- The zone a header stands for now (pooled headers change zone on rebuilds).
local function ZoneOf(header)
    local index = header.questLogIndex
    local info = type(index) == "number" and C_QuestLog.GetInfo(index)
    return type(info) == "table" and info.isHeader and info.title or nil
end

local function ZoneButton(header, key, activeOnly)
    local function on()
        local zone = ZoneOf(header)
        return zone ~= nil and Track.AllTracked(Track.ZoneSet(zone, activeOnly))
    end
    local b = IconButton(header, ICONS[key],
        function() return on() and T.stop or T[key] end,
        function() return on() and T.stopD or T[key .. "D"] end,
        function()
            local zone = ZoneOf(header)
            if zone then Track.ToggleSet(Track.ZoneSet(zone, activeOnly)) end
        end)
    b.activeOnly = activeOnly
    return b
end

local function DressZones()
    MakeSearchButtons()
    local pool = QuestScrollFrame and QuestScrollFrame.headerFramePool
    if not (pool and pool.EnumerateActive) then return end
    for header in pool:EnumerateActive() do
        local pair = zoneButtons[header]
        if not pair then
            pair = {
                all = ZoneButton(header, "all", false),
                active = ZoneButton(header, "active", true),
            }
            pair.all:SetPoint("RIGHT", header, "RIGHT", -26, 0)
            pair.active:SetPoint("RIGHT", pair.all, "LEFT", -4, 0)
            zoneButtons[header] = pair
        end
        local zone = ZoneOf(header)
        for _, b in pairs(pair) do
            b:SetShown(zone ~= nil)
            b.dot:SetShown(zone ~= nil and Track.AllTracked(Track.ZoneSet(zone, b.activeOnly)))
        end
    end
end
Track.OnChange(DressZones)

-------------------------------------------------------------------------------
-- Setup: Blizzard_UIPanels_Game (QuestScrollFrame, QuestLogQuests_Update) is
-- loaded at login on 12.x; wait for it in case it comes later.
-------------------------------------------------------------------------------
local function Setup()
    if type(QuestLogQuests_Update) ~= "function" or not QuestScrollFrame then return false end
    hooksecurefunc("QuestLogQuests_Update", DressZones)
    MakeSearchButtons()
    return true
end

if not Setup() then
    local f = CreateFrame("Frame")
    f:RegisterEvent("ADDON_LOADED")
    f:RegisterEvent("PLAYER_LOGIN")
    f:SetScript("OnEvent", function(self)
        if Setup() then self:UnregisterAllEvents() end
    end)
end
