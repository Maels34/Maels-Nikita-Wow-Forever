-- GatherMate Forever: interface strings. English is the default; French
-- replaces it on a French client. Node names are never translated here: they
-- come from the game itself (cast targets, item names) in the client's language.
local _, ns = ...

local L = {
    TITLE = "GatherMate Forever",

    -- categories
    Herb = "Herbs", Mine = "Ores", Fish = "Fishing pools", Treasure = "Treasure",
    SKILL_Herb = "Herbalism", SKILL_Mine = "Mining", SKILL_Fish = "Fishing",

    -- tabs
    TAB_GENERAL = "General", TAB_DATA = "Data",

    -- general page
    SHOW_WORLDMAP = "Show on the world map",
    SHOW_MINIMAP = "Show on the minimap",
    SHOW_CONTINENT = "Also show on continent maps",
    SKILL_COLOR = "Color by my skill (orange, yellow, green, grey; red when too low)",
    PIN_TOOLTIP = "Tooltip when hovering an icon",
    STYLE = "Icon style",
    STYLE_icon = "Icons", STYLE_dot = "Dots",
    WORLD_SIZE = "World map icon size",
    MINI_SIZE = "Minimap icon size",
    WORLD_ALPHA = "World map opacity",
    MINI_ALPHA = "Minimap opacity",

    -- category pages
    COLLECT = "Record new nodes",
    SHOW_WHEN = "Show",
    SHOW_always = "Always", SHOW_profession = "When I have the profession",
    SHOW_tracking = "When its tracking is on", SHOW_never = "Never",
    ON_WORLDMAP = "On the world map", ON_MINIMAP = "On the minimap",
    FISH_HOVER = "Also record pools I hover with the mouse (estimated position)",
    NODES = "Nodes to show",
    CHECK_ALL = "Check all", UNCHECK_ALL = "Uncheck all",
    NO_NODES = "No node known yet: they appear here as you gather.",

    -- data page
    DATA_COUNTS = "Recorded nodes",
    CLEAR_ZONE = "Clear current zone",
    CLEAR_ALL = "Clear all",
    CONFIRM_CLEAR_ZONE = "Delete every %s node recorded in %s?",
    CONFIRM_CLEAR_ALL = "Delete every %s node recorded everywhere? This cannot be undone.",
    YES = "Delete", NO = "Cancel",
    ZONE_UNKNOWN = "this zone",

    -- tooltips / messages
    REQUIRES = "Requires %s (%d)",
    FISH_POOL = "Fishing pool",
    LOADED = "loaded. Type /gmf for the settings.",
    ADDED = "New %s: %s",
    ANNOUNCE = "Announce new nodes in chat",
    SHOW_BUTTON = "Minimap button",
    BUTTON_LEFT = "Left-click: settings",
    BUTTON_RIGHT = "Right-click: minimap icons on/off",

    -- settings window layout
    CARD_MAPS = "Maps", CARD_ICONS = "Icons", CARD_SIZE = "Size and opacity", CARD_CHAT = "Chat",
    CARD_RECORD = "Recording", CARD_DISPLAY = "Display", CARD_DATA = "Recorded nodes",
    DESC_General = "Where the icons show and how they look.",
    DESC_Herb = "Herb nodes: what to record, when to show them, and which ones.",
    DESC_Mine = "Ore nodes: what to record, when to show them, and which ones.",
    DESC_Fish = "Fishing pools: what to record, when to show them, and which ones.",
    DESC_Treasure = "Chests and other treasure: what to record, when to show them, and which ones.",
    DESC_Data = "How many nodes are recorded, and clearing them.",
    NODES_DESC = "Pick a zone (or all), then untick what you don't want to see there. The number is the skill it needs.",
    ZONE_COUNT = "%d in %s",
    SEARCH_ZONE = "Search a zone...",
    ALL_ZONES = "All zones",
    HIDDEN_EVERYWHERE = "hidden everywhere",
    OM_RIGHT = "World map icons on/off",
    OM_RIGHT_CLICK = "Right-click: world map icons on/off",
    WORLD_BUTTON = "World map button (under OneForAll's)",
}

if GetLocale() == "frFR" then
    local fr = {
        Herb = "Herbes", Mine = "Minerais", Fish = "Bancs de poissons", Treasure = "Trésors",
        SKILL_Herb = "Herboristerie", SKILL_Mine = "Minage", SKILL_Fish = "Pêche",

        TAB_GENERAL = "Général", TAB_DATA = "Données",

        SHOW_WORLDMAP = "Afficher sur la carte du monde",
        SHOW_MINIMAP = "Afficher sur la minicarte",
        SHOW_CONTINENT = "Afficher aussi sur les cartes de continent",
        SKILL_COLOR = "Couleur selon ma compétence (orange, jaune, vert, gris ; rouge si trop bas)",
        PIN_TOOLTIP = "Infobulle au survol d'une icône",
        STYLE = "Style des icônes",
        STYLE_icon = "Icônes", STYLE_dot = "Points",
        WORLD_SIZE = "Taille des icônes (carte du monde)",
        MINI_SIZE = "Taille des icônes (minicarte)",
        WORLD_ALPHA = "Opacité (carte du monde)",
        MINI_ALPHA = "Opacité (minicarte)",

        COLLECT = "Enregistrer les nouveaux nœuds",
        SHOW_WHEN = "Afficher",
        SHOW_always = "Toujours", SHOW_profession = "Si j'ai le métier",
        SHOW_tracking = "Si le suivi est actif", SHOW_never = "Jamais",
        ON_WORLDMAP = "Sur la carte du monde", ON_MINIMAP = "Sur la minicarte",
        FISH_HOVER = "Enregistrer aussi les bancs survolés à la souris (position estimée)",
        NODES = "Nœuds à afficher",
        CHECK_ALL = "Tout cocher", UNCHECK_ALL = "Tout décocher",
        NO_NODES = "Aucun nœud connu pour l'instant : ils apparaissent ici au fil de tes récoltes.",

        DATA_COUNTS = "Nœuds enregistrés",
        CLEAR_ZONE = "Effacer la zone actuelle",
        CLEAR_ALL = "Tout effacer",
        CONFIRM_CLEAR_ZONE = "Supprimer tous les nœuds « %s » enregistrés dans %s ?",
        CONFIRM_CLEAR_ALL = "Supprimer tous les nœuds « %s » enregistrés partout ? C'est définitif.",
        YES = "Supprimer", NO = "Annuler",
        ZONE_UNKNOWN = "cette zone",

        REQUIRES = "Requiert %s (%d)",
        FISH_POOL = "Banc de poissons",
        LOADED = "chargé. Tape /gmf pour les réglages.",
        ADDED = "Nouveau nœud (%s) : %s",
        ANNOUNCE = "Annoncer les nouveaux nœuds dans le chat",
        SHOW_BUTTON = "Bouton de minicarte",
        BUTTON_LEFT = "Clic gauche : réglages",
        BUTTON_RIGHT = "Clic droit : icônes de la minicarte on/off",

        CARD_MAPS = "Cartes", CARD_ICONS = "Icônes", CARD_SIZE = "Taille et opacité", CARD_CHAT = "Chat",
        CARD_RECORD = "Enregistrement", CARD_DISPLAY = "Affichage", CARD_DATA = "Nœuds enregistrés",
        DESC_General = "Où les icônes s'affichent et à quoi elles ressemblent.",
        DESC_Herb = "Les herbes : ce qui est enregistré, quand les afficher, et lesquelles.",
        DESC_Mine = "Les filons : ce qui est enregistré, quand les afficher, et lesquels.",
        DESC_Fish = "Les bancs de poissons : ce qui est enregistré, quand les afficher, et lesquels.",
        DESC_Treasure = "Les coffres et trésors : ce qui est enregistré, quand les afficher, et lesquels.",
        DESC_Data = "Combien de nœuds sont enregistrés, et les effacer.",
        NODES_DESC = "Choisis une zone (ou toutes), puis décoche ce que tu ne veux pas y voir. Le nombre est la compétence requise.",
        ZONE_COUNT = "%d dans %s",
        SEARCH_ZONE = "Rechercher une zone...",
        ALL_ZONES = "Toutes les zones",
        HIDDEN_EVERYWHERE = "masqué partout",
        OM_RIGHT = "Icônes sur la carte du monde on/off",
        OM_RIGHT_CLICK = "Clic droit : icônes sur la carte du monde on/off",
        WORLD_BUTTON = "Bouton sur la carte du monde (sous celui de OneForAll)",
    }
    for k, v in pairs(fr) do L[k] = v end
end

ns.L = L
