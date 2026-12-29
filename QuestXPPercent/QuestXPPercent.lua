-- Quest XP Percent: shows, on each tracked quest (in progress or ready to
-- turn in), the share of the current level's XP that handing it in gives ("+12%").
--
-- This file holds what every part shares (the percent, its format, the
-- strings) and, when DaylightUI is there, puts the percent at the right end
-- of each title in DaylightUI's quest tracker. Without DaylightUI,
-- BlizzardTracker.lua does the same in Blizzard's objective tracker.
--
-- The DaylightUI part is built only on its public plugin API (API.md, "Quest
-- title slots", 1.22): AddQuestSlot gives a frame at the end of each title
-- after every tracker layout. No DaylightUI code is copied or changed (its
-- license allows plugins that run on top of it, not edits to its own files).

local ADDON, ns = ...

local COLOR = { 0.55, 0.72, 1 }   -- the blue-violet of an XP bar
ns.COLOR = COLOR
ns.COLOR_CODE = ("|cff%02x%02x%02x"):format(COLOR[1] * 255, COLOR[2] * 255, COLOR[3] * 255)

local function AtMaxLevel()
    if IsXPUserDisabled and IsXPUserDisabled() then return true end
    if IsPlayerAtEffectiveMaxLevel then return IsPlayerAtEffectiveMaxLevel() end
    local max = GetMaxLevelForPlayerExpansion and GetMaxLevelForPlayerExpansion()
    return max ~= nil and UnitLevel("player") >= max
end

-- The quest's XP reward as a share of this level's XP, in percent, or nil.
local function Percent(questID)
    local need = UnitXPMax("player")
    if not need or need <= 0 then return nil end
    local xp = GetQuestLogRewardXP and GetQuestLogRewardXP(questID)
    if type(xp) ~= "number" or xp <= 0 then return nil end
    return xp / need * 100
end

local function Format(pct)
    if pct < 10 then
        return ("+%.1f%%"):format(pct)
    end
    return ("+%d%%"):format(math.floor(pct + 0.5))
end

local function IsReady(questID)
    return C_QuestLog.ReadyForTurnIn and C_QuestLog.ReadyForTurnIn(questID) == true
        or C_QuestLog.IsComplete(questID) == true
end

-- For quests not accepted yet. The game may answer 0 for a quest that isn't in
-- the log; then Questie, when installed, is asked: it knows each quest's base
-- XP and scales it to the player's level. Nil when neither knows.
-- Looked up on each use: Questie may load after this addon.
local function QuestieXP(questID)
    local loader = _G.QuestieLoader
    if type(loader) ~= "table" or type(loader.ImportModule) ~= "function" then return nil end
    local ok, xp = pcall(function()
        return loader:ImportModule("QuestXP"):GetQuestLogRewardXP(questID)
    end)
    return ok and type(xp) == "number" and xp > 0 and xp or nil
end

local function OfferPercent(questID)
    local pct = Percent(questID)
    if pct then return pct end
    local need = UnitXPMax("player")
    local xp = need and need > 0 and QuestieXP(questID)
    return xp and xp / need * 100 or nil
end

ns.Percent, ns.AtMaxLevel, ns.Format, ns.IsReady = Percent, AtMaxLevel, Format, IsReady
ns.OfferPercent = OfferPercent

-------------------------------------------------------------------------------
-- DaylightUI's quest tracker (only when DaylightUI is loaded)
-------------------------------------------------------------------------------
local API = DaylightUI and DaylightUI.API
if not API or API.major ~= 1 then return end

DaylightUI:RegisterPlugin(ADDON, {
    needs = { 1, 22 },
    short = "Quest XP",
    blurb = "XP % of your level on each tracked quest.",
})

local me = API.For(ADDON)
-- Too old a DaylightUI: RegisterPlugin already said so in chat.
if not (me and me.AddQuestSlot) then return end
ns.me = me

local SLOT_W = 36                 -- fits "+100%" at the tracker's title size
local texts = {}   -- slot frame -> its font string (slots are reused)

me.AddQuestSlot("xp", {
    width = SLOT_W,
    show = function(quest)
        return quest.state ~= "failed" and not AtMaxLevel() and Percent(quest.questID) ~= nil
    end,
    draw = function(slot, quest)
        local fs = texts[slot]
        if not fs then
            fs = slot:CreateFontString(nil, "OVERLAY")
            fs:SetPoint("RIGHT", slot, "RIGHT", 0, 0)
            fs:SetJustifyH("RIGHT")
            fs:SetShadowOffset(1, -1)
            fs:SetShadowColor(0, 0, 0, 0.8)
            texts[slot] = fs
        end
        -- Match the title's size: the slot is as tall as its first line.
        local size = math.max(8, math.floor((slot:GetHeight() or 12) * 0.85 + 0.5))
        if fs.size ~= size then
            fs.size = size
            local file = (API.FontFile and API.FontFile("general")) or STANDARD_TEXT_FONT
            if not fs:SetFont(file, size, "") then fs:SetFont(STANDARD_TEXT_FONT, size, "") end
        end
        local pct = Percent(quest.questID)
        fs:SetText(pct and Format(pct) or "")
        fs:SetTextColor(COLOR[1], COLOR[2], COLOR[3], 1)
    end,
})

-- The percent moves with the level (a new level needs more XP, and lower
-- quests give less): lay the tracker out again when it changes.
local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LEVEL_UP")
ev:RegisterEvent("ENABLE_XP_GAIN")
ev:RegisterEvent("DISABLE_XP_GAIN")
ev:SetScript("OnEvent", function()
    C_Timer.After(0.5, me.RefreshQuestSlots)
end)
