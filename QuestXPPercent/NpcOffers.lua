-- The XP percent on the quests an NPC lists (offered ones and yours) in
-- DaylightUI's NPC window: "Mai'Zoth  46  +3.2%", to pick the best ones.
--
-- The XP comes from ns.OfferPercent (the game, else Questie).
--
-- DaylightUI has no plugin call for these rows, so this wraps the two
-- functions that read an NPC's list (me.Wrap; API.md, "Daylight UI's
-- internals") and adds the percent to each quest's text there. The function
-- that draws the rows (Window.Fill) can't be used: the window keeps copies of
-- it, which a hook doesn't reach. These internals can change in an update, so
-- every reach is checked first.

local _, ns = ...
local me, OfferPercent, AtMaxLevel = ns.me, ns.OfferPercent, ns.AtMaxLevel
if not (me and me.Wrap) then return end

local Data = type(DaylightUI.Npc) == "table" and DaylightUI.Npc.Data
if type(Data) ~= "table" then return end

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
