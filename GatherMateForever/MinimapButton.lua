-- GatherMate Forever: a classic minimap button (ring, disc, icon), so button
-- collectors such as Daylight UI's addon drawer pick it up. Without one, it
-- sits on the minimap's edge and can be dragged around it.
--   Left-click: the settings. Right-click: minimap icons on/off.
-- The name avoids a leading "GatherMate": collectors treat such names as map pins.
local _, ns = ...
local L = ns.L

local button

local function Place()
    local angle = math.rad(ns.S.buttonAngle or 200)
    local r = (Minimap:GetWidth() / 2) + 5
    button:ClearAllPoints()
    button:SetPoint("CENTER", Minimap, "CENTER", math.cos(angle) * r, math.sin(angle) * r)
end

local function DragUpdate()
    local mx, my = Minimap:GetCenter()
    local cx, cy = GetCursorPosition()
    local scale = Minimap:GetEffectiveScale()
    cx, cy = cx / scale, cy / scale
    ns.S.buttonAngle = math.deg(math.atan2(cy - my, cx - mx)) % 360
    Place()
end

function ns.MinimapButtonUpdate()
    if not button then return end
    button:SetShown(ns.S.showButton)
end

function ns.MinimapButtonInit()
    if button or not Minimap then return end
    button = CreateFrame("Button", "GMF_MinimapButton", Minimap)
    button:SetSize(31, 31)
    button:SetFrameStrata("MEDIUM")
    button:SetFrameLevel(8)
    button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    button:RegisterForDrag("LeftButton")
    button:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")

    local background = button:CreateTexture(nil, "BACKGROUND")
    background:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
    background:SetSize(20, 20)
    background:SetPoint("TOPLEFT", 7, -5)
    button.background = background

    local icon = button:CreateTexture(nil, "ARTWORK")
    icon:SetTexture(ns.CategoryIcon("Herb"))
    icon:SetSize(17, 17)
    icon:SetPoint("TOPLEFT", 7, -6)
    icon:SetTexCoord(0.05, 0.95, 0.05, 0.95)
    button.icon = icon

    local border = button:CreateTexture(nil, "OVERLAY")
    border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    border:SetSize(53, 53)
    border:SetPoint("TOPLEFT")
    button.border = border

    button:SetScript("OnClick", function(_, mouse)
        if mouse == "RightButton" then
            ns.S.minimap = not ns.S.minimap
            ns.Refresh()
        else
            ns.ToggleOptions()
        end
    end)
    button:SetScript("OnDragStart", function(self)
        self:SetScript("OnUpdate", DragUpdate)
    end)
    button:SetScript("OnDragStop", function(self)
        self:SetScript("OnUpdate", nil)
    end)
    button:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:AddLine(L.TITLE)
        GameTooltip:AddLine(L.BUTTON_LEFT, 1, 1, 1)
        GameTooltip:AddLine(L.BUTTON_RIGHT, 1, 1, 1)
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", function() GameTooltip:Hide() end)

    Place()
    ns.MinimapButtonUpdate()
end
