--------------------------------------------------------------------------------
-- Craft Bench — OneForAll bridge
--------------------------------------------------------------------------------

local ADDON, ns = ...
local CB = ns.CB
local L = CB.L
local FR = CB.FR
local U = ns.UI
local T = U.T
local db -- CraftBenchDB, set on login
U.dbHooks[#U.dbHooks + 1] = function(v) db = v end

--------------------------------------------------------------------------------
-- OneForAll bridge: a button on its Skill-up assistant page sends the planned
-- recipes and their number of crafts to the bench. OneForAll's files are not
-- changed: we wrap two functions of its global table at login, one to remember
-- the last plan it worked out, one to add our button when it builds the page.
--------------------------------------------------------------------------------

local ofaPlan, ofaProf
local OFA_PROF = { Tailoring = 197, Alchemy = 171, Blacksmithing = 164, Enchanting = 333,
    Engineering = 202, Leatherworking = 165, Cooking = 185, ["First Aid"] = 129 }

local function Say(msg) print("|cff4fb5ff" .. L.TITLE .. "|r : " .. msg) end

local function PushOneForAll()
    local plan = ofaPlan
    if not (plan and plan.steps) then Say(T.OFA_NOPLAN) return end
    if not CB.LoadRecipes() then return end
    local profID = OFA_PROF[ofaProf or plan.prof]
    local crafts, order, unknown = {}, {}, 0
    for _, st in ipairs(plan.steps) do
        local r = st.r
        if st.kind == "craft" and type(r) == "table" and (st.safe or 0) > 0 then
            local rec = r.s and CB.recipes[r.s]
            if not rec and r.i then
                for _, m in ipairs(CB.makers[r.i] or {}) do
                    if not profID or m.prof == profID then rec = m; break end
                end
            end
            if rec then
                if not crafts[rec.id] then order[#order + 1] = rec end
                crafts[rec.id] = (crafts[rec.id] or 0) + st.safe
            else
                unknown = unknown + 1
            end
        end
    end
    if #order == 0 then Say(T.OFA_NOPLAN) return end
    -- mode "replace": the bench list is emptied first; "add": quantities add up
    local function apply(mode)
        if mode == "replace" then wipe(db.list) end
        for _, rec in ipairs(order) do
            local qty, found = crafts[rec.id] * (rec.min or 1), false
            for _, e in ipairs(db.list) do
                if e.id == rec.id then e.qty = e.qty + qty; e.ex = nil; found = true end
            end
            if not found then table.insert(db.list, { id = rec.id, qty = qty }) end
        end
        Say(T.OFA_DONE:format(#order) .. (unknown > 0 and (" " .. T.OFA_UNKNOWN:format(unknown)) or ""))
        U.Build()
        if profID and CB.byProf[profID] then db.prof = profID end
        U.SetProf(db.prof)
        U.frame:Show()
        U.SetPage(1)
    end
    if #db.list == 0 then apply("add") return end
    StaticPopupDialogs.CRAFTBENCH_OFA = StaticPopupDialogs.CRAFTBENCH_OFA or {
        button1 = T.OFA_REPLACE, button3 = T.OFA_ADD, button2 = CANCEL,
        timeout = 0, whileDead = true, hideOnEscape = true, preferredIndex = 3,
    }
    local d = StaticPopupDialogs.CRAFTBENCH_OFA
    d.text = T.OFA_ASK:format(#order, #db.list)
    d.OnAccept = function() apply("replace") end
    d.OnAlt = function() apply("add") end
    StaticPopup_Show("CRAFTBENCH_OFA")
end

local function AddOneForAllButton(page, UIt)
    local b
    if type(UIt.GoldButton) == "function" then
        local ok, btn = pcall(UIt.GoldButton, page, T.OFA_BTN, 190, 22, nil, 12)
        if ok then b = btn end
    end
    if not b then
        b = CreateFrame("Button", nil, page, "UIPanelButtonTemplate")
        b:SetSize(190, 22)
        b:SetText(T.OFA_BTN)
    end
    b:SetPoint("TOPRIGHT", page, "TOPRIGHT", -10, -230)
    b:SetScript("OnClick", PushOneForAll)
    b:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
        GameTooltip:AddLine(L.TITLE, 0.31, 0.71, 1)
        GameTooltip:AddLine(T.OFA_TIP, 1, 1, 1, true)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
end

local ofaHooked
function CB.HookOneForAll()
    if ofaHooked then return end
    local ofa = rawget(_G, "OneForAll")
    local SU = type(ofa) == "table" and ofa.SkillUp
    local UIt = type(ofa) == "table" and ofa.UI
    if not (type(SU) == "table" and type(SU.Plan) == "function" and type(UIt) == "table" and type(UIt.CreateSkillUpPage) == "function") then return end
    ofaHooked = true
    local origPlan = SU.Plan
    SU.Plan = function(prof, ...)
        local res = { origPlan(prof, ...) }
        if type(res[1]) == "table" then ofaPlan, ofaProf = res[1], prof end
        return unpack(res)
    end
    local origCreate = UIt.CreateSkillUpPage
    UIt.CreateSkillUpPage = function(...)
        local page = origCreate(...)
        if page then pcall(AddOneForAllButton, page, UIt) end
        return page
    end
end

