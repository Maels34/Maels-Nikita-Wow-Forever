--------------------------------------------------------------------------------
-- Craft Bench — page 1: the bench (craft cards, crafting tree, shopping list)
--------------------------------------------------------------------------------

local ADDON, ns = ...
local CB = ns.CB
local L = CB.L
local FR = CB.FR
local U = ns.UI
local T = U.T
local db -- CraftBenchDB, set on login
U.dbHooks[#U.dbHooks + 1] = function(v) db = v end
local Money, GuildKnowers, Text, CrossButton, Btn, StockText = U.Money, U.GuildKnowers, U.Text, U.CrossButton, U.Btn, U.StockText
local StockTip, StockButton, ItemTip, IconButton, Scroll, Pool = U.StockTip, U.StockButton, U.ItemTip, U.IconButton, U.Scroll, U.Pool
local Panel, Header, EditPrice, bench = U.Panel, U.Header, U.EditPrice, U.bench

--------------------------------------------------------------------------------
-- Page 1: bench (craft list + shopping list)
--------------------------------------------------------------------------------

-- returns two texts: "Revente HV ×18 : 3po 60pa (après taxe 5 %)" and "Bénéfice : +1po 20pa"
local function ResaleLine(itemID, qty, cost, costMissing)
    if itemID and itemID < 0 then return "|cff9d9d9d" .. T.AH_SELL .. " : " .. T.NO_ITEM .. "|r", "" end
    local p, net = CB.Resale(itemID)
    if not p then return "|cff9d9d9d" .. T.AH_SELL .. " : " .. T.NO_AH .. "|r", "" end
    local gain = net * qty - cost
    local g = GetMoneyString(math.floor(math.abs(gain) + 0.5), true)
    local gtxt = gain >= 0 and ("|cff5fe04a+" .. g .. "|r") or ("|cffff5b3a-" .. g .. "|r")
    if costMissing then gtxt = gtxt .. " |cffff5b3a?|r" end
    local age = CB.AuctionAge(itemID)
    return "|cffb0a080" .. T.AH_SELL .. (qty > 1 and (" ×" .. qty) or "") .. " :|r " .. Money(net * qty)
        .. " |cff9d9d9d(" .. T.CUT .. (age and age > 0 and (", " .. T.AGE:format(age)) or "") .. ")|r"
, "|cffb0a080" .. T.PROFIT .. " :|r " .. gtxt
end

local NODE_TAG = {
    craft = "|cff3d9cff%s ×%d|r", stock = "|cff5fe04a%s|r", vendor = "|cffe8b437%s|r", ah = "|cff9d9d9d%s|r", manual = "|cffb65cff%s|r",
}

-- Tooltip: where the recipe is learned and what its pattern costs
local SRC_TYPES = FR and { trainer = "Maître de métier", vendor = "Marchand", drop = "Butin", quest = "Quête", world = "Butin (monde)", reputation = "Réputation", fishing = "Pêche", container = "Coffre / objet" }
    or { trainer = "Trainer", vendor = "Vendor", drop = "Drop", quest = "Quest", world = "World drop", reputation = "Reputation", fishing = "Fishing", container = "Container" }
local function RecipeSourceTip(owner, rec)
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    GameTooltip:AddLine(CB.ColorName(rec.out))
    local who = CB.KnownBy(rec.id)
    if #who > 0 then GameTooltip:AddLine(T.KNOWN .. " : " .. table.concat(who, ", "), 0.37, 0.88, 0.29) end
    local src = CB.RecipeSource(rec)
    if not src then
        GameTooltip:AddLine(T.SRC_NONE, 0.6, 0.6, 0.6)
        GameTooltip:Show()
        return
    end
    GameTooltip:AddLine(" ")
    GameTooltip:AddDoubleLine(T.SRC_WHERE, SRC_TYPES[src.type or ""] or (src.type or "?"), 1, 0.82, 0, 1, 1, 1)
    if #src.trainers > 0 then
        if src.fee then GameTooltip:AddDoubleLine("  " .. T.SRC_FEE, src.fee, 0.7, 0.7, 0.7, 1, 1, 1) end
        for _, v in ipairs(src.trainers) do
            local where = v.zone and (v.zone .. (v.x and string.format(" (%.1f, %.1f)", v.x, v.y) or "")) or T.SRC_NOWHERE
            GameTooltip:AddDoubleLine("  " .. v.name, where, 1, 1, 1, 0.7, 0.7, 0.7)
        end
    elseif src.summary and src.summary ~= "" then
        GameTooltip:AddLine(src.summary, 0.8, 0.8, 0.8, true)
    end
    for _, v in ipairs(src.vendors) do
        local where = v.zone and (v.zone .. (v.x and string.format(" (%.1f, %.1f)", v.x, v.y) or "")) or ""
        GameTooltip:AddDoubleLine("  " .. v.name .. (v.faction and (" |cff9d9d9d(" .. v.faction .. ")|r") or ""), where, 1, 1, 1, 0.7, 0.7, 0.7)
        if v.cost and v.cost > 0 then GameTooltip:AddDoubleLine("    " .. T.SRC_VENDOR_COST, GetMoneyString(v.cost, true), 0.7, 0.7, 0.7, 1, 1, 1) end
        if v.favor then GameTooltip:AddDoubleLine("    " .. T.SRC_VENDOR_COST, T.MISS_FAVOR:format(v.favor), 0.7, 0.7, 0.7, 1, 1, 1) end
    end
    for _, pid in ipairs(src.patterns) do
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine(T.SRC_PATTERN .. " : " .. CB.ColorName(pid))
        local ah = CB.AuctionPrice(pid)
        if ah then
            local age = CB.AuctionAge(pid)
            GameTooltip:AddDoubleLine("  " .. T.SRC_AH, GetMoneyString(ah, true), 0.7, 0.7, 0.7, 1, 1, 1)
            if age then GameTooltip:AddLine("  |cff9d9d9d" .. (age == 0 and T.AGE0 or T.AGE:format(age)) .. "|r") end
        else
            GameTooltip:AddLine("  " .. T.SRC_AH_NONE, 0.6, 0.6, 0.6)
        end
        if C_Item and C_Item.RequestLoadItemDataByID then C_Item.RequestLoadItemDataByID(pid) end
    end
    if not CB.KnownHere(rec) or CB.HasBuyList() then GameTooltip:AddLine(" ") end
    if not CB.KnownHere(rec) then GameTooltip:AddLine(T.PIN_TIP, 0.31, 0.71, 1) end
    if CB.HasBuyList() then GameTooltip:AddLine(T.BUY_TIP_REC, 0.31, 0.71, 1) end
    GameTooltip:Show()
end

local function MakeCraftRow(parent)
    local r = CreateFrame("Frame", nil, parent)
    r:SetSize(404, 146)
    r.bg = r:CreateTexture(nil, "BACKGROUND")
    r.bg:SetAllPoints()
    r.bg:SetColorTexture(1, 0.85, 0.5, 0.06)
    -- left strip: can this character craft it now (green), known but short of
    -- materials (yellow), not known (red), not checked yet (grey)
    r.strip = r:CreateTexture(nil, "ARTWORK")
    r.strip:SetPoint("TOPLEFT"); r.strip:SetPoint("BOTTOMLEFT"); r.strip:SetWidth(3)
    r.icon = IconButton(r, 38)
    r.icon:SetPoint("TOPLEFT", 4, -4)
    r.name = Text(r, "GameFontNormal")
    r.name:SetPoint("TOPLEFT", 48, -5)
    r.name:SetWidth(200)
    -- hover zone over the name and the line below it: where to learn the recipe
    r.srcHover = CreateFrame("Button", nil, r)
    r.srcHover:SetPoint("TOPLEFT", 46, -3)
    r.srcHover:SetSize(300, 32)
    r.srcHover:SetScript("OnLeave", function() GameTooltip:Hide() end)
    r.srcHover:SetScript("OnClick", function() if r.icon.chatRecipe then CB.RecipeClick(r.icon.chatRecipe()) end end)
    r.sub = Text(r, "GameFontHighlightSmall")
    r.sub:SetPoint("TOPLEFT", 48, -21)
    r.sub:SetWidth(340)
    r.sub:SetTextColor(0.75, 0.68, 0.55)
    r.sub2 = Text(r, "GameFontHighlightSmall")
    r.sub2:SetPoint("TOPLEFT", 48, -35)
    r.sub2:SetWidth(340)
    r.sub2:SetTextColor(0.75, 0.68, 0.55)
    r.del = CrossButton(r, 24)
    r.del:SetSize(24, 24)
    r.del:SetPoint("TOPRIGHT", 0, 0)
    r.cost = Text(r, "GameFontHighlight")
    r.cost:SetPoint("TOPLEFT", 48, -79)
    r.cost:SetWidth(230)
    r.total = Text(r, "GameFontHighlightSmall")
    r.total:SetPoint("TOPLEFT", 48, -97)
    r.total:SetWidth(230)
    r.make = Btn(r, T.MAKE, 116, 22)
    r.make:SetPoint("TOPRIGHT", -8, -76)
    r.make:HookScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP"); GameTooltip:AddLine(T.MAKE_TIP, 1, 1, 1, true); GameTooltip:Show()
    end)
    r.make:HookScript("OnLeave", function() GameTooltip:Hide() end)
    r.status = Text(r, "GameFontHighlightSmall", "RIGHT")
    r.status:SetPoint("TOPRIGHT", -30, -7) -- on the name line, left of the remove cross
    r.status:SetWidth(140)
    r.resale = Text(r, "GameFontHighlightSmall")
    r.resale:SetPoint("TOPLEFT", 48, -113)
    r.resale:SetWidth(350)
    r.profit = Text(r, "GameFontHighlight")
    r.profit:SetPoint("TOPLEFT", 48, -129)
    r.profit:SetWidth(350)
    r.minus = Btn(r, "-", 22, 20)
    r.minus:SetPoint("TOPLEFT", 48, -54)
    r.qty = CreateFrame("EditBox", nil, r, "InputBoxTemplate")
    r.qty:SetSize(38, 18)
    r.qty:SetPoint("LEFT", r.minus, "RIGHT", 8, 0)
    r.qty:SetAutoFocus(false)
    r.qty:SetNumeric(true)
    r.qty:SetJustifyH("CENTER")
    r.plus = Btn(r, "+", 22, 20)
    r.plus:SetPoint("LEFT", r.qty, "RIGHT", 4, 0)
    r.tree = Btn(r, T.TREE, 70, 20)
    r.tree:SetPoint("LEFT", r.plus, "RIGHT", 10, 0)
    r.cmp = Btn(r, T.CMP, 84, 20)
    r.cmp:SetPoint("LEFT", r.tree, "RIGHT", 4, 0)
    r.track = Btn(r, T.TRACK, 70, 20)
    r.track:SetPoint("LEFT", r.cmp, "RIGHT", 4, 0)
    r.guild = CreateFrame("Button", nil, r)
    r.guild:SetSize(170, 14)
    r.guild:SetPoint("TOPRIGHT", -8, -35)
    r.guild.text = Text(r.guild, "GameFontHighlightSmall", "RIGHT")
    r.guild.text:SetAllPoints()
    r.guild:SetScript("OnLeave", function() GameTooltip:Hide() end)
    return r
end

local function MakeNodeRow(parent)
    local r = CreateFrame("Frame", nil, parent)
    r:SetSize(404, 20)
    r.icon = IconButton(r, 16)
    r.text = Text(r, "GameFontHighlightSmall")
    -- the name acts like the icon: tooltip, Shift-click
    r.link = CreateFrame("Button", nil, r)
    r.link:SetScript("OnEnter", function() r.icon:GetScript("OnEnter")(r.icon) end)
    r.link:SetScript("OnLeave", function() GameTooltip:Hide() end)
    r.link:SetScript("OnClick", function() r.icon:GetScript("OnClick")(r.icon) end)
    r.link:SetAllPoints(r.text)
    r.cost = Text(r, "GameFontHighlightSmall", "RIGHT")
    r.cost:SetPoint("TOPRIGHT", -28, -4)
    r.cost:SetWidth(84)
    r.line = r:CreateTexture(nil, "BACKGROUND")
    r.line:SetColorTexture(0.75, 0.6, 0.3, 0.5)
    r.line:SetWidth(1)
    return r
end

local function MakeShopRow(parent)
    local r = CreateFrame("Frame", nil, parent)
    r:SetSize(500, 34)
    r.bg = r:CreateTexture(nil, "BACKGROUND")
    r.bg:SetAllPoints()
    -- main line (34 px); a craftable material gets a second line with buy vs craft
    local m = CreateFrame("Frame", nil, r)
    m:SetPoint("TOPLEFT")
    m:SetSize(500, 34)
    r.m = m
    -- connector to the parent material: vertical from its icon, then across to ours
    r.vline = r:CreateTexture(nil, "ARTWORK")
    r.vline:SetColorTexture(0.85, 0.68, 0.3, 0.9)
    r.hline = r:CreateTexture(nil, "ARTWORK")
    r.hline:SetColorTexture(0.85, 0.68, 0.3, 0.9)
    r.icon = IconButton(m, 26)
    r.name = Text(m, "GameFontHighlight")
    r.en = Text(m, "GameFontDisableSmall")
    -- the name acts like the icon: tooltip, Shift-click
    r.link = CreateFrame("Button", nil, m)
    r.link:SetScript("OnEnter", function() r.icon:GetScript("OnEnter")(r.icon) end)
    r.link:SetScript("OnLeave", function() GameTooltip:Hide() end)
    r.link:SetScript("OnClick", function() r.icon:GetScript("OnClick")(r.icon) end)
    r.link:SetPoint("TOPLEFT", r.name); r.link:SetPoint("BOTTOMRIGHT", r.en)
    r.need = Text(m, "GameFontHighlight", "RIGHT")
    r.need:SetPoint("LEFT", 176, 0); r.need:SetWidth(34)
    r.stock = StockButton(m, 54)
    r.stock:SetPoint("LEFT", 212, 0)
    r.get = CreateFrame("Button", nil, m)
    r.get:SetSize(72, 30)
    r.get:SetPoint("LEFT", 266, 0)
    r.get.text = Text(r.get, "GameFontHighlightSmall", "RIGHT")
    r.get.text:SetAllPoints()
    r.get.text:SetWordWrap(true)
    r.get:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
    r.price = CreateFrame("Button", nil, m)
    r.price:SetSize(80, 30)
    r.price:SetPoint("LEFT", 342, 0)
    r.price.text = Text(r.price, "GameFontHighlightSmall", "RIGHT")
    r.price.text:SetPoint("TOPRIGHT", 0, -3)
    r.price.src = Text(r.price, "GameFontDisableSmall", "RIGHT")
    r.price.src:SetPoint("BOTTOMRIGHT", 0, 2)
    r.price:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
    r.cost = Text(m, "GameFontHighlightSmall", "RIGHT")
    r.cost:SetPoint("RIGHT", -4, 0)
    r.cost:SetWidth(80)
    r.vs = Text(r, "GameFontHighlightSmall")
    r.vs:SetPoint("TOPLEFT", 36, -33)
    r.vs:SetWidth(460)
    function r:Indent(depth)
        local x = depth * 28
        self.icon:ClearAllPoints(); self.icon:SetPoint("LEFT", 4 + x, 0)
        self.icon:SetSize(depth > 0 and 20 or 26, depth > 0 and 20 or 26)
        self.name:ClearAllPoints(); self.name:SetPoint("TOPLEFT", 36 + x, -3); self.name:SetWidth(140 - x)
        self.en:ClearAllPoints(); self.en:SetPoint("BOTTOMLEFT", 36 + x, 3); self.en:SetWidth(140 - x)
        self.vline:Hide(); self.hline:Hide()
    end
    -- parentX: center of the parent's icon; up: pixels from our mid-line up to where the line starts
    function r:Link(depth, parentX, up)
        local iconLeft = 4 + depth * 28
        self.vline:ClearAllPoints()
        self.vline:SetPoint("TOPLEFT", self, "TOPLEFT", parentX - 1, up - 17)
        self.vline:SetSize(2, up)
        self.hline:ClearAllPoints()
        self.hline:SetPoint("TOPLEFT", self, "TOPLEFT", parentX - 1, -16)
        self.hline:SetSize(iconLeft - parentX - 1, 2)
        self.vline:Show(); self.hline:Show()
    end
    return r
end

-- the list the bench shows: every recipe ("all", default) or only the selected
-- profession's ("prof"); the shopping list, the totals, the Auctionator list
-- and "Clear the list" all follow it
local function BenchList()
    if db.listMode ~= "prof" then return db.list end
    local out = {}
    for _, e in ipairs(db.list) do
        local rec = CB.recipes[e.id]
        if rec and rec.prof == db.prof then out[#out + 1] = e end
    end
    return out
end

local function BuildBench(p)
    local left = Panel(p)
    left:SetPoint("TOPLEFT", 6, -4)
    left:SetSize(440, 520)
    local h1 = Header(left, T.LIST)
    h1:SetPoint("TOPLEFT", 12, -10)
    bench.mode = Btn(left, "", 150, 20)
    bench.mode:SetPoint("TOPRIGHT", -12, -10)
    bench.mode:SetScript("OnClick", function()
        db.listMode = db.listMode == "prof" and "all" or "prof"
        CB.Changed()
    end)
    bench.mode:HookScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP"); GameTooltip:AddLine(T.MODE_LIST_TIP, 1, 1, 1, true); GameTooltip:Show()
    end)
    bench.mode:HookScript("OnLeave", function() GameTooltip:Hide() end)
    bench.listScroll = Scroll(left, 404, 474)
    bench.listScroll:SetPoint("TOPLEFT", 8, -36)
    bench.empty = Text(left, "GameFontDisable", "CENTER")
    bench.empty:SetPoint("CENTER")
    bench.empty:SetWordWrap(true)
    bench.empty:SetText(T.EMPTY_LIST)
    bench.craftPool = Pool(MakeCraftRow)
    bench.nodePool = Pool(MakeNodeRow)
    bench.open = {}

    local right = Panel(p)
    right:SetPoint("TOPLEFT", left, "TOPRIGHT", 6, 0)
    right:SetSize(536, 520)
    local h2 = Header(right, T.SHOP)
    h2:SetPoint("TOPLEFT", 12, -10)
    local cb = CreateFrame("CheckButton", nil, right, "UICheckButtonTemplate")
    cb:SetSize(24, 24)
    cb:SetPoint("TOPRIGHT", -150, -6)
    cb.label = Text(cb, "GameFontHighlightSmall")
    cb.label:SetPoint("LEFT", cb, "RIGHT", 2, 0)
    cb.label:SetText(T.USE_INV)
    cb:SetScript("OnClick", function(self) db.useInv = self:GetChecked() and true or false; CB.Changed() end)
    bench.useInv = cb

    local cols = { { T.COL_ITEM, 36, "LEFT", 140 }, { T.COL_NEED, 176, "RIGHT", 34 }, { T.COL_STOCK, 212, "RIGHT", 54 },
        { T.COL_GET, 266, "RIGHT", 72 }, { T.COL_UNIT, 342, "RIGHT", 80 }, { T.COL_COST, 416, "RIGHT", 80 } }
    for _, c in ipairs(cols) do
        local t = Text(right, "GameFontNormalSmall", c[3])
        t:SetPoint("TOPLEFT", 8 + c[2], -40)
        t:SetWidth(c[4])
        t:SetText(c[1])
    end
    bench.shopScroll = Scroll(right, 500, 330)
    bench.shopScroll:SetPoint("TOPLEFT", 8, -56)
    bench.shopPool = Pool(MakeShopRow)
    bench.shopEmpty = Text(right, "GameFontDisable", "CENTER")
    bench.shopEmpty:SetPoint("CENTER", 0, 40)
    bench.shopEmpty:SetText(T.EMPTY_SHOP)

    local sep = right:CreateTexture(nil, "ARTWORK")
    sep:SetColorTexture(0.75, 0.6, 0.3, 0.6)
    sep:SetSize(512, 1)
    sep:SetPoint("TOPLEFT", 10, -392)
    bench.total = Text(right, "GameFontNormalHuge")
    bench.total:SetPoint("TOPLEFT", 14, -402)
    bench.totalLabel = Text(right, "GameFontNormalSmall")
    bench.totalLabel:SetPoint("TOPLEFT", 14, -432)
    bench.totalLabel:SetText(T.TOTAL)
    bench.noInv = Text(right, "GameFontHighlightSmall", "RIGHT")
    bench.noInv:SetPoint("TOPRIGHT", -14, -404)
    bench.saved = Text(right, "GameFontHighlightSmall", "RIGHT")
    bench.saved:SetPoint("TOPRIGHT", -14, -422)
    bench.missing = Text(right, "GameFontRedSmall")
    bench.missing:SetPoint("TOPLEFT", 14, -456)
    bench.missing:SetWidth(500)
    bench.missing:SetWordWrap(true)
    bench.atr = Btn(right, T.ATR_LIST, 150, 24)
    bench.atr:SetPoint("BOTTOMRIGHT", -12, 10)
    bench.atr:SetScript("OnClick", function()
        local plan = CB.Plan(BenchList(), db.useInv)
        local ok, n = CB.MakeShoppingList(plan)
        if ok then print("|cff4fb5ff" .. L.TITLE .. "|r " .. T.ATR_DONE:format(L.TITLE, n))
        else print("|cff4fb5ff" .. L.TITLE .. "|r " .. T.ATR_NONE) end
    end)
    -- empties the crafting list (only the profession shown, in that view), after a confirmation
    StaticPopupDialogs.CRAFTBENCH_CLEAR = {
        text = "%s", button1 = YES, button2 = NO,
        hideOnEscape = true, timeout = 0, whileDead = true, showAlert = true,
        OnAccept = function()
            if db.listMode == "prof" then
                for i = #db.list, 1, -1 do
                    local rec = CB.recipes[db.list[i].id]
                    if rec and rec.prof == db.prof then table.remove(db.list, i) end
                end
            else
                wipe(db.list)
            end
            print("|cff4fb5ff" .. L.TITLE .. "|r " .. T.CLEAR_DONE)
            CB.Changed()
        end,
    }
    -- everything to buy, to Forever - Shopping List (only there with that addon)
    bench.buy = Btn(right, T.BUY_LIST, 110, 24)
    bench.buy:SetPoint("RIGHT", bench.atr, "LEFT", -6, 0)
    bench.buy:SetScript("OnClick", function() CB.SendToBuyList(CB.ToBuy(CB.Plan(BenchList(), db.useInv))) end)
    bench.buy:HookScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP"); GameTooltip:AddLine(T.BUY_ALL_TIP, 1, 1, 1, true); GameTooltip:Show()
    end)
    bench.buy:HookScript("OnLeave", function() GameTooltip:Hide() end)
    bench.clear = Btn(right, T.CLEAR, 130, 24)
    bench.clear:SetScript("OnClick", function()
        local n = #BenchList()
        if n == 0 then return end
        StaticPopup_Show("CRAFTBENCH_CLEAR", T.CLEAR_ASK:format(n))
    end)
end

local function NodeLine(r, node, depth, y, parent)
    r:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
    local x = 30 + depth * 16
    r.icon:ClearAllPoints()
    r.icon:SetPoint("LEFT", x, 0)
    r.icon:SetItem(node.id)
    r.line:ClearAllPoints()
    r.line:SetPoint("TOPLEFT", x - 9, 10)
    r.line:SetHeight(20)
    -- the text stops before the cost column and wraps to a second line when the
    -- name and its tags do not fit (the row grows); returns the row's height
    r.text:ClearAllPoints()
    r.text:SetPoint("TOPLEFT", x + 20, -4)
    r.text:SetWidth(404 - 28 - 84 - 6 - (x + 20))
    r.text:SetWordWrap(true)
    local tag
    if node.how == "craft" then tag = NODE_TAG.craft:format(T.CRAFT, node.crafts)
    elseif node.how == "stock" then tag = NODE_TAG.stock:format(T.STOCK)
    elseif node.missing then tag = "|cffff5b3a?|r"
    else tag = (NODE_TAG[node.how] or "%s"):format(CB.SourceName(node.how, node.id) or T.BUY) end
    if node.stock and node.how ~= "stock" then tag = tag .. "  " .. NODE_TAG.stock:format(node.stock .. " " .. T.STOCK) end
    r.text:SetText("|cffffd100" .. node.qty .. "×|r " .. CB.ColorName(node.id) .. "  " .. tag)
    r.cost:SetText(node.how == "stock" and "" or Money(node.missing and node.cost == 0 and nil or node.cost, node.missing and node.cost > 0))
    local h = math.max(20, math.ceil(r.text:GetStringHeight()) + 8)
    r:SetHeight(h)
    r.icon:ClearAllPoints()
    r.icon:SetPoint("TOPLEFT", x, -2)
    r.line:SetHeight(h)
    return h
end

local function RenderBench()
    bench.useInv:SetChecked(db.useInv)
    local list = BenchList()
    local whole = CB.Plan(list, db.useInv) -- all the recipes shown together
    bench.buy:SetShown(CB.HasBuyList())
    bench.clear:ClearAllPoints()
    bench.clear:SetPoint("RIGHT", CB.HasBuyList() and bench.buy or bench.atr, "LEFT", -6, 0)
    bench.mode:SetText(db.listMode == "prof" and T.LIST_PROF:format(CB.PROF_NAMES[db.prof] or "?") or T.LIST_ALL)
    bench.craftPool:Reset(); bench.nodePool:Reset(); bench.shopPool:Reset()
    local child = bench.listScroll.child
    local y = 0
    local skill = CB.Skill(db.prof)
    bench.empty:SetShown(#list == 0)
    for _, e in ipairs(list) do
        local rec = CB.recipes[e.id]
        if rec then
            local plan = CB.Plan({ { id = rec.id, qty = e.qty } }, db.useInv)
            local unit, miss = CB.RecipeUnitCost(rec)
            local r = bench.craftPool:Get(child)
            r:SetPoint("TOPLEFT", 0, y)
            r.icon:SetItem(rec.out)
            r.icon.chatRecipe = function() return rec, e.qty end
            r.name:SetText(CB.ColorName(rec.out))
            r.srcHover:SetScript("OnEnter", function(self) RecipeSourceTip(self, rec) end)
            local parts = { (CB.PROF_NAMES[rec.prof] or "") .. " " .. rec.skill }
            local who = CB.KnownBy(rec.id)
            local known, can = CB.KnownHere(rec), CB.CraftableNow(rec)
            -- a profession this character does not have: nothing to open
            if known == nil and not CB.Skill(rec.prof) then known = false end
            -- never read: asked on this line, too long for the corner of the card
            if known == nil then parts[#parts + 1] = "|cffffd100" .. T.ST_UNCHECKED:format(CB.PROF_NAMES[rec.prof] or "") .. "|r" end
            if #who > 0 then parts[#parts + 1] = "|cff5fe04a" .. T.KNOWN .. " (" .. table.concat(who, ", ") .. ")|r"
            elseif known ~= nil then parts[#parts + 1] = T.UNKNOWN end
            local s = CB.Skill(rec.prof)
            if CB.SkillShort(rec) then parts[#parts + 1] = "|cffff5b3a" .. T.YOUR_SKILL:format(s) .. "|r" end
            r.sub:SetText(table.concat(parts, "  ·  "))
            r.sub2:SetText(Money(unit, miss > 0) .. " " .. T.PER_UNIT .. (miss > 0 and ("  ·  |cffff5b3a" .. T.PRICES_MISSING:format(miss) .. "|r") or ""))
            -- 1: left to buy (stock deducted)  2: total without stock  3: AH resale  4: profit
            local full = db.useInv and CB.Plan({ { id = rec.id, qty = e.qty } }, false) or plan
            local fmiss = full.roots[1] and full.roots[1].missing
            r.cost:SetText("|cffb0a080" .. T.TO_SPEND .. "|r " .. Money(plan.total, plan.roots[1] and plan.roots[1].missing))
            r.total:SetText("|cffb0a080" .. T.TOTAL_X:format(e.qty) .. "|r " .. Money(full.total, fmiss))
            local resale, profit = ResaleLine(rec.out, e.qty, full.total, fmiss)
            r.resale:SetText(resale)
            r.profit:SetText(profit)
            r.qty:SetText(tostring(e.qty))
            r.qty:SetScript("OnEnterPressed", function(self) e.qty = math.max(1, math.min(9999, tonumber(self:GetText()) or 1)); self:ClearFocus(); CB.Changed() end)
            r.qty:SetScript("OnEditFocusLost", function(self) local v = math.max(1, math.min(9999, tonumber(self:GetText()) or 1)); if v ~= e.qty then e.qty = v; CB.Changed() end end)
            r.minus:SetScript("OnClick", function() e.qty = math.max(1, e.qty - 1); e.ex = nil; CB.Changed() end)
            r.plus:SetScript("OnClick", function() e.qty = e.qty + 1; e.ex = nil; CB.Changed() end)
            r.del:SetScript("OnClick", function() for i, x in ipairs(db.list) do if x == e then table.remove(db.list, i) break end end; CB.Changed() end)
            r.tree:SetScript("OnClick", function() bench.open[rec.id] = not bench.open[rec.id]; CB.Changed() end)
            r.tree:SetText((bench.open[rec.id] and "- " or "+ ") .. T.TREE)
            r.cmp:SetScript("OnClick", function() U.ToggleCmp(rec.id) end)
            r.cmp:SetText((U.InCmp(rec.id) and "|cff5fe04a" or "") .. T.CMP)
            r.track:SetText(e.track and ("|cff5fe04a- " .. T.TRACK_L .. "|r") or ("+ " .. T.TRACK_L))
            r.track:SetScript("OnClick", function()
                e.track = not e.track or nil
                if e.track and CB.ToggleTracker then CB.ToggleTracker(true) end
                CB.Changed()
            end)
            r.track:SetScript("OnEnter", function(self)
                GameTooltip:SetOwner(self, "ANCHOR_TOP"); GameTooltip:AddLine(T.TRACK_TIP, 1, 1, 1, true); GameTooltip:Show()
            end)
            r.track:SetScript("OnLeave", function() GameTooltip:Hide() end)
            -- guild members who know it (OneForAll)
            local knowers = GuildKnowers(rec)
            if knowers and #knowers > 0 then
                local on = 0
                for _, k in ipairs(knowers) do if k[2] then on = on + 1 end end
                r.guild.text:SetText((on > 0 and ("|cff5fe04a" .. T.GUILD_ON:format(on) .. "|r ") or "") .. "|cff9d9d9d" .. T.GUILD_N:format(#knowers) .. "|r")
                r.guild:SetScript("OnEnter", function(self)
                    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                    GameTooltip:AddLine(T.GUILD_TIP)
                    for _, k in ipairs(knowers) do
                        local name = (k[1] or "?"):gsub("%-.*$", "")
                        if k[2] then GameTooltip:AddDoubleLine(name, k[3] or T.ONLINE, 0.37, 0.88, 0.29, 0.37, 0.88, 0.29)
                        else GameTooltip:AddDoubleLine(name, T.OFFLINE, 0.55, 0.55, 0.55, 0.55, 0.55, 0.55) end
                    end
                    GameTooltip:Show()
                end)
                r.guild:Show()
            else
                r.guild:Hide()
            end
            -- can this character craft it? strip, status and the Craft button
            local n = math.max(1, math.min(can, math.ceil(e.qty / rec.min)))
            local col, status
            if known == nil then col, status = { 0.5, 0.5, 0.5 }, ""
            elseif not known then col, status = { 1, 0.36, 0.23 }, #who > 0 and T.ST_ALT:format(who[1]) or T.ST_NOT
            elseif can == 0 then col, status = { 1, 0.82, 0 }, T.ST_NOMATS
            else col, status = { 0.37, 0.88, 0.29 }, T.ST_CAN:format(can) end
            r.strip:SetColorTexture(col[1], col[2], col[3], 0.9)
            r.status:SetText(status)
            r.status:SetTextColor(col[1], col[2], col[3])
            -- crafting needs the profession window open on this profession
            local ok = known ~= false and not CB.SkillShort(rec) and can > 0
            local ready = ok and CB.RecipeInOpenWindow(rec.id)
            if ok and not ready then r.make:SetText(T.MAKE_OPEN:format(CB.PROF_NAMES[rec.prof] or ""))
            else r.make:SetText(rec.spell and T.MAKE_ENCH or (ok and T.MAKE_N:format(n * rec.min)) or T.MAKE) end
            -- "Open <profession>" can be longer than the button
            local w = math.max(116, math.min(170, math.ceil(r.make:GetTextWidth() or 0) + 20))
            r.make:SetWidth(w)
            r.cost:SetWidth(404 - 8 - w - 48 - 6)
            r.make:SetEnabled(ready and true or false)
            r.make:SetScript("OnClick", function()
                local res = CB.Craft(rec, n)
                local msg = T["MAKE_" .. res] or T.MAKE_fail
                print("|cff4fb5ff" .. L.TITLE .. "|r " .. msg:format(CB.ColorName(rec.out), n, CB.PROF_NAMES[rec.prof] or ""))
            end)
            y = y - 148
            if bench.open[rec.id] and plan.roots[1] then
                local function Walk(node, depth)
                    for _, k in ipairs(node.kids or {}) do
                        local nr = bench.nodePool:Get(child)
                        y = y - NodeLine(nr, k, depth, y, child)
                        local all = whole.agg[k.id]
                        nr.icon.missing = all and all.buy + all.craft or 0
                        Walk(k, depth + 1)
                    end
                end
                Walk(plan.roots[1], 1)
                y = y - 6
            end
        end
    end
    child:SetHeight(math.max(10, -y))

    -- shopping list: what the recipes need directly, and under a material you
    -- craft (bolts…) the materials it takes, like the crafting tree
    local plan = whole
    for id, a in pairs(plan.agg) do a.id = id end
    local function shown(a) return a.buy > 0 or a.stock > 0 or a.craft > 0 or CB.Craftable(a.id) end
    local function order(list)
        table.sort(list, function(a, b)
            if (a.craft > 0) ~= (b.craft > 0) then return a.craft > 0 end
            if a.cost ~= b.cost then return a.cost > b.cost end
            return a.id < b.id
        end)
        return list
    end
    local rows, placed = {}, {}
    local function add(a, depth)
        if placed[a.id] then return end
        placed[a.id] = true
        rows[#rows + 1] = { a = a, depth = depth }
        if depth >= 2 then return end
        local kids = {}
        for _, k in pairs(plan.agg) do
            if not k.direct and k.parents[a.id] and not placed[k.id] and shown(k) then kids[#kids + 1] = k end
        end
        for _, k in ipairs(order(kids)) do add(k, depth + 1) end
    end
    local tops = {}
    for _, a in pairs(plan.agg) do if a.direct and shown(a) then tops[#tops + 1] = a end end
    for _, a in ipairs(order(tops)) do add(a, 0) end
    -- anything left (needed only through a deeper material)
    local rest = {}
    for _, a in pairs(plan.agg) do if not placed[a.id] and shown(a) then rest[#rest + 1] = a end end
    for _, a in ipairs(order(rest)) do add(a, 0) end

    local sc = bench.shopScroll.child
    local sy, missing, band = 0, 0, 0
    local anchor = {} -- [depth] = y (in the list) where the connector of the next row at that depth starts
    bench.shopEmpty:SetShown(#list == 0)
    for _, row in ipairs(rows) do
        local a, id = row.a, row.a.id
        if row.depth == 0 then band = band + 1 end
        local r = bench.shopPool:Get(sc)
        r:SetPoint("TOPLEFT", 0, sy)
        r.bg:SetColorTexture(1, 0.85, 0.5, band % 2 == 0 and 0.05 or 0)
        r:Indent(row.depth)
        if row.depth > 0 and anchor[row.depth] then
            local parentX = 4 + (row.depth - 1) * 28 + (row.depth == 1 and 13 or 10)
            r:Link(row.depth, parentX, anchor[row.depth] - (sy - 17))
        end
        -- children start under our icon; the next sibling starts at our mid-line
        local iconHalf = row.depth > 0 and 10 or 13
        anchor[row.depth + 1] = sy - 17 - iconHalf
        anchor[row.depth] = sy - 17
        for d = row.depth + 2, 4 do anchor[d] = nil end
        r.icon:SetItem(id)
        r.icon.missing = a.buy + a.craft
        r.name:SetText(CB.ColorName(id))
        local en = CB.EnName(id)
        r.en:SetText(en and en ~= CB.Name(id) and en or "")
        r.need:SetText(a.need)
        r.stock.text:SetText(StockText(id))
        local used = db.useInv and a.stock or 0
        r.stock:SetScript("OnEnter", function(self) StockTip(self, id, used) end)
        local craftable = CB.Craftable(id)
        local get
        if a.craft > 0 then
            get = "|cff3d9cff" .. a.craft .. " " .. T.CRAFT .. "|r" .. (a.buy > 0 and ("\n" .. a.buy .. " " .. T.BUY) or "")
        else
            get = a.buy > 0 and (a.buy .. " " .. T.BUY) or "-"
        end
        local mode = db.modes[id] or "auto"
        r.get.text:SetText(get)
        r.get:SetScript("OnClick", craftable and function()
            db.modes[id] = (mode == "auto" and "buy") or (mode == "buy" and "craft") or nil
            CB.Changed()
        end or nil)
        r.get:SetScript("OnEnter", craftable and function(self)
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT"); GameTooltip:AddLine(T.MODE_TIP); GameTooltip:AddLine(T.MODE[mode], 1, 1, 1); GameTooltip:Show()
        end or nil)
        r.get:SetScript("OnLeave", function() GameTooltip:Hide() end)
        local price, src = CB.Price(id)
        r.price.text:SetText(Money(price))
        r.price.src:SetText(CB.SourceName(src, id))
        r.price:SetScript("OnClick", function() EditPrice(id) end)
        if a.missing then missing = missing + 1 end
        if a.craft > 0 and a.buy == 0 then r.cost:SetText("|cff9d9d9d" .. T.SEE_BELOW .. "|r") else r.cost:SetText(Money(a.missing and a.cost == 0 and nil or a.cost, a.missing and a.cost > 0)) end
        -- buy vs craft, per unit
        local h = 34
        if craftable then
            local buy, craft, cmiss = CB.BuyVsCraft(id)
            local verdict = ""
            if buy and craft and not cmiss then
                local diff = buy - craft
                local pct = buy > 0 and math.floor(math.abs(diff) / buy * 100 + 0.5) or 0
                if diff > 0 then verdict = "|cff5fe04a" .. T.VS_CRAFT:format(GetMoneyString(math.floor(diff + 0.5), true), pct) .. "|r"
                elseif diff < 0 then verdict = "|cffffd100" .. T.VS_BUY:format(GetMoneyString(math.floor(-diff + 0.5), true), pct) .. "|r"
                else verdict = T.VS_SAME end
            end
            r.vs:ClearAllPoints()
            r.vs:SetPoint("TOPLEFT", 36 + row.depth * 28, -33)
            r.vs:SetText("|cffb0a080" .. T.VS_BUY_L .. "|r " .. Money(buy) .. "   |cffb0a080" .. T.VS_CRAFT_L .. "|r " .. Money(craft, cmiss)
                .. "  |cff9d9d9d" .. T.PER_UNIT .. "|r    " .. verdict .. (mode ~= "auto" and ("   |cff9d9d9d[" .. T.MODE[mode] .. "]|r") or ""))
            r.vs:Show()
            h = 50
        else
            r.vs:Hide()
        end
        r:SetHeight(h)
        sy = sy - h - 2
    end
    sc:SetHeight(math.max(10, -sy))

    bench.total:SetText(#list > 0 and Money(plan.total) or "")
    if db.useInv and #list > 0 then
        local full = CB.Plan(list, false)
        bench.noInv:SetText(T.NO_INV .. " : " .. Money(full.total))
        bench.saved:SetText(T.SAVED .. " : |cff5fe04a" .. GetMoneyString(math.floor(full.total - plan.total + 0.5), true) .. "|r")
    else
        bench.noInv:SetText(""); bench.saved:SetText("")
    end
    bench.missing:SetText(missing > 0 and T.MISSING:format(missing) or "")
    bench.atr:SetEnabled(CB.HasAuctionator() and #list > 0)
end


U.ResaleLine = ResaleLine
U.BenchList = BenchList
U.RecipeSourceTip, U.SRC_TYPES = RecipeSourceTip, SRC_TYPES
U.BuildBench = BuildBench
U.RenderBench = RenderBench
