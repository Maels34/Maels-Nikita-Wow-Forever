-- Strip Gear / Tout déséquiper
-- One button on the character window: the first click puts every equipped
-- piece in your bags, the second puts the very same pieces back on (found by
-- item GUID, so two identical rings or swords go back to their own slots).
--
-- The button sits in the footer of Daylight UI's character window, left of
-- "Equipment sets", made with Daylight UI's public API.Button so it wears the
-- same look (no Daylight UI code is copied or changed). It
-- also goes on the game's character window (shown instead when Daylight UI
-- is set to use it). Also /strip, /nu and the addon
-- compartment.

local ADDON = ...
local FR = GetLocale() == "frFR"

local T = FR and {
    strip = "Tout retirer",
    wear = "Tout remettre",
    tipStrip = "Range tout l'équipement porté dans les sacs.",
    tipWear = "Remet les pièces retirées :",
    combat = "impossible en combat.",
    dead = "impossible quand vous êtes mort.",
    noSpace = "plus de place dans les sacs : %d pièce(s) restent équipées.",
    missing = "introuvable dans les sacs (banque, vendue ?) : %s",
    nothing = "rien à retirer.",
    stripped = "%d pièce(s) retirée(s).",
    worn = "%d pièce(s) remise(s).",
} or {
    strip = "Strip all",
    wear = "Put it back on",
    tipStrip = "Puts every equipped piece in your bags.",
    tipWear = "Puts back on the pieces taken off:",
    combat = "not possible in combat.",
    dead = "not possible while dead.",
    noSpace = "no bag space left: %d piece(s) stay equipped.",
    missing = "not found in your bags (bank, sold?): %s",
    nothing = "nothing to take off.",
    stripped = "%d piece(s) taken off.",
    worn = "%d piece(s) put back on.",
}

local TITLE = FR and "Tout déséquiper" or "Strip Gear"

local function Say(msg)
    print("|cff66bbff" .. TITLE .. "|r : " .. msg)
end

-- Every slot that holds gear (ammo, slot 0, is left alone).
local FIRST_SLOT, LAST_SLOT = 1, 19
local BAGS_LAST = NUM_BAG_SLOTS or 4

local db   -- StripGearDB: { saved = { [invSlot] = { guid = , link = } } } (guid nil when unreadable)

-- ---------------------------------------------------------------------
-- Item helpers

-- Forever can hand out item GUIDs (and sometimes links) as secret values,
-- which error when compared: every read goes through Plain, and an item is
-- known by its GUID when readable, otherwise by its link.
local function Plain(v)
    if v == nil or (issecretvalue and issecretvalue(v)) then return nil end
    return v
end

local function GUIDAt(loc)
    local ok, exists = pcall(C_Item.DoesItemExist, loc)
    if not ok or Plain(exists) ~= true then return nil end
    local read, guid = pcall(C_Item.GetItemGUID, loc)
    guid = read and Plain(guid) or nil
    if type(guid) == "string" and guid ~= "" then return guid end
end

-- What is worn in a slot: nil when empty, else { guid = , link = }.
local function Worn(slot)
    if not Plain(GetInventoryItemID("player", slot)) then return nil end
    return {
        guid = GUIDAt(ItemLocation:CreateFromEquipmentSlot(slot)),
        link = Plain(GetInventoryItemLink("player", slot)),
    }
end

local function Same(a, b)
    if not (a and b) then return false end
    if a.guid and b.guid then return a.guid == b.guid end
    return a.link ~= nil and a.link == b.link
end

-- Empty slots of plain bags (a quiver or a soul bag takes no armor).
local function FreeBagSlots()
    local free = {}
    for bag = 0, BAGS_LAST do
        local n, family = C_Container.GetContainerNumFreeSlots(bag)
        n, family = Plain(n), Plain(family)
        if n and n > 0 and (family == 0 or family == nil) then
            for s = 1, C_Container.GetContainerNumSlots(bag) do
                if not C_Container.GetContainerItemInfo(bag, s) then
                    free[#free + 1] = { bag, s }
                end
            end
        end
    end
    return free
end

-- Every item in the bags: { bag, slot, guid, link, locked }.
local function BagItems()
    local list = {}
    for bag = 0, BAGS_LAST do
        for s = 1, C_Container.GetContainerNumSlots(bag) do
            local info = C_Container.GetContainerItemInfo(bag, s)
            if info then
                list[#list + 1] = {
                    bag, s,
                    guid = GUIDAt(ItemLocation:CreateFromBagAndSlot(bag, s)),
                    link = Plain(C_Container.GetContainerItemLink(bag, s)),
                    locked = Plain(info.isLocked) == true,
                }
            end
        end
    end
    return list
end

local function CanAct()
    if InCombatLockdown() or UnitAffectingCombat("player") then Say(T.combat) return false end
    if UnitIsDeadOrGhost("player") then Say(T.dead) return false end
    if CursorHasItem() then ClearCursor() end
    return true
end

-- Drop saved entries already back where they belong.
local function Prune()
    for slot, e in pairs(db.saved) do
        -- A locked slot is a piece still on its way out or in: the game
        -- still reports it there, so it must not count as worn yet.
        if not IsInventoryItemLocked(slot) and Same(Worn(slot), e) then db.saved[slot] = nil end
    end
end

local function HasSaved() return next(db.saved) ~= nil end

local function CountSaved()
    local n = 0
    for _ in pairs(db.saved) do n = n + 1 end
    return n
end

-- ---------------------------------------------------------------------
-- Strip and wear. Each runs a pass, then up to two more 0.3 s apart for
-- pieces the game still had locked.

local Refresh   -- defined below

local function StripPass(try, total)
    local free = FreeBagSlots()
    local moved, left = 0, 0
    for slot = FIRST_SLOT, LAST_SLOT do
        local item = Worn(slot)
        if item and not IsInventoryItemLocked(slot) then
            local spot = table.remove(free, 1)
            if spot then
                PickupInventoryItem(slot)
                if CursorHasItem() then
                    C_Container.PickupContainerItem(spot[1], spot[2])
                    db.saved[slot] = item
                    moved = moved + 1
                end
            else
                left = left + 1
            end
        elseif item then
            left = left + 1
        end
    end
    if CursorHasItem() then ClearCursor() end
    total = total + moved
    if left > 0 and try < 3 and #FreeBagSlots() > 0 then
        C_Timer.After(0.3, function() StripPass(try + 1, total) end)
        return
    end
    if total > 0 then Say(T.stripped:format(total)) end
    if left > 0 then Say(T.noSpace:format(left)) end
    if total == 0 and left == 0 then Say(T.nothing) end
    C_Timer.After(0.5, Refresh)
end

local function WearPass(try, start)
    Prune()
    local bags = BagItems()
    local taken = {}
    local function Find(e)
        for i, it in ipairs(bags) do
            if not taken[i] and Same(it, e) then taken[i] = true return it end
        end
    end
    local waiting, missing, missingSlots = 0, {}, {}
    for slot = FIRST_SLOT, LAST_SLOT do
        local e = db.saved[slot]
        if e then
            local it = Find(e)
            if not it then
                missing[#missing + 1] = e.link or "?"
                missingSlots[slot] = true
            elseif it.locked then
                waiting = waiting + 1
            else
                C_Container.PickupContainerItem(it[1], it[2])
                if CursorHasItem() then
                    PickupInventoryItem(slot)   -- a piece worn there meanwhile goes to the bag slot it came from
                end
                waiting = waiting + 1   -- confirmed by Prune on the next pass
            end
        end
    end
    if CursorHasItem() then ClearCursor() end
    if waiting > 0 and try < 3 then
        C_Timer.After(0.3, function() WearPass(try + 1, start) end)
        return
    end
    Prune()
    if #missing > 0 then
        Say(T.missing:format(table.concat(missing, " ")))
        -- Forget what is not in the bags, so the button goes back to "strip".
        for slot in pairs(missingSlots) do db.saved[slot] = nil end
    end
    -- What is still saved now could not go on (locked too long): click again.
    local worn = start - #missing - CountSaved()
    if worn > 0 then Say(T.worn:format(worn)) end
    Refresh()
end

local function Toggle()
    if not db or not CanAct() then return end
    Prune()
    if HasSaved() then WearPass(1, CountSaved()) else StripPass(1, 0) end
end

-- Any error goes to the chat (the game's error popup is often turned off).
function StripGear_Toggle()
    local ok, err = pcall(Toggle)
    if not ok then
        if CursorHasItem() then ClearCursor() end
        Say("|cffff4040" .. tostring(err) .. "|r")
    end
end

-- ---------------------------------------------------------------------
-- Buttons

local buttons = {}

local function SetLabel(b, text)
    if b.text and b.FitWidth then          -- Daylight UI's button
        b.text:SetText(text)
        b.FitWidth(110)
    else
        b:SetText(text)
    end
end

Refresh = function()
    if not db then return end
    Prune()
    local label = HasSaved() and T.wear or T.strip
    for _, b in ipairs(buttons) do SetLabel(b, label) end
end

local function ShowTip(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:AddLine("|cff66bbff" .. TITLE .. "|r |cffffd100by Maels Nikita|r")
    Prune()
    if HasSaved() then
        GameTooltip:AddLine(T.tipWear, 1, 1, 1)
        for slot = FIRST_SLOT, LAST_SLOT do
            local e = db.saved[slot]
            if e then GameTooltip:AddLine(e.link or "?") end
        end
    else
        GameTooltip:AddLine(T.tipStrip, 1, 1, 1, true)
    end
    GameTooltip:Show()
end

local function Wire(b)
    b:SetScript("OnClick", StripGear_Toggle)
    b:HookScript("OnEnter", ShowTip)
    b:HookScript("OnLeave", GameTooltip_Hide)
    buttons[#buttons + 1] = b
    Refresh()
end

-- Daylight UI: its character page's footer is the frame holding both the
-- "Equipment sets" button (.sets) and the durability text (.dura).
local function FindFooter(f, depth)
    if depth > 6 then return nil end
    for _, c in ipairs({ f:GetChildren() }) do
        if type(c.sets) == "table" and type(c.dura) == "table" then return c end
        local hit = FindFooter(c, depth + 1)
        if hit then return hit end
    end
end

local duiDone = false
local function TryDaylight()
    if duiDone then return true end
    local win = _G.DaylightUICharacter
    local API = DaylightUI and DaylightUI.API
    if not (win and API and API.Button) then return false end
    local foot = FindFooter(win, 0)
    if not foot then return false end
    local b = API.Button(foot, T.strip, 24)
    b:SetPoint("RIGHT", foot.sets, "LEFT", -8, 0)
    if foot.ammo then foot.ammo:SetPoint("RIGHT", b, "LEFT", -16, 0) end
    Wire(b)
    duiDone = true
    return true
end

local blizDone = false
local function TryBlizzard()
    -- The game's window (also the one Daylight UI dresses when you pick it
    -- over its own): in the title bar, right after the character's name (lower
    -- down, the model's turning area takes the clicks).
    local frame = _G.CharacterFrame
    local title = frame and (frame.TitleContainer and frame.TitleContainer.TitleText or _G.CharacterFrameTitleText)
    if blizDone or not (PaperDollFrame and title) then return end
    local API = DaylightUI and DaylightUI.API
    local b
    if API and API.Button then
        b = API.Button(PaperDollFrame, T.strip, 20)
    else
        b = CreateFrame("Button", "StripGearButton", PaperDollFrame, "UIPanelButtonTemplate")
        b:SetSize(110, 20)
    end
    b:SetFrameStrata(frame:GetFrameStrata())
    b:SetFrameLevel(frame:GetFrameLevel() + 50)
    local function Place()
        local w = Plain(title:GetStringWidth())
        b:ClearAllPoints()
        b:SetPoint("LEFT", title, "LEFT", (type(w) == "number" and w or 120) + 16, 0)
    end
    Place()
    PaperDollFrame:HookScript("OnShow", Place)
    Wire(b)
    blizDone = true
end

-- ---------------------------------------------------------------------
-- Events

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_LOGIN" then
        StripGearDB = StripGearDB or {}
        db = StripGearDB
        db.saved = db.saved or {}
        ev:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
        ev:RegisterEvent("BAG_UPDATE_DELAYED")
        if C_AddOns.IsAddOnLoaded("DaylightUI") then
            -- Its character window is built the first time it opens: look
            -- for it once a second until the button is in place.
            local ticker
            ticker = C_Timer.NewTicker(1, function()
                if TryDaylight() then ticker:Cancel() end
            end)
        end
        TryBlizzard()   -- always: Daylight UI can show the game's window instead of its own
        if not blizDone and ToggleCharacter then hooksecurefunc("ToggleCharacter", TryBlizzard) end
    else
        Refresh()
    end
end)

SLASH_STRIPGEAR1 = "/strip"
SLASH_STRIPGEAR2 = "/nu"
SlashCmdList.STRIPGEAR = StripGear_Toggle
