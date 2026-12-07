-- Which Addon? (Quel addon ?): hover any part of the interface and see which
-- addon it belongs to.
--
--   * Turn inspect mode on with /quel (or /whichaddon), the addon compartment
--     menu, or a key binding. A box follows the cursor and the hovered frame
--     is outlined.
--   * Shift prints the result to the chat; Escape (or the same command) ends
--     inspect mode.
--   * Ctrl freezes the shown tooltip(s): a copy stays in place, so the mouse
--     can go onto it and hover each line, to see which addon added it. Ctrl
--     again releases it.
--   * A minimap button (drag to move, "/quel bouton" to hide) toggles it too.
--
-- How a frame is attributed, strongest clue first, walking up its parents
-- until one of them gives an answer:
--   1. Its global name: a global written by an addon is tainted by it, so
--      issecurevariable() names the addon; a secure global is Blizzard's.
--   2. The file it was created in (GetSourceLocation, when the client has it).
--   3. Its own fields (mixins, parentKeys...): set by the addon that built
--      it, so their taint names it. A secure frame whose fields an addon
--      added is Blizzard's, "modified by" that addon.
--   4. Last resort: the frame's name starting with a loaded addon's name.
local ADDON = ...

--------------------------------------------------------------------------------
-- Strings
--------------------------------------------------------------------------------

local L
if GetLocale() == "frFR" then
    L = {
        TITLE = "Quel addon ?",
        ADDON = "Addon",
        FRAME = "Cadre",
        HOW = "Indice",
        IN = "Dans",
        MODIFIED = "Modifié par",
        PARENTS = "Parents",
        NOTHING = "Rien sous le curseur (monde du jeu)",
        UNKNOWN = "Inconnu",
        BLIZZARD = "Blizzard (interface du jeu)",
        FORBIDDEN = "Cadre protégé (inaccessible aux addons)",
        ANON = "(sans nom)",
        HOW_GLOBAL = "nom global",
        HOW_SOURCE = "fichier source",
        HOW_FIELDS = "champs du cadre",
        HOW_NAME = "début du nom (déduit)",
        FOOTER = "Maj : copier dans le chat  ·  Échap : quitter",
        FOOTER_FROZEN = "Ctrl : libérer  ·  Maj : copier dans le chat  ·  Échap : quitter",
        HINT_FREEZE = "Ctrl : figer l'infobulle pour survoler ses lignes",
        FROZEN = "[figée]",
        NO_TOOLTIP = "aucune infobulle affichée à figer.",
        ELEMENT = "Élément",
        TEXTURE = "image",
        HOW_LINE = "ligne ajoutée à l'infobulle",
        HOW_UNRECORDED = "ligne non enregistrée (survolez à nouveau l'objet, mode actif)",
        HOW_INFRAME = "élément d'un cadre",
        BUTTON_TIP = "Clic : activer / désactiver l'inspection.\nGlisser : déplacer le bouton.\n/quel bouton : masquer le bouton.",
        ON = "mode inspection activé. Survolez l'interface ; Échap ou /quel pour quitter.",
        OFF = "mode inspection désactivé.",
        BIND_TOGGLE = "Activer / désactiver l'inspection",
    }
else
    L = {
        TITLE = "Which Addon?",
        ADDON = "Addon",
        FRAME = "Frame",
        HOW = "Clue",
        IN = "Inside",
        MODIFIED = "Modified by",
        PARENTS = "Parents",
        NOTHING = "Nothing under the cursor (game world)",
        UNKNOWN = "Unknown",
        BLIZZARD = "Blizzard (game UI)",
        FORBIDDEN = "Forbidden frame (not readable by addons)",
        ANON = "(anonymous)",
        HOW_GLOBAL = "global name",
        HOW_SOURCE = "source file",
        HOW_FIELDS = "frame fields",
        HOW_NAME = "name prefix (guessed)",
        FOOTER = "Shift: print to chat  ·  Escape: quit",
        FOOTER_FROZEN = "Ctrl: release  ·  Shift: print to chat  ·  Escape: quit",
        HINT_FREEZE = "Ctrl: freeze the tooltip to hover its lines",
        FROZEN = "[frozen]",
        NO_TOOLTIP = "no tooltip shown to freeze.",
        ELEMENT = "Element",
        TEXTURE = "texture",
        HOW_LINE = "line added to the tooltip",
        HOW_UNRECORDED = "line not recorded (hover the item again, mode on)",
        HOW_INFRAME = "part of a frame",
        BUTTON_TIP = "Click: toggle inspect mode.\nDrag: move the button.\n/quel button: hide the button.",
        ON = "inspect mode on. Hover the interface; Escape or /quel to quit.",
        OFF = "inspect mode off.",
        BIND_TOGGLE = "Toggle inspect mode",
    }
end

BINDING_HEADER_WHICHADDON = L.TITLE
BINDING_NAME_WHICHADDON_TOGGLE = L.BIND_TOGGLE

local C_ADDON = "|cff33ff99"
local C_BLIZZ = "|cff4fb4ff"
local C_GREY = "|cff9d9d9d"
local C_LABEL = "|cffffd100"
local BLIZZ = "\001Blizzard" -- owner id for the game's own UI

local function IsSecret(v)
    return issecretvalue ~= nil and issecretvalue(v)
end

local function Call(obj, method, ...)
    local fn = obj and obj[method]
    if type(fn) ~= "function" then return end
    local ok, a, b, c, d = pcall(fn, obj, ...)
    if ok then return a, b, c, d end
end

local function Short(s, n)
    n = n or 60
    if #s > n then return s:sub(1, n - 3) .. "..." end
    return s
end

--------------------------------------------------------------------------------
-- Loaded addons (for titles and the name-prefix guess)
--------------------------------------------------------------------------------

local addonList, addonTitle

local function BuildAddonList()
    addonList, addonTitle = {}, {}
    for i = 1, C_AddOns.GetNumAddOns() do
        local name, title = C_AddOns.GetAddOnInfo(i)
        if name then
            title = (title or name):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", "")
            addonTitle[name] = title
            if C_AddOns.IsAddOnLoaded(i) and name ~= ADDON then
                local key = name:lower():gsub("[^%w]", "")
                if #key >= 3 then
                    addonList[#addonList + 1] = { name = name, key = key }
                end
            end
        end
    end
    table.sort(addonList, function(a, b) return #a.key > #b.key end)
end

local function OwnerText(owner)
    if owner == BLIZZ then return C_BLIZZ .. L.BLIZZARD .. "|r" end
    local title = addonTitle and addonTitle[owner]
    if title and title ~= owner then
        return C_ADDON .. title .. "|r " .. C_GREY .. "(" .. owner .. ")|r"
    end
    return C_ADDON .. owner .. "|r"
end

-- A taint source is an addon folder name; "*** ... ***" entries are the
-- client's own markers, not addons.
local function AddonFromTaint(taint)
    if type(taint) ~= "string" or taint == "" or taint:sub(1, 1) == "*" then return end
    if taint == ADDON then return end
    return taint
end

local function OwnerFromPath(path)
    if type(path) ~= "string" or IsSecret(path) then return end
    local folder = path:match("[Aa][Dd][Dd][Oo][Nn][Ss][/\\]([^/\\:]+)")
    if folder then
        if folder:match("^Blizzard_") then return BLIZZ, true end
        return folder, false
    end
    if path:match("FrameXML") or path:match("SharedXML") or path:match("^Interface[/\\]") then
        return BLIZZ, true
    end
end

--------------------------------------------------------------------------------
-- Attribution of one frame
--------------------------------------------------------------------------------

-- Returns { owner, how, strong, modified } or nil when the frame gives no clue.
local function Resolve(frame)
    if type(frame) ~= "table" then return end
    if Call(frame, "IsForbidden") then return { forbidden = true } end

    local res
    local name = Call(frame, "GetName")
    if type(name) == "string" and not IsSecret(name) and rawget(_G, name) == frame then
        local secure, taint = issecurevariable(name)
        local addon = AddonFromTaint(taint)
        if not secure and addon then
            return { owner = addon, how = L.HOW_GLOBAL, strong = true }
        elseif secure then
            res = { owner = BLIZZ, how = L.HOW_GLOBAL, strong = true }
        end
    end

    if not res then
        local owner, blizz = OwnerFromPath(Call(frame, "GetSourceLocation"))
        if owner and not blizz then
            return { owner = owner, how = L.HOW_SOURCE, strong = true }
        elseif owner then
            res = { owner = BLIZZ, how = L.HOW_SOURCE, strong = false }
        end
    end

    -- Fields: who wrote them.
    local secureKeys, byAddon, firstAddon, n = 0, {}, nil, 0
    for k in pairs(frame) do
        if type(k) == "string" then
            n = n + 1
            if n > 60 then break end
            local ok, secure, taint = pcall(issecurevariable, frame, k)
            if ok then
                if secure then
                    secureKeys = secureKeys + 1
                else
                    local addon = AddonFromTaint(taint)
                    if addon then
                        if not byAddon[addon] then firstAddon = firstAddon or addon end
                        byAddon[addon] = (byAddon[addon] or 0) + 1
                    end
                end
            end
        end
    end
    local modified
    for addon in pairs(byAddon) do
        modified = modified and (modified .. ", " .. addon) or addon
    end

    if res then
        if res.owner == BLIZZ and not res.strong and firstAddon and secureKeys == 0 then
            -- Built from a Blizzard template but every field is an addon's.
            return { owner = firstAddon, how = L.HOW_FIELDS, strong = true }
        end
        res.modified = modified
        return res
    end
    if firstAddon then
        if secureKeys > 0 then
            return { owner = BLIZZ, how = L.HOW_FIELDS, strong = false, modified = modified }
        end
        local best, bestN = firstAddon, 0
        for addon, c in pairs(byAddon) do
            if c > bestN then best, bestN = addon, c end
        end
        return { owner = best, how = L.HOW_FIELDS, strong = true }
    end
    if secureKeys > 0 then
        return { owner = BLIZZ, how = L.HOW_FIELDS, strong = false }
    end

    if type(name) == "string" and not IsSecret(name) then
        if not addonList then BuildAddonList() end
        local key = name:lower():gsub("[^%w]", "")
        for _, a in ipairs(addonList) do
            if key:sub(1, #a.key) == a.key then
                return { owner = a.name, how = L.HOW_NAME, strong = false }
            end
        end
    end
end

local function FrameLabel(frame)
    local label = Call(frame, "GetDebugName")
    if type(label) ~= "string" or IsSecret(label) or label == "" then
        label = Call(frame, "GetName")
    end
    if type(label) ~= "string" or IsSecret(label) or label == "" then
        label = L.ANON
        local t = Call(frame, "GetObjectType")
        if type(t) == "string" then label = t .. " " .. label end
    end
    return Short(label)
end

-- Walks up from the hovered frame. Returns the answer and the parent chain.
local function Inspect(frame)
    local chain, answer, container = {}, nil, nil
    local f, depth = frame, 0
    while f and depth < 15 do
        depth = depth + 1
        if f == UIParent or f == WorldFrame then break end
        local r = Resolve(f) or {}
        r.frame, r.label = f, FrameLabel(f)
        chain[#chain + 1] = r
        if r.forbidden then
            answer = answer or r
            break
        end
        if not answer then
            if r.owner and r.owner ~= BLIZZ then
                answer = r
                break
            elseif r.owner == BLIZZ and r.strong then
                answer = r
            end
        elseif not container and r.owner and r.owner ~= BLIZZ then
            -- A Blizzard frame placed inside an addon's frame.
            container = r.owner
            break
        end
        f = Call(f, "GetParent")
    end
    if not answer then
        for _, r in ipairs(chain) do
            if r.owner then answer = r break end
        end
    end
    return answer, chain, container
end

--------------------------------------------------------------------------------
-- What is under the cursor
--------------------------------------------------------------------------------

local box, outline -- our own frames, never reported
local ourFrames = {}

local function IsOurs(f)
    return ourFrames[f] == true
end

local STRATA = {
    BACKGROUND = 1, LOW = 2, MEDIUM = 3, HIGH = 4, DIALOG = 5,
    FULLSCREEN = 6, FULLSCREEN_DIALOG = 7, TOOLTIP = 8,
}

-- Frames that don't take the mouse are not mouse foci: when nothing is, look
-- through every visible frame under the cursor and take the topmost one.
local function ScanUnderCursor()
    local sw, sh = UIParent:GetSize()
    local best, bestStrata, bestLevel, bestArea
    local f = EnumerateFrames()
    while f do
        if f ~= WorldFrame and f ~= UIParent and not IsOurs(f) then
            local ok, hit, strata, level, area = pcall(function()
                if f:IsForbidden() or not f:IsVisible() or not f:IsMouseOver() then return false end
                local w, h = f:GetSize()
                local s = f:GetEffectiveScale() / UIParent:GetEffectiveScale()
                w, h = w * s, h * s
                if w <= 1 or h <= 1 then return false end
                if w >= sw * 0.95 and h >= sh * 0.95 then return false end -- screen-wide containers
                return true, STRATA[f:GetFrameStrata()] or 0, f:GetFrameLevel(), w * h
            end)
            if ok and hit == true then
                if not best or strata > bestStrata
                    or (strata == bestStrata and (level > bestLevel
                        or (level == bestLevel and area < bestArea))) then
                    best, bestStrata, bestLevel, bestArea = f, strata, level, area
                end
            end
        end
        f = EnumerateFrames(f)
    end
    return best
end

local lastScanX, lastScanY, lastScan

local function GetHovered()
    local foci
    if GetMouseFoci then
        foci = GetMouseFoci()
    elseif GetMouseFocus then
        foci = { GetMouseFocus() }
    end
    if foci then
        for _, f in ipairs(foci) do
            if f and f ~= WorldFrame and f ~= UIParent and not IsOurs(f) then
                return f
            end
        end
    end
    local x, y = GetCursorPosition()
    if x ~= lastScanX or y ~= lastScanY then
        lastScanX, lastScanY = x, y
        lastScan = ScanUnderCursor()
    end
    return lastScan
end

--------------------------------------------------------------------------------
-- Display
--------------------------------------------------------------------------------

box = CreateFrame("Frame", "WhichAddonFrame", UIParent)
box:SetFrameStrata("TOOLTIP")
box:SetFrameLevel(9000)
box:SetClampedToScreen(true)
box:EnableMouse(false)
box:Hide()
do
    local bg = box:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(0.04, 0.04, 0.06, 0.92)
    local edges = {
        { "TOPLEFT", "TOPRIGHT", nil, 1 }, { "BOTTOMLEFT", "BOTTOMRIGHT", nil, 1 },
        { "TOPLEFT", "BOTTOMLEFT", 1, nil }, { "TOPRIGHT", "BOTTOMRIGHT", 1, nil },
    }
    for _, e in ipairs(edges) do
        local t = box:CreateTexture(nil, "BORDER")
        t:SetColorTexture(0.2, 1, 0.6, 0.8)
        t:SetPoint(e[1]); t:SetPoint(e[2])
        if e[3] then t:SetWidth(e[3]) else t:SetHeight(e[4]) end
    end
end
local text = box:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
text:SetPoint("TOPLEFT", 10, -8)
text:SetJustifyH("LEFT")
text:SetSpacing(2)
tinsert(UISpecialFrames, "WhichAddonFrame") -- Escape closes it
ourFrames[box] = true

outline = CreateFrame("Frame", nil, UIParent)
outline:SetFrameStrata("TOOLTIP")
outline:SetFrameLevel(8990)
outline:EnableMouse(false)
outline:Hide()
ourFrames[outline] = true
do
    local fill = outline:CreateTexture(nil, "BACKGROUND")
    fill:SetAllPoints()
    fill:SetColorTexture(0.2, 1, 0.6, 0.12)
    local edges = {
        { "TOPLEFT", "TOPRIGHT", nil, 2 }, { "BOTTOMLEFT", "BOTTOMRIGHT", nil, 2 },
        { "TOPLEFT", "BOTTOMLEFT", 2, nil }, { "TOPRIGHT", "BOTTOMRIGHT", 2, nil },
    }
    for _, e in ipairs(edges) do
        local t = outline:CreateTexture(nil, "BORDER")
        t:SetColorTexture(0.2, 1, 0.6, 0.9)
        t:SetPoint(e[1]); t:SetPoint(e[2])
        if e[3] then t:SetWidth(e[3]) else t:SetHeight(e[4]) end
    end
end

-- Outline by absolute position (never anchored to the hovered frame, which
-- may be protected). Works for regions (text, textures) too.
local function PlaceOutline(f)
    local ok, l, b, w, h = pcall(function()
        local l, b, w, h = f:GetRect()
        if IsSecret(l) or IsSecret(b) or IsSecret(w) or IsSecret(h) then return end
        local scaled = f.GetEffectiveScale and f or f:GetParent()
        local s = scaled:GetEffectiveScale() / UIParent:GetEffectiveScale()
        return l * s, b * s, w * s, h * s
    end)
    if ok and l and w > 0 and h > 0 then
        outline:ClearAllPoints()
        outline:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", l, b)
        outline:SetSize(w, h)
        outline:Show()
    else
        outline:Hide()
    end
end

--------------------------------------------------------------------------------
-- Tooltip lines: who added each one
--------------------------------------------------------------------------------
-- Every line of a tooltip is added through AddLine / AddDoubleLine / SetText
-- (the game's own item data too, through its tooltip data handler). While
-- inspect mode is on, these calls are hooked and the call stack tells which
-- addon made them: the nearest addon file on the stack, unless Blizzard's
-- tooltip data code comes first (then the line is the game's, even when an
-- addon asked for the item tooltip, e.g. a bag addon).

local TOOLTIPS = { "GameTooltip", "ShoppingTooltip1", "ShoppingTooltip2", "ItemRefTooltip" }
local lineOwners = {}  -- [tooltip] = { [line index] = { left = owner, right = owner } }
local recording = false

local function OwnerFromStack()
    local stack = debugstack(2, 25, 0)
    if type(stack) ~= "string" then return end
    for line in stack:gmatch("[^\n]+") do
        local loc = line:match("^%[(.-)%]:%d+")
        if loc then
            local folder = loc:match("[Aa][Dd][Dd][Oo][Nn][Ss][/\\]([^/\\\"]+)")
            if loc:find("TooltipData", 1, true) then
                return BLIZZ
            elseif folder and folder ~= ADDON and not folder:match("^Blizzard_") then
                return folder
            end
        end
    end
    return BLIZZ
end

local function Record(tt, double)
    if not recording then return end
    local n = tt:NumLines()
    if type(n) ~= "number" or IsSecret(n) or n < 1 then return end
    local owners = lineOwners[tt]
    if not owners then owners = {}; lineOwners[tt] = owners end
    local owner = OwnerFromStack()
    owners[n] = { left = owner, right = double and owner or nil }
end

local function HookTooltips()
    for _, name in ipairs(TOOLTIPS) do
        local tt = _G[name]
        if tt and not lineOwners[tt] then
            lineOwners[tt] = {}
            hooksecurefunc(tt, "AddLine", function(self) Record(self, false) end)
            hooksecurefunc(tt, "AddDoubleLine", function(self) Record(self, true) end)
            hooksecurefunc(tt, "SetText", function(self)
                wipe(lineOwners[self])
                Record(self, false)
            end)
            hooksecurefunc(tt, "ClearLines", function(self) wipe(lineOwners[self]) end)
            hooksecurefunc(tt, "SetOwner", function(self) wipe(lineOwners[self]) end)
        end
    end
end

-- FontString -> { owner, how } for the lines of a tooltip, from the records.
local function LineMap(tt)
    local map, name, owners = {}, tt:GetName(), lineOwners[tt] or {}
    local n = tt:NumLines() or 0
    if IsSecret(n) then return map end
    for i = 1, n do
        local rec = owners[i]
        local left, right = _G[name .. "TextLeft" .. i], _G[name .. "TextRight" .. i]
        if left then map[left] = rec and rec.left or false end
        if right then map[right] = rec and (rec.right or rec.left) or false end
    end
    return map
end

--------------------------------------------------------------------------------
-- Frozen tooltips: a copy of each shown tooltip (and of the frames anchored
-- to it), drawn in place, that stays when the real one goes, so its lines can
-- be hovered.
--------------------------------------------------------------------------------

local panels, frozen = {}, false

local function NewPanel()
    local p = CreateFrame("Frame", nil, UIParent)
    p:SetFrameStrata("TOOLTIP")
    p:SetFrameLevel(8000)
    p:EnableMouse(true) -- what is under the copy doesn't react while hovering it
    p:Hide()
    p.bg = p:CreateTexture(nil, "BACKGROUND", nil, -8)
    p.bg:SetColorTexture(0.03, 0.03, 0.05, 0.94)
    p.tag = p:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    p.tag:SetPoint("BOTTOMLEFT", p, "TOPLEFT", 2, 2)
    p.tag:SetText(C_ADDON .. L.FROZEN .. "|r")
    p.layers, p.pool, p.items = {}, { FontString = {}, Texture = {}, Hit = {} }, {}
    ourFrames[p] = true
    panels[#panels + 1] = p
    return p
end

local function Layer(p, depth)
    local layer = p.layers[depth]
    if not layer then
        layer = CreateFrame("Frame", nil, p)
        layer:SetAllPoints()
        layer:SetFrameLevel(p:GetFrameLevel() + depth)
        p.layers[depth] = layer
        ourFrames[layer] = true
    end
    return layer
end

local function Acquire(p, kind, depth)
    local layer = Layer(p, depth)
    local pool = p.pool[kind]
    for _, obj in ipairs(pool) do
        if not obj.used then
            obj.used = true
            obj:SetParent(layer)
            obj:Show()
            return obj
        end
    end
    local obj
    if kind == "FontString" then
        obj = layer:CreateFontString(nil, "ARTWORK")
    else
        obj = layer:CreateTexture(nil, "ARTWORK")
    end
    obj.used = true
    pool[#pool + 1] = obj
    return obj
end

local function ReleasePanels()
    for _, p in ipairs(panels) do
        for _, pool in pairs(p.pool) do
            for _, obj in ipairs(pool) do
                obj.used = nil
                obj:Hide()
                obj:ClearAllPoints()
            end
        end
        wipe(p.items)
        p:Hide()
    end
    frozen = false
end

-- Rect of a frame or region in the tooltip's units (absolute).
local function RectIn(r, ttScale)
    local ok, l, b, w, h = pcall(function()
        local l, b, w, h = r:GetRect()
        if not l or IsSecret(l) or IsSecret(b) or IsSecret(w) or IsSecret(h) then return end
        local scaled = r.GetEffectiveScale and r or r:GetParent()
        local k = scaled:GetEffectiveScale() / ttScale
        return l * k, b * k, w * k, h * k
    end)
    if ok and l and w > 0.5 and h > 0.5 then return l, b, w, h end
end

local function Visible(r)
    local ok, v = pcall(r.IsVisible, r)
    return ok and v == true
end

local function FrameOwner(f, inherited, inheritedHow)
    local r = Resolve(f)
    if r and r.owner and (r.owner ~= BLIZZ or r.strong) then return r.owner, r.how end
    return inherited, inheritedHow
end

-- Collects what to copy: { kind, src, l, b, w, h, depth, owner, how, label }.
local function Gather(frame, depth, owner, how, ttScale, lineMap, out, seen)
    if depth > 6 or seen[frame] then return end
    seen[frame] = true
    local fl, fb, fw, fh = RectIn(frame, ttScale)
    if fl then
        out[#out + 1] = { kind = "Hit", l = fl, b = fb, w = fw, h = fh, depth = depth,
            owner = owner, how = how, label = FrameLabel(frame) }
    end
    for _, r in ipairs({ frame:GetRegions() }) do
        local t = r.GetObjectType and r:GetObjectType()
        if (t == "FontString" or t == "Texture") and Visible(r) then
            local l, b, w, h = RectIn(r, ttScale)
            if l then
                local e = { kind = t, src = r, l = l, b = b, w = w, h = h, depth = depth, owner = owner, how = how }
                if t == "FontString" then
                    local txt = r:GetText()
                    if txt == nil or (not IsSecret(txt) and txt == "") then
                        e = nil
                    else
                        e.label = IsSecret(txt) and "\"...\"" or ("\"" .. Short(txt:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""), 40) .. "\"")
                        local rec = lineMap[r]
                        if rec then
                            e.owner, e.how = rec, L.HOW_LINE
                        elseif rec == false then
                            e.owner, e.how = nil, L.HOW_UNRECORDED
                        end
                    end
                else
                    e.label = L.TEXTURE
                end
                if e then out[#out + 1] = e end
            end
        end
    end
    for _, child in ipairs({ frame:GetChildren() }) do
        if not ourFrames[child] and not Call(child, "IsForbidden") and Visible(child) then
            local o, hw = FrameOwner(child, owner, how)
            Gather(child, depth + 1, o, hw, ttScale, lineMap, out, seen)
        end
    end
end

local function CopyElement(p, e, ox, oy)
    if e.kind == "Hit" then
        local hit = Acquire(p, "Texture", e.depth)
        hit:SetColorTexture(0, 0, 0, 0)
        hit:SetDrawLayer("BACKGROUND")
        hit:SetPoint("BOTTOMLEFT", p, "BOTTOMLEFT", e.l - ox, e.b - oy)
        hit:SetSize(e.w, e.h)
        return hit
    end
    local src, c = e.src, Acquire(p, e.kind, e.depth)
    local scaled = src.GetEffectiveScale and src or src:GetParent()
    local k = scaled:GetEffectiveScale() / p.ttScale
    c:SetPoint("BOTTOMLEFT", p, "BOTTOMLEFT", e.l - ox, e.b - oy)
    c:SetSize(e.w, e.h)
    pcall(c.SetDrawLayer, c, src:GetDrawLayer())
    if e.kind == "FontString" then
        local font, size, flags = src:GetFont()
        if font then
            c:SetFont(font, size * k, flags)
        else
            c:SetFontObject(src:GetFontObject() or GameTooltipText)
        end
        pcall(c.SetTextColor, c, src:GetTextColor())
        pcall(c.SetShadowOffset, c, src:GetShadowOffset())
        pcall(c.SetShadowColor, c, src:GetShadowColor())
        pcall(c.SetJustifyH, c, src:GetJustifyH())
        pcall(c.SetJustifyV, c, src:GetJustifyV())
        pcall(c.SetSpacing, c, (src:GetSpacing() or 0) * k)
        if not pcall(c.SetText, c, src:GetText()) then c:SetText("?") end
    else
        local atlas = src:GetAtlas()
        if atlas and not IsSecret(atlas) then
            c:SetAtlas(atlas)
        else
            local tex = src:GetTexture()
            if tex == nil then c:Hide() return end
            if not pcall(c.SetTexture, c, tex) then c:Hide() return end
        end
        pcall(c.SetTexCoord, c, src:GetTexCoord())
        pcall(c.SetVertexColor, c, src:GetVertexColor())
        pcall(c.SetAlpha, c, src:GetAlpha())
        pcall(c.SetBlendMode, c, src:GetBlendMode())
        pcall(c.SetDesaturated, c, src:IsDesaturated())
    end
    return c
end

local function Freeze(tt)
    local ttScale = tt:GetEffectiveScale()
    local items, seen = {}, {}
    local ttOwner = FrameOwner(tt, BLIZZ, L.HOW_GLOBAL)
    Gather(tt, 1, ttOwner, L.HOW_INFRAME, ttScale, LineMap(tt), items, seen)
    -- Frames that aren't children of the tooltip but are anchored to it.
    local f = EnumerateFrames()
    while f do
        if not seen[f] and not ourFrames[f] then
            local ok, attached = pcall(function()
                if f:IsForbidden() or not f:IsVisible() then return false end
                for i = 1, f:GetNumPoints() do
                    local _, rel = f:GetPoint(i)
                    if rel == tt then return true end
                end
                return false
            end)
            if ok and attached then
                local o, hw = FrameOwner(f, nil, nil)
                Gather(f, 2, o, hw or L.HOW_INFRAME, ttScale, {}, items, seen)
            end
        end
        f = EnumerateFrames(f)
    end
    local tl, tb, tw, th = RectIn(tt, ttScale)
    if not tl then return end
    local minX, minY, maxX, maxY = tl, tb, tl + tw, tb + th
    for _, e in ipairs(items) do
        minX, minY = math.min(minX, e.l), math.min(minY, e.b)
        maxX, maxY = math.max(maxX, e.l + e.w), math.max(maxY, e.b + e.h)
    end

    local p
    for _, cand in ipairs(panels) do
        if not cand:IsShown() then p = cand break end
    end
    p = p or NewPanel()
    p.ttScale = ttScale
    p:SetScale(ttScale / UIParent:GetEffectiveScale())
    p:ClearAllPoints()
    p:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", minX, minY)
    p:SetSize(maxX - minX, maxY - minY)
    p.bg:ClearAllPoints()
    p.bg:SetPoint("BOTTOMLEFT", p, "BOTTOMLEFT", tl - minX, tb - minY)
    p.bg:SetSize(tw, th)
    for _, e in ipairs(items) do
        local ok, obj = pcall(CopyElement, p, e, minX, minY)
        if ok and obj then
            e.obj, e.area, e.src = obj, e.w * e.h, nil
            p.items[#p.items + 1] = e
        end
    end
    p:Show()
    frozen = true
end

local function FreezeTooltips()
    for _, name in ipairs(TOOLTIPS) do
        local tt = _G[name]
        if tt and tt:IsShown() and name ~= "ItemRefTooltip" then
            pcall(Freeze, tt)
        end
    end
    if not frozen then print(C_ADDON .. L.TITLE .. "|r " .. L.NO_TOOLTIP) end
end

-- The copied element under the cursor (smallest one), if any.
local function FrozenHovered()
    if not frozen then return end
    for _, p in ipairs(panels) do
        if p:IsShown() and p:IsMouseOver() then
            local best
            for _, e in ipairs(p.items) do
                if e.obj:IsMouseOver() and (not best or e.area < best.area
                    or (e.area == best.area and e.depth > best.depth)) then
                    best = e
                end
            end
            return best or p.items[1]
        end
    end
end

--------------------------------------------------------------------------------
-- Box contents
--------------------------------------------------------------------------------

local current = {} -- last result, for Shift printing

local function Footer(lines)
    if frozen then
        lines[#lines + 1] = C_GREY .. L.FOOTER_FROZEN .. "|r"
    else
        lines[#lines + 1] = C_GREY .. L.FOOTER .. "|r"
    end
    text:SetText(table.concat(lines, "\n"))
    box:SetSize(text:GetStringWidth() + 20, text:GetStringHeight() + 16)
end

local function RenderFrozen(e)
    local lines = { C_LABEL .. L.TITLE .. "|r  " .. C_ADDON .. L.FROZEN .. "|r" }
    if e.owner then
        lines[#lines + 1] = C_LABEL .. L.ADDON .. ":|r " .. OwnerText(e.owner)
        current.owner = e.owner == BLIZZ and L.BLIZZARD or e.owner
    else
        lines[#lines + 1] = C_LABEL .. L.ADDON .. ":|r " .. C_GREY .. L.UNKNOWN .. "|r"
        current.owner = L.UNKNOWN
    end
    if e.how then lines[#lines + 1] = C_LABEL .. L.HOW .. ":|r " .. e.how end
    current.label = e.label or "?"
    lines[#lines + 1] = C_LABEL .. L.ELEMENT .. ":|r " .. current.label
    PlaceOutline(e.obj)
    Footer(lines)
end

local function Render(frame)
    local lines = { C_LABEL .. L.TITLE .. "|r" }
    current.owner, current.label = nil, nil
    if not frame then
        lines[#lines + 1] = C_GREY .. L.NOTHING .. "|r"
        outline:Hide()
    else
        local answer, chain, container = Inspect(frame)
        if answer and answer.forbidden then
            lines[#lines + 1] = C_LABEL .. L.ADDON .. ":|r " .. C_BLIZZ .. L.FORBIDDEN .. "|r"
            current.owner = L.FORBIDDEN
        elseif answer and answer.owner then
            lines[#lines + 1] = C_LABEL .. L.ADDON .. ":|r " .. OwnerText(answer.owner)
            current.owner = answer.owner == BLIZZ and L.BLIZZARD or answer.owner
            if container then
                lines[#lines + 1] = C_LABEL .. L.IN .. ":|r " .. OwnerText(container)
                current.owner = current.owner .. " / " .. L.IN .. " " .. container
            end
            if answer.modified then
                lines[#lines + 1] = C_LABEL .. L.MODIFIED .. ":|r " .. C_ADDON .. Short(answer.modified, 50) .. "|r"
            end
            lines[#lines + 1] = C_LABEL .. L.HOW .. ":|r " .. answer.how .. C_GREY .. "  (" .. answer.label .. ")|r"
        else
            lines[#lines + 1] = C_LABEL .. L.ADDON .. ":|r " .. C_GREY .. L.UNKNOWN .. "|r"
            current.owner = L.UNKNOWN
        end
        current.label = FrameLabel(frame)
        lines[#lines + 1] = C_LABEL .. L.FRAME .. ":|r " .. current.label
        if #chain > 1 then
            lines[#lines + 1] = C_LABEL .. L.PARENTS .. ":|r"
            for i = 2, math.min(#chain, 7) do
                local r = chain[i]
                local who = r.owner and (r.owner == BLIZZ and C_BLIZZ .. "Blizzard|r" or C_ADDON .. r.owner .. "|r")
                    or (r.forbidden and C_BLIZZ .. "-|r") or C_GREY .. "?|r"
                lines[#lines + 1] = C_GREY .. "  " .. Short(r.label, 45) .. " - |r" .. who
            end
        end
        PlaceOutline(frame)
    end
    local tip = GameTooltip
    if not frozen and tip and tip:IsShown() then
        lines[#lines + 1] = C_ADDON .. L.HINT_FREEZE .. "|r"
    end
    Footer(lines)
end

local function FollowCursor()
    local x, y = GetCursorPosition()
    local s = UIParent:GetEffectiveScale()
    x, y = x / s, y / s
    local w = box:GetWidth()
    local sw = UIParent:GetWidth()
    box:ClearAllPoints()
    if x + 24 + w > sw then
        box:SetPoint("TOPRIGHT", UIParent, "BOTTOMLEFT", x - 16, y - 20)
    else
        box:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x + 24, y - 20)
    end
end

local elapsedSince, lastTarget, shiftWas, ctrlWas, tipWas = 0, false, false, false, false
box:SetScript("OnUpdate", function(_, elapsed)
    FollowCursor()

    local ctrl = IsControlKeyDown()
    if ctrl and not ctrlWas then
        if frozen then
            ReleasePanels()
        else
            FreezeTooltips()
        end
        lastTarget, elapsedSince = false, 1
    end
    ctrlWas = ctrl

    elapsedSince = elapsedSince + elapsed
    if elapsedSince >= 0.08 then
        elapsedSince = 0
        local e = FrozenHovered()
        if e then
            if e ~= lastTarget then
                lastTarget = e
                RenderFrozen(e)
            end
        else
            local f = GetHovered()
            local tip = GameTooltip:IsShown()
            if f ~= lastTarget or tip ~= tipWas then
                lastTarget, tipWas = f, tip
                Render(f)
            end
        end
    end

    local shift = IsShiftKeyDown()
    if shift and not shiftWas and current.label then
        print(C_ADDON .. L.TITLE .. "|r " .. (current.owner or L.UNKNOWN) .. C_GREY .. "  - " .. current.label .. "|r")
    end
    shiftWas = shift
end)

box:SetScript("OnShow", function()
    if not addonList then BuildAddonList() end
    HookTooltips()
    recording = true
    lastTarget, lastScanX, elapsedSince = false, nil, 1
    shiftWas, ctrlWas = IsShiftKeyDown(), IsControlKeyDown()
    print(C_ADDON .. L.TITLE .. "|r " .. L.ON)
end)
box:SetScript("OnHide", function()
    recording = false
    ReleasePanels()
    outline:Hide()
    print(C_ADDON .. L.TITLE .. "|r " .. L.OFF)
end)

--------------------------------------------------------------------------------
-- Minimap button
--------------------------------------------------------------------------------

local ICON = "Interface\\AddOns\\" .. ADDON .. "\\Icon"
local mmButton

local function PlaceButton()
    local angle = math.rad(WhichAddonDB.angle or 160)
    local r = (Minimap:GetWidth() / 2) + 5
    mmButton:ClearAllPoints()
    mmButton:SetPoint("CENTER", Minimap, "CENTER", math.cos(angle) * r, math.sin(angle) * r)
end

local function DragButton()
    local mx, my = Minimap:GetCenter()
    local cx, cy = GetCursorPosition()
    local scale = Minimap:GetEffectiveScale()
    WhichAddonDB.angle = math.deg(math.atan2(cy / scale - my, cx / scale - mx)) % 360
    PlaceButton()
end

local function CreateMinimapButton()
    if mmButton or not Minimap then return end
    mmButton = CreateFrame("Button", "WhichAddon_MinimapButton", Minimap)
    mmButton:SetSize(31, 31)
    mmButton:SetFrameStrata("MEDIUM")
    mmButton:SetFrameLevel(8)
    mmButton:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    mmButton:RegisterForDrag("LeftButton")
    mmButton:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")

    local background = mmButton:CreateTexture(nil, "BACKGROUND")
    background:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
    background:SetSize(20, 20)
    background:SetPoint("TOPLEFT", 7, -5)

    local icon = mmButton:CreateTexture(nil, "ARTWORK")
    icon:SetTexture(ICON)
    icon:SetSize(19, 19)
    icon:SetPoint("TOPLEFT", 6, -5)
    mmButton.icon = icon

    local border = mmButton:CreateTexture(nil, "OVERLAY")
    border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    border:SetSize(53, 53)
    border:SetPoint("TOPLEFT")

    mmButton:SetScript("OnClick", function() WhichAddon_Toggle() end)
    mmButton:SetScript("OnDragStart", function(self) self:SetScript("OnUpdate", DragButton) end)
    mmButton:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
    mmButton:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:AddLine(L.TITLE)
        GameTooltip:AddLine(L.BUTTON_TIP, 1, 1, 1, true)
        GameTooltip:Show()
    end)
    mmButton:SetScript("OnLeave", function() GameTooltip:Hide() end)

    PlaceButton()
    mmButton:SetShown(not WhichAddonDB.hideButton)
end

--------------------------------------------------------------------------------
-- Entry points
--------------------------------------------------------------------------------

function WhichAddon_Toggle()
    box:SetShown(not box:IsShown())
end

SLASH_WHICHADDON1 = "/quel"
SLASH_WHICHADDON2 = "/whichaddon"
SlashCmdList.WHICHADDON = function(msg)
    msg = (msg or ""):lower():match("^%s*(.-)%s*$")
    if msg == "bouton" or msg == "button" then
        WhichAddonDB.hideButton = not WhichAddonDB.hideButton
        if mmButton then mmButton:SetShown(not WhichAddonDB.hideButton) end
        return
    end
    WhichAddon_Toggle()
end

local events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:RegisterEvent("PLAYER_LOGIN")
events:SetScript("OnEvent", function(_, event, name)
    if event == "PLAYER_LOGIN" then
        WhichAddonDB = WhichAddonDB or {}
        CreateMinimapButton()
        HookTooltips()
        return
    end
    addonList = nil -- rebuilt on next use (load-on-demand addons appear)
end)
