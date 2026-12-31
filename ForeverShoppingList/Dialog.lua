-- The small text window: a list's name, a text to import, a list to copy.
-- One for each look (DaylightUI's or Blizzard's), made the first time.

local _, ns = ...
local T = ns.T

local made = {}

local function build(daylight)
    local f = CreateFrame("Frame", daylight and "ForeverShoppingListDialogDUI" or "ForeverShoppingListDialog", UIParent,
        not daylight and "BasicFrameTemplateWithInset" or nil)
    f:SetFrameStrata("DIALOG")
    f:SetToplevel(true)
    f:EnableMouse(true)
    f:SetPoint("CENTER", 0, 80)
    f:Hide()
    tinsert(UISpecialFrames, f:GetName())

    local API = daylight and DaylightUI.API
    if API then
        f.title = API.Text(f, "head")
        f.title:SetPoint("TOPLEFT", 16, -14)
        f.help = API.Text(f, "small")
        local close = API.Close(f, function() f:Hide() end)
        close:SetPoint("TOPRIGHT", -8, -8)
        f.ok = API.Button(f, T.OK, 26)
        f.line = API.Input(f, {})
        f.well = CreateFrame("Frame", nil, f)
        local bg = f.well:CreateTexture(nil, "BACKGROUND")
        bg:SetAllPoints()
        bg:SetColorTexture(0, 0, 0, 0.25)
    else
        f.title = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        f.title:SetPoint("TOP", 0, -5)
        f.help = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        f.ok = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
        f.ok:SetHeight(24)
        f.ok:SetText(T.OK)
        f.line = CreateFrame("EditBox", nil, f, "InputBoxTemplate")
        f.line:SetHeight(24)
        f.line:SetAutoFocus(false)
        f.well = CreateFrame("Frame", nil, f)
    end
    f.help:SetPoint("TOPLEFT", 16, -40)
    f.ok:SetWidth(120)
    f.ok:SetPoint("BOTTOM", 0, 14)
    f.line:SetPoint("TOPLEFT", 20, -60)
    f.line:SetPoint("TOPRIGHT", -20, -60)
    f.well:SetPoint("TOPLEFT", 16, -60)
    f.well:SetPoint("BOTTOMRIGHT", -16, 50)

    local sf = CreateFrame("ScrollFrame", nil, f.well)
    sf:SetPoint("TOPLEFT", 6, -6)
    sf:SetPoint("BOTTOMRIGHT", -6, 6)
    local e = CreateFrame("EditBox", nil, sf)
    e:SetMultiLine(true)
    e:SetAutoFocus(false)
    e:SetFontObject("ChatFontNormal")
    e:SetWidth(380)
    sf:SetScrollChild(e)
    sf:EnableMouseWheel(true)
    sf:SetScript("OnMouseWheel", function(self, delta)
        self:SetVerticalScroll(math.max(0, math.min(self:GetVerticalScrollRange(), self:GetVerticalScroll() - delta * 30)))
    end)
    f.well:EnableMouse(true)
    f.well:SetScript("OnMouseDown", function() e:SetFocus() end)
    f.text = e

    local function accept()
        local fn, box = f.onOk, f.multi and f.text or f.line
        local text = box:GetText()
        f:Hide()
        if fn then fn(text) end
    end
    f.ok:SetScript("OnClick", accept)
    f.line:SetScript("OnEnterPressed", accept)
    f.line:SetScript("OnEscapePressed", function() f:Hide() end)
    e:SetScript("OnEscapePressed", function() f:Hide() end)
    return f
end

-- opts: title, help, text, multi (several lines), copy (only to be copied),
-- onOk(text).
function ns.Dialog(daylight, opts)
    local key = daylight and "daylight" or "blizzard"
    local f = made[key]
    if not f then f = build(daylight); made[key] = f end
    f.multi, f.onOk = opts.multi, opts.onOk
    f:SetSize(opts.multi and 430 or 340, opts.multi and 340 or 136)
    if daylight then DaylightUI.API.Skin(f, { window = true }) end
    f.title:SetText(opts.title or "")
    f.help:SetText(opts.help or "")
    f.line:SetShown(not opts.multi)
    f.well:SetShown(opts.multi == true)
    if f.ok.SetText and not daylight then f.ok:SetText(opts.copy and T.CLOSE or T.OK)
    elseif f.ok.text then f.ok.text:SetText(opts.copy and T.CLOSE or T.OK) end
    f:Show()
    local box = opts.multi and f.text or f.line
    box:SetText(opts.text or "")
    box:SetFocus()
    if opts.text then box:HighlightText() end
end

function ns.AskNewList(daylight, recurring)
    ns.Dialog(daylight, { title = recurring and T.NEW_RECURRING or T.NEW_LIST, help = T.LIST_NAME, onOk = function(text)
        if ns.Trim(text) ~= "" then ns.AddList(text, recurring) end
    end })
end

function ns.AskRename(daylight, i)
    local list = ns.Lists()[i]
    if not list then return end
    ns.Dialog(daylight, { title = T.RENAME, help = T.LIST_NAME, text = list.name, onOk = function(text)
        ns.RenameList(i, text)
    end })
end

function ns.AskImport(daylight)
    ns.Dialog(daylight, { title = T.IMPORT_TEXT, help = T.IMPORT_HELP, multi = true, onOk = ns.Import })
end

function ns.ShowExport(daylight, i)
    ns.Dialog(daylight, { title = T.EXPORT, help = T.EXPORT_HELP, multi = true, copy = true,
        text = ns.Export(ns.Lists()[i or ns.Current()]) })
end
