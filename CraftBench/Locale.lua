--------------------------------------------------------------------------------
-- Craft Bench — interface texts (French / English) and the table the UI files
-- share (ns.UI). Load order: Locale, Widgets, Bench, Compare, UI, Tracker,
-- OneForAll. A file uses what an earlier one exported as a local alias, and
-- what a later one defines through U.Name at call time.
--------------------------------------------------------------------------------

local ADDON, ns = ...
local CB = ns.CB
local FR = CB.FR

local U = { dbHooks = {} } -- dbHooks: each file's setter for its db local
ns.UI = U

local T = FR and {
    TAB_BENCH = "Établi", TAB_CMP = "Comparer", TAB_INV = "Inventaire & prix", SIDE_NAME1 = "Établi", SIDE_NAME2 = "de l'artisan",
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
    MAKE = "Fabriquer", MAKE_N = "Fabriquer ×%d", MAKE_ENCH = "Enchanter", MAKE_OPEN = "Ouvre %s", MAKE_TIP = "Lance la fabrication avec ce personnage, autant de fois que la liste le demande et que tes sacs le permettent. Le jeu n'autorise la fabrication que fenêtre du métier ouverte : ouvre-la (n'importe quelle recette), le bouton devient « Fabriquer ». Un enchantement se lance puis le jeu te demande l'objet.",
    MAKE_craft = "%s : fabrication ×%d lancée.", MAKE_closed = "%s : ouvre d'abord la fenêtre du métier.", MAKE_enchant = "%s : clique sur l'objet à enchanter.", MAKE_combat = "Impossible en combat.", MAKE_fail = "%s : la fabrication a échoué.",
    ST_CAN = "|TInterface\\RaidFrame\\ReadyCheck-Ready:12|t %d fabricable(s)", ST_NOMATS = "recette connue, matériaux manquants", ST_NOT = "recette non apprise", ST_ALT = "connue par %s", ST_SKILL = "niveau %d requis", ST_UNCHECKED = "à vérifier : ouvre %s une fois",
    PW_BENCH = "+ Établi", PW_TRACK = "+ Liste", PW_BENCH_TIP = "Ajoute cette recette à la liste de fabrication de l'établi (autant de fabrications que la quantité choisie en bas de cette fenêtre).", PW_TRACK_TIP = "Ajoute cette recette à l'établi et l'épingle dans la liste à l'écran.", PW_NONE = "recette inconnue de ForeverRecipeBook.", PW_ADDED = "%s ×%d ajouté à l'établi.", PW_TRACKED = "%s ×%d ajouté à l'établi et à la liste à l'écran.",
    LIST_ALL = "Tous les métiers", LIST_PROF = "%s seulement", MODE_LIST_TIP = "Liste commune à tous les métiers, ou seulement celle du métier choisi en haut. La liste de courses, les totaux, la liste Auctionator et « Vider la liste » suivent ce choix.", CRAFTED = "%s fabriqué : il en reste %d dans la liste.", CRAFT_DONE = "%s terminé, retiré de la liste.",
    CLEAR = "Vider la liste", CLEAR_ASK = "Vider la liste de fabrication (%d recette(s)) ?", CLEAR_DONE = "Liste de fabrication vidée.",
    ATR_LIST = "Liste Auctionator", ATR_DONE = "Liste d'achat « %s » créée dans Auctionator (%d objets).", ATR_NONE = "Rien à acheter à l'hôtel des ventes.",
    BUY = "acheter", CRAFT = "fabriquer", STOCK = "en stock", PER_UNIT = "/ unité", QTY = "Quantité :", BAR_HINT = "La barre montre la part de chaque composant dans le coût (mêmes couleurs que la liste dessous).", AH_SELL = "Revente HV", PROFIT = "Bénéfice", NO_AH = "pas de prix HV (scanne l'HV avec Auctionator)", NO_ITEM = "enchantement, aucun objet à revendre", CUT = "après taxe 5 %", SEE_BELOW = "voir dessous", VS_BUY_L = "Acheter :", VS_CRAFT_L = "Fabriquer :", VS_CRAFT = "fabriquer économise %s (%d %%)", VS_BUY = "acheter économise %s (%d %%)", VS_SAME = "même prix", COL_SHORT = "Manque", SHORT = "manque %d", ENOUGH = "suffisant", TOTAL_X = "Total ×%d sans stock :", TO_SPEND = "Reste à acheter :",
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
    TAB_BENCH = "Bench", TAB_CMP = "Compare", TAB_INV = "Inventory & prices", SIDE_NAME1 = "Craft", SIDE_NAME2 = "Bench",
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
    MAKE = "Craft", MAKE_N = "Craft ×%d", MAKE_ENCH = "Enchant", MAKE_OPEN = "Open %s", MAKE_TIP = "Crafts with this character, as many times as the list asks and your bags allow. The game only allows crafting with the profession window open: open it (any recipe) and the button turns into \"Craft\". An enchant is cast, then the game asks for the item.",
    MAKE_craft = "%s: crafting ×%d started.", MAKE_closed = "%s: open the profession window first.", MAKE_enchant = "%s: click the item to enchant.", MAKE_combat = "Not possible in combat.", MAKE_fail = "%s: crafting failed.",
    ST_CAN = "|TInterface\\RaidFrame\\ReadyCheck-Ready:12|t %d craftable now", ST_NOMATS = "recipe known, materials missing", ST_NOT = "recipe not learned", ST_ALT = "known by %s", ST_SKILL = "skill %d needed", ST_UNCHECKED = "to check: open %s once",
    PW_BENCH = "+ Bench", PW_TRACK = "+ List", PW_BENCH_TIP = "Adds this recipe to the bench crafting list (as many crafts as the quantity at the bottom of this window).", PW_TRACK_TIP = "Adds this recipe to the bench and pins it to the on-screen list.", PW_NONE = "recipe unknown to ForeverRecipeBook.", PW_ADDED = "%s ×%d added to the bench.", PW_TRACKED = "%s ×%d added to the bench and the on-screen list.",
    LIST_ALL = "All professions", LIST_PROF = "%s only", MODE_LIST_TIP = "One list for every profession, or only the profession chosen at the top. The shopping list, the totals, the Auctionator list and \"Clear the list\" follow this choice.", CRAFTED = "%s crafted: %d left on the list.", CRAFT_DONE = "%s done, removed from the list.",
    CLEAR = "Clear the list", CLEAR_ASK = "Clear the crafting list (%d recipe(s))?", CLEAR_DONE = "Crafting list cleared.",
    ATR_LIST = "Auctionator list", ATR_DONE = "Shopping list \"%s\" created in Auctionator (%d items).", ATR_NONE = "Nothing to buy at the auction house.",
    BUY = "buy", CRAFT = "craft", STOCK = "in stock", PER_UNIT = "/ unit", QTY = "Quantity:", BAR_HINT = "The bar shows each reagent's share of the cost (same colors as the list below).", AH_SELL = "AH resale", PROFIT = "Profit", NO_AH = "no AH price (scan the AH with Auctionator)", NO_ITEM = "enchant, no item to sell", CUT = "after 5% cut", SEE_BELOW = "see below", VS_BUY_L = "Buy:", VS_CRAFT_L = "Craft:", VS_CRAFT = "crafting saves %s (%d%%)", VS_BUY = "buying saves %s (%d%%)", VS_SAME = "same price", COL_SHORT = "Missing", SHORT = "%d missing", ENOUGH = "enough", TOTAL_X = "Total ×%d without stock:", TO_SPEND = "Left to buy:",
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
U.T = T

-- window pages' state tables, filled by Bench / Compare / UI
U.bench, U.cmp, U.inv = {}, {}, {}
