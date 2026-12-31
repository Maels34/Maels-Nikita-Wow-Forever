-- Dragging an entry onto another list: moved there, or copied with Ctrl held.
--
--   ns.Draggable(row, targets)   row.entry is the entry dragged; targets() ->
--       the lists' frames by list number, and the pane they are in.

local _, ns = ...
local T = ns.T

local ghost   -- the item under the mouse, watching for the button to go up

local function listUnderMouse()
    local rows, pane = ghost.targets()
    if pane and not pane:IsMouseOver() then return end
    for i, r in pairs(rows) do
        if ns.Lists()[i] and i ~= ns.Current() and r:IsVisible() and r:IsMouseOver() then return i, r end
    end
end

local function follow()
    local x, y = GetCursorPosition()
    local scale = UIParent:GetEffectiveScale() or 1
    ghost:ClearAllPoints()
    ghost:SetPoint("LEFT", UIParent, "BOTTOMLEFT", x / scale + 14, y / scale)
    local i, r = listUnderMouse()
    ghost.mark:SetShown(i ~= nil)
    if i then
        ghost.mark:ClearAllPoints()
        ghost.mark:SetAllPoints(r)
    end
    ghost.text:SetText((i and IsControlKeyDown() and "+ " or "") .. ns.Name(ghost.entry.id))
    if IsMouseButtonDown("LeftButton") then return end
    local e = ghost.entry
    ghost.entry = nil
    ghost:Hide()
    ghost.mark:Hide()
    if i then ns.SendTo(e, i, IsControlKeyDown()) end
end

local function build()
    ghost = CreateFrame("Frame", nil, UIParent)
    ghost:SetFrameStrata("TOOLTIP")
    ghost:SetSize(24, 24)
    ghost:Hide()
    ghost.icon = ghost:CreateTexture(nil, "ARTWORK")
    ghost.icon:SetAllPoints()
    ghost.text = ghost:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    ghost.text:SetPoint("LEFT", ghost, "RIGHT", 6, 0)
    ghost.mark = CreateFrame("Frame", nil, UIParent)
    ghost.mark:SetFrameStrata("TOOLTIP")
    ghost.mark:Hide()
    local light = ghost.mark:CreateTexture(nil, "ARTWORK")
    light:SetAllPoints()
    light:SetColorTexture(1, 0.82, 0, 0.25)
    ghost:SetScript("OnUpdate", follow)
end

function ns.Draggable(row, targets)
    row:RegisterForDrag("LeftButton")
    row:SetScript("OnDragStart", function(self)
        if not self.entry then return end
        if #ns.Lists() < 2 then return ns.Say(T.DRAG_ONE_LIST, "WARN") end
        if not ghost then build() end
        ghost.entry, ghost.targets = self.entry, targets
        local _, _, picture = ns.Info(self.entry.id)
        ghost.icon:SetTexture(picture)
        GameTooltip:Hide()
        ghost:Show()
    end)
end
