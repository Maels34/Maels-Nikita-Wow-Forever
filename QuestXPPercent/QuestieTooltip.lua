-- The XP percent in Questie's map tooltip (hovering its icons on the world map
-- or minimap): "[44] Zanzil's Secret    +4.5% (Available)", on quests to pick
-- up and quests to hand in. Works with or without DaylightUI.
--
-- Questie's MapIconTooltip.ShowOnTooltip collects the quests on the tooltip
-- (npcAndObjectOrder: giver -> title -> { questId, title, type }), then draws
-- them with tooltip:_Rebuild(), which it calls again when Shift is pressed. So
-- after it runs, the percent is added in front of each quest's right-hand text
-- (its `type`, "(Available)"), and the tooltip is drawn once more by Questie's
-- own _Rebuild; later redraws keep it. None of this is promised by Questie: if
-- an update changes these fields, nothing is added.

local _, ns = ...

local loader = _G.QuestieLoader
if type(loader) ~= "table" or type(loader.ImportModule) ~= "function" then return end
local ok, module = pcall(loader.ImportModule, loader, "MapIconTooltip")
if not ok or type(module) ~= "table" or type(module.ShowOnTooltip) ~= "function" then return end

-- Questie skips a call that comes too soon after the last one and leaves the
-- tooltip as it was: entries already marked aren't marked twice.
local marked = setmetatable({}, { __mode = "k" })

-- True when at least one line changed.
local function Mark(givers)
    local changed = false
    for _, quests in pairs(givers) do
        if type(quests) == "table" then
            for _, tip in pairs(quests) do
                if type(tip) == "table" and not marked[tip]
                    and type(tip.type) == "string" and type(tip.questId) == "number" then
                    marked[tip] = true
                    local pct = ns.OfferPercent(tip.questId)
                    if pct then
                        tip.type = ns.COLOR_CODE .. ns.Format(pct) .. "|r " .. tip.type
                        changed = true
                    end
                end
            end
        end
    end
    return changed
end

hooksecurefunc(module, "ShowOnTooltip", function(_, tooltip)
    if type(tooltip) ~= "table" or type(tooltip.npcAndObjectOrder) ~= "table"
        or type(tooltip._Rebuild) ~= "function" or not tooltip:IsShown() or ns.AtMaxLevel() then return end
    if Mark(tooltip.npcAndObjectOrder) then
        tooltip:ClearLines()
        tooltip:_Rebuild()
        tooltip:Show()   -- fits the tooltip to its new lines
    end
end)
