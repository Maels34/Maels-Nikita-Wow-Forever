-- The XP percent in Blizzard's objective tracker (works without DaylightUI).
--
-- After Blizzard lays out a quest (QuestObjectiveTracker:UpdateSingle, hooked
-- with hooksecurefunc so its own run stays untainted), the quest's title
-- gets " +12%" added at its end, in the XP-bar blue.
--
-- Taint rules (WoW 12.x, see EllesmereUIQuestTracker_Skin.lua for the field
-- reports behind them): no Lua field is ever written on Blizzard's blocks or
-- modules, and the tracker is never asked to update from here. Only widget
-- calls (GetText/SetText) on the title's font string.
--
-- Blizzard sized the block for its own title, so the percent is only added
-- when it fits without a new line; otherwise it goes at the end of the "ready
-- to turn in" line under the title, and is left out when neither has room
-- (a long title that just fills its last line, with a long turn-in text or on
-- a quest in progress, whose objective lines are left alone: a percent there
-- would read as the objective's own progress).
-- After a level-up the percent catches up at the next quest update.

local _, ns = ...
local Percent, AtMaxLevel, Format = ns.Percent, ns.AtMaxLevel, ns.Format

-- Adds `tag` at the end of the font string's text if that needs no extra line.
local function Append(fs, tag)
    if not (fs and fs.GetText and fs:IsShown()) then return false end
    local text = fs:GetText()
    if type(text) ~= "string" or (issecretvalue and issecretvalue(text)) or text == "" then return false end
    local lines = fs:GetNumLines()
    fs:SetText(text .. " " .. tag)
    if fs:GetNumLines() > lines or (fs.IsTruncated and fs:IsTruncated()) then
        fs:SetText(text)
        return false
    end
    return true
end

local function OnUpdateSingle(tracker, quest)
    if type(quest) ~= "table" or type(quest.GetID) ~= "function" then return end
    local questID = quest:GetID()
    if not questID or C_QuestLog.IsFailed(questID) or AtMaxLevel() then return end
    local pct = Percent(questID)
    if not pct then return end
    local block = tracker:GetExistingBlock(questID)
    if not block then return end
    local tag = ns.COLOR_CODE .. Format(pct) .. "|r"
    if Append(block.HeaderText, tag) then return end
    local line = block.GetExistingLine and block:GetExistingLine("QuestComplete")
    if line then Append(line.Text, tag) end
end

local hooked = {}

local function HookTrackers()
    for _, name in ipairs({ "QuestObjectiveTracker", "CampaignQuestObjectiveTracker" }) do
        local tracker = _G[name]
        if not hooked[name] and type(tracker) == "table" and type(tracker.UpdateSingle) == "function"
            and type(tracker.GetExistingBlock) == "function" then
            hooksecurefunc(tracker, "UpdateSingle", OnUpdateSingle)
            hooked[name] = true
        end
    end
    return hooked.QuestObjectiveTracker
end

-- Blizzard_ObjectiveTracker is loaded at login on 12.x, but wait for it in
-- case another addon delays it.
if not HookTrackers() then
    local f = CreateFrame("Frame")
    f:RegisterEvent("ADDON_LOADED")
    f:RegisterEvent("PLAYER_LOGIN")
    f:SetScript("OnEvent", function(self)
        if HookTrackers() then self:UnregisterAllEvents() end
    end)
end
