--------------------------------------------------------------------------------
-- Craft Bench (Établi de l'artisan) — by Maels Nikita
--
-- Material cost of crafts, for WoW Forever.
--   * Recipes come from ForeverRecipeBook (its load-on-demand catalog
--     ForeverRecipeBook_CraftData: every profession, English names).
--   * Prices come from Auctionator's public API (auction price, vendor price,
--     age of the last scan). No network, no external data.
--   * Inventory is tracked by this addon: bags of every character at login,
--     bank whenever it is open, known recipes and skill whenever a profession
--     window is open. Saved account-wide in CraftBenchDB.
-- Core.lua = data, tracking and cost engine. The interface is split in
-- Locale, Widgets, Bench, Compare, UI (main window), Tracker and OneForAll.
--------------------------------------------------------------------------------

local ADDON, ns = ...
local CB = {}
ns.CB = CB
CraftBench = CB -- public table (read-only use by other addons is fine)

--------------------------------------------------------------------------------
-- Locale (French UI on frFR clients, English elsewhere)
--------------------------------------------------------------------------------

local FR = GetLocale() == "frFR"
local L = FR and {
    TITLE = "Établi de l'artisan",
    BIND_TOGGLE = "Ouvrir / fermer l'établi",
    NEED_FRB = "ForeverRecipeBook_CraftData est introuvable : installe ou active My Forever Recipe Book.",
    NO_ATR = "Auctionator n'est pas chargé : seuls les prix marchands et manuels sont disponibles.",
} or {
    TITLE = "Craft Bench",
    BIND_TOGGLE = "Toggle the craft bench",
    NEED_FRB = "ForeverRecipeBook_CraftData not found: install or enable My Forever Recipe Book.",
    NO_ATR = "Auctionator is not loaded: only vendor and manual prices are available.",
}
CB.L, CB.FR = L, FR
BINDING_HEADER_CRAFTBENCH = L.TITLE
BINDING_NAME_CRAFTBENCH_TOGGLE = L.BIND_TOGGLE

CB.PROF_NAMES = FR and {
    [171] = "Alchimie", [164] = "Forge", [185] = "Cuisine", [333] = "Enchantement", [202] = "Ingénierie",
    [129] = "Secourisme", [165] = "Travail du cuir", [197] = "Couture", [186] = "Minage", [182] = "Herboristerie",
    [393] = "Dépeçage", [356] = "Pêche", [755] = "Joaillerie", [773] = "Calligraphie",
} or {
    [171] = "Alchemy", [164] = "Blacksmithing", [185] = "Cooking", [333] = "Enchanting", [202] = "Engineering",
    [129] = "First Aid", [165] = "Leatherworking", [197] = "Tailoring", [186] = "Mining", [182] = "Herbalism",
    [393] = "Skinning", [356] = "Fishing", [755] = "Jewelcrafting", [773] = "Inscription",
}

--------------------------------------------------------------------------------
-- Saved variables
--------------------------------------------------------------------------------

local DEFAULTS = {
    chars = {},        -- ["Name-Realm"] = {class, faction, bags={}, bank={}, bankAt, known={}, skills={}}
    selChars = {},     -- ["Name-Realm"] = false to exclude a character from the stock
    list = {},         -- { {id = recipeId, qty = n}, ... }
    cmp = {},          -- { recipeId, ... }
    cmpQty = 1,        -- quantity used by the comparison
    cmpQtys = {},      -- [recipeId] = own quantity in the comparison (absent = cmpQty)
    modes = {},        -- [itemId] = "buy" | "craft" (absent = cheapest)
    manual = {},       -- [itemId] = copper
    taught = {},       -- [recipeId] = {npc, skill, cost}, read at the trainers visited
    rankTeachers = {}, -- [profession] = { [npcId] = { [rank 1-4] = cost } }, same
    teachers = {},     -- [npcId] = {name, map, x, y, faction}
    useInv = true,
    prof = 197,        -- profession shown in the search
    minimap = { angle = 200 },
    skin = "classic",  -- "classic" | "dark"
}

local function CopyDefaults(dst, src)
    for k, v in pairs(src) do
        if dst[k] == nil then
            dst[k] = type(v) == "table" and CopyDefaults({}, v) or v
        elseif type(v) == "table" and type(dst[k]) == "table" then
            CopyDefaults(dst[k], v)
        end
    end
    return dst
end

--------------------------------------------------------------------------------
-- Text helpers (accent-insensitive search in French and English)
--------------------------------------------------------------------------------

local ACCENTS = {
    ["à"] = "a", ["â"] = "a", ["ä"] = "a", ["á"] = "a", ["À"] = "a", ["Â"] = "a", ["Ä"] = "a",
    ["é"] = "e", ["è"] = "e", ["ê"] = "e", ["ë"] = "e", ["É"] = "e", ["È"] = "e", ["Ê"] = "e", ["Ë"] = "e",
    ["î"] = "i", ["ï"] = "i", ["í"] = "i", ["Î"] = "i", ["Ï"] = "i",
    ["ô"] = "o", ["ö"] = "o", ["ó"] = "o", ["Ô"] = "o", ["Ö"] = "o",
    ["ù"] = "u", ["û"] = "u", ["ü"] = "u", ["ú"] = "u", ["Ù"] = "u", ["Û"] = "u", ["Ü"] = "u",
    ["ç"] = "c", ["Ç"] = "c", ["œ"] = "oe", ["Œ"] = "oe", ["æ"] = "ae", ["Æ"] = "ae", ["ñ"] = "n",
    ["’"] = " ",
}

function CB.Norm(s)
    if not s then return "" end
    s = s:gsub("[\195\197\226][\128-\191]+", function(ch) return ACCENTS[ch] or ch end)
    s = s:lower():gsub("['%-]", " "):gsub("%s+", " ")
    return (s:match("^%s*(.-)%s*$"))
end

--------------------------------------------------------------------------------
-- Recipes (ForeverRecipeBook)
--------------------------------------------------------------------------------

CB.recipes = {}        -- recipeId -> {id, prof, en, skill, out, min, max, re = {{itemId, n}, ...}}
CB.makers = {}         -- itemId -> {recipe, ...}
CB.users = {}          -- itemId -> {recipe, ...}
CB.byProf = {}         -- profId -> {recipe, ...}
CB.enNames = {}        -- itemId -> English name (-spellID for an enchant)
local spellIcons = {}  -- -spellID -> icon path from the catalog
CB.loaded = false

function CB.LoadRecipes()
    if CB.loaded then return true end
    local A = rawget(_G, "ForeverRecipeBookData")
    if A and not A.CraftRecipes then
        local load = C_AddOns and C_AddOns.LoadAddOn or LoadAddOn
        if load then pcall(load, "ForeverRecipeBook_CraftData") end
    end
    if not (A and A.CraftRecipes) then
        print("|cff4fb5ff" .. L.TITLE .. "|r " .. L.NEED_FRB)
        return false
    end
    for id, item in pairs(A.CraftItems or {}) do
        if type(item) == "table" and item.name then CB.enNames[id] = item.name end
    end
    for id, r in pairs(A.CraftRecipes) do
        -- an enchant makes no item: its "output" is the spell itself, kept as a
        -- negative id (-spellID) that CB.Name / Icon / Quality understand and
        -- every price function ignores
        if type(r) == "table" and type(r.reagents) == "table" and #r.reagents > 0 and not r.gathering
            and (r.outputItemID or r.professionID == 333) then
            local rec = {
                id = id, prof = r.professionID, en = r.name, skill = r.skill or 0,
                out = r.outputItemID or -id, min = r.outputMin or 1, max = r.outputMax or r.outputMin or 1, re = {},
            }
            if not r.outputItemID then rec.spell = true; spellIcons[-id] = r.icon; rec.min, rec.max = 1, 1 end
            if rec.min < 1 then rec.min = 1 end
            for _, x in ipairs(r.reagents) do
                if x.itemID then rec.re[#rec.re + 1] = { x.itemID, x.count or 1 } end
            end
            CB.recipes[id] = rec
            CB.byProf[rec.prof] = CB.byProf[rec.prof] or {}
            table.insert(CB.byProf[rec.prof], rec)
            if not rec.spell then
                CB.makers[rec.out] = CB.makers[rec.out] or {}
                table.insert(CB.makers[rec.out], rec)
            end
            for _, x in ipairs(rec.re) do
                CB.users[x[1]] = CB.users[x[1]] or {}
                table.insert(CB.users[x[1]], rec)
            end
            if not CB.enNames[rec.out] then CB.enNames[rec.out] = r.name end
        end
    end
    CB.FillSkills()
    for _, list in pairs(CB.byProf) do table.sort(list, function(a, b) return a.skill < b.skill end) end
    CB.loaded = true
    CB.CleanKnown()
    CB.CatchLearned()
    return true
end

--------------------------------------------------------------------------------
-- Item info (localized names come from the client; English from the catalog)
--------------------------------------------------------------------------------

local GetItemInfo = (C_Item and C_Item.GetItemInfo) or GetItemInfo
local names, quals = {}, {}
CB.itemDirty = false

local GetSpellName = (C_Spell and C_Spell.GetSpellName) or function(id) return (GetSpellInfo(id)) end
function CB.Name(id)
    local n = names[id]
    if n then return n end
    if id and id < 0 then
        n = GetSpellName(-id)
        if n then names[id] = n; return n end
        return CB.enNames[id] or ("#" .. id)
    end
    n = GetItemInfo(id)
    if n then names[id] = n; return n end
    if C_Item and C_Item.RequestLoadItemDataByID then C_Item.RequestLoadItemDataByID(id) end
    return CB.enNames[id] or ("#" .. id)
end
function CB.EnName(id) return CB.enNames[id] end
function CB.Icon(id)
    if id and id < 0 then
        return spellIcons[id] or (C_Spell and C_Spell.GetSpellTexture and C_Spell.GetSpellTexture(-id)) or 134400
    end
    return (C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(id)) or 134400
end
function CB.Quality(id)
    if id and id < 0 then return 1 end
    local q = quals[id]
    if q then return q end
    q = select(3, GetItemInfo(id))
    if q then quals[id] = q end
    return q or 1
end
-- one value only: select() would also return the fields after sellPrice
function CB.SellPrice(id) if id and id < 0 then return nil end local p = select(11, GetItemInfo(id)); return p end

-- auction resale: price Auctionator knows, and what you receive after the 5 % house cut
CB.AH_CUT = 0.05
function CB.Resale(id)
    local p = CB.AuctionPrice(id)
    if not p then return nil end
    return p, math.floor(p * (1 - CB.AH_CUT))
end
-- chat link of an item (or of an enchant's spell, id < 0); built by hand when
-- the client has not cached the item yet, unless strict (the server drops a
-- message whose hand-built link does not match: nil then, the caller writes the name)
function CB.Link(id, strict)
    if not id then return nil end
    if id < 0 then
        local get = (C_Spell and C_Spell.GetSpellLink) or GetSpellLink
        return get and get(-id)
    end
    local link = select(2, GetItemInfo(id))
    if link or strict then return link end
    local c = ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[CB.Quality(id)]
    return (c and c.hex or "|cffffffff") .. "|Hitem:" .. id .. "::::::::::::|h[" .. CB.Name(id) .. "]|h|r"
end

-- shift-click: put the link in the chat box
function CB.InsertLink(id)
    if not IsModifiedClick("CHATLINK") then return false end
    local link = CB.Link(id)
    if link and ChatEdit_InsertLink then ChatEdit_InsertLink(link) end
    return true
end

-- Forever - Shopping List (the Auction House shopping list addon), when it is
-- there; it was called ShoppingListAH up to 1.2.3
local function BuyList()
    local S = rawget(_G, "ForeverShoppingList") or rawget(_G, "ShoppingListAH")
    return type(S) == "table" and type(S.Add) == "function" and S or nil
end
function CB.HasBuyList() return BuyList() ~= nil end

-- sends materials to its current list: items = { {id, missing}, ... }
function CB.SendToBuyList(items)
    local S = BuyList()
    if not S then return end
    local T = ns.UI.T
    local function say(msg) print("|cff4fb5ff" .. L.TITLE .. "|r " .. msg) end
    local n = 0
    for _, x in ipairs(items) do
        if x[1] > 0 and x[2] > 0 then
            local ok, name = pcall(S.Add, x[1], x[2])
            if ok and name then n = n + 1; say(T.BUY_SENT:format(x[2], CB.ColorName(x[1]), name)) end
        end
    end
    if n == 0 then say(T.BUY_NONE) end
end

local function ChatClosed() return not (ChatEdit_GetActiveWindow and ChatEdit_GetActiveWindow()) end

-- what a plan has to buy, but what vendors sell, as items for SendToBuyList;
-- rec: only what goes into that recipe (and into the materials it has crafted)
function CB.ToBuy(plan, rec)
    local out, wanted = {}, nil
    if rec then
        wanted = {}
        local function take(id)
            if wanted[id] or not plan.agg[id] then return end
            wanted[id] = true
            for k, a in pairs(plan.agg) do if a.parents[id] then take(k) end end
        end
        for _, x in ipairs(rec.re) do take(x[1]) end
    end
    for id, a in pairs(plan.agg) do
        if a.buy > 0 and a.how ~= "vendor" and (not wanted or wanted[id]) then out[#out + 1] = { id, math.ceil(a.buy) } end
    end
    table.sort(out, function(p, q) return p[1] < q[1] end)
    return out
end

-- a recipe's missing materials to the shopping list. A recipe of the bench counts
-- with the others there, so a material they share is sent for all of them.
local function BuyRecipe(rec, qty)
    local db, entries = CraftBenchDB, { { id = rec.id, qty = qty } }
    for _, e in ipairs(db.list) do if e.id == rec.id then entries = db.list end end
    CB.SendToBuyList(CB.ToBuy(CB.Plan(entries, db.useInv), rec))
end

-- Shift-click on a material: with the chat box closed, to the shopping list;
-- open, its link in the chat
function CB.MaterialClick(id, missing)
    if IsModifiedClick("CHATLINK") and CB.HasBuyList() and ChatClosed() then
        CB.SendToBuyList({ { id, missing } })
        return true
    end
    return CB.InsertLink(id)
end

-- Ctrl+Shift-click: the recipe and what qty of it takes, sent to the chat
-- channel the chat box is open on, one line per material:
--   [Green Silk Pack] ×3 - materials:
--   15 × [Bolt of Silk Cloth]  ...
function CB.ChatRecipe(rec, qty)
    local T = ns.UI.T
    local box = ChatEdit_GetActiveWindow and ChatEdit_GetActiveWindow()
    local function name(id) return CB.Link(id, true) or CB.Name(id) end
    local crafts = math.ceil(qty / rec.min)
    local lines = { name(rec.out) .. " ×" .. qty .. " - " .. T.CHAT_MATS }
    for _, x in ipairs(rec.re) do lines[#lines + 1] = (x[2] * crafts) .. " × " .. name(x[1]) end
    -- chat box closed: a preview in your own chat window, sent to nobody
    if not box then
        print("|cff4fb5ff" .. L.TITLE .. "|r " .. T.CHAT_PREVIEW)
        for _, msg in ipairs(lines) do print("  " .. msg) end
        return
    end
    local chatType = box:GetAttribute("chatType") or "SAY"
    local target
    if chatType == "WHISPER" or chatType == "BN_WHISPER" then target = box:GetAttribute("tellTarget")
    elseif chatType == "CHANNEL" then target = box:GetAttribute("channelTarget") end
    if chatType == "BN_WHISPER" then print("|cff4fb5ff" .. L.TITLE .. "|r " .. T.CHAT_BN) return end
    local send = (C_ChatInfo and C_ChatInfo.SendChatMessage) or SendChatMessage
    -- sent in the same frame, the lines reach the server out of order: one every
    -- 0.3 s instead. Say, yell and channels only accept a message sent straight
    -- from the click (hardware event): there they all go at once.
    if chatType == "SAY" or chatType == "YELL" or chatType == "CHANNEL" then
        for _, msg in ipairs(lines) do pcall(send, msg, chatType, nil, target) end
    else
        for i, msg in ipairs(lines) do
            C_Timer.After((i - 1) * 0.3, function() pcall(send, msg, chatType, nil, target) end)
        end
    end
    if ChatEdit_DeactivateChat and box:GetText() == "" then ChatEdit_DeactivateChat(box) end
end

-- modified click on a recipe: Ctrl+Shift sends it to chat, Shift links it, Ctrl
-- alone puts a pin on the map where it is learned. With the chat box closed and
-- Forever - Shopping List there, Shift sends its missing materials to that list instead.
function CB.RecipeClick(rec, qty)
    if IsShiftKeyDown() and IsControlKeyDown() then CB.ChatRecipe(rec, qty) return true end
    if IsControlKeyDown() then CB.PinRecipe(rec) return true end
    -- Shift: the recipe's own link ([Tailoring: Green Silk Pack]), like the game's
    -- and Daylight UI's recipe lists; the made item's link when the game gives none
    if not IsModifiedClick("CHATLINK") then return false end
    if CB.HasBuyList() and ChatClosed() then BuyRecipe(rec, qty) return true end
    local get = C_TradeSkillUI and C_TradeSkillUI.GetRecipeLink
    local ok, link = pcall(get or error, rec.id)
    if ok and type(link) == "string" and not (issecretvalue and issecretvalue(link)) and link ~= "" then
        if ChatEdit_InsertLink then ChatEdit_InsertLink(link) end
        return true
    end
    return CB.InsertLink(rec.out)
end

function CB.ColorName(id)
    local q = CB.Quality(id)
    local c = ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[q]
    local hex = c and c.hex or "|cffffffff"
    return hex .. CB.Name(id) .. "|r"
end

--------------------------------------------------------------------------------
-- Prices: manual > cheapest of (vendor, Auctionator auction price)
--------------------------------------------------------------------------------

-- Fallback vendor prices (base copper) for the classic trade supplies, used
-- until Auctionator has seen them on a merchant.
local VENDOR = {
    [2320] = 10, [2321] = 100, [4291] = 500, [8343] = 2000, [14341] = 5000,          -- threads
    [2324] = 25, [2325] = 1000, [2604] = 50, [2605] = 100, [4340] = 350, [4341] = 500, -- bleach, dyes
    [4342] = 2500, [6260] = 50, [6261] = 1000, [10290] = 2500, [4470] = 38,
    [3371] = 20, [3372] = 200, [8925] = 2500, [18256] = 20000, [2678] = 10, [2692] = 40, -- vials, spices
    [3713] = 160, [159] = 25, [1179] = 125, [2880] = 100, [3466] = 2000, [3857] = 500,
    [5173] = 100, [4399] = 200, [4400] = 2000, [6217] = 124, [6256] = 23,
}
local ATR_ID = "CraftBench"

local function Atr()
    local a = rawget(_G, "Auctionator")
    return a and a.API and a.API.v1
end
function CB.HasAuctionator() local a = Atr(); return a and a.GetAuctionPriceByItemID ~= nil end

local function AtrCall(fn, id)
    local a = Atr()
    if not (a and a[fn]) or (id and id < 0) then return nil end
    local ok, v = pcall(a[fn], ATR_ID, id)
    if ok and type(v) == "number" and v > 0 then return v end
end

-- DaylightUI's Auction House module keeps prices of its own (its documented
-- DaylightUI.AuctionPrices): used for what Auctionator does not know
local function Daylight()
    local D = rawget(_G, "DaylightUI")
    local P = type(D) == "table" and D.AuctionPrices
    return type(P) == "table" and type(P.Item) == "function" and P or nil
end
-- fn "Item": price, when it was seen; "Vendor": price
local function DaylightCall(fn, id)
    local P = Daylight()
    if not (P and P[fn]) or not id or id < 0 then return nil end
    local ok, v, at = pcall(P[fn], id)
    if ok and type(v) == "number" and v > 0 then return v, at end
end
-- any addon that knows the Auction House's prices?
function CB.HasAuctionPrices() return CB.HasAuctionator() or Daylight() ~= nil end

-- Auctionator's price, else DaylightUI's. Second result: whose, "atr" or "dui".
function CB.AuctionPrice(id)
    local v = AtrCall("GetAuctionPriceByItemID", id)
    if v then return v, "atr" end
    v = DaylightCall("Item", id)
    if v then return v, "dui" end
end
-- in days, of the price above
function CB.AuctionAge(id)
    local _, whose = CB.AuctionPrice(id)
    if whose == "dui" then
        local _, at = DaylightCall("Item", id)
        local now = GetServerTime and GetServerTime() or time()
        return type(at) == "number" and math.max(0, math.floor((now - at) / 86400)) or nil
    end
    local a = Atr()
    if whose ~= "atr" or not a.GetAuctionAgeByItemID then return nil end
    local ok, v = pcall(a.GetAuctionAgeByItemID, ATR_ID, id)
    return ok and type(v) == "number" and v or nil
end
function CB.VendorPrice(id)
    return AtrCall("GetVendorPriceByItemID", id) or (DaylightCall("Vendor", id)) or VENDOR[id]
end
-- the name of a price's source (CB.Price's second result)
function CB.SourceName(src, id)
    if src == "ah" and select(2, CB.AuctionPrice(id)) == "dui" then return "DaylightUI" end
    return ns.UI.T.SRC[src or "none"]
end

-- returns copper (or nil), source ("manual" | "vendor" | "ah")
function CB.Price(id)
    local db = CraftBenchDB
    if db.manual[id] then return db.manual[id], "manual" end
    local v, a = CB.VendorPrice(id), CB.AuctionPrice(id)
    if v and (not a or v <= a) then return v, "vendor" end
    if a then return a, "ah" end
    return nil
end

--------------------------------------------------------------------------------
-- Inventory tracking
--------------------------------------------------------------------------------

local function CharKey() return (UnitName("player") or "?") .. "-" .. (GetNormalizedRealmName and GetNormalizedRealmName() or GetRealmName() or "") end
CB.CharKey = CharKey

local function Me()
    local db, key = CraftBenchDB, CharKey()
    local c = db.chars[key]
    if not c then c = { bags = {}, bank = {}, known = {}, skills = {} }; db.chars[key] = c end
    c.name = UnitName("player")
    c.class = select(2, UnitClass("player"))
    c.faction = UnitFactionGroup("player")
    c.seen = time()
    return c
end

-- Bag indices from Enum.BagIndex, so it works with the classic bank container
-- as well as the newer character bank tabs. Warband (account) tabs are skipped.
local function BagIDs(bank)
    local ids = {}
    local E = Enum and Enum.BagIndex
    if E then
        for k, v in pairs(E) do
            if type(v) == "number" and type(k) == "string" then
                local isBank = k == "Bank" or k:find("^BankBag") or k:find("^CharacterBankTab") or k == "Reagentbank"
                local isBag = k == "Backpack" or k:find("^Bag_%d") or k == "ReagentBag"
                if (bank and isBank) or (not bank and isBag) then ids[#ids + 1] = v end
            end
        end
    end
    if #ids == 0 then
        if bank then ids = { -1, 5, 6, 7, 8, 9, 10, 11 } else ids = { 0, 1, 2, 3, 4 } end
    end
    return ids
end

local function ReadBags(bank)
    local out = {}
    if not (C_Container and C_Container.GetContainerNumSlots) then return out end
    for _, bag in ipairs(BagIDs(bank)) do
        local n = C_Container.GetContainerNumSlots(bag) or 0
        for slot = 1, n do
            local info = C_Container.GetContainerItemInfo(bag, slot)
            if info and info.itemID then out[info.itemID] = (out[info.itemID] or 0) + (info.stackCount or 1) end
        end
    end
    return out
end

CB.bankOpen = false
function CB.ScanBags()
    local c = Me()
    c.bags = ReadBags(false)
    if CB.bankOpen then
        local b = ReadBags(true)
        if next(b) or not c.bank then c.bank = b; c.bankAt = time() end
    end
    CB.Changed()
end

function CB.ScanSkills()
    local c = Me()
    if not GetProfessions then return end
    local skills = {}
    for _, idx in ipairs({ GetProfessions() }) do
        if idx then
            local _, _, cur, max, _, _, skillLine = GetProfessionInfo(idx)
            if skillLine then skills[skillLine] = { cur, max } end
        end
    end
    c.skills = skills
end

-- The profession (id) whose recipes the game shows, when they are this character's
-- own; nil for a chat link, the guild's list, a guild member's recipes, an NPC's,
-- and while the game is still switching from one to the other.
local function OwnProfession()
    local TS = C_TradeSkillUI
    if not TS then return nil end
    local function ask(name)
        if type(TS[name]) ~= "function" then return nil end
        local ok, v = pcall(TS[name])
        return ok and v or nil
    end
    for _, name in ipairs({ "IsTradeSkillLinked", "IsTradeSkillGuild", "IsTradeSkillGuildMember", "IsNPCCrafting", "IsDataSourceChanging" }) do
        if ask(name) then return nil end
    end
    if TS.IsTradeSkillReady and not ask("IsTradeSkillReady") then return nil end
    local info = ask("GetBaseProfessionInfo")
    if type(info) ~= "table" then return nil end
    local prof = CB.PROF_NAMES[info.professionID or 0] and info.professionID or info.parentProfessionID
    local c = Me()
    return prof and c.skills and c.skills[prof] and prof or nil
end

function CB.ScanKnownRecipes()
    local TS = C_TradeSkillUI
    if not (TS and TS.GetAllRecipeIDs and TS.GetRecipeInfo) then return end
    CB.ScanSkills()
    local prof = OwnProfession()
    if not prof then return end
    local c = Me()
    local n = 0
    -- learned or not, the answer replaces what was saved
    local function read(id)
        local info = TS.GetRecipeInfo(id)
        if info and type(info.learned) == "boolean" then c.known[id] = info.learned or nil; n = n + 1 end
    end
    for _, id in ipairs(TS.GetAllRecipeIDs() or {}) do read(id) end
    for _, rec in ipairs(CB.byProf[prof] or {}) do read(rec.id) end
    if n > 0 then CB.Changed() end
end

-- Recipes learned while the profession window is closed (trainer, pattern). The
-- game's spell book only proves what is known, never what is not, so this only
-- adds, and only to professions already read once: with a single recipe known,
-- all the others would pass for not learned.
local function MarkKnown(rec)
    local c = Me()
    if c.known[rec.id] or not (c.skills and c.skills[rec.prof]) then return false end
    for _, r in ipairs(CB.byProf[rec.prof] or {}) do
        if c.known[r.id] then c.known[rec.id] = true; return true end
    end
    return false
end

-- id: the recipe the game says was just learned, else the spell book is searched
function CB.CatchLearned(id)
    if not CB.loaded then return end
    local new = false
    if type(id) == "number" and CB.recipes[id] then new = MarkKnown(CB.recipes[id]) end
    local c = Me()
    local isKnown = C_SpellBook and C_SpellBook.IsSpellKnown or IsSpellKnown
    local function has(spell)
        for _, fn in ipairs({ isKnown or false, IsPlayerSpell or false }) do
            if fn then
                local ok, v = pcall(fn, spell)
                if ok and v == true then return true end
            end
        end
        return false
    end
    for prof in pairs(c.skills or {}) do
        for _, rec in ipairs(CB.byProf[prof] or {}) do
            if not c.known[rec.id] and has(rec.id) and MarkKnown(rec) then new = true end
        end
    end
    if new then CB.Changed() end
end

local catching = false
local function CatchSoon()
    if catching or not CB.loaded then return end
    catching = true
    C_Timer.After(0.5, function() catching = false; CB.CatchLearned() end)
end

-- Until 1.18.0 a guild member's recipes, once looked at, were saved as this
-- character's own. Once per character: a profession it does not have, or with a
-- recipe far above the most its skill can reach, is forgotten; it is read again
-- when its window opens.
function CB.CleanKnown()
    for _, c in pairs(CraftBenchDB.chars) do
        if not c.knownClean and c.known and c.skills and next(c.skills) then
            c.knownClean = true
            for prof, list in pairs(CB.byProf) do
                local s, wrong = c.skills[prof], false
                for _, rec in ipairs(list) do
                    if c.known[rec.id] and (not s or rec.skill > (s[2] or 0) + 25) then wrong = true break end
                end
                if wrong then for _, rec in ipairs(list) do c.known[rec.id] = nil end end
            end
        end
    end
end

-- stock summed over the selected characters
function CB.Owned()
    local db, out = CraftBenchDB, {}
    for key, c in pairs(db.chars) do
        if db.selChars[key] ~= false then
            for _, src in ipairs({ c.bags, c.bank }) do
                for id, n in pairs(src or {}) do out[id] = (out[id] or 0) + n end
            end
        end
    end
    return out
end

-- where an item is: { here = in the current character's bags, other = everywhere else,
--   rows = { {key, name, class, bags, bank, bankSeen, current}, ... } } (selected characters only)
function CB.OwnedDetail(id)
    local db, me = CraftBenchDB, CharKey()
    local out = { here = 0, other = 0, rows = {} }
    for key, c in pairs(db.chars) do
        if db.selChars[key] ~= false then
            local bags = c.bags and c.bags[id] or 0
            local bank = c.bank and c.bank[id] or 0
            if key == me then out.here = out.here + bags; out.other = out.other + bank
            else out.other = out.other + bags + bank end
            if bags + bank > 0 then
                out.rows[#out.rows + 1] = { key = key, name = c.name or key, class = c.class, bags = bags, bank = bank,
                    bankSeen = c.bankAt, current = key == me }
            end
        end
    end
    table.sort(out.rows, function(a, b)
        if a.current ~= b.current then return a.current end
        return (a.bags + a.bank) > (b.bags + b.bank)
    end)
    return out
end

function CB.KnownBy(recipeId)
    local who = {}
    for key, c in pairs(CraftBenchDB.chars) do
        if c.known and c.known[recipeId] then who[#who + 1] = c.name or key end
    end
    table.sort(who)
    return who
end

--------------------------------------------------------------------------------
-- Crafting from the bench (the current character)
--------------------------------------------------------------------------------

-- known: true / false, or nil when this character's recipes of that profession
-- were never read (they are read when its profession window opens)
function CB.KnownHere(rec)
    local c = CraftBenchDB.chars[CharKey()]
    if not (c and c.known) then return nil end
    if c.known[rec.id] then return true end
    for _, r in ipairs(CB.byProf[rec.prof] or {}) do
        if c.known[r.id] then return false end
    end
    return nil
end

-- how many crafts the reagents in this character's bags allow right now
function CB.CraftableNow(rec)
    local count = (C_Item and C_Item.GetItemCount) or GetItemCount
    local n = math.huge
    for _, x in ipairs(rec.re) do
        n = math.min(n, math.floor((count(x[1]) or 0) / x[2]))
    end
    return n == math.huge and 0 or n
end

-- is the profession window open, on this character, with this recipe in it?
local function RecipeInOpenWindow(id)
    local TS = C_TradeSkillUI
    local pf = rawget(_G, "ProfessionsFrame") or rawget(_G, "TradeSkillFrame")
    if not (TS and TS.GetAllRecipeIDs and pf and pf:IsShown()) then return false end
    if not OwnProfession() then return false end
    for _, x in ipairs(TS.GetAllRecipeIDs() or {}) do if x == id then return true end end
    return false
end

CB.RecipeInOpenWindow = RecipeInOpenWindow

-- Is this character's skill too low for rec? Only asked while the recipe is not
-- known: a learned recipe can always be crafted, and the book's skill is at times
-- the one where it turns yellow (Runed Golden Rod: 175, orange and craftable at 162).
function CB.SkillShort(rec)
    if CB.KnownHere(rec) then return false end
    local s = CB.Skill(rec.prof)
    return s ~= nil and s < rec.skill
end

-- can this character craft qty items of rec right now?
-- returns ready (window open, known, skill, materials), crafts to do, reason key
-- when not ready: "closed" | "nomats" | "skill" | "not" | "unchecked"
function CB.CraftCheck(rec, qty)
    local known, can = CB.KnownHere(rec), CB.CraftableNow(rec)
    local n = math.max(1, math.min(can, math.ceil(qty / rec.min)))
    if known == false then return false, n, "not" end
    if CB.SkillShort(rec) then return false, n, "skill" end
    if can == 0 then return false, n, known == nil and "unchecked" or "nomats" end
    if not RecipeInOpenWindow(rec.id) then return false, n, "closed" end
    return true, n
end

-- Crafts n times; the game only allows it while the profession window is open
-- (opening it from here did not select the recipe on Forever, so the bench no
-- longer opens it: the button waits for the window). An enchant is cast once
-- and the game then asks for the item to enchant.
-- returns "craft" | "enchant" | "closed" | "combat" | "fail"
function CB.Craft(rec, n)
    local TS = C_TradeSkillUI
    if InCombatLockdown() then return "combat" end
    if not (TS and TS.CraftRecipe) then return "fail" end
    if not RecipeInOpenWindow(rec.id) then return "closed" end
    if not pcall(TS.CraftRecipe, rec.id, rec.spell and 1 or n) then return "fail" end
    return rec.spell and "enchant" or "craft"
end

function CB.Skill(prof)
    local c = CraftBenchDB.chars[CharKey()]
    local s = c and c.skills and c.skills[prof]
    return s and s[1]
end

--------------------------------------------------------------------------------
-- Cost engine
--------------------------------------------------------------------------------

local memo = {}
function CB.ResetMemo() wipe(memo) end

-- A material is only offered as "craft" when one of your characters has the
-- profession (any profession is allowed until a skill has been recorded).
function CB.ProfAllowed(prof)
    local any = false
    for _, c in pairs(CraftBenchDB.chars) do
        if c.skills and next(c.skills) then
            any = true
            if c.skills[prof] then return true end
        end
    end
    return not any
end

-- Cheapest cost of ONE unit: buy it, or craft it (recursively).
-- returns {c = copper|nil, how = "manual"|"vendor"|"ah"|"craft"|"none", recipe, missing}
local function Unit(id, seen)
    if memo[id] then return memo[id] end
    seen = seen or {}
    local p, src = CB.Price(id)
    local best = { c = p, how = src or "none", missing = p == nil }
    local mode = CraftBenchDB.modes[id]
    local makers = CB.makers[id]
    if makers and not seen[id] and mode ~= "buy" then
        seen[id] = true
        for _, r in ipairs(makers) do
          if CB.ProfAllowed(r.prof) then
            local c, missing = 0, false
            for _, x in ipairs(r.re) do
                local u = Unit(x[1], seen)
                if u.c == nil or u.missing then missing = true end
                c = c + (u.c or 0) * x[2]
            end
            c = c / r.min
            local better
            if mode == "craft" then better = best.how ~= "craft" or c < best.c
            else better = best.c == nil or (not missing and c < best.c) end
            if better then best = { c = c, how = "craft", recipe = r, missing = missing } end
          end
        end
        seen[id] = nil
    end
    memo[id] = best
    return best
end
CB.Unit = Unit

-- true when one of your professions can craft this item
function CB.Craftable(id)
    for _, r in ipairs(CB.makers[id] or {}) do if CB.ProfAllowed(r.prof) then return true end end
    return false
end

-- buy price and cheapest craft cost of one unit (nil when not craftable here)
function CB.BuyVsCraft(id)
    local buy = CB.Price(id)
    local craft, missing
    for _, r in ipairs(CB.makers[id] or {}) do
        if CB.ProfAllowed(r.prof) then
            local c, m = 0, false
            for _, x in ipairs(r.re) do
                local u = Unit(x[1])
                if u.c == nil or u.missing then m = true end
                c = c + (u.c or 0) * x[2]
            end
            c = c / r.min
            if not craft or c < craft then craft, missing = c, m end
        end
    end
    return buy, craft, missing
end

function CB.RecipeUnitCost(r)
    local c, missing = 0, 0
    for _, x in ipairs(r.re) do
        local u = Unit(x[1])
        if u.c == nil or u.missing then missing = missing + 1 end
        c = c + (u.c or 0) * x[2]
    end
    return c / r.min, missing
end

-- Expands crafts into a tree, consuming a shared stock first.
-- entries = { {id = recipeId, qty = items wanted}, ... }
-- returns { roots = {node...}, agg = {[itemId] = {need, stock, buy, craft, cost, how, missing}}, total }
function CB.Plan(entries, useStock)
    wipe(memo)
    local stock = useStock and CB.Owned() or {}
    local agg = {}
    local function A(id)
        local a = agg[id]
        if not a then a = { need = 0, stock = 0, buy = 0, craft = 0, cost = 0, parents = {} }; agg[id] = a end
        return a
    end
    local function Need(id, qty, depth, parent)
        local node = { id = id, qty = qty, kids = {}, cost = 0 }
        local a = A(id)
        a.need = a.need + qty
        if depth == 1 then a.direct = true elseif parent then a.parents[parent] = true end
        local have = math.min(stock[id] or 0, qty)
        if have > 0 then stock[id] = stock[id] - have; a.stock = a.stock + have; node.stock = have end
        local rem = qty - have
        if rem <= 0 then node.how = "stock"; return node end
        local u = Unit(id)
        if u.how == "craft" and depth < 8 then
            local crafts = math.ceil(rem / u.recipe.min)
            a.craft = a.craft + rem
            node.how, node.crafts, node.recipe = "craft", crafts, u.recipe
            local extra = crafts * u.recipe.min - rem
            if extra > 0 then stock[id] = (stock[id] or 0) + extra end
            for _, x in ipairs(u.recipe.re) do
                local k = Need(x[1], x[2] * crafts, depth + 1, id)
                node.kids[#node.kids + 1] = k
                node.cost = node.cost + k.cost
                if k.missing then node.missing = true end
            end
        else
            a.buy = a.buy + rem
            a.how = u.how
            node.how = u.how
            if u.c == nil then a.missing = true; node.missing = true end
            node.cost = (u.c or 0) * rem
            a.cost = a.cost + node.cost
        end
        return node
    end
    local roots, total = {}, 0
    for _, e in ipairs(entries) do
        local r = CB.recipes[e.id]
        if r then
            local crafts = math.ceil(e.qty / r.min)
            local root = { id = r.out, qty = e.qty, crafts = crafts, recipe = r, how = "craft", kids = {}, cost = 0 }
            for _, x in ipairs(r.re) do
                local k = Need(x[1], x[2] * crafts, 1)
                root.kids[#root.kids + 1] = k
                root.cost = root.cost + k.cost
                if k.missing then root.missing = true end
            end
            roots[#roots + 1] = root
            total = total + root.cost
        end
    end
    return { roots = roots, agg = agg, total = total }
end

--------------------------------------------------------------------------------
-- Search: French (client) and English (catalog) names, accents ignored
--------------------------------------------------------------------------------

local function Score(hay, q)
    if hay == "" then return -1 end
    if hay == q then return 100 end
    if hay:sub(1, #q) == q then return 80 end
    if hay:find(" " .. q, 1, true) then return 60 end
    if hay:find(q, 1, true) then return 40 end
    local all = true
    for w in q:gmatch("%S+") do if not hay:find(w, 1, true) then all = false; break end end
    if all and q:find(" ") then return 30 end
    return -1
end

-- returns { {recipe, viaItem = itemId|nil}, ... } (max 12)
function CB.Search(text, prof)
    local q = CB.Norm(text)
    local out = {}
    if #q < 2 or not CB.loaded then return out end
    local list = CB.byProf[prof] or {}
    local hits = {}
    for _, r in ipairs(list) do
        local s = math.max(Score(CB.Norm(CB.Name(r.out)), q), Score(CB.Norm(CB.enNames[r.out] or r.en), q), Score(CB.Norm(r.en), q))
        if s >= 0 then hits[#hits + 1] = { r = r, s = s } end
    end
    table.sort(hits, function(a, b) if a.s ~= b.s then return a.s > b.s end return a.r.skill < b.r.skill end)
    local seen = {}
    for i = 1, math.min(#hits, 10) do out[#out + 1] = { recipe = hits[i].r }; seen[hits[i].r.id] = true end
    -- recipes using a matching reagent
    if #out < 12 then
        local reag = {}
        for id, users in pairs(CB.users) do
            local s = math.max(Score(CB.Norm(CB.Name(id)), q), Score(CB.Norm(CB.enNames[id] or ""), q))
            if s >= 40 then reag[#reag + 1] = { id = id, s = s } end
        end
        table.sort(reag, function(a, b) return a.s > b.s end)
        for _, x in ipairs(reag) do
            for _, r in ipairs(CB.users[x.id]) do
                if #out >= 12 then break end
                if r.prof == prof and not seen[r.id] then seen[r.id] = true; out[#out + 1] = { recipe = r, via = x.id } end
            end
        end
    end
    return out
end

-- ask the client for every item of a profession, so French names are searchable
-- the recipes of a profession this character has not learned, by skill; nil when
-- its recipes were never read
function CB.MissingRecipes(prof)
    local out, read = {}, false
    local c = CraftBenchDB.chars[CharKey()]
    local known = c and c.known or {}
    for _, rec in ipairs(CB.byProf[prof] or {}) do
        if known[rec.id] then read = true else out[#out + 1] = rec end
    end
    if read then return out end
end

-- the same for the crafting list, whatever the profession: its recipes and those of
-- the materials it has crafted. Second result: the professions of this character
-- whose recipes were never read (nothing can be said of theirs), as a set.
function CB.MissingInList()
    local db = CraftBenchDB
    local out, unread, seen, entries = {}, {}, {}, {}
    for _, e in ipairs(db.list) do if not e.ex then entries[#entries + 1] = e end end
    local function walk(node)
        local rec = node.recipe
        if rec and not seen[rec.id] then
            seen[rec.id] = true
            local known = CB.KnownHere(rec)
            if known == nil and CB.Skill(rec.prof) then unread[rec.prof] = true
            elseif not known then out[#out + 1] = rec end
        end
        for _, kid in ipairs(node.kids) do walk(kid) end
    end
    for _, root in ipairs(CB.Plan(entries, db.useInv).roots) do walk(root) end
    return out, unread, #entries
end

function CB.Preload(prof)
    for _, r in ipairs(CB.byProf[prof] or {}) do
        CB.Name(r.out)
        for _, x in ipairs(r.re) do CB.Name(x[1]) end
    end
end

--------------------------------------------------------------------------------
-- Auctionator shopping list
--------------------------------------------------------------------------------

function CB.MakeShoppingList(plan)
    local a = Atr()
    if not (a and a.CreateShoppingList and a.ConvertToSearchString) then return false end
    local terms = {}
    for id, x in pairs(plan.agg) do
        if x.buy > 0 and x.how ~= "vendor" then
            local ok, s = pcall(a.ConvertToSearchString, ATR_ID, { searchString = CB.Name(id), isExact = true, quantity = x.buy })
            if ok and s then terms[#terms + 1] = s end
        end
    end
    if #terms == 0 then return false end
    local ok = pcall(a.CreateShoppingList, ATR_ID, L.TITLE, terms)
    return ok, #terms
end

--------------------------------------------------------------------------------
-- Change notification (UI refresh, throttled)
--------------------------------------------------------------------------------

local pending = false
function CB.Changed()
    if pending then return end
    pending = true
    C_Timer.After(0.15, function()
        pending = false
        if CB.Refresh then CB.Refresh() end
    end)
end

--------------------------------------------------------------------------------
-- Where a recipe is learned, from ForeverRecipeBook's per-profession data (its
-- LoadOnDemand module is loaded the first time it is asked for). Returns
-- { type, summary, patterns = {itemID...}, vendors = { {name, zone, x, y, cost} } }
-- or nil when the book has no entry.
--------------------------------------------------------------------------------
local FRB_MODULES = { [185] = "Cooking", [197] = "Tailoring", [333] = "Enchanting", [171] = "Alchemy",
    [202] = "Engineering", [164] = "Blacksmithing", [165] = "Leatherworking", [129] = "FirstAid" }
local srcTried = {}
-- the book's own entry of a recipe, loading its profession's module when needed
local function BookRecipe(rec)
    local A = rawget(_G, "ForeverRecipeBookData")
    if not (A and A.Recipes) then return nil end
    local r = A.Recipes[rec.id]
    if not r and not srcTried[rec.prof] and FRB_MODULES[rec.prof] then
        srcTried[rec.prof] = true
        if A.ProfessionLoaders and not A.ProfessionLoaders[rec.prof] then
            local load = (C_AddOns and C_AddOns.LoadAddOn) or LoadAddOn
            if load then pcall(load, "ForeverRecipeBook_" .. FRB_MODULES[rec.prof]) end
        end
        if A.ProfessionLoaders and A.ProfessionLoaders[rec.prof] then pcall(A.ProfessionLoaders[rec.prof]) end
        r = A.Recipes[rec.id]
    end
    return type(r) == "table" and r or nil
end

-- the source in short, for a list: kind ("trainer", "vendor", "drop", "world",
-- "quest"... or nil), detail (who or what, in the book's English), pattern item id
function CB.SourceBrief(rec)
    local r = BookRecipe(rec)
    if not r then return nil end
    local text = r.sourceSummary or ""
    local head, detail = text:match("^([^:]+):%s*(.+)$")
    head = (head or text):lower()
    local kind = r.sourceType ~= "unknown" and r.sourceType and r.sourceType:lower() or nil
    if head == "world drop" then kind = "world" end
    if not kind then for _, k in ipairs({ "trainer", "vendor", "quest", "drop" }) do if head == k then kind = k end end end
    if text:find("Favor$") then kind, detail = "vendor", text end
    if not kind then
        local src = CB.RecipeSource(rec)
        if src and #src.trainers > 0 then kind = "trainer" end
    end
    return kind, detail, r.recipeItemIDs and r.recipeItemIDs[1]
end

--------------------------------------------------------------------------------
-- What the book lacks. A few recipes have no source and no level in it (Greater
-- Mystic Wand: neither, though Kitta Firewind teaches it at 175). Completed with
-- the trainers visited in game (the surest), else with OneForAll's tables, read
-- where they are when that addon is there.
--------------------------------------------------------------------------------
local OFA_PROFS = { [197] = "Tailoring", [171] = "Alchemy", [164] = "Blacksmithing", [333] = "Enchanting",
    [202] = "Engineering", [165] = "Leatherworking", [185] = "Cooking", [129] = "First Aid" }
local function OfaTable(name, prof)
    local ofa = rawget(_G, "OneForAll")
    local t = type(ofa) == "table" and ofa[name]
    t = type(t) == "table" and OFA_PROFS[prof] and t[OFA_PROFS[prof]]
    return type(t) == "table" and t or nil
end

-- the levels: a trainer's own word wins, the others only fill a hole
function CB.FillSkills()
    for prof, list in pairs(CB.byProf) do
        local holes
        for _, rec in ipairs(list) do
            local seen = CraftBenchDB.taught[rec.id]
            if seen and seen.skill then rec.skill = seen.skill
            elseif rec.skill == 0 then holes = holes or {}; holes[rec.id] = rec end
        end
        if holes then
            for _, r in ipairs(OfaTable("PROFESSION_RECIPES", prof) or {}) do
                if type(r) == "table" and holes[r.s] and type(r.req) == "number" then holes[r.s].skill = r.req end
            end
        end
    end
end

-- the ids of the trainers OneForAll has for a recipe
local function OfaTeachers(rec)
    local t = OfaTable("PROFESSION_FEES", rec.prof)
    for _, g in ipairs(t and type(t.teach) == "table" and t.teach or {}) do
        for _, id in ipairs(g[2] or {}) do if id == rec.id then return g[1] end end
    end
    return {}
end

-- a trainer's faction, from what the book says of the other recipes it teaches
local function BookFaction(A, npcID)
    local name = A.NPCs and A.NPCs[npcID] and A.NPCs[npcID].name
    if not name then return nil end
    for _, t in pairs(A.TrainerTeachings or {}) do
        if type(t) == "table" and t.npcID == npcID then
            local fac = t.sourceText and t.sourceText:match(name:gsub("%p", "%%%0") .. " %((%a+)%)")
            if fac then return fac end
        end
    end
end

-- a trainer met in game, in the shape of the book's NPCs
local function MetNPC(id)
    local n = CraftBenchDB.teachers[id]
    return n and { id = id, name = n.name, locations = { { mapID = n.map, coordinates = n.x and { x = n.x, y = n.y } or nil } } } or nil
end

local sources = {} -- the answers, kept until a trainer teaches us better
-- reads the open profession trainer: who teaches what, from which skill, where
function CB.ScanTrainer()
    if not (GetNumTrainerServices and GetTrainerServiceInfo and GetTrainerServiceSkillReq) then return end
    if IsTradeskillTrainer and not IsTradeskillTrainer() then return end
    if not rawget(_G, "ForeverRecipeBookData") or not CB.LoadRecipes() then return end
    local guid = UnitGUID and UnitGUID("npc")
    local npcID = type(guid) == "string" and not (issecretvalue and issecretvalue(guid)) and tonumber((select(6, strsplit("-", guid))))
    local name = npcID and UnitName("npc")
    if not name then return end
    local db, byName = CraftBenchDB, nil
    local got = false
    local profOf = {}
    for prof, n in pairs(CB.PROF_NAMES) do profOf[n] = prof end
    for i = 1, GetNumTrainerServices() or 0 do
        local service, s2, s3 = GetTrainerServiceInfo(i)
        local line, rank = GetTrainerServiceSkillReq(i)
        rank = tonumber(rank)
        -- the profession itself on sale: a rank of it, told by the skill it asks
        if service and rank and profOf[service] and profOf[service] == profOf[line] then
            local prof, k = profOf[service], (rank >= 200 and 4) or (rank >= 125 and 3) or (rank >= 50 and 2) or 1
            local t = db.rankTeachers[prof] or {}
            db.rankTeachers[prof] = t
            t[npcID] = t[npcID] or {}
            t[npcID][k] = GetTrainerServiceCost and tonumber((GetTrainerServiceCost(i))) or 0
            got = true
        elseif service and rank then
            if not byName then
                byName = {}
                for id, rec in pairs(CB.recipes) do
                    local n = GetSpellName(id)
                    if n then byName[n] = byName[n] or {}; table.insert(byName[n], rec) end
                end
            end
            -- the same name in two professions: the one the trainer asks for
            local found = byName[service] or {}
            local rec = #found == 1 and found[1] or nil
            if #found > 1 then for _, r in ipairs(found) do if CB.PROF_NAMES[r.prof] == line then rec = r end end end
            if rec then
                local cost = GetTrainerServiceCost and tonumber((GetTrainerServiceCost(i)))
                db.taught[rec.id] = { npc = npcID, skill = rank, cost = cost and cost > 0 and cost or nil }
                rec.skill = rank
                sources[rec.id] = nil
                -- "used": the trainer has nothing left to teach here, it is known
                if s2 == "used" or s3 == "used" then MarkKnown(rec) end
                got = true
            end
        end
    end
    if not got then return end
    local map = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
    local pos = map and C_Map.GetPlayerMapPosition and C_Map.GetPlayerMapPosition(map, "player")
    local x, y
    if pos then x, y = pos:GetXY() end
    db.teachers[npcID] = { name = name, map = map, faction = UnitFactionGroup and UnitFactionGroup("npc") or nil,
        x = x and math.floor(x * 1000 + 0.5) / 10 or nil, y = y and math.floor(y * 1000 + 0.5) / 10 or nil }
    CB.Changed()
end

-- the trainer's window says so several times in a row
local scanning = false
local function ScanTrainerSoon()
    if scanning then return end
    scanning = true
    C_Timer.After(0.5, function() scanning = false; CB.ScanTrainer() end)
end

function CB.RecipeSource(rec)
    if sources[rec.id] then return sources[rec.id] end
    local r = BookRecipe(rec)
    if not r then return nil end
    local A = ForeverRecipeBookData
    local out = { type = r.sourceType, summary = r.sourceSummary, patterns = {}, vendors = {}, trainers = {} }
    -- zone name in the client's language when the map is known, else the book's English one
    local function Where(npc)
        local function mapName(id)
            local info = id and C_Map and C_Map.GetMapInfo and C_Map.GetMapInfo(id)
            return info and info.name
        end
        -- the first place is not always the good one (Annora: "not recorded", then
        -- Uldaman): one with coordinates, else a dungeon (its entrance), else a zone
        local inside, zoneOnly
        for _, loc in ipairs(npc and npc.locations or {}) do
            local c = loc.coordinates
            local zone = (C_Map and C_Map.GetAreaInfo and loc.zoneID and C_Map.GetAreaInfo(loc.zoneID))
                or (A.Zones and A.Zones[loc.zoneID] and A.Zones[loc.zoneID].name)
            if c and c.x then return mapName(loc.mapID) or zone, c.x, c.y, loc.mapID end
            local inst = A.Instances and A.Instances[loc.zoneID]
            if inst and inst.entrance and not inside then
                local e = inst.entrance
                local around = mapName(e.mapID) or e.zone
                inside = { (zone or inst.name or "?") .. (around and (", " .. around) or ""), e.x, e.y, e.mapID }
            end
            zoneOnly = zoneOnly or mapName(loc.mapID) or zone
        end
        if inside then return inside[1], inside[2], inside[3], inside[4] end
        return zoneOnly
    end
    -- trainers: the book lists every one that teaches it; the faction sits in its text ("Name (Alliance)")
    if A.TrainerTeachings then
        local mine = UnitFactionGroup and UnitFactionGroup("player")
        for _, t in pairs(A.TrainerTeachings) do
            if type(t) == "table" and t.recipeID == rec.id then
                local npc = A.NPCs and A.NPCs[t.npcID]
                local name = npc and npc.name or "?"
                local fac = t.sourceText and t.sourceText:match(name:gsub("%p", "%%%0") .. " %((%a+)%)")
                if not (fac and mine and fac ~= mine) then
                    local zone, x, y, map = Where(npc)
                    out.trainers[#out.trainers + 1] = { name = name, zone = zone, x = x, y = y, map = map, faction = fac, npc = npc, id = t.npcID }
                end
                out.fee = out.fee or (t.sourceText and t.sourceText:match("trainers ([%dgsc ]-) Skill"))
            end
        end
    end
    -- the trainer met in game, and OneForAll's when the book has none
    local seen, extra = CraftBenchDB.taught[rec.id], {}
    if #out.trainers == 0 then for _, id in ipairs(OfaTeachers(rec)) do extra[#extra + 1] = id end end
    if seen and seen.npc then extra[#extra + 1] = seen.npc end
    local here = UnitFactionGroup and UnitFactionGroup("player")
    for _, id in ipairs(extra) do
        local there = false
        for _, t in ipairs(out.trainers) do if t.id == id then there = true end end
        local met = CraftBenchDB.teachers[id]
        local npc = A.NPCs and A.NPCs[id] or MetNPC(id)
        if npc and not there then
            local fac = met and met.faction or BookFaction(A, id)
            if not ((fac == "Alliance" or fac == "Horde") and here and fac ~= here) then
                local zone, x, y, map = Where(npc)
                out.trainers[#out.trainers + 1] = { name = npc.name or "?", zone = zone, x = x, y = y, map = map, faction = fac, npc = npc, id = id }
            end
        end
    end
    if #out.trainers > 0 and (not out.type or out.type == "unknown") then out.type = "trainer" end
    if seen and seen.cost and GetMoneyString then out.fee = GetMoneyString(seen.cost, true) end
    table.sort(out.trainers, function(p, q)
        if (p.faction ~= nil) ~= (q.faction ~= nil) then return p.faction ~= nil end
        return p.name < q.name
    end)
    local pat = {}
    for _, id in ipairs(r.recipeItemIDs or {}) do out.patterns[#out.patterns + 1] = id; pat[id] = true end
    if next(pat) and A.VendorSales then
        for _, v in pairs(A.VendorSales) do
            local other = type(v) == "table" and (v.faction == "Alliance" or v.faction == "Horde") and here and v.faction ~= here
            if type(v) == "table" and pat[v.itemID] and not other and #out.vendors < 4 then
                local npc = A.NPCs and A.NPCs[v.npcID]
                local zone, x, y, map = Where(npc)
                out.vendors[#out.vendors + 1] = {
                    name = npc and npc.name or "?", zone = zone, x = x, y = y, map = map,
                    cost = v.costCopper, favor = v.merchantFavorCost, item = v.itemID, faction = v.faction,
                }
            end
        end
    end
    sources[rec.id] = out
    return out
end

-- "1g 28s 50c" in copper
local function Copper(text)
    local sum
    for n, unit in tostring(text or ""):gmatch("(%d+)%s*([gsc])") do
        sum = (sum or 0) + tonumber(n) * (unit == "g" and 10000 or unit == "s" and 100 or 1)
    end
    return sum
end

-- What learning a recipe costs without the Auction House: { vendor = copper,
-- favor = Merchant's Favor, trainer = copper }, each nil when unknown. A price seen
-- in game wins over the book's.
function CB.LearnPrices(rec)
    local src = CB.RecipeSource(rec)
    if not src then return {} end
    local out = {}
    for _, id in ipairs(src.patterns) do
        local v = CB.VendorPrice(id)
        if v and (not out.vendor or v < out.vendor) then out.vendor = v end
    end
    local seen = out.vendor ~= nil
    for _, v in ipairs(src.vendors) do
        if not seen and v.cost and v.cost > 0 and (not out.vendor or v.cost < out.vendor) then out.vendor = v.cost end
        if v.favor and (not out.favor or v.favor < out.favor) then out.favor = v.favor end
    end
    if #src.trainers > 0 then
        local taught = CraftBenchDB.taught[rec.id]
        out.trainer = taught and taught.cost or Copper(src.fee)
        if not out.trainer then
            local t = OfaTable("PROFESSION_FEES", rec.prof)
            local fee = t and type(t.fees) == "table" and t.fees[rec.id]
            out.trainer = type(fee) == "table" and type(fee[1]) == "number" and fee[1] or nil
        end
    end
    return out
end

-- Who to go and see for a recipe, for a list: its trainer, else the vendor of its
-- pattern, the one in the player's zone first. Returns { name, zone, x, y }, and
-- how many others there are.
function CB.SourcePerson(rec)
    local src = CB.RecipeSource(rec)
    if not src then return nil end
    local list, mine = src.trainers, UnitFactionGroup and UnitFactionGroup("player")
    if #list == 0 then
        list = {}
        for _, v in ipairs(src.vendors) do
            if not ((v.faction == "Alliance" or v.faction == "Horde") and mine and v.faction ~= mine) then list[#list + 1] = v end
        end
    end
    local here = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
    local best, score
    for _, p in ipairs(list) do
        local s = (p.map and p.map == here and 3) or (p.x and 2) or (p.zone and 1) or 0
        if not best or s > score then best, score = p, s end
    end
    return best, #list - 1
end

-- Every place with coordinates where the recipe can be had, best kind first:
-- trainers, else vendors of its pattern, else quest givers, else the creatures
-- that drop it. Returns a list of { name, map, x, y (0-1), rate }, and its kind.
local function RecipePlaces(rec)
    local src = CB.RecipeSource(rec) -- also loads the book's data
    if not src then return {} end
    local A = ForeverRecipeBookData
    local mine = UnitFactionGroup and UnitFactionGroup("player")
    local pat, list = {}, {}
    for _, id in ipairs(src.patterns) do pat[id] = true end
    local function each(t, fn)
        for _, v in pairs(t or {}) do
            if type(v) == "table" and (v.recipeID == rec.id or pat[v.itemID])
                and not ((v.faction == "Alliance" or v.faction == "Horde") and mine and v.faction ~= mine) then fn(v) end
        end
    end
    local function add(npc, rate)
        for _, loc in ipairs(npc and npc.locations or {}) do
            local c, map = loc.coordinates, loc.mapID
            local inst = A.Instances and A.Instances[loc.zoneID]
            -- in a dungeon: its entrance
            if inst and inst.entrance then c, map = inst.entrance, inst.entrance.mapID end
            if map and c and c.x and c.y then
                list[#list + 1] = { name = npc.name or "?", map = map, x = c.x / 100, y = c.y / 100, rate = rate }
            end
        end
    end
    for _, t in ipairs(src.trainers) do add(t.npc) end
    if #list > 0 then return list, "trainer" end
    each(A.VendorSales, function(v) add(A.NPCs and A.NPCs[v.npcID]) end)
    if #list > 0 then return list, "vendor" end
    each(A.QuestRewards, function(v)
        local q = A.Quests and A.Quests[v.questID]
        for _, s in ipairs(q and q.starters or {}) do
            if s.type == "NPC" then add(A.NPCs and A.NPCs[s.entityID]) end
        end
    end)
    if #list > 0 then return list, "quest" end
    -- a world drop falls anywhere: no single creature is worth a pin
    if src.type ~= "world" then
        each(A.NPCDrops, function(v) add(A.NPCs and A.NPCs[v.npcID], v.dropRate or 0) end)
    end
    return list, "drop"
end

-- position on the continent, to compare places of different zones
local function WorldPos(map, x, y)
    if not (C_Map and C_Map.GetWorldPosFromMapPos and CreateVector2D) then return nil end
    local ok, cont, pos = pcall(C_Map.GetWorldPosFromMapPos, map, CreateVector2D(x, y))
    if ok and cont and pos then return cont, pos.x, pos.y end
end

-- the nearest place (same continent first); for drops, the best drop rate
local function BestPlace(list, kind)
    local pc, px, py
    local map = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
    local ok, pos = pcall(C_Map.GetPlayerMapPosition, map, "player")
    if ok and pos and not (issecretvalue and issecretvalue(pos.x)) and pos.x then pc, px, py = WorldPos(map, pos.x, pos.y) end
    local best, bd
    for _, p in ipairs(list) do
        local d = math.huge
        if pc then
            local c, x, y = WorldPos(p.map, p.x, p.y)
            if c == pc then d = (x - px) ^ 2 + (y - py) ^ 2 end
        end
        if not best or (kind == "drop" and p.rate > best.rate)
            or ((kind ~= "drop" or p.rate == best.rate) and d < bd) then best, bd = p, d end
    end
    return best
end

-- the game's map pin on a place, followed by the on-screen marker, and the map
-- opened there; name: what for, kind: "trainer", "vendor"...
local function PinPlace(name, kind, p)
    local T = ns.UI.T
    local function say(msg) print("|cff4fb5ff" .. L.TITLE .. "|r " .. msg) end
    local info = C_Map.GetMapInfo and C_Map.GetMapInfo(p.map)
    local where = string.format("%s, %s (%.1f, %.1f)", p.name, info and info.name or "?", p.x * 100, p.y * 100)
    local can = UiMapPoint and C_Map.SetUserWaypoint
        and not (C_Map.CanSetUserWaypointOnMap and not C_Map.CanSetUserWaypointOnMap(p.map))
    if not (can and pcall(C_Map.SetUserWaypoint, UiMapPoint.CreateFromCoordinates(p.map, p.x, p.y))) then
        say(T.PIN_FAIL:format(name, where))
        return
    end
    if C_SuperTrack and C_SuperTrack.SetSuperTrackedUserWaypoint then pcall(C_SuperTrack.SetSuperTrackedUserWaypoint, true) end
    say(T.PIN_SET:format(name, T["PIN_" .. kind], where))
    if OpenWorldMap and not InCombatLockdown() then pcall(OpenWorldMap, p.map) end
end

--------------------------------------------------------------------------------
-- The next rank of a profession (Journeyman, Expert, Artisan: what lets its skill
-- go past 75, 150, 225) and who opens it: the trainers visited, OneForAll's list
-- when it is there, else the book's, whose titles tell (an "Artisan" trainer
-- teaches up to Expert, a "Master" one up to Artisan).
--------------------------------------------------------------------------------
local RANK_CAP = { 75, 150, 225, 300 }
local RANK_SKILL = { 0, 50, 125, 200 }
local RANK_SPELLS = { -- the spells of the four ranks
    [171] = { 2259, 3101, 3464, 11611 }, [164] = { 2018, 3100, 3538, 9785 }, [185] = { 2550, 3102, 3413, 18260 },
    [333] = { 7411, 7412, 7413, 13920 }, [202] = { 4036, 4037, 4038, 12656 }, [129] = { 3273, 3274, 7924, 10846 },
    [165] = { 2108, 3104, 3811, 10662 }, [197] = { 3908, 3909, 3910, 12180 }, [186] = { 2575, 2576, 3564, 10248 },
}
OFA_PROFS[186] = "Mining"
local TITLES = { Journeyman = 1, Expert = 2, Artisan = 3, Master = 4 }

function CB.NextRank(prof)
    local c = CraftBenchDB.chars[CharKey()]
    local s = c and c.skills and c.skills[prof]
    if not (s and RANK_SPELLS[prof]) then return nil end
    local k
    for i = 1, 4 do if not k and (s[2] or 0) < RANK_CAP[i] then k = i end end
    if not k or k == 1 then return nil end
    local fees = OfaTable("PROFESSION_FEES", prof)
    local info = fees and type(fees.ranks) == "table" and fees.ranks[k] or {}
    local rank = { rank = k, prof = prof, cap = RANK_CAP[k], spell = RANK_SPELLS[prof][k], skill = info[5] or RANK_SKILL[k],
        level = info[6] and info[6] > 0 and info[6] or nil, cost = info[4] and info[4] > 0 and info[4] or nil,
        kind = info.item and "vendor" or info.quest and "quest" or "trainer", people = {} }
    if not info[1] and (prof == 185 or prof == 129) and k > 2 then rank.kind = nil end -- a book, a quest: not a trainer's
    local mine = UnitFactionGroup and UnitFactionGroup("player")
    local have = {}
    local function add(id, name, map, x, y, zone, faction)
        if have[id] or ((faction == "Alliance" or faction == "Horde") and mine and faction ~= mine) then return end
        have[id] = true
        local m = map and C_Map and C_Map.GetMapInfo and C_Map.GetMapInfo(map)
        rank.people[#rank.people + 1] = { id = id, name = name, map = map, x = x, y = y, zone = m and m.name or zone }
    end
    for id, ranks in pairs(CraftBenchDB.rankTeachers[prof] or {}) do
        local n = ranks[k] and CraftBenchDB.teachers[id]
        if n then
            add(id, n.name, n.map, n.x, n.y, nil, n.faction)
            if ranks[k] > 0 then rank.cost = ranks[k] end
        end
    end
    local SIDE = { A = "Alliance", H = "Horde" }
    local ofa = rawget(_G, "OneForAll")
    if info.npcs then
        for _, id in ipairs(info.npcs) do
            local t = type(ofa.PROFESSION_RANK_NPCS) == "table" and ofa.PROFESSION_RANK_NPCS[id]
            if t then add(id, t[2], t[5], t[6], t[7], t[8], SIDE[t[4]]) end
        end
    elseif fees then
        for _, t in ipairs(OfaTable("PROFESSION_TRAINERS", prof) or {}) do
            local mask = (fees.trainers and fees.trainers[t[1]]) or (fees.trainerNames and fees.trainerNames[t[2]])
                or (tostring(t[3]):find("Master", 1, true) and 15) or 1
            if math.floor(mask / 2 ^ (k - 1)) % 2 == 1 then add(t[1], t[2], t[5], t[6], t[7], t[8], SIDE[t[4]]) end
        end
    end
    if #rank.people == 0 and rank.kind == "trainer" and CB.byProf[prof] then
        BookRecipe(CB.byProf[prof][1]) -- loads the profession's data
        local A = rawget(_G, "ForeverRecipeBookData")
        for id, npc in pairs(A and A.NPCs or {}) do
            local title, what = tostring(npc.title):match("^(%a+) (.+) Trainer$")
            if title and what == OFA_PROFS[prof] and (TITLES[title] or 0) >= k then
                local zone, map, x, y
                for _, loc in ipairs(npc.locations or {}) do
                    if loc.coordinates and not x then map, x, y = loc.mapID, loc.coordinates.x, loc.coordinates.y end
                    zone = zone or (A.Zones and A.Zones[loc.zoneID] and A.Zones[loc.zoneID].name)
                end
                add(id, npc.name, map, x, y, zone, npc.faction)
            end
        end
    end
    table.sort(rank.people, function(a, b) return a.name < b.name end)
    -- the nearest one first
    local places = {}
    for _, p in ipairs(rank.people) do
        if p.map and p.x then places[#places + 1] = { name = p.name, map = p.map, x = p.x / 100, y = p.y / 100, who = p } end
    end
    rank.place = BestPlace(places, "trainer")
    rank.best = rank.place and rank.place.who or rank.people[1]
    return rank
end

function CB.PinRank(rank)
    if rank.place then PinPlace(ns.UI.T.RANKS[rank.rank] .. " (" .. (CB.PROF_NAMES[rank.prof] or "?") .. ")", rank.kind, rank.place) end
end

-- Ctrl-click on a recipe this character has not learned: a pin on the place to get it
function CB.PinRecipe(rec)
    local T = ns.UI.T
    local function say(msg) print("|cff4fb5ff" .. L.TITLE .. "|r " .. msg) end
    local name = CB.ColorName(rec.out)
    if CB.KnownHere(rec) then say(T.PIN_KNOWN:format(name)) return end
    local list, kind = RecipePlaces(rec)
    local p = BestPlace(list, kind)
    if not p then
        -- no coordinates: at least what the book says of its source
        local src = CB.RecipeSource(rec)
        say(T.PIN_NONE:format(name) .. (src and src.summary and src.summary ~= "" and (" " .. src.summary) or ""))
        return
    end
    PinPlace(name, kind, p)
end

--------------------------------------------------------------------------------
-- Events
--------------------------------------------------------------------------------

-- A craft just done (the player's successful cast of a recipe spell: Craft Bench
-- recipe ids are spell ids). The bench list counts it down by what one craft
-- makes (an enchant counts 1) and drops the recipe once all of it is made.
function CB.OnCrafted(spellID)
    if type(spellID) ~= "number" or (issecretvalue and issecretvalue(spellID)) then return end
    local db = CraftBenchDB
    if not (db and db.list) then return end
    for i, e in ipairs(db.list) do
        if e.id == spellID then
            if not CB.LoadRecipes() then return end
            local rec = CB.recipes[spellID]
            if not rec then return end
            e.qty = e.qty - (rec.min or 1)
            local name = CB.ColorName(rec.out)
            if e.qty <= 0 then
                table.remove(db.list, i)
                print("|cff4fb5ff" .. L.TITLE .. "|r " .. ns.UI.T.CRAFT_DONE:format(name))
            else
                print("|cff4fb5ff" .. L.TITLE .. "|r " .. ns.UI.T.CRAFTED:format(name, e.qty))
            end
            CB.Changed()
            return
        end
    end
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("ADDON_LOADED")
ev:RegisterEvent("PLAYER_LOGIN")
ev:SetScript("OnEvent", function(self, event, arg1, arg2, arg3)
    if event == "ADDON_LOADED" then
        if arg1 == ADDON then
            CraftBenchDB = CopyDefaults(CraftBenchDB or {}, DEFAULTS)
        elseif arg1 == "Blizzard_Professions" and CB.AttachProfessionButton then
            CB.AttachProfessionButton()
        end
        return
    end
    if event == "PLAYER_LOGIN" then
        Me()
        CB.ScanSkills()
        C_Timer.After(2, CB.ScanBags)
        for _, e in ipairs({ "BAG_UPDATE_DELAYED", "BANKFRAME_OPENED", "BANKFRAME_CLOSED", "PLAYERBANKSLOTS_CHANGED",
            "TRADE_SKILL_SHOW", "TRADE_SKILL_CLOSE", "TRADE_SKILL_LIST_UPDATE", "SKILL_LINES_CHANGED", "GET_ITEM_INFO_RECEIVED",
            "TRAINER_SHOW", "TRAINER_UPDATE", "NEW_RECIPE_LEARNED", "LEARNED_SPELL_IN_TAB", "LEARNED_SPELL_IN_SKILL_LINE", "SPELLS_CHANGED" }) do
            pcall(self.RegisterEvent, self, e)
        end
        pcall(self.RegisterUnitEvent, self, "UNIT_SPELLCAST_SUCCEEDED", "player")
        if CB.OnLogin then CB.OnLogin() end
        return
    end
    if event == "BANKFRAME_OPENED" then
        CB.bankOpen = true; CB.ScanBags()
    elseif event == "BANKFRAME_CLOSED" then
        if CB.bankOpen then CB.ScanBags() end
        CB.bankOpen = false
    elseif event == "BAG_UPDATE_DELAYED" or event == "PLAYERBANKSLOTS_CHANGED" then
        CB.ScanBags()
    elseif event == "TRADE_SKILL_CLOSE" then
        CB.Changed() -- the bench's Craft buttons wait for the profession window
    elseif event == "TRADE_SKILL_SHOW" then
        if CB.AttachProfessionButton then CB.AttachProfessionButton() end
        C_Timer.After(0.5, CB.ScanKnownRecipes)
    elseif event == "TRADE_SKILL_LIST_UPDATE" then
        CB.ScanKnownRecipes()
    elseif event == "TRAINER_SHOW" or event == "TRAINER_UPDATE" then
        ScanTrainerSoon()
    elseif event == "NEW_RECIPE_LEARNED" or event == "LEARNED_SPELL_IN_TAB" or event == "LEARNED_SPELL_IN_SKILL_LINE" then
        CB.CatchLearned(arg1)
        CatchSoon()
    elseif event == "SPELLS_CHANGED" then
        CatchSoon()
    elseif event == "SKILL_LINES_CHANGED" then
        CB.ScanSkills()
        CB.Changed()
    elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
        CB.OnCrafted(arg3)
    elseif event == "GET_ITEM_INFO_RECEIVED" then
        if CB.IsShown and CB.IsShown() then CB.Changed() end
    end
end)
