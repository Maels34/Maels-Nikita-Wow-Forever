-- The XP percent on the quests an NPC lists (offered ones and yours) in
-- DaylightUI's NPC window: "Mai'Zoth  46  +3.2%", to pick the best ones.
--
-- XP source: the game's own GetQuestLogRewardXP first. It may answer 0 for a
-- quest that isn't in the log yet; then Questie, when installed, is asked: it
-- knows each quest's base XP and scales it to the player's level. With neither,
-- the line stays as it is.
--
-- DaylightUI has no plugin call for these rows, so this wraps the two
-- functions that read an NPC's list (me.Wrap; API.md, "Daylight UI's
-- internals") and adds the percent to each quest's text there. The function
-- that draws the rows (Window.Fill) can't be used: the window keeps copies of
-- it, which a hook doesn't reach. These internals can change in an update, so
-- every reach is checked first.

local _, ns = ...
local me, Percent, AtMaxLevel = ns.me, ns.Percent, ns.AtMaxLevel
if not (me and me.Wrap) then return end

local Data = type(DaylightUI.Npc) == "table" and DaylightUI.Npc.Data
if type(Data) ~= "table" then return end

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

local function Hex(c)
    return ("|cff%02x%02x%02x"):format(math.floor(c[1] * 255 + 0.5), math.floor(c[2] * 255 + 0.5),
        math.floor(c[3] * 255 + 0.5))
end

-- The row reads title, level. To put the percent last, the level is written
-- into the title here, in the color DaylightUI gives it, and taken out of its
-- field (the row's own color then finds the level by quest ID).
local function Mark(q)
    if type(q.title) ~= "string" or type(q.questID) ~= "number" then return end
    local pct = OfferPercent(q.questID)
    if not pct then return end
    local title = q.title
    if type(q.level) == "number" and q.level > 0 and type(Data.QuestColor) == "function" then
        local c = Data.QuestColor(q.questID, q.level, q.trivial)
        if type(c) == "table" and c[1] and c[2] and c[3] then
            title = title .. "  " .. Hex(c) .. q.level .. "|r"
            q.level = nil
        end
    end
    q.title = title .. "  " .. ns.COLOR_CODE .. ns.Format(pct) .. "|r"
end

for _, name in ipairs({ "Gossip", "Greeting" }) do
    if type(Data[name]) == "function" then
        me.Wrap(Data, name, function(original, ...)
            local page = original(...)
            if type(page) == "table" and type(page.quests) == "table" and not AtMaxLevel() then
                for _, q in ipairs(page.quests) do Mark(q) end
            end
            return page
        end)
    end
end
