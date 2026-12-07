-- GatherMate Forever: a round button on the world map, in the top-left
-- column of map buttons, right under OneForAll's when it is there.
--   Left-click: the settings. Right-click: world map icons on/off.
--
-- The button sits inside a 1x1 holder on the map's scroll container. Addons
-- that stack under "the lowest button in the corner" (OneForAll does) look at
-- the container's direct children; the holder is too small to count, so they
-- never anchor to us while we anchor to them (a loop the game refuses).
local _, ns = ...
local L = ns.L

local holder, button

-- The button to sit under: OneForAll's, else the lowest round button in the
-- map's top-left corner, else none.
local function Above(canvas)
    local ofa = _G.OneForAllWorldMapButton
    if ofa and ofa:IsShown() and ofa:GetTop() then return ofa end
    local cl, ct = canvas:GetLeft(), canvas:GetTop()
    if not (cl and ct) then return end
    local best
    local function Check(f)
        if f == holder or type(f) ~= "table" or not (f.IsShown and f:IsShown() and f.GetLeft) then return end
        local l, t = f:GetLeft(), f:GetTop()
        local w, h = f:GetWidth() or 0, f:GetHeight() or 0
        if not (l and t) or w < 12 or w > 60 or h < 12 or h > 60 then return end
        if math.abs(l - cl) < 50 and ct - t > -12 and ct - t < 220 then
            if not best or f:GetBottom() < best:GetBottom() then best = f end
        end
    end
    for _, f in ipairs(WorldMapFrame.overlayFrames or {}) do Check(f) end
    for _, f in ipairs({ canvas:GetChildren() }) do Check(f) end
    return best
end

local function Place()
    if not button then return end
    local canvas = WorldMapFrame.ScrollContainer or WorldMapFrame
    local above = Above(canvas)
    button:ClearAllPoints()
    if above then
        -- the buttons above draw their round art inside a margin: ours, edge
        -- to edge, matches them at about 80% of their frame
        local size = math.floor(math.min(above:GetWidth(), above:GetHeight()) * 0.8 + 0.5)
        button:SetSize(size, size)
        button:SetPoint("TOP", above, "BOTTOM", 0, -5)
    else
        button:SetSize(20, 20)
        button:SetPoint("TOPLEFT", canvas, "TOPLEFT", 10, -10)
    end
end

function ns.WorldMapButtonUpdate()
    if not holder then return end
    holder:SetShown(ns.S.worldButton)
    if ns.S.worldButton and WorldMapFrame:IsShown() then Place() end
end

function ns.WorldMapButtonInit()
    if holder or not WorldMapFrame then return end
    local canvas = WorldMapFrame.ScrollContainer or WorldMapFrame
    holder = CreateFrame("Frame", nil, canvas)
    holder:SetSize(1, 1)
    holder:SetPoint("TOPLEFT")
    holder:SetFrameStrata("HIGH")
    holder:SetFrameLevel(510)

    button = CreateFrame("Button", "GMF_WorldMapButton", holder)
    button:SetSize(24, 24)
    button:SetFrameStrata("HIGH")
    button:SetFrameLevel(511)
    button:RegisterForClicks("LeftButtonUp", "RightButtonUp")

    local ring = button:CreateTexture(nil, "BACKGROUND")
    ring:SetPoint("TOPLEFT", -1, 1)
    ring:SetPoint("BOTTOMRIGHT", 1, -1)
    ring:SetColorTexture(0.96, 0.76, 0.29, 1)
    local icon = button:CreateTexture(nil, "ARTWORK")
    icon:SetPoint("TOPLEFT", 1, -1)
    icon:SetPoint("BOTTOMRIGHT", -1, 1)
    icon:SetTexture(ns.CategoryIcon("Herb"))
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    for _, t in ipairs({ ring, icon }) do
        local m = button:CreateMaskTexture()
        m:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
        m:SetAllPoints(t)
        t:AddMaskTexture(m)
    end
    button:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight", "ADD")

    button:SetScript("OnClick", function(_, mouse)
        if mouse == "RightButton" then
            ns.S.worldmap = not ns.S.worldmap
            ns.Refresh()
        else
            ns.ToggleOptions()
        end
    end)
    button:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine(L.TITLE, 1, 0.82, 0)
        GameTooltip:AddLine(L.BUTTON_LEFT, 1, 1, 1)
        GameTooltip:AddLine(L.OM_RIGHT_CLICK, 1, 1, 1)
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", function() GameTooltip:Hide() end)

    -- placed when the map opens, and again after other addons placed theirs
    -- (OneForAll places its own again 0.2 s after the map opens)
    WorldMapFrame:HookScript("OnShow", function()
        if not ns.S.worldButton then return end
        Place()
        C_Timer.After(0.35, function() if WorldMapFrame:IsShown() then Place() end end)
    end)
    ns.WorldMapButtonUpdate()
end
