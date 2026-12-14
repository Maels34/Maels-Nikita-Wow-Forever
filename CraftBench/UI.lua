--------------------------------------------------------------------------------
-- Craft Bench — window, minimap button, profession-window button, slash.
--------------------------------------------------------------------------------

local ADDON, ns = ...
local CB = ns.CB
local L = CB.L
local FR = CB.FR

local T = FR and {
    TAB_BENCH = "Établi", TAB_CMP = "Comparer", TAB_INV = "Inventaire & prix",
    SEARCH = "Recette (français ou anglais)…",
    LIST = "Liste de fabrication", SHOP = "Liste de courses",
    USE_INV = "Déduire mon inventaire",
    EMPTY_LIST = "Ta liste est vide.\nCherche une recette en haut à gauche\n(« Sac en étoffe runique » ou « Runecloth Bag »).",
    EMPTY_SHOP = "Ajoute une recette pour voir les matériaux.",
    EMPTY_CMP = "Cherche des recettes en haut pour les comparer,\nou clique sur « Comparer » dans l'établi.",
    TREE = "Arbre", CMP = "Comparer", REMOVE = "Retirer", TO_BENCH = "Ajouter à l'établi",
    COL_ITEM = "Composant", COL_NEED = "Besoin", COL_STOCK = "Stock", COL_GET = "À obtenir", COL_UNIT = "Prix unit.", COL_COST = "Coût",
    TOTAL = "Coût total", NO_INV = "Sans inventaire", SAVED = "Économisé grâce au stock",
    MISSING = "%d composant(s) sans prix : clique sur « ? » pour en saisir un.",
    CLEAR = "Vider la liste", CLEAR_ASK = "Vider la liste de fabrication (%d recette(s)) ?", CLEAR_DONE = "Liste de fabrication vidée.",
    ATR_LIST = "Liste Auctionator", ATR_DONE = "Liste d'achat « %s » créée dans Auctionator (%d objets).", ATR_NONE = "Rien à acheter à l'hôtel des ventes.",
    BUY = "acheter", CRAFT = "fabriquer", STOCK = "en stock", PER_UNIT = "/ unité", QTY = "Quantité :", BAR_HINT = "La barre montre la part de chaque composant dans le coût (mêmes couleurs que la liste dessous).", AH_SELL = "Revente HV", PROFIT = "Bénéfice", NO_AH = "pas de prix HV (scanne l'HV avec Auctionator)", CUT = "après taxe 5 %", SEE_BELOW = "voir dessous", VS_BUY_L = "Acheter :", VS_CRAFT_L = "Fabriquer :", VS_CRAFT = "fabriquer économise %s (%d %%)", VS_BUY = "acheter économise %s (%d %%)", VS_SAME = "même prix", COL_SHORT = "Manque", SHORT = "manque %d", ENOUGH = "suffisant", TOTAL_X = "Total ×%d sans stock :", TO_SPEND = "Reste à acheter :",
    SRC = { manual = "manuel", vendor = "marchand", ah = "Auctionator", craft = "fabriqué", none = "aucun prix" },
    MODE = { auto = "Le moins cher", buy = "Toujours acheter", craft = "Toujours fabriquer" },
    MODE_TIP = "Clic : changer acheter / fabriquer",
    KNOWN = "connue", UNKNOWN = "non apprise", YOUR_SKILL = "ton niveau : %d", PRICES_MISSING = "%d prix manquant(s)",
    BEST = "Le moins cher", MORE = "+%s de plus", WITH_INV = "Avec mon inventaire", VENDOR_SELL = "Revente marchand", IN_BAGS = "Déjà en sac/banque",
    CHARS = "Personnages", CHARS_HELP = "Sacs : enregistrés à chaque connexion.\nBanque : ouvre-la une fois avec chaque personnage.\nRecettes connues : ouvre la fenêtre du métier.",
    BANK_SEEN = "banque vue le %s", BANK_NEVER = "banque jamais ouverte", ITEMS = "%d objets",
    PRICES = "Prix des composants", FILTER = "Filtrer…", RESET_MANUAL = "Effacer mes prix manuels",
    PRICE_POPUP = "Prix unitaire de %s\n(ex. 1po 25pa 10pc — vide = prix automatique)",
    AGE = "scan il y a %d j", AGE0 = "scan du jour", USED_IN = "%d recettes",
    NO_ATR = "Auctionator absent : prix marchands et manuels uniquement.",
    TIP_LINES = { { "Clic gauche", "Ouvrir / fermer" }, { "Clic droit", "Liste à l'écran" }, { "Glisser", "Déplacer le bouton" }, { "/etabli bouton", "Masquer ce bouton" } },
    PROF_TIP = "Ouvrir l'établi avec cette recette",
    STOCK_TIP = "Stock", BAGS = "Sacs", BANK = "Banque", YOU = "toi", USED = "Utilisé pour cette liste : %d", STOCK_FMT = "sacs (ailleurs)", NONE_OWNED = "Aucun exemplaire",
    SKILL = "%s %d",
    OFA_BTN = "|TInterface\\Icons\\Trade_Tailoring:16:16:0:0:64:64:5:59:5:59|t Établi de l'artisan", OFA_TIP = "Envoie les recettes de ce plan et leur nombre de fabrications (avec la marge) dans la liste de l'établi. Si la liste n'est pas vide, on te demande s'il faut la vider ou ajouter en plus.", OFA_NOPLAN = "aucun plan OneForAll à envoyer (clique sur Recalculer).", OFA_DONE = "%d recette(s) du plan OneForAll ajoutée(s) à l'établi.", OFA_UNKNOWN = "%d introuvable(s) dans ForeverRecipeBook.",
    OFA_ASK = "Envoyer %d recette(s) du plan OneForAll dans l'établi.\n\nTa liste de fabrication contient déjà %d recette(s).", OFA_REPLACE = "Vider et remplacer", OFA_ADD = "Ajouter en plus",
    QTY_SHORT = "Qté", QTY_OWN = "Qté *", QTY_HINT = "(pour toutes ; Qté sous l'icône = cette recette seule)", TO_BENCH_TIP = "Ajoute cette recette à la liste de fabrication (onglet Établi) avec la quantité ×%d. Si elle y est déjà, la quantité s'ajoute.",
    SRC_WHERE = "Où apprendre :", SRC_NONE = "Source inconnue dans ForeverRecipeBook.", SRC_PATTERN = "Patron", SRC_AH = "Prix à l'HV", SRC_AH_NONE = "pas vu à l'HV (scanne avec Auctionator)", SRC_VENDOR_COST = "prix marchand", SRC_FEE = "coût d'apprentissage",
    TRACK = "+ Liste", TRACK_L = "Liste", TRACK_TIP = "Afficher / retirer cette recette de la liste à l'écran.", GUILD_ON = "%d en ligne", GUILD_N = "guilde : %d", GUILD_TIP = "Connue dans la guilde (OneForAll)", ONLINE = "en ligne", OFFLINE = "hors ligne",
    TR_SHOW = "Liste à l'écran", TR_HIDE = "Masquer la liste", TR_PLANNED = "Prévu", TR_MATS = "Matériaux", TR_HAVE = "Possédé / Requis", TR_ADD = "Ajouter une recette…", TR_EMPTY = "Aucune recette.\nCherche-en une ci-dessus, ou clique « + Liste » sur une carte de l'établi.", TR_TIP = "Glisser : déplacer\nClic : ouvrir l'établi\n/etabli suivi : afficher / masquer",
    SKIN = "Apparence : %s", SKINS = { classic = "Classique", dark = "Sombre" }, SKIN_TIP = "Clic : changer l'apparence de la fenêtre\n(/etabli skin)",
} or {
    TAB_BENCH = "Bench", TAB_CMP = "Compare", TAB_INV = "Inventory & prices",
    SEARCH = "Recipe (English or French)…",
    LIST = "Craft list", SHOP = "Shopping list",
    USE_INV = "Deduct my inventory",
    EMPTY_LIST = "Your list is empty.\nSearch a recipe at the top left.",
    EMPTY_SHOP = "Add a recipe to see the materials.",
    EMPTY_CMP = "Search recipes at the top to compare them,\nor click \"Compare\" on the bench.",
    TREE = "Tree", CMP = "Compare", REMOVE = "Remove", TO_BENCH = "Add to bench",
    COL_ITEM = "Reagent", COL_NEED = "Need", COL_STOCK = "Stock", COL_GET = "To get", COL_UNIT = "Unit price", COL_COST = "Cost",
    TOTAL = "Total cost", NO_INV = "Without inventory", SAVED = "Saved by your stock",
    MISSING = "%d reagent(s) without price: click \"?\" to enter one.",
    CLEAR = "Clear the list", CLEAR_ASK = "Clear the crafting list (%d recipe(s))?", CLEAR_DONE = "Crafting list cleared.",
    ATR_LIST = "Auctionator list", ATR_DONE = "Shopping list \"%s\" created in Auctionator (%d items).", ATR_NONE = "Nothing to buy at the auction house.",
    BUY = "buy", CRAFT = "craft", STOCK = "in stock", PER_UNIT = "/ unit", QTY = "Quantity:", BAR_HINT = "The bar shows each reagent's share of the cost (same colors as the list below).", AH_SELL = "AH resale", PROFIT = "Profit", NO_AH = "no AH price (scan the AH with Auctionator)", CUT = "after 5% cut", SEE_BELOW = "see below", VS_BUY_L = "Buy:", VS_CRAFT_L = "Craft:", VS_CRAFT = "crafting saves %s (%d%%)", VS_BUY = "buying saves %s (%d%%)", VS_SAME = "same price", COL_SHORT = "Missing", SHORT = "%d missing", ENOUGH = "enough", TOTAL_X = "Total ×%d without stock:", TO_SPEND = "Left to buy:",
    SRC = { manual = "manual", vendor = "vendor", ah = "Auctionator", craft = "crafted", none = "no price" },
    MODE = { auto = "Cheapest", buy = "Always buy", craft = "Always craft" },
    MODE_TIP = "Click: switch buy / craft",
    KNOWN = "known", UNKNOWN = "not learned", YOUR_SKILL = "your skill: %d", PRICES_MISSING = "%d missing price(s)",
    BEST = "Cheapest", MORE = "+%s more", WITH_INV = "With my inventory", VENDOR_SELL = "Vendor sell", IN_BAGS = "Already in bags/bank",
    CHARS = "Characters", CHARS_HELP = "Bags: saved at every login.\nBank: open it once on each character.\nKnown recipes: open the profession window.",
    BANK_SEEN = "bank seen %s", BANK_NEVER = "bank never opened", ITEMS = "%d items",
    PRICES = "Reagent prices", FILTER = "Filter…", RESET_MANUAL = "Clear my manual prices",
    PRICE_POPUP = "Unit price of %s\n(e.g. 1g 25s 10c — empty = automatic price)",
    AGE = "scanned %d d ago", AGE0 = "scanned today", USED_IN = "%d recipes",
    NO_ATR = "Auctionator missing: vendor and manual prices only.",
    TIP_LINES = { { "Left click", "Open / close" }, { "Right click", "On-screen list" }, { "Drag", "Move the button" }, { "/craftbench button", "Hide this button" } },
    PROF_TIP = "Open the craft bench with this recipe",
    STOCK_TIP = "Stock", BAGS = "Bags", BANK = "Bank", YOU = "you", USED = "Used for this list: %d", STOCK_FMT = "bags (elsewhere)", NONE_OWNED = "None owned",
    SKILL = "%s %d",
    OFA_BTN = "|TInterface\\Icons\\Trade_Tailoring:16:16:0:0:64:64:5:59:5:59|t Craft Bench", OFA_TIP = "Sends this plan's recipes and their number of crafts (with the buffer) to the bench list. If the list is not empty, you are asked whether to clear it or add to it.", OFA_NOPLAN = "no OneForAll plan to send (click Recalculate).", OFA_DONE = "%d recipe(s) from the OneForAll plan added to the bench.", OFA_UNKNOWN = "%d not found in ForeverRecipeBook.",
    OFA_ASK = "Send %d recipe(s) from the OneForAll plan to the bench.\n\nYour craft list already holds %d recipe(s).", OFA_REPLACE = "Clear and replace", OFA_ADD = "Add to it",
    QTY_SHORT = "Qty", QTY_OWN = "Qty *", QTY_HINT = "(for all; Qty under the icon = that recipe only)", TO_BENCH_TIP = "Adds this recipe to the craft list (Bench tab) with quantity ×%d. If it is already there, the quantity adds up.",
    SRC_WHERE = "Learned from:", SRC_NONE = "Source unknown in ForeverRecipeBook.", SRC_PATTERN = "Pattern", SRC_AH = "AH price", SRC_AH_NONE = "not seen at the AH (scan with Auctionator)", SRC_VENDOR_COST = "vendor price", SRC_FEE = "training cost",
    TRACK = "+ List", TRACK_L = "List", TRACK_TIP = "Show / remove this recipe on the on-screen list.", GUILD_ON = "%d online", GUILD_N = "guild: %d", GUILD_TIP = "Known in the guild (OneForAll)", ONLINE = "online", OFFLINE = "offline",
    TR_SHOW = "On-screen list", TR_HIDE = "Hide the list", TR_PLANNED = "Planned", TR_MATS = "Materials", TR_HAVE = "Owned / Needed", TR_ADD = "Add a recipe…", TR_EMPTY = "No recipe.\nSearch one above, or click \"+ List\" on a bench card.", TR_TIP = "Drag: move\nClick: open the bench\n/craftbench list: show / hide",
    SKIN = "Look: %s", SKINS = { classic = "Classic", dark = "Dark" }, SKIN_TIP = "Click: change the window's look\n(/craftbench skin)",
}

local db -- CraftBenchDB, set on login
local frame
local page = 1
local W, H = 1000, 640

--------------------------------------------------------------------------------
-- Small helpers
--------------------------------------------------------------------------------

local function Money(c, missing)
    if c == nil then return "|cffff5b3a?|r" end
    local s = GetMoneyString(math.floor(c + 0.5), true)
    if missing then s = s .. " |cffff5b3a+?|r" end
    return s
end

-- Guild members who know a recipe, from OneForAll's recipe sharing (it swaps
-- known recipes between OneForAll users of the guild). Nil without OneForAll.
local PROF_EN = { [197] = "Tailoring", [171] = "Alchemy", [164] = "Blacksmithing", [333] = "Enchanting",
    [202] = "Engineering", [165] = "Leatherworking", [185] = "Cooking", [129] = "First Aid" }
local function GuildKnowers(rec)
    local ofa = rawget(_G, "OneForAll")
    local fn = type(ofa) == "table" and ofa.GetGuildRecipeKnowers
    local prof = PROF_EN[rec.prof]
    if type(fn) ~= "function" or not prof then return nil end
    local ok, list = pcall(fn, prof, rec.id)
    return ok and type(list) == "table" and list or nil
end

local function Text(parent, font, justify)
    local t = parent:CreateFontString(nil, "OVERLAY", font or "GameFontHighlight")
    t:SetJustifyH(justify or "LEFT")
    t:SetWordWrap(false)
    return t
end

--------------------------------------------------------------------------------
-- Skins: "classic" (the game's own frames, parchment gold) or "dark" (flat dark
-- look of GatherMate Forever's settings window: dark cards, 1-pixel borders,
-- green-to-gold accent). Every skinnable piece registers itself here when it
-- is created, so switching repaints the whole window without a /reload.
--------------------------------------------------------------------------------

local DARK = {
    window = { 0.063, 0.065, 0.078, 0.97 },
    side = { 0.047, 0.049, 0.059, 1 },
    card = { 0.098, 0.100, 0.120, 0.97 },
    cardLine = { 0.18, 0.18, 0.22, 1 },
    field = { 0.13, 0.135, 0.16, 1 },
    text = { 0.92, 0.92, 0.94 },
    dim = { 0.60, 0.61, 0.66 },
    accentA = { 0.29, 0.78, 0.50 },   -- leaf green
    accentB = { 0.96, 0.76, 0.29 },   -- ore gold
}
local skinned = { panels = {}, buttons = {}, tabs = {}, scrolls = {}, crosses = {} }
local function IsDark() return db and db.skin == "dark" end

local function Flat(parent, color, layer, sub)
    local t = parent:CreateTexture(nil, layer or "BACKGROUND", nil, sub)
    t:SetColorTexture(color[1], color[2], color[3], color[4] or 1)
    return t
end

-- 1-pixel frame; returns the four edges with :SetColor and :SetShown
local function Edges(frame, color)
    local e = {}
    for i, p in ipairs({ { "TOPLEFT", "TOPRIGHT", 0 }, { "BOTTOMLEFT", "BOTTOMRIGHT", 0 },
        { "TOPLEFT", "BOTTOMLEFT", 1 }, { "TOPRIGHT", "BOTTOMRIGHT", 1 } }) do
        local t = Flat(frame, color, "BORDER")
        t:SetPoint(p[1]); t:SetPoint(p[2])
        if p[3] == 1 then t:SetWidth(1) else t:SetHeight(1) end
        e[i] = t
    end
    function e:SetColor(c, a) for _, t in ipairs(self) do t:SetColorTexture(c[1], c[2], c[3], a or c[4] or 1) end end
    function e:SetShown(v) for _, t in ipairs(self) do t:SetShown(v) end end
    return e
end

local function Accent(t, horizontal)
    t:SetColorTexture(1, 1, 1, 1)
    local a, b = DARK.accentA, DARK.accentB
    if t.SetGradient and CreateColor then
        t:SetGradient(horizontal and "HORIZONTAL" or "VERTICAL", CreateColor(a[1], a[2], a[3], 1), CreateColor(b[1], b[2], b[3], 1))
    else
        t:SetColorTexture(a[1], a[2], a[3], 1)
    end
end

local function SkinButton(b)
    local dark = IsDark()
    if not b.cbFill then
        b.cbFill = Flat(b, DARK.field, "BACKGROUND", 1)
        b.cbFill:SetAllPoints()
        b.cbEdge = Edges(b, DARK.cardLine)
        b.cbArt = {}
        for _, k in ipairs({ "Left", "Middle", "Right" }) do if b[k] then b.cbArt[#b.cbArt + 1] = b[k] end end
        for _, fn in ipairs({ "GetNormalTexture", "GetPushedTexture", "GetDisabledTexture", "GetHighlightTexture" }) do
            local t = b[fn] and b[fn](b)
            if t then b.cbArt[#b.cbArt + 1] = t end
        end
        b:HookScript("OnEnter", function(self) if IsDark() then self.cbEdge:SetColor(DARK.accentA) end end)
        b:HookScript("OnLeave", function(self) if IsDark() then self.cbEdge:SetColor(DARK.cardLine) end end)
    end
    for _, t in ipairs(b.cbArt) do t:SetAlpha(dark and 0 or 1) end
    b.cbFill:SetShown(dark)
    b.cbEdge:SetShown(dark)
    b.cbEdge:SetColor(DARK.cardLine)
    local fs = b:GetFontString()
    if fs then
        if dark then fs:SetTextColor(DARK.text[1], DARK.text[2], DARK.text[3])
        else fs:SetTextColor(NORMAL_FONT_COLOR.r, NORMAL_FONT_COLOR.g, NORMAL_FONT_COLOR.b) end
    end
end

-- A remove/close cross: the game's red button in the classic skin, a flat
-- grey cross (red on hover) in the dark one. Scripts go on the returned button;
-- the game's button, shown on top in the classic skin, just clicks it.
local function SkinCross(b)
    local dark = IsDark()
    b.blizz:SetShown(not dark)
    for _, t in ipairs(b.lines) do t:SetShown(dark) end
    b.hl:Hide()
end

local function CrossButton(parent, size)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(size, size)
    b.hl = Flat(b, { 1, 0.36, 0.3, 0.15 }, "BACKGROUND")
    b.hl:SetAllPoints()
    b.lines = {}
    for i, rot in ipairs({ math.pi / 4, -math.pi / 4 }) do
        local t = b:CreateTexture(nil, "ARTWORK")
        t:SetColorTexture(1, 1, 1, 1)
        t:SetSize(size * 0.5, 2)
        t:SetPoint("CENTER")
        t:SetRotation(rot)
        t:SetVertexColor(DARK.dim[1], DARK.dim[2], DARK.dim[3])
        b.lines[i] = t
    end
    local function Paint(hover)
        if not IsDark() then return end
        local c = hover and { 1, 0.36, 0.3 } or DARK.dim
        for _, t in ipairs(b.lines) do t:SetVertexColor(c[1], c[2], c[3]) end
        b.hl:SetShown(hover)
    end
    b:SetScript("OnEnter", function() Paint(true) end)
    b:SetScript("OnLeave", function() Paint(false) end)
    b.blizz = CreateFrame("Button", nil, b, "UIPanelCloseButton")
    b.blizz:SetAllPoints()
    b.blizz:SetScript("OnClick", function() b:Click() end)
    skinned.crosses[#skinned.crosses + 1] = b
    if db then SkinCross(b) end
    return b
end

local function Btn(parent, label, w, h)
    local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    b:SetSize(w or 80, h or 22)
    b:SetText(label)
    skinned.buttons[#skinned.buttons + 1] = b
    if db then SkinButton(b) end
    return b
end

-- "36 (30)": in this character's bags, then (bank + other characters)
local function StockText(id)
    local d = CB.OwnedDetail(id)
    if d.here + d.other == 0 then return "|cff7f7f7f0|r" end
    local t = d.here > 0 and ("|cff5fe04a" .. d.here .. "|r") or "|cff7f7f7f0|r"
    if d.other > 0 then t = t .. " |cffb0a080(" .. d.other .. ")|r" end
    return t
end

local CLASS_HEX = function(cls)
    local c = cls and RAID_CLASS_COLORS and RAID_CLASS_COLORS[cls]
    return c and c.colorStr and ("|c" .. c.colorStr) or "|cffffffff"
end

local function StockTip(owner, id, used)
    local d = CB.OwnedDetail(id)
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    GameTooltip:AddLine(T.STOCK_TIP .. " : " .. CB.ColorName(id))
    if #d.rows == 0 then GameTooltip:AddLine(T.NONE_OWNED, 0.6, 0.6, 0.6) end
    for _, r in ipairs(d.rows) do
        local who = CLASS_HEX(r.class) .. r.name .. "|r" .. (r.current and (" |cff9d9d9d(" .. T.YOU .. ")|r") or "")
        local parts = {}
        if r.bags > 0 then parts[#parts + 1] = T.BAGS .. " " .. r.bags end
        if r.bank > 0 then parts[#parts + 1] = T.BANK .. " " .. r.bank end
        GameTooltip:AddDoubleLine(who, table.concat(parts, "  ·  "), 1, 1, 1, 1, 1, 1)
    end
    if used and used > 0 then GameTooltip:AddLine(" "); GameTooltip:AddLine(T.USED:format(used), 0.37, 0.88, 0.29) end
    GameTooltip:Show()
end

local function StockButton(parent, w)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(w, 30)
    b.text = Text(parent, "GameFontHighlight", "RIGHT")
    b.text:SetAllPoints(b)
    b:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    return b
end

local function ItemTip(owner, id)
    owner:SetScript("OnEnter", function(self)
        if not self.itemID then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetItemByID(self.itemID)
        local en = CB.EnName(self.itemID)
        if en and en ~= CB.Name(self.itemID) then GameTooltip:AddLine(en, 0.6, 0.6, 0.6) end
        GameTooltip:Show()
    end)
    owner:SetScript("OnLeave", function() GameTooltip:Hide() end)
end

local function IconButton(parent, size)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(size, size)
    b.tex = b:CreateTexture(nil, "ARTWORK")
    b.tex:SetAllPoints()
    b.tex:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    b.border = b:CreateTexture(nil, "OVERLAY")
    b.border:SetTexture("Interface\\Common\\WhiteIconFrame")
    b.border:SetAllPoints()
    ItemTip(b)
    function b:SetItem(id)
        self.itemID = id
        self.tex:SetTexture(CB.Icon(id))
        local c = ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[CB.Quality(id)]
        if c then self.border:SetVertexColor(c.r, c.g, c.b) else self.border:SetVertexColor(1, 1, 1) end
    end
    return b
end

-- Dark skin: the game's scroll bar (arrows, track, thumb) is swapped for a thin
-- flat thumb that only shows when there is something to scroll; the mouse
-- wheel and dragging the thumb still work.
local function SkinScroll(sf)
    local bar = sf.ScrollBar
    if not bar then return end
    local dark = IsDark()
    if not bar.cbThumb then
        local thumb = bar.GetThumbTexture and bar:GetThumbTexture()
        bar.cbArt = {}
        for _, r in ipairs({ bar:GetRegions() }) do
            if r:IsObjectType("Texture") then bar.cbArt[#bar.cbArt + 1] = r end
        end
        bar.cbArrows = {}
        for _, k in ipairs({ "ScrollUpButton", "ScrollDownButton" }) do
            if bar[k] then bar.cbArrows[#bar.cbArrows + 1] = bar[k] end
        end
        bar.cbTrack = Flat(bar, { 1, 1, 1, 0.05 }, "BACKGROUND", 2)
        bar.cbTrack:SetPoint("TOP", bar, "TOP")
        bar.cbTrack:SetPoint("BOTTOM", bar, "BOTTOM")
        bar.cbTrack:SetWidth(4)
        bar.cbThumb = bar:CreateTexture(nil, "OVERLAY")
        bar.cbThumb:SetColorTexture(DARK.dim[1], DARK.dim[2], DARK.dim[3], 0.7)
        if thumb then
            bar.cbThumb:SetPoint("TOP", thumb, "TOP", 0, -2)
            bar.cbThumb:SetPoint("BOTTOM", thumb, "BOTTOM", 0, 2)
        end
        bar.cbThumb:SetWidth(4)
        bar:HookScript("OnEnter", function() if IsDark() then bar.cbThumb:SetColorTexture(DARK.accentA[1], DARK.accentA[2], DARK.accentA[3], 1) end end)
        bar:HookScript("OnLeave", function() bar.cbThumb:SetColorTexture(DARK.dim[1], DARK.dim[2], DARK.dim[3], 0.7) end)
        sf:HookScript("OnScrollRangeChanged", function(self) SkinScroll(self) end)
    end
    local need = (sf:GetVerticalScrollRange() or 0) > 0.5
    for _, t in ipairs(bar.cbArt) do t:SetAlpha(dark and 0 or 1) end
    for _, a in ipairs(bar.cbArrows) do a:SetAlpha(dark and 0 or 1); a:EnableMouse(not dark) end
    bar.cbTrack:SetShown(dark and need)
    bar.cbThumb:SetShown(dark and need)
end

local function Scroll(parent, w, h)
    local sf = CreateFrame("ScrollFrame", nil, parent, "UIPanelScrollFrameTemplate")
    sf:SetSize(w, h)
    local child = CreateFrame("Frame", nil, sf)
    child:SetSize(w, 10)
    sf:SetScrollChild(child)
    sf.child = child
    skinned.scrolls[#skinned.scrolls + 1] = sf
    if db then SkinScroll(sf) end
    return sf
end

-- row pools: rows are reused between renders
local function Pool(make)
    local p = { used = 0, rows = {} }
    function p:Reset() for _, r in ipairs(self.rows) do r:Hide() end; self.used = 0 end
    function p:Get(parent)
        self.used = self.used + 1
        local r = self.rows[self.used]
        if not r then r = make(parent); self.rows[self.used] = r end
        r:Show()
        return r
    end
    return p
end

local CLASSIC_BACKDROP = {
    bgFile = "Interface\\Buttons\\WHITE8x8",
    edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 14,
    insets = { left = 3, right = 3, top = 3, bottom = 3 },
}
local DARK_BACKDROP = { bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1 }

-- highlight: nil, or "best" for the cheapest comparison card
local function PaintPanel(f)
    local mode = IsDark() and "dark" or "classic"
    if f.cbMode ~= mode then f:SetBackdrop(mode == "dark" and DARK_BACKDROP or CLASSIC_BACKDROP); f.cbMode = mode end
    if mode == "dark" then
        local c = DARK.card
        f:SetBackdropColor(c[1], c[2], c[3], c[4])
        local e = f.cbHighlight == "best" and DARK.accentB or DARK.cardLine
        f:SetBackdropBorderColor(e[1], e[2], e[3], 1)
    else
        local c = f.cbBg or { 0.06, 0.04, 0.02, 0.85 }
        f:SetBackdropColor(c[1], c[2], c[3], c[4])
        if f.cbHighlight == "best" then f:SetBackdropBorderColor(1, 0.82, 0, 1)
        else f:SetBackdropBorderColor(0.75, 0.6, 0.3, 1) end
    end
end

local function Panel(parent, bg)
    local f = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    f.cbBg = bg
    skinned.panels[#skinned.panels + 1] = f
    PaintPanel(f)
    return f
end

local function Header(parent, text)
    local t = Text(parent, "GameFontNormalLarge")
    t:SetText(text)
    return t
end

--------------------------------------------------------------------------------
-- Price popup
--------------------------------------------------------------------------------

local function ParseMoney(s)
    s = CB.Norm(s or ""):gsub(",", ".")
    if s == "" then return nil, true end
    if s:match("^%d+%.?%d*$") then return math.floor(tonumber(s) * 10000 + 0.5) end
    local c, any = 0, false
    for v, u in s:gmatch("(%d+%.?%d*)%s*(%a+)") do
        v = tonumber(v)
        if u == "po" or u == "g" or u == "or" then c = c + v * 10000; any = true
        elseif u == "pa" or u == "s" or u == "a" then c = c + v * 100; any = true
        elseif u == "pc" or u == "c" or u == "cu" then c = c + v; any = true end
    end
    if any then return math.floor(c + 0.5) end
end

local function PlainMoney(c)
    local g, s, k = math.floor(c / 10000), math.floor(c % 10000 / 100), math.floor(c % 100)
    local parts = {}
    if g > 0 then parts[#parts + 1] = g .. (FR and "po" or "g") end
    if s > 0 then parts[#parts + 1] = s .. (FR and "pa" or "s") end
    if k > 0 or #parts == 0 then parts[#parts + 1] = k .. (FR and "pc" or "c") end
    return table.concat(parts, " ")
end

StaticPopupDialogs.CRAFTBENCH_PRICE = {
    text = "%s",
    button1 = OKAY, button2 = CANCEL,
    hasEditBox = true, editBoxWidth = 180,
    enterClicksFirstButton = true, hideOnEscape = true, timeout = 0, whileDead = true,
    OnShow = function(self, data)
        local eb = self.GetEditBox and self:GetEditBox() or self.editBox
        local c = data and CB.Price(data)
        eb:SetText(c and PlainMoney(c) or "")
        eb:HighlightText()
        eb:SetFocus()
    end,
    OnAccept = function(self, data)
        local eb = self.GetEditBox and self:GetEditBox() or self.editBox
        local c, empty = ParseMoney(eb:GetText())
        if empty then db.manual[data] = nil elseif c then db.manual[data] = c end
        CB.Changed()
    end,
    EditBoxOnEscapePressed = function(eb) eb:GetParent():Hide() end,
}

local function EditPrice(id)
    StaticPopup_Show("CRAFTBENCH_PRICE", T.PRICE_POPUP:format(CB.Name(id)), nil, id)
end

--------------------------------------------------------------------------------
-- Window
--------------------------------------------------------------------------------

local search, sugg, profBtn, atrNote
local pages = {}
local bench, cmp, inv = {}, {}, {}

local function AddToList(id, n)
    n = n or 1
    for i = #db.list, 1, -1 do if db.list[i].ex then table.remove(db.list, i) end end
    for _, e in ipairs(db.list) do if e.id == id then e.qty = e.qty + n; CB.Changed(); return end end
    table.insert(db.list, { id = id, qty = n })
    CB.Changed()
end
local function InCmp(id) for i, x in ipairs(db.cmp) do if x == id then return i end end end
local function ToggleCmp(id)
    local i = InCmp(id)
    if i then table.remove(db.cmp, i) else table.insert(db.cmp, id) end
    CB.Changed()
end

-- ---------- search with suggestions ----------
local suggRows, suggSel, suggHits = {}, 0, {}

local function ChooseSuggestion(i)
    local hit = suggHits[i]
    if not hit then return end
    if page == 2 then if not InCmp(hit.recipe.id) then ToggleCmp(hit.recipe.id) end else AddToList(hit.recipe.id) end
    search:SetText("")
    search:ClearFocus()
    sugg:Hide()
end

local function PaintSelection()
    for i, r in ipairs(suggRows) do
        if i == suggSel then r.sel:Show() else r.sel:Hide() end
    end
end

local function UpdateSuggestions()
    local text = search:GetText()
    suggHits = CB.Search(text, db.prof)
    if #CB.Norm(text) < 2 then sugg:Hide(); return end
    CB.ResetMemo()
    for i = 1, 12 do
        local r = suggRows[i]
        local hit = suggHits[i]
        if hit then
            local rec = hit.recipe
            r.icon:SetItem(rec.out)
            r.name:SetText(CB.ColorName(rec.out))
            local en = CB.EnName(rec.out)
            local sub = (CB.PROF_NAMES[rec.prof] or "") .. " " .. rec.skill
            if en and en ~= CB.Name(rec.out) then sub = "|cff9d9d9d" .. en .. "|r  ·  " .. sub end
            if hit.via then sub = sub .. "  ·  " .. (FR and "utilise " or "uses ") .. CB.Name(hit.via) end
            r.sub:SetText(sub)
            local c, miss = CB.RecipeUnitCost(rec)
            r.cost:SetText(Money(c, miss > 0))
            r:Show()
        else
            r:Hide()
        end
    end
    if #suggHits == 0 then
        suggRows[1]:Show()
        suggRows[1].icon.itemID = nil
        suggRows[1].icon.tex:SetTexture(134400)
        suggRows[1].name:SetText("|cff9d9d9d" .. (FR and "Aucune recette ne correspond." or "No matching recipe.") .. "|r")
        suggRows[1].sub:SetText(""); suggRows[1].cost:SetText("")
        sugg:SetHeight(46)
        suggSel = 0
    else
        sugg:SetHeight(#suggHits * 38 + 8)
        suggSel = 1
    end
    PaintSelection()
    sugg:Show()
end

local function BuildSearch(parent)
    search = CreateFrame("EditBox", nil, parent, "SearchBoxTemplate")
    search:SetSize(360, 24)
    search:SetPoint("TOPLEFT", 78, -32)
    search:SetAutoFocus(false)
    if search.Instructions then search.Instructions:SetText(T.SEARCH) end
    search:HookScript("OnTextChanged", function(self, user)
        if user then UpdateSuggestions() elseif self:GetText() == "" then sugg:Hide() end
    end)
    search:HookScript("OnEditFocusGained", UpdateSuggestions)
    search:HookScript("OnEditFocusLost", function() C_Timer.After(0.2, function() if not search:HasFocus() then sugg:Hide() end end) end)
    search:SetScript("OnEnterPressed", function() ChooseSuggestion(suggSel) end)
    search:SetScript("OnEscapePressed", function(self) self:ClearFocus(); sugg:Hide() end)
    search:SetScript("OnArrowPressed", function(_, key)
        if not sugg:IsShown() or #suggHits == 0 then return end
        if key == "DOWN" then suggSel = math.min(#suggHits, suggSel + 1) elseif key == "UP" then suggSel = math.max(1, suggSel - 1) end
        PaintSelection()
    end)
    search:SetAltArrowKeyMode(false)

    sugg = Panel(parent)
    sugg:SetFrameStrata("DIALOG")
    sugg:SetPoint("TOPLEFT", search, "BOTTOMLEFT", -6, -2)
    sugg:SetWidth(520)
    sugg:Hide()
    for i = 1, 12 do
        local r = CreateFrame("Button", nil, sugg)
        r:SetSize(508, 36)
        r:SetPoint("TOPLEFT", 6, -4 - (i - 1) * 38)
        r.sel = r:CreateTexture(nil, "BACKGROUND")
        r.sel:SetAllPoints()
        r.sel:SetColorTexture(1, 0.82, 0, 0.15)
        r:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
        r.icon = IconButton(r, 30)
        r.icon:SetPoint("LEFT", 2, 0)
        r.icon:EnableMouse(false)
        r.name = Text(r, "GameFontHighlight")
        r.name:SetPoint("TOPLEFT", 40, -3)
        r.name:SetWidth(330)
        r.sub = Text(r, "GameFontHighlightSmall")
        r.sub:SetPoint("BOTTOMLEFT", 40, 3)
        r.sub:SetWidth(330)
        r.sub:SetTextColor(0.75, 0.68, 0.55)
        r.cost = Text(r, "GameFontHighlight", "RIGHT")
        r.cost:SetPoint("RIGHT", -6, 0)
        r:SetScript("OnClick", function() ChooseSuggestion(i) end)
        r:SetScript("OnEnter", function() suggSel = i; PaintSelection() end)
        suggRows[i] = r
    end
end

-- ---------- profession selector ----------
local function SetProf(id)
    db.prof = id
    CB.Preload(id)
    profBtn:SetText(CB.PROF_NAMES[id] or tostring(id))
    if search:GetText() ~= "" then UpdateSuggestions() end
    CB.Changed()
end

local function BuildProfButton(parent)
    profBtn = Btn(parent, "", 150, 24)
    profBtn:SetPoint("LEFT", search, "RIGHT", 12, 0)
    profBtn:SetScript("OnClick", function(self)
        local ids = {}
        for id in pairs(CB.byProf) do if CB.PROF_NAMES[id] then ids[#ids + 1] = id end end
        table.sort(ids, function(a, b) return CB.PROF_NAMES[a] < CB.PROF_NAMES[b] end)
        if MenuUtil and MenuUtil.CreateContextMenu then
            MenuUtil.CreateContextMenu(self, function(_, root)
                for _, id in ipairs(ids) do
                    local n = #CB.byProf[id]
                    root:CreateRadio(CB.PROF_NAMES[id] .. " (" .. n .. ")", function() return db.prof == id end, function() SetProf(id) end)
                end
            end)
        else
            local nextId = ids[1]
            for i, id in ipairs(ids) do if id == db.prof then nextId = ids[i % #ids + 1] end end
            SetProf(nextId)
        end
    end)
end

--------------------------------------------------------------------------------
-- Page 1: bench (craft list + shopping list)
--------------------------------------------------------------------------------

-- returns two texts: "Revente HV ×18 : 3po 60pa (après taxe 5 %)" and "Bénéfice : +1po 20pa"
local function ResaleLine(itemID, qty, cost, costMissing)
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
            local where = v.zone and (v.zone .. (v.x and string.format(" (%.1f, %.1f)", v.x, v.y) or "")) or ""
            GameTooltip:AddDoubleLine("  " .. v.name, where, 1, 1, 1, 0.7, 0.7, 0.7)
        end
    elseif src.summary and src.summary ~= "" then
        GameTooltip:AddLine(src.summary, 0.8, 0.8, 0.8, true)
    end
    for _, v in ipairs(src.vendors) do
        local where = v.zone and (v.zone .. (v.x and string.format(" (%.1f, %.1f)", v.x, v.y) or "")) or ""
        GameTooltip:AddDoubleLine("  " .. v.name .. (v.faction and (" |cff9d9d9d(" .. v.faction .. ")|r") or ""), where, 1, 1, 1, 0.7, 0.7, 0.7)
        if v.cost and v.cost > 0 then GameTooltip:AddDoubleLine("    " .. T.SRC_VENDOR_COST, GetMoneyString(v.cost, true), 0.7, 0.7, 0.7, 1, 1, 1) end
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
    GameTooltip:Show()
end

local function MakeCraftRow(parent)
    local r = CreateFrame("Frame", nil, parent)
    r:SetSize(404, 146)
    r.bg = r:CreateTexture(nil, "BACKGROUND")
    r.bg:SetAllPoints()
    r.bg:SetColorTexture(1, 0.85, 0.5, 0.06)
    r.icon = IconButton(r, 38)
    r.icon:SetPoint("TOPLEFT", 4, -4)
    r.name = Text(r, "GameFontNormal")
    r.name:SetPoint("TOPLEFT", 48, -5)
    r.name:SetWidth(320)
    -- hover zone over the name and the line below it: where to learn the recipe
    r.srcHover = CreateFrame("Button", nil, r)
    r.srcHover:SetPoint("TOPLEFT", 46, -3)
    r.srcHover:SetSize(300, 32)
    r.srcHover:SetScript("OnLeave", function() GameTooltip:Hide() end)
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
    r.cost:SetWidth(350)
    r.total = Text(r, "GameFontHighlightSmall")
    r.total:SetPoint("TOPLEFT", 48, -97)
    r.total:SetWidth(350)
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
    r.cost = Text(r, "GameFontHighlightSmall", "RIGHT")
    r.cost:SetPoint("RIGHT", -28, 0)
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

local function BuildBench(p)
    local left = Panel(p)
    left:SetPoint("TOPLEFT", 6, -4)
    left:SetSize(440, 520)
    local h1 = Header(left, T.LIST)
    h1:SetPoint("TOPLEFT", 12, -10)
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
        local plan = CB.Plan(db.list, db.useInv)
        local ok, n = CB.MakeShoppingList(plan)
        if ok then print("|cff4fb5ff" .. L.TITLE .. "|r " .. T.ATR_DONE:format(L.TITLE, n))
        else print("|cff4fb5ff" .. L.TITLE .. "|r " .. T.ATR_NONE) end
    end)
    -- empties the whole crafting list, after a confirmation
    StaticPopupDialogs.CRAFTBENCH_CLEAR = {
        text = "%s", button1 = YES, button2 = NO,
        hideOnEscape = true, timeout = 0, whileDead = true, showAlert = true,
        OnAccept = function()
            wipe(db.list)
            print("|cff4fb5ff" .. L.TITLE .. "|r " .. T.CLEAR_DONE)
            CB.Changed()
        end,
    }
    bench.clear = Btn(right, T.CLEAR, 130, 24)
    bench.clear:SetPoint("RIGHT", bench.atr, "LEFT", -6, 0)
    bench.clear:SetScript("OnClick", function()
        if #db.list == 0 then return end
        StaticPopup_Show("CRAFTBENCH_CLEAR", T.CLEAR_ASK:format(#db.list))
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
    r.text:ClearAllPoints()
    r.text:SetPoint("LEFT", x + 20, 0)
    r.text:SetWidth(330 - x)
    local tag
    if node.how == "craft" then tag = NODE_TAG.craft:format(T.CRAFT, node.crafts)
    elseif node.how == "stock" then tag = NODE_TAG.stock:format(T.STOCK)
    elseif node.missing then tag = "|cffff5b3a?|r"
    else tag = (NODE_TAG[node.how] or "%s"):format(T.SRC[node.how] or T.BUY) end
    if node.stock and node.how ~= "stock" then tag = tag .. "  " .. NODE_TAG.stock:format(node.stock .. " " .. T.STOCK) end
    r.text:SetText("|cffffd100" .. node.qty .. "×|r " .. CB.ColorName(node.id) .. "  " .. tag)
    r.cost:SetText(node.how == "stock" and "" or Money(node.missing and node.cost == 0 and nil or node.cost, node.missing and node.cost > 0))
end

local function RenderBench()
    bench.useInv:SetChecked(db.useInv)
    bench.craftPool:Reset(); bench.nodePool:Reset(); bench.shopPool:Reset()
    local child = bench.listScroll.child
    local y = 0
    local skill = CB.Skill(db.prof)
    bench.empty:SetShown(#db.list == 0)
    for _, e in ipairs(db.list) do
        local rec = CB.recipes[e.id]
        if rec then
            local plan = CB.Plan({ { id = rec.id, qty = e.qty } }, db.useInv)
            local unit, miss = CB.RecipeUnitCost(rec)
            local r = bench.craftPool:Get(child)
            r:SetPoint("TOPLEFT", 0, y)
            r.icon:SetItem(rec.out)
            r.name:SetText(CB.ColorName(rec.out))
            r.srcHover:SetScript("OnEnter", function(self) RecipeSourceTip(self, rec) end)
            local parts = { (CB.PROF_NAMES[rec.prof] or "") .. " " .. rec.skill }
            local who = CB.KnownBy(rec.id)
            if #who > 0 then parts[#parts + 1] = "|cff5fe04a" .. T.KNOWN .. " (" .. table.concat(who, ", ") .. ")|r"
            else parts[#parts + 1] = T.UNKNOWN end
            local s = CB.Skill(rec.prof)
            if s and s < rec.skill then parts[#parts + 1] = "|cffff5b3a" .. T.YOUR_SKILL:format(s) .. "|r" end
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
            r.cmp:SetScript("OnClick", function() ToggleCmp(rec.id) end)
            r.cmp:SetText((InCmp(rec.id) and "|cff5fe04a" or "") .. T.CMP)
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
            y = y - 148
            if bench.open[rec.id] and plan.roots[1] then
                local function Walk(node, depth)
                    for _, k in ipairs(node.kids or {}) do
                        local nr = bench.nodePool:Get(child)
                        NodeLine(nr, k, depth, y, child)
                        y = y - 20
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
    local plan = CB.Plan(db.list, db.useInv)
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
    bench.shopEmpty:SetShown(#db.list == 0)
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
        r.price.src:SetText(T.SRC[src or "none"])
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

    bench.total:SetText(#db.list > 0 and Money(plan.total) or "")
    if db.useInv and #db.list > 0 then
        local full = CB.Plan(db.list, false)
        bench.noInv:SetText(T.NO_INV .. " : " .. Money(full.total))
        bench.saved:SetText(T.SAVED .. " : |cff5fe04a" .. GetMoneyString(math.floor(full.total - plan.total + 0.5), true) .. "|r")
    else
        bench.noInv:SetText(""); bench.saved:SetText("")
    end
    bench.missing:SetText(missing > 0 and T.MISSING:format(missing) or "")
    bench.atr:SetEnabled(CB.HasAuctionator() and #db.list > 0)
end

--------------------------------------------------------------------------------
-- Page 2: compare
--------------------------------------------------------------------------------

local PAL = { { 0.91, 0.71, 0.22 }, { 0.24, 0.61, 1 }, { 0.71, 0.36, 1 }, { 0.12, 1, 0 }, { 1, 0.5, 0 },
    { 1, 0.36, 0.23 }, { 0.25, 0.78, 0.92 }, { 0.96, 0.55, 0.73 }, { 0.78, 0.61, 0.43 }, { 0.62, 0.62, 0.62 } }

local function MakeCmpBlock(parent)
    local b = Panel(parent, { 0.12, 0.08, 0.04, 0.9 })
    b:SetWidth(920)
    b.icon = IconButton(b, 40)
    b.icon:SetPoint("TOPLEFT", 10, -10)
    b.name = Text(b, "GameFontNormalLarge")
    b.name:SetPoint("TOPLEFT", 58, -10)
    b.name:SetWidth(420)
    b.sub = Text(b, "GameFontHighlightSmall")
    b.sub:SetPoint("TOPLEFT", 58, -32)
    b.sub:SetWidth(420)
    b.sub:SetTextColor(0.75, 0.68, 0.55)
    b.cost = Text(b, "GameFontHighlightLarge", "RIGHT")
    b.cost:SetPoint("TOPRIGHT", -200, -12)
    b.total = Text(b, "GameFontHighlight", "RIGHT")
    b.total:SetPoint("TOPRIGHT", -200, -33)

    b.best = b:CreateTexture(nil, "OVERLAY")
    b.best:SetTexture("Interface\\GroupFrame\\UI-Group-LeaderIcon")
    b.best:SetSize(18, 18)
    b.best:SetPoint("RIGHT", b.cost, "LEFT", -6, 0)
    b.rm = Btn(b, T.REMOVE, 90, 22)
    b.rm:SetPoint("TOPRIGHT", -10, -10)
    b.add = Btn(b, T.TO_BENCH, 130, 22)
    b.add:SetPoint("TOPRIGHT", -10, -36)
    b.qty = CreateFrame("EditBox", nil, b, "InputBoxTemplate")
    -- under the icon (the cost lines take the right side)
    b.qty:SetSize(34, 18)
    b.qty:SetPoint("TOPLEFT", 16, -72)
    b.qty:SetAutoFocus(false)
    b.qty:SetNumeric(true)
    b.qty:SetJustifyH("CENTER")
    b.qtyLbl = Text(b, "GameFontNormalSmall", "CENTER")
    b.qtyLbl:SetPoint("TOP", b.qty, "TOP", -3, 14)
    b.qtyLbl:SetWidth(54)
    b.barBg = b:CreateTexture(nil, "ARTWORK")
    b.barBg:SetColorTexture(0, 0, 0, 0.5)
    b.barBg:SetPoint("TOPLEFT", 58, -58)
    b.barBg:SetSize(840, 12)
    b.segs, b.lines = {}, {}
    local function hdr(label, x, w)
        local t = Text(b, "GameFontNormalSmall", "RIGHT")
        t:SetPoint("TOPLEFT", 58 + x, -76); t:SetWidth(w); t:SetText(label)
        return t
    end
    b.hNeed, b.hStock, b.hShort = hdr(T.COL_NEED, 400, 50), hdr(T.COL_STOCK, 460, 90), hdr(T.COL_SHORT, 560, 110)
    b.hCost = hdr(T.COL_COST, 730, 110)
    b.info = Text(b, "GameFontHighlightSmall")
    b.info:SetTextColor(0.8, 0.75, 0.65)
    b.resale = Text(b, "GameFontHighlightSmall")
    return b
end

local function BuildCompare(p)
    local lbl = Text(p, "GameFontNormal")
    lbl:SetPoint("TOPLEFT", 10, -10)
    lbl:SetText(T.QTY)
    cmp.qty = CreateFrame("EditBox", nil, p, "InputBoxTemplate")
    cmp.qty:SetSize(50, 20)
    cmp.qty:SetPoint("LEFT", lbl, "RIGHT", 10, 0)
    cmp.qty:SetAutoFocus(false)
    cmp.qty:SetNumeric(true)
    cmp.qty:SetJustifyH("CENTER")
    local function setQty(self)
        local v = math.max(1, math.min(9999, tonumber(self:GetText()) or 1))
        self:ClearFocus()
        -- the global quantity applies to every recipe (own quantities are dropped)
        if v ~= db.cmpQty or next(db.cmpQtys or {}) then db.cmpQty = v; db.cmpQtys = {}; CB.Changed() end
    end
    cmp.qty:SetScript("OnEnterPressed", setQty)
    cmp.qty:SetScript("OnEditFocusLost", setQty)
    local hint = Text(p, "GameFontDisableSmall")
    hint:SetPoint("LEFT", cmp.qty, "RIGHT", 16, 0)
    hint:SetText(T.QTY_HINT .. "   " .. T.BAR_HINT)
    cmp.scroll = Scroll(p, 930, 486)
    cmp.scroll:SetPoint("TOPLEFT", 6, -36)
    cmp.pool = Pool(MakeCmpBlock)
    cmp.empty = Text(p, "GameFontDisable", "CENTER")
    cmp.empty:SetPoint("CENTER")
    cmp.empty:SetWordWrap(true)
    cmp.empty:SetText(T.EMPTY_CMP)
end

local function RenderCompare()
    cmp.pool:Reset()
    cmp.empty:SetShown(#db.cmp == 0)
    local own = CB.Owned()
    local qty = db.cmpQty or 1
    if not cmp.qty:HasFocus() then cmp.qty:SetText(tostring(qty)) end
    local res = {}
    for _, id in ipairs(db.cmp) do
        local rec = CB.recipes[id]
        if rec then
            local q = (db.cmpQtys and db.cmpQtys[id]) or qty
            local full = CB.Plan({ { id = id, qty = q } }, false)
            local withInv = CB.Plan({ { id = id, qty = q } }, true)
            local unitCost, miss = CB.RecipeUnitCost(rec)
            res[#res + 1] = { rec = rec, qty = q, unit = unitCost, total = full.total, inv = withInv.total, root = full.roots[1], miss = miss }
        end
    end
    local best
    for _, x in ipairs(res) do if x.miss == 0 and (not best or x.unit < best) then best = x.unit end end
    local child = cmp.scroll.child
    local y = 0
    for _, x in ipairs(res) do
        local b = cmp.pool:Get(child)
        b:SetPoint("TOPLEFT", 0, y)
        local rec = x.rec
        local qty = x.qty
        local own_q = db.cmpQtys and db.cmpQtys[rec.id]
        b.qtyLbl:SetText(own_q and ("|cffffd100" .. T.QTY_OWN .. "|r") or T.QTY_SHORT)
        if not b.qty:HasFocus() then b.qty:SetText(tostring(qty)) end
        local function setOwn(self)
            local v = math.max(1, math.min(9999, tonumber(self:GetText()) or 1))
            self:ClearFocus()
            db.cmpQtys = db.cmpQtys or {}
            local nv = (v ~= (db.cmpQty or 1)) and v or nil
            if db.cmpQtys[rec.id] ~= nv then db.cmpQtys[rec.id] = nv; CB.Changed() end
        end
        b.qty:SetScript("OnEnterPressed", setOwn)
        b.qty:SetScript("OnEditFocusLost", setOwn)
        b.icon:SetItem(rec.out)
        b.name:SetText(CB.ColorName(rec.out))
        local en = CB.EnName(rec.out)
        local who = CB.KnownBy(rec.id)
        b.sub:SetText((en and en ~= CB.Name(rec.out) and ("|cff9d9d9d" .. en .. "|r  ·  ") or "") .. (CB.PROF_NAMES[rec.prof] or "") .. " " .. rec.skill
            .. (#who > 0 and ("  ·  |cff5fe04a" .. T.KNOWN .. "|r") or "") .. (x.miss > 0 and ("  ·  |cffff5b3a" .. T.PRICES_MISSING:format(x.miss) .. "|r") or ""))
        -- big line: left to buy (stock deducted); small line: total without stock
        local totalTxt = "|cffb0a080" .. T.TOTAL_X:format(qty) .. "|r " .. Money(x.total, x.miss > 0)
        if db.useInv then
            b.cost:SetText("|cffb0a080" .. T.TO_SPEND .. "|r " .. Money(x.inv, x.miss > 0))
            b.total:SetText(totalTxt)
        else
            b.cost:SetText(totalTxt)
            b.total:SetText("")
        end
        local isBest = best and x.miss == 0 and x.unit == best and #res > 1
        b.best:SetShown(isBest)
        local delta = ""
        if isBest then delta = "|cffffd100" .. T.BEST .. "|r"
        elseif best and x.unit > best then delta = "|cffff5b3a" .. T.MORE:format(GetMoneyString(math.floor((x.unit - best) * qty + 0.5), true)) .. "|r" end
        -- the gap goes on the "total" line, so nothing sits on top of the bar
        if db.useInv then b.total:SetText(totalTxt .. (delta ~= "" and ("   " .. delta) or ""))
        else b.total:SetText(delta) end
        b.cbHighlight = isBest and "best" or nil
        PaintPanel(b)
        b.rm:SetScript("OnClick", function() ToggleCmp(rec.id) end)
        b.add:SetScript("OnClick", function() AddToList(rec.id, qty) end)
        b.add:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_LEFT"); GameTooltip:AddLine(T.TO_BENCH_TIP:format(qty), 1, 1, 1, true); GameTooltip:Show()
        end)
        b.add:SetScript("OnLeave", function() GameTooltip:Hide() end)
        -- stacked bar + legend
        for _, s in ipairs(b.segs) do s:Hide() end
        for _, l in ipairs(b.lines) do l:Hide() end
        local tot = (x.root and x.root.cost > 0) and x.root.cost or 1
        local bx = 0
        local kids = x.root and x.root.kids or {}
        -- legend = table of reagents; crafted ones (bolts…) list their own materials below, indented
        local rows = {}
        for i, k in ipairs(kids) do
            local col = PAL[(i - 1) % #PAL + 1]
            local sg = b.segs[i]
            if not sg then sg = b:CreateTexture(nil, "OVERLAY"); b.segs[i] = sg end
            local w = 840 * k.cost / tot
            sg:ClearAllPoints()
            sg:SetPoint("TOPLEFT", b.barBg, "TOPLEFT", bx, 0)
            sg:SetSize(math.max(0.01, w), 12)
            sg:SetColorTexture(col[1], col[2], col[3], 1)
            sg:SetShown(w > 0)
            bx = bx + w
            rows[#rows + 1] = { k = k, col = col, depth = 0 }
            if k.how == "craft" then
                for _, kk in ipairs(k.kids or {}) do rows[#rows + 1] = { k = kk, depth = 1 } end
            end
        end
        for i, row in ipairs(rows) do
            local l = b.lines[i]
            if not l then
                l = CreateFrame("Frame", nil, b)
                l:SetSize(840, 18)
                l:EnableMouse(true)
                l.sw = l:CreateTexture(nil, "ARTWORK"); l.sw:SetSize(10, 10)
                l.icon = IconButton(l, 16)
                l.text = Text(l, "GameFontHighlightSmall")
                l.need = Text(l, "GameFontHighlightSmall", "RIGHT"); l.need:SetPoint("LEFT", 400, 0); l.need:SetWidth(50)
                l.stock = Text(l, "GameFontHighlightSmall", "RIGHT"); l.stock:SetPoint("LEFT", 460, 0); l.stock:SetWidth(90)
                l.short = Text(l, "GameFontHighlightSmall", "RIGHT"); l.short:SetPoint("LEFT", 560, 0); l.short:SetWidth(110)
                l.cost = Text(l, "GameFontHighlightSmall", "RIGHT"); l.cost:SetPoint("RIGHT")
                l:SetScript("OnLeave", function() GameTooltip:Hide() end)
                b.lines[i] = l
            end
            local k, ind = row.k, row.depth * 22
            l:ClearAllPoints()
            l:SetPoint("TOPLEFT", 58, -92 - (i - 1) * 18)
            l.sw:ClearAllPoints(); l.sw:SetPoint("LEFT", ind, 0)
            if row.col then l.sw:SetColorTexture(row.col[1], row.col[2], row.col[3], 1); l.sw:Show() else l.sw:Hide() end
            l.icon:ClearAllPoints(); l.icon:SetPoint("LEFT", ind + 14, 0)
            l.icon:SetItem(k.id)
            l.text:ClearAllPoints(); l.text:SetPoint("LEFT", ind + 34, 0); l.text:SetWidth(360 - ind)
            l.text:SetText((row.depth > 0 and "|cff9d9d9d" or "") .. k.qty .. "×|r " .. CB.ColorName(k.id) .. (k.how == "craft" and ("  |cff3d9cff" .. T.CRAFT .. "|r") or ""))
            l.need:SetText(k.qty)
            local d = CB.OwnedDetail(k.id)
            local have = d.here + d.other
            l.stock:SetText(StockText(k.id))
            local short = k.qty - have
            if short > 0 then l.short:SetText("|cffff5b3a" .. T.SHORT:format(short) .. "|r")
            else l.short:SetText("|cff5fe04a" .. T.ENOUGH .. "|r") end
            l.cost:SetText(row.depth > 0 and "" or Money(k.missing and k.cost == 0 and nil or k.cost, k.missing and k.cost > 0))
            l:SetScript("OnEnter", function(self) StockTip(self, k.id) end)
            l:Show()
        end
        b.hNeed:SetShown(#rows > 0); b.hStock:SetShown(#rows > 0); b.hShort:SetShown(#rows > 0); b.hCost:SetShown(#rows > 0)
        local legendH = #rows * 18 + 14
        b.info:ClearAllPoints()
        b.info:SetPoint("TOPLEFT", 58, -84 - legendH)
        local sell = CB.SellPrice(rec.out)
        b.info:SetText((qty > 1 and (Money(x.unit, x.miss > 0) .. " " .. T.PER_UNIT .. "     ") or "")
            .. T.VENDOR_SELL .. " : " .. Money(sell and sell * qty)
            .. "     " .. T.IN_BAGS .. " : " .. (own[rec.out] or 0))
        b.resale:ClearAllPoints()
        b.resale:SetPoint("TOPLEFT", 58, -102 - legendH)
        local resale, profit = ResaleLine(rec.out, qty, x.total, x.miss > 0)
        b.resale:SetText(resale .. "        " .. profit)
        local hgt = 124 + legendH
        b:SetHeight(hgt)
        y = y - hgt - 8
    end
    child:SetHeight(math.max(10, -y))
end

--------------------------------------------------------------------------------
-- Page 3: inventory & prices
--------------------------------------------------------------------------------

local function MakeCharRow(parent)
    local r = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
    r:SetSize(24, 24)
    r.name = Text(r, "GameFontHighlight")
    r.name:SetPoint("TOPLEFT", r, "TOPRIGHT", 2, -1)
    r.info = Text(r, "GameFontDisableSmall")
    r.info:SetPoint("TOPLEFT", r.name, "BOTTOMLEFT", 0, -1)
    return r
end

local function MakePriceRow(parent)
    local r = CreateFrame("Frame", nil, parent)
    r:SetSize(600, 30)
    r.bg = r:CreateTexture(nil, "BACKGROUND")
    r.bg:SetAllPoints()
    r.icon = IconButton(r, 24)
    r.icon:SetPoint("LEFT", 4, 0)
    r.name = Text(r, "GameFontHighlight")
    r.name:SetPoint("TOPLEFT", 34, -2); r.name:SetWidth(230)
    r.en = Text(r, "GameFontDisableSmall")
    r.en:SetPoint("BOTTOMLEFT", 34, 2); r.en:SetWidth(230)
    r.price = CreateFrame("Button", nil, r)
    r.price:SetSize(120, 28)
    r.price:SetPoint("LEFT", 270, 0)
    r.price.text = Text(r.price, "GameFontHighlight", "RIGHT")
    r.price.text:SetPoint("TOPRIGHT", 0, -2)
    r.price.src = Text(r.price, "GameFontDisableSmall", "RIGHT")
    r.price.src:SetPoint("BOTTOMRIGHT", 0, 2)
    r.price:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
    r.stock = StockButton(r, 70)
    r.stock:SetPoint("LEFT", 396, 0)
    r.used = Text(r, "GameFontDisableSmall", "RIGHT")
    r.used:SetPoint("LEFT", 470, 0); r.used:SetWidth(110)
    return r
end

local function BuildInventory(p)
    local left = Panel(p)
    left:SetPoint("TOPLEFT", 6, -4)
    left:SetSize(330, 520)
    local h = Header(left, T.CHARS)
    h:SetPoint("TOPLEFT", 12, -10)
    inv.help = Text(left, "GameFontHighlightSmall")
    inv.help:SetPoint("TOPLEFT", 12, -34)
    inv.help:SetWidth(306)
    inv.help:SetWordWrap(true)
    inv.help:SetTextColor(0.75, 0.68, 0.55)
    inv.help:SetText(T.CHARS_HELP)
    inv.charScroll = Scroll(left, 300, 400)
    inv.charScroll:SetPoint("TOPLEFT", 10, -90)
    inv.charPool = Pool(MakeCharRow)
    inv.atr = Text(left, "GameFontRedSmall")
    inv.atr:SetPoint("BOTTOMLEFT", 12, 10)
    inv.atr:SetWidth(306)
    inv.atr:SetWordWrap(true)

    local right = Panel(p)
    right:SetPoint("TOPLEFT", left, "TOPRIGHT", 6, 0)
    right:SetSize(640, 520)
    local h2 = Header(right, T.PRICES)
    h2:SetPoint("TOPLEFT", 12, -10)
    inv.filter = CreateFrame("EditBox", nil, right, "SearchBoxTemplate")
    inv.filter:SetSize(200, 20)
    inv.filter:SetPoint("TOPLEFT", 200, -8)
    inv.filter:SetAutoFocus(false)
    if inv.filter.Instructions then inv.filter.Instructions:SetText(T.FILTER) end
    inv.filter:HookScript("OnTextChanged", function() CB.Changed() end)
    local reset = Btn(right, T.RESET_MANUAL, 190, 22)
    reset:SetPoint("TOPRIGHT", -10, -7)
    reset:SetScript("OnClick", function() wipe(db.manual); CB.Changed() end)
    inv.priceScroll = Scroll(right, 600, 470)
    inv.priceScroll:SetPoint("TOPLEFT", 8, -40)
    inv.pricePool = Pool(MakePriceRow)
end

local function RenderInventory()
    inv.charPool:Reset(); inv.pricePool:Reset()
    local keys = {}
    for k in pairs(db.chars) do keys[#keys + 1] = k end
    table.sort(keys)
    local y = 0
    for _, k in ipairs(keys) do
        local c = db.chars[k]
        local r = inv.charPool:Get(inv.charScroll.child)
        r:SetPoint("TOPLEFT", 0, y)
        r:SetChecked(db.selChars[k] ~= false)
        r:SetScript("OnClick", function(self) if self:GetChecked() then db.selChars[k] = nil else db.selChars[k] = false end; CB.Changed() end)
        r.name:SetText(CLASS_HEX(c.class) .. k .. "|r")
        local n = 0
        for _, src in ipairs({ c.bags, c.bank }) do for _, v in pairs(src or {}) do n = n + v end end
        local skills = {}
        for prof, s in pairs(c.skills or {}) do if CB.PROF_NAMES[prof] then skills[#skills + 1] = T.SKILL:format(CB.PROF_NAMES[prof], s[1]) end end
        r.info:SetText(T.ITEMS:format(n) .. "  ·  " .. (c.bankAt and T.BANK_SEEN:format(date("%d/%m", c.bankAt)) or T.BANK_NEVER)
            .. (#skills > 0 and ("\n" .. table.concat(skills, ", ")) or ""))
        y = y - 46
    end
    inv.charScroll.child:SetHeight(math.max(10, -y))
    inv.atr:SetText(CB.HasAuctionator() and "" or T.NO_ATR)

    -- reagents of the selected profession
    local own = CB.Owned()
    local seen, ids = {}, {}
    for _, rec in ipairs(CB.byProf[db.prof] or {}) do
        for _, x in ipairs(rec.re) do if not seen[x[1]] then seen[x[1]] = true; ids[#ids + 1] = x[1] end end
    end
    local f = CB.Norm(inv.filter:GetText())
    local list = {}
    for _, id in ipairs(ids) do
        if f == "" or CB.Norm(CB.Name(id)):find(f, 1, true) or CB.Norm(CB.EnName(id) or ""):find(f, 1, true) then list[#list + 1] = id end
    end
    table.sort(list, function(a, b) return CB.Norm(CB.Name(a)) < CB.Norm(CB.Name(b)) end)
    local py = 0
    for i, id in ipairs(list) do
        local r = inv.pricePool:Get(inv.priceScroll.child)
        r:SetPoint("TOPLEFT", 0, py)
        r.bg:SetColorTexture(1, 0.85, 0.5, i % 2 == 0 and 0.05 or 0)
        r.icon:SetItem(id)
        r.name:SetText(CB.ColorName(id))
        local en = CB.EnName(id)
        r.en:SetText(en and en ~= CB.Name(id) and en or "")
        local price, src = CB.Price(id)
        r.price.text:SetText(Money(price))
        local s = T.SRC[src or "none"]
        if src == "ah" then
            local age = CB.AuctionAge(id)
            if age then s = s .. " · " .. (age == 0 and T.AGE0 or T.AGE:format(age)) end
        end
        r.price.src:SetText(s)
        r.price:SetScript("OnClick", function() EditPrice(id) end)
        r.stock.text:SetText(own[id] and StockText(id) or "")
        r.stock:SetScript("OnEnter", function(self) StockTip(self, id) end)
        local users = 0
        for _, u in ipairs(CB.users[id] or {}) do if u.prof == db.prof then users = users + 1 end end
        r.used:SetText(T.USED_IN:format(users))
        py = py - 32
    end
    inv.priceScroll.child:SetHeight(math.max(10, -py))
end

--------------------------------------------------------------------------------
-- Frame + tabs
--------------------------------------------------------------------------------

local function SetPage(i)
    page = i
    PanelTemplates_SetTab(frame, i)
    if CB.ApplySkin then CB.ApplySkin() end
    for k, pg in ipairs(pages) do pg:SetShown(k == i) end
    if search and search.Instructions then
        search.Instructions:SetText(i == 2 and (FR and "Ajouter au comparateur…" or "Add to comparison…") or T.SEARCH)
    end
    CB.Refresh()
end

local function Build()
    if frame then return end
    frame = CreateFrame("Frame", "CraftBenchFrame", UIParent, "ButtonFrameTemplate")
    frame:SetSize(W, H)
    frame:SetPoint("CENTER")
    frame:SetFrameStrata("HIGH")
    frame:SetToplevel(true)
    frame:SetMovable(true)
    frame:SetClampedToScreen(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
    if frame.SetTitle then frame:SetTitle(L.TITLE) elseif frame.TitleText then frame.TitleText:SetText(L.TITLE) end
    local portrait = frame.PortraitContainer and frame.PortraitContainer.portrait or frame.portrait
    if portrait then portrait:SetTexture("Interface\\Icons\\Trade_Tailoring") end
    tinsert(UISpecialFrames, "CraftBenchFrame")
    frame:Hide()

    BuildSearch(frame)
    BuildProfButton(frame)
    atrNote = Text(frame, "GameFontDisableSmall", "RIGHT")
    atrNote:SetPoint("TOPRIGHT", -16, -38)

    for i = 1, 3 do
        local pg = CreateFrame("Frame", nil, frame)
        pg:SetPoint("TOPLEFT", 10, -66)
        pg:SetPoint("BOTTOMRIGHT", -10, 30)
        pages[i] = pg
    end
    BuildBench(pages[1])
    BuildCompare(pages[2])
    BuildInventory(pages[3])

    local labels = { T.TAB_BENCH, T.TAB_CMP, T.TAB_INV }
    for i = 1, 3 do
        local tab = CreateFrame("Button", "CraftBenchFrameTab" .. i, frame, "PanelTabButtonTemplate")
        tab:SetID(i)
        tab:SetText(labels[i])
        if i == 1 then tab:SetPoint("TOPLEFT", frame, "BOTTOMLEFT", 12, 2)
        else tab:SetPoint("LEFT", _G["CraftBenchFrameTab" .. (i - 1)], "RIGHT", -14, 0) end
        tab:SetScript("OnClick", function() SetPage(i) end)
        tab.cbArt = {}
        for _, r in ipairs({ tab:GetRegions() }) do
            if r:IsObjectType("Texture") then tab.cbArt[#tab.cbArt + 1] = r end
        end
        tab.cbFill = Flat(tab, DARK.side, "BACKGROUND", 1)
        tab.cbFill:SetPoint("TOPLEFT", 6, -2); tab.cbFill:SetPoint("BOTTOMRIGHT", -6, 4)
        tab.cbLine = tab:CreateTexture(nil, "ARTWORK")
        tab.cbLine:SetPoint("BOTTOMLEFT", tab.cbFill, "BOTTOMLEFT"); tab.cbLine:SetPoint("BOTTOMRIGHT", tab.cbFill, "BOTTOMRIGHT")
        tab.cbLine:SetHeight(2)
        Accent(tab.cbLine, true)
        skinned.tabs[i] = tab
        if PanelTemplates_TabResize then PanelTemplates_TabResize(tab, 0) end
    end
    PanelTemplates_SetNumTabs(frame, 3)

    -- dark chrome: own background, title bar and accent line over the game's frame art
    local chrome = CreateFrame("Frame", nil, frame)
    chrome:SetAllPoints()
    chrome:SetFrameLevel(frame:GetFrameLevel())
    chrome.bg = Flat(chrome, DARK.window, "BACKGROUND")
    chrome.bg:SetAllPoints()
    chrome.bar = Flat(chrome, DARK.side, "BORDER")
    chrome.bar:SetPoint("TOPLEFT"); chrome.bar:SetPoint("TOPRIGHT"); chrome.bar:SetHeight(26)
    chrome.line = chrome:CreateTexture(nil, "ARTWORK")
    chrome.line:SetPoint("TOPLEFT", chrome.bar, "BOTTOMLEFT"); chrome.line:SetPoint("TOPRIGHT", chrome.bar, "BOTTOMRIGHT")
    chrome.line:SetHeight(2)
    Accent(chrome.line, true)
    chrome.edge = Edges(chrome, DARK.cardLine)
    frame.cbChrome = chrome
    frame.cbArt = {}
    for _, k in ipairs({ "NineSlice", "Bg", "TopTileStreaks", "Inset", "PortraitContainer", "portrait", "PortraitFrame" }) do
        if frame[k] then frame.cbArt[#frame.cbArt + 1] = frame[k] end
    end

    -- dark close button: our own button with a plain cross that turns red on
    -- hover; the game's red button is hidden while the dark skin is on (fading
    -- its textures did not work: the game repaints them)
    local x = CreateFrame("Button", nil, frame)
    x:SetSize(26, 26)
    x:SetPoint("TOPRIGHT", 0, 0)
    x:SetFrameLevel(frame:GetFrameLevel() + 20)
    x.hl = Flat(x, { 1, 0.36, 0.3, 0.15 }, "BACKGROUND")
    x.hl:SetAllPoints()
    x.hl:Hide()
    x.lines = {}
    for i, rot in ipairs({ math.pi / 4, -math.pi / 4 }) do
        local t = x:CreateTexture(nil, "ARTWORK")
        t:SetColorTexture(1, 1, 1, 1)
        t:SetSize(13, 2)
        t:SetPoint("CENTER")
        t:SetRotation(rot)
        x.lines[i] = t
    end
    local function PaintX(hover)
        local c = hover and { 1, 0.36, 0.3 } or DARK.dim
        for _, t in ipairs(x.lines) do t:SetVertexColor(c[1], c[2], c[3]) end
        x.hl:SetShown(hover)
    end
    PaintX(false)
    x:SetScript("OnEnter", function() PaintX(true) end)
    x:SetScript("OnLeave", function() PaintX(false) end)
    x:SetScript("OnClick", function() frame:Hide() end)
    frame.cbClose = x
    frame.cbBlizzClose = frame.CloseButton or _G.CraftBenchFrameCloseButton

    local skinBtn = Btn(frame, "", 150, 22)
    skinBtn:SetPoint("TOPRIGHT", -16, -35)
    skinBtn:SetScript("OnClick", function()
        db.skin = IsDark() and "classic" or "dark"
        CB.ApplySkin()
    end)
    skinBtn:HookScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOMRIGHT"); GameTooltip:AddLine(T.SKIN_TIP, 1, 1, 1, true); GameTooltip:Show()
    end)
    skinBtn:HookScript("OnLeave", function() GameTooltip:Hide() end)
    frame.cbSkinBtn = skinBtn
    local trackBtn = Btn(frame, "", 150, 22)
    trackBtn:SetPoint("RIGHT", skinBtn, "LEFT", -8, 0)
    trackBtn:SetScript("OnClick", function() CB.ToggleTracker() end)
    trackBtn:SetText((db.tracker and db.tracker.shown) and T.TR_HIDE or T.TR_SHOW)
    frame.cbTrackBtn = trackBtn
    atrNote:ClearAllPoints()
    atrNote:SetPoint("RIGHT", trackBtn, "LEFT", -10, 0)

    CB.ApplySkin()
    frame:SetScript("OnShow", function() CB.Changed() end)
end

function CB.ApplySkin()
    local dark = IsDark()
    for _, f in ipairs(skinned.panels) do PaintPanel(f) end
    for _, b in ipairs(skinned.buttons) do SkinButton(b) end
    for _, sf in ipairs(skinned.scrolls) do SkinScroll(sf) end
    for _, c in ipairs(skinned.crosses) do SkinCross(c) end
    if not frame then return end
    frame.cbClose:SetShown(dark)
    if frame.cbBlizzClose then frame.cbBlizzClose:SetShown(not dark) end
    for _, a in ipairs(frame.cbArt) do a:SetShown(not dark) end
    frame.cbChrome:SetShown(dark)
    local title = frame.TitleContainer and frame.TitleContainer.TitleText or frame.TitleText
    if title then
        if dark then title:SetTextColor(DARK.text[1], DARK.text[2], DARK.text[3])
        else title:SetTextColor(NORMAL_FONT_COLOR.r, NORMAL_FONT_COLOR.g, NORMAL_FONT_COLOR.b) end
    end
    for i, tab in ipairs(skinned.tabs) do
        for _, t in ipairs(tab.cbArt) do t:SetAlpha(dark and 0 or 1) end
        tab.cbFill:SetShown(dark)
        tab.cbLine:SetShown(dark and i == page)
        local fs = tab:GetFontString()
        if fs then
            local c
            if dark then c = i == page and DARK.text or DARK.dim
            else c = i == page and { 1, 1, 1 } or { NORMAL_FONT_COLOR.r, NORMAL_FONT_COLOR.g, NORMAL_FONT_COLOR.b } end
            fs:SetTextColor(c[1], c[2], c[3])
        end
    end
    frame.cbSkinBtn:SetText(T.SKIN:format(T.SKINS[dark and "dark" or "classic"]))
end

function CB.IsShown() return frame and frame:IsShown() end

function CB.Refresh()
    if CB.RefreshTracker then CB.RefreshTracker() end
    if not (frame and frame:IsShown()) then return end
    CB.ResetMemo()
    local tabs = { T.TAB_BENCH .. " (" .. #db.list .. ")", T.TAB_CMP .. " (" .. #db.cmp .. ")", T.TAB_INV }
    for i = 1, 3 do
        local tab = _G["CraftBenchFrameTab" .. i]
        tab:SetText(tabs[i])
        if PanelTemplates_TabResize then PanelTemplates_TabResize(tab, 0) end
    end
    atrNote:SetText(CB.HasAuctionator() and "" or T.NO_ATR)
    if page == 1 then RenderBench() elseif page == 2 then RenderCompare() else RenderInventory() end
end

function CraftBench_Toggle()
    if not CB.LoadRecipes() then return end
    Build()
    if frame:IsShown() then frame:Hide(); return end
    if not CB.byProf[db.prof] then db.prof = 197 end
    SetProf(db.prof)
    frame:Show()
    SetPage(page)
end

-- open on a recipe (from the profession window)
local function OpenOnRecipe(recipeID)
    if not CB.LoadRecipes() then return end
    Build()
    local rec = recipeID and CB.recipes[recipeID]
    if rec then
        if rec.prof ~= db.prof then db.prof = rec.prof end
        AddToList(rec.id)
    end
    SetProf(db.prof)
    frame:Show()
    SetPage(1)
end


--------------------------------------------------------------------------------
-- On-screen list: a small movable window that stays up while you play. It shows
-- the bench list (recipes with - qty + and remove) and the materials with what
-- you own against what is needed; recipes can be added from its own search.
--------------------------------------------------------------------------------

local tr -- the window
local TR_W, TR_MAXH = 350, 440

local function TrackerSearch(text)
    local out, seen = {}, {}
    local function take(prof)
        for _, h in ipairs(CB.Search(text, prof)) do
            if not seen[h.recipe.id] and #out < 8 then seen[h.recipe.id] = true; out[#out + 1] = h end
        end
    end
    take(db.prof)
    for prof in pairs(CB.byProf) do if prof ~= db.prof and #out < 8 then take(prof) end end
    return out
end

local function TrackerAdd(rec)
    AddToList(rec.id)
    for _, e in ipairs(db.list) do if e.id == rec.id then e.track = true end end
    tr.search:SetText("")
    tr.search:ClearFocus()
    tr.sugg:Hide()
end

local function TrackerSuggest()
    local text = tr.search:GetText()
    if not CB.LoadRecipes() or #CB.Norm(text) < 2 then tr.sugg:Hide(); return end
    tr.hits = TrackerSearch(text)
    for i = 1, 8 do
        local r, h = tr.suggRows[i], tr.hits[i]
        if h then
            r.icon:SetItem(h.recipe.out)
            r.name:SetText(CB.ColorName(h.recipe.out) .. "  |cff9d9d9d" .. (CB.PROF_NAMES[h.recipe.prof] or "") .. " " .. h.recipe.skill .. "|r")
            r:SetScript("OnClick", function() TrackerAdd(h.recipe) end)
            r:Show()
        else
            r:Hide()
        end
    end
    tr.sugg:SetHeight(math.max(1, #tr.hits) * 22 + 6)
    tr.sugg:SetShown(#tr.hits > 0)
end

local function TrRow(parent)
    local r = CreateFrame("Frame", nil, parent)
    r:SetSize(TR_W - 34, 22) -- same width as the scroll child, or the right side is clipped
    r.check = r:CreateTexture(nil, "ARTWORK")
    r.check:SetSize(14, 14)
    r.check:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
    r.icon = IconButton(r, 18)
    r.name = Text(r, "GameFontHighlightSmall")
    r.val = Text(r, "GameFontHighlightSmall", "RIGHT")
    r.val:SetPoint("RIGHT", -2, 0)
    r.del = CrossButton(r, 18); r.del:SetPoint("RIGHT", 0, 0)
    r.plus = Btn(r, "+", 18, 18); r.plus:SetPoint("RIGHT", r.del, "LEFT", -2, 0)
    r.qty = Text(r, "GameFontHighlightSmall", "CENTER"); r.qty:SetWidth(30); r.qty:SetPoint("RIGHT", r.plus, "LEFT", -2, 0)
    r.minus = Btn(r, "-", 18, 18); r.minus:SetPoint("RIGHT", r.qty, "LEFT", -2, 0)
    r.head = Text(r, "GameFontNormal")
    r.head:SetPoint("LEFT", 2, 0)
    r.headR = Text(r, "GameFontDisableSmall", "RIGHT")
    r.headR:SetPoint("RIGHT", -2, 0)
    r.line = r:CreateTexture(nil, "ARTWORK")
    r.line:SetPoint("BOTTOMLEFT"); r.line:SetPoint("BOTTOMRIGHT"); r.line:SetHeight(1)
    r.line:SetColorTexture(0.75, 0.6, 0.3, 0.5)
    function r:Kind(kind, depth)
        local isHead, isRec, isMat = kind == "head", kind == "rec", kind == "mat"
        self.head:SetShown(isHead); self.headR:SetShown(isHead); self.line:SetShown(isHead)
        self.icon:SetShown(not isHead); self.name:SetShown(not isHead)
        self.minus:SetShown(isRec); self.plus:SetShown(isRec); self.qty:SetShown(isRec); self.del:SetShown(isRec)
        self.val:SetShown(isMat)
        self.check:Hide()
        local x = (depth or 0) * 16
        self.icon:ClearAllPoints(); self.icon:SetPoint("LEFT", 2 + x, 0)
        self.name:ClearAllPoints(); self.name:SetPoint("LEFT", 24 + x, 0)
        local w = self:GetWidth()
        self.name:SetWidth(isRec and (w - 24 - x - 100) or (w - 24 - x - 74))
        self.check:ClearAllPoints(); self.check:SetPoint("RIGHT", self.icon, "LEFT", -1, 0)
    end
    return r
end

function CB.RefreshTracker()
    if not (tr and tr:IsShown()) then return end
    if not CB.LoadRecipes() then return end
    CB.ResetMemo()
    tr.pool:Reset()
    local sc = tr.scroll.child
    local y = 0
    -- the scroll bar only shows when the list is longer than the window allows;
    -- it then gets its room on the right (and above / below for its arrows)
    local rowW = tr.scrolling and (TR_W - 58) or (TR_W - 34)
    local function row(kind, depth)
        local r = tr.pool:Get(sc)
        r:SetWidth(rowW)
        r:ClearAllPoints()
        r:SetPoint("TOPLEFT", 0, y)
        r:Kind(kind, depth)
        y = y - 22
        return r
    end
    local tracked = {}
    for _, e in ipairs(db.list) do if e.track then tracked[#tracked + 1] = e end end
    tr.empty:SetShown(#tracked == 0)
    if #tracked > 0 then
        local h = row("head"); h.head:SetText(T.TR_PLANNED); h.headR:SetText("")
        for _, e in ipairs(tracked) do
            local rec = CB.recipes[e.id]
            if rec then
                local r = row("rec")
                r.icon:SetItem(rec.out)
                r.name:SetText(CB.ColorName(rec.out))
                r.qty:SetText(e.qty)
                r.minus:SetScript("OnClick", function() e.qty = math.max(1, e.qty - 1); e.ex = nil; CB.Changed() end)
                r.plus:SetScript("OnClick", function() e.qty = e.qty + 1; e.ex = nil; CB.Changed() end)
                -- the cross takes it off this list only; it stays on the bench
                r.del:SetScript("OnClick", function() e.track = nil; CB.Changed() end)
            end
        end
        y = y - 4
        h = row("head"); h.head:SetText(T.TR_MATS); h.headR:SetText(T.TR_HAVE)
        -- materials: direct reagents, with what a crafted one is made of underneath
        local plan = CB.Plan(tracked, db.useInv)
        for id, a in pairs(plan.agg) do a.id = id end
        local function order(list)
            table.sort(list, function(p, q)
                if (p.craft > 0) ~= (q.craft > 0) then return p.craft > 0 end
                return p.id < q.id
            end)
            return list
        end
        local placed = {}
        local function add(a, depth)
            if placed[a.id] then return end
            placed[a.id] = true
            local r = row("mat", depth)
            r.icon:SetItem(a.id)
            local d = CB.OwnedDetail(a.id)
            local have = d.here + d.other
            local name = CB.ColorName(a.id)
            if a.craft > 0 then name = name .. "  |cff3d9cff" .. T.CRAFT .. " " .. a.craft .. "|r" end
            r.name:SetText(name)
            local ok = have >= a.need
            r.val:SetText((ok and "|cff5fe04a" or (have > 0 and "|cffffd100" or "|cffff5b3a")) .. have .. "|r |cff9d9d9d/|r " .. a.need)
            r.check:SetShown(ok and depth == 0)
            if depth >= 2 then return end
            local kids = {}
            for _, k in pairs(plan.agg) do
                if not k.direct and k.parents[a.id] and not placed[k.id] then kids[#kids + 1] = k end
            end
            if a.craft > 0 then for _, k in ipairs(order(kids)) do add(k, depth + 1) end end
        end
        local tops = {}
        for _, a in pairs(plan.agg) do if a.direct then tops[#tops + 1] = a end end
        for _, a in ipairs(order(tops)) do add(a, 0) end
    end
    local contentH = -y
    local scrolling = contentH > TR_MAXH
    if scrolling ~= (tr.scrolling or false) then
        tr.scrolling = scrolling
        return CB.RefreshTracker() -- lay the rows out again at the other width
    end
    sc:SetHeight(math.max(10, contentH))
    sc:SetWidth(rowW)
    local bar = tr.scroll.ScrollBar
    if bar then bar:SetShown(scrolling) end
    tr.scroll:ClearAllPoints()
    tr.scroll:SetPoint("TOPLEFT", 12, scrolling and -74 or -56)
    tr.scroll:SetWidth(rowW)
    local viewH = scrolling and TR_MAXH or math.max(contentH, 40)
    tr.scroll:SetHeight(viewH)
    tr:SetHeight(viewH + (scrolling and 100 or 66))
    if not scrolling then tr.scroll:SetVerticalScroll(0) end
end

local function SaveTrackerPos()
    local p, _, rp, x, y = tr:GetPoint(1)
    db.tracker = db.tracker or {}
    db.tracker.point = { p, rp, x, y }
end

local function BuildTracker()
    if tr then return end
    tr = Panel(UIParent)
    tr:SetSize(TR_W, 200)
    tr:SetFrameStrata("MEDIUM")
    tr:SetClampedToScreen(true)
    tr:SetMovable(true)
    tr:EnableMouse(true)
    tr:RegisterForDrag("LeftButton")
    tr:SetScript("OnDragStart", tr.StartMoving)
    tr:SetScript("OnDragStop", function(self) self:StopMovingOrSizing(); SaveTrackerPos() end)
    local pt = db.tracker and db.tracker.point
    if pt then tr:SetPoint(pt[1], UIParent, pt[2], pt[3], pt[4]) else tr:SetPoint("RIGHT", UIParent, "RIGHT", -80, 60) end

    tr.title = CreateFrame("Button", nil, tr)
    tr.title:SetPoint("TOPLEFT", 10, -6)
    tr.title:SetSize(TR_W - 50, 20)
    tr.title.text = Text(tr.title, "GameFontNormal")
    tr.title.text:SetPoint("LEFT")
    tr.title.text:SetText("|TInterface\\Icons\\Trade_Tailoring:14:14:0:0:64:64:5:59:5:59|t " .. L.TITLE)
    tr.title:RegisterForDrag("LeftButton")
    tr.title:SetScript("OnDragStart", function() tr:StartMoving() end)
    tr.title:SetScript("OnDragStop", function() tr:StopMovingOrSizing(); SaveTrackerPos() end)
    tr.title:SetScript("OnClick", function() if not (frame and frame:IsShown()) then CraftBench_Toggle() end end)
    tr.title:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP"); GameTooltip:AddLine(T.TR_TIP, 1, 1, 1, true); GameTooltip:Show()
    end)
    tr.title:SetScript("OnLeave", function() GameTooltip:Hide() end)
    tr.close = CrossButton(tr, 20)
    tr.close:SetPoint("TOPRIGHT", -6, -6)
    tr.close:SetScript("OnClick", function() CB.ToggleTracker(false) end)

    tr.search = CreateFrame("EditBox", nil, tr, "SearchBoxTemplate")
    tr.search:SetSize(TR_W - 26, 20)
    tr.search:SetPoint("TOPLEFT", 14, -30)
    tr.search:SetAutoFocus(false)
    if tr.search.Instructions then tr.search.Instructions:SetText(T.TR_ADD) end
    tr.search:HookScript("OnTextChanged", function(_, user) if user then TrackerSuggest() end end)
    tr.search:SetScript("OnEnterPressed", function(self)
        if tr.hits and tr.hits[1] and tr.sugg:IsShown() then TrackerAdd(tr.hits[1].recipe) else self:ClearFocus() end
    end)
    tr.search:SetScript("OnEscapePressed", function(self) self:SetText(""); self:ClearFocus(); tr.sugg:Hide() end)
    tr.search:HookScript("OnEditFocusLost", function() C_Timer.After(0.2, function() if tr.sugg:IsShown() and not tr.sugg:IsMouseOver() then tr.sugg:Hide() end end) end)

    tr.sugg = Panel(tr)
    tr.sugg:SetFrameStrata("DIALOG")
    tr.sugg:SetPoint("TOPLEFT", tr.search, "BOTTOMLEFT", -6, -2)
    tr.sugg:SetWidth(TR_W - 14)
    tr.sugg:Hide()
    tr.suggRows = {}
    for i = 1, 8 do
        local r = CreateFrame("Button", nil, tr.sugg)
        r:SetSize(TR_W - 26, 22)
        r:SetPoint("TOPLEFT", 6, -3 - (i - 1) * 22)
        r:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
        r.icon = IconButton(r, 18); r.icon:SetPoint("LEFT", 2, 0); r.icon:EnableMouse(false)
        r.name = Text(r, "GameFontHighlightSmall"); r.name:SetPoint("LEFT", 24, 0); r.name:SetWidth(TR_W - 56)
        tr.suggRows[i] = r
    end

    tr.scroll = Scroll(tr, TR_W - 34, 100)
    tr.scroll:SetPoint("TOPLEFT", 12, -56)
    tr.scroll.child:SetWidth(TR_W - 34)
    tr.pool = Pool(TrRow)
    tr.empty = Text(tr, "GameFontDisableSmall", "CENTER")
    tr.empty:SetPoint("TOP", 0, -66)
    tr.empty:SetWidth(TR_W - 30)
    tr.empty:SetWordWrap(true)
    tr.empty:SetText(T.TR_EMPTY)
    tr:Hide()
end

function CB.ToggleTracker(show)
    if not CB.LoadRecipes() then return end
    BuildTracker()
    if show == nil then show = not tr:IsShown() end
    db.tracker = db.tracker or {}
    db.tracker.shown = show and true or false
    tr:SetShown(show)
    if frame and frame.cbTrackBtn then frame.cbTrackBtn:SetText(show and T.TR_HIDE or T.TR_SHOW) end
    if show then CB.RefreshTracker() end
end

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
        Build()
        if profID and CB.byProf[profID] then db.prof = profID end
        SetProf(db.prof)
        frame:Show()
        SetPage(1)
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

--------------------------------------------------------------------------------
-- Profession window button (side tab, above ForeverRecipeBook's)
--------------------------------------------------------------------------------

local function SelectedRecipe()
    local pf = rawget(_G, "ProfessionsFrame")
    local form = pf and pf.CraftingPage and pf.CraftingPage.SchematicForm
    if form then
        local ok, info = pcall(function() return form.GetRecipeInfo and form:GetRecipeInfo() or form.currentRecipeInfo end)
        if ok and info and info.recipeID then return info.recipeID end
    end
end

function CB.AttachProfessionButton()
    if InCombatLockdown() then return end
    for _, name in ipairs({ "ProfessionsFrame", "TradeSkillFrame" }) do
        local parent = rawget(_G, name)
        if parent and not parent.craftBenchButton then
            local ok, b = pcall(CreateFrame, "Frame", nil, parent, "LargeSideTabButtonTemplate")
            if ok and b then
                parent.craftBenchButton = b
                b:SetFrameLevel(parent:GetFrameLevel() + 30)
                b:EnableMouse(true)
                if b.SetFillToInterior then b:SetFillToInterior(true) end
                if b.SetChecked then b:SetChecked(false) end
                -- ForeverRecipeBook sits at y = 82, Blizzard's training tab below it
                b:SetPoint("BOTTOMLEFT", parent, "BOTTOMRIGHT", 0, 130)
                if b.Icon then b.Icon:SetTexture("Interface\\Icons\\INV_Misc_Coin_02") end
                if b.SetCustomOnMouseUpHandler then
                    b:SetCustomOnMouseUpHandler(function(self, button, upInside)
                        if self.SetChecked then self:SetChecked(false) end
                        if button == "LeftButton" and upInside then OpenOnRecipe(SelectedRecipe()) end
                    end)
                else
                    b:SetScript("OnMouseUp", function() OpenOnRecipe(SelectedRecipe()) end)
                end
                b:HookScript("OnEnter", function(self)
                    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                    GameTooltip:AddLine("|cff4fb5ff" .. L.TITLE .. "|r |cffffd100by Maels Nikita|r")
                    GameTooltip:AddLine(T.PROF_TIP, 1, 1, 1)
                    GameTooltip:Show()
                end)
                b:HookScript("OnLeave", function() GameTooltip:Hide() end)
                b:Show()
            end
        end
    end
end

--------------------------------------------------------------------------------
-- Minimap button (same look as the author's other addons)
--------------------------------------------------------------------------------

local mm
local function PlaceButton()
    local angle = math.rad(db.minimap.angle or 200)
    local r = (Minimap:GetWidth() / 2) + 5
    mm:ClearAllPoints()
    mm:SetPoint("CENTER", Minimap, "CENTER", math.cos(angle) * r, math.sin(angle) * r)
end

local function DragButton()
    local mx, my = Minimap:GetCenter()
    local cx, cy = GetCursorPosition()
    local scale = Minimap:GetEffectiveScale()
    db.minimap.angle = math.deg(math.atan2(cy / scale - my, cx / scale - mx)) % 360
    PlaceButton()
end

local function CreateMinimapButton()
    if mm or not Minimap then return end
    mm = CreateFrame("Button", "CraftBench_MinimapButton", Minimap)
    mm:SetSize(31, 31)
    mm:SetFrameStrata("MEDIUM")
    mm:SetFrameLevel(8)
    mm:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    mm:RegisterForDrag("LeftButton")
    mm:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
    local bg = mm:CreateTexture(nil, "BACKGROUND")
    bg:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
    bg:SetSize(20, 20)
    bg:SetPoint("TOPLEFT", 7, -5)
    local icon = mm:CreateTexture(nil, "ARTWORK")
    icon:SetTexture("Interface\\Icons\\Trade_Tailoring")
    icon:SetSize(19, 19)
    icon:SetPoint("TOPLEFT", 6, -5)
    icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    local border = mm:CreateTexture(nil, "OVERLAY")
    border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    border:SetSize(53, 53)
    border:SetPoint("TOPLEFT")
    mm:SetScript("OnClick", function(_, btn) if btn == "RightButton" then CB.ToggleTracker() else CraftBench_Toggle() end end)
    mm:SetScript("OnDragStart", function(self) self:SetScript("OnUpdate", DragButton) end)
    mm:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
    mm:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:AddLine("|cff4fb5ff" .. L.TITLE .. "|r |cffffd100by Maels Nikita|r")
        for _, row in ipairs(T.TIP_LINES) do GameTooltip:AddDoubleLine(row[1], row[2], 0.8, 0.8, 0.8, 1, 1, 1) end
        GameTooltip:Show()
    end)
    mm:SetScript("OnLeave", function() GameTooltip:Hide() end)
    PlaceButton()
    mm:SetShown(not db.minimap.hide)
end

--------------------------------------------------------------------------------
-- Entry points
--------------------------------------------------------------------------------

SLASH_CRAFTBENCH1 = "/etabli"
SLASH_CRAFTBENCH2 = "/craftbench"
SlashCmdList.CRAFTBENCH = function(msg)
    msg = (msg or ""):lower():match("^%s*(.-)%s*$")
    if msg == "suivi" or msg == "liste" or msg == "tracker" or msg == "list" then CB.ToggleTracker(); return end
    if msg == "skin" or msg == "apparence" then
        db.skin = db.skin == "dark" and "classic" or "dark"
        if CB.ApplySkin then CB.ApplySkin() end
        return
    end
    if msg == "bouton" or msg == "button" then
        db.minimap.hide = not db.minimap.hide
        if mm then mm:SetShown(not db.minimap.hide) end
        return
    end
    CraftBench_Toggle()
end

function CB.OnLogin()
    db = CraftBenchDB
    CreateMinimapButton()
    CB.AttachProfessionButton()
    CB.HookOneForAll()
    -- 1.5.0: the on-screen list shows pinned recipes; pin what it showed before
    if not db.trackInit then
        if db.tracker and db.tracker.shown then for _, e in ipairs(db.list) do e.track = true end end
        db.trackInit = true
    end
    if db.tracker and db.tracker.shown then C_Timer.After(1, function() CB.ToggleTracker(true) end) end
end
