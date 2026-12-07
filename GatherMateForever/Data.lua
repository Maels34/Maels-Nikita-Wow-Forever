-- GatherMate Forever: game facts about vanilla gathering nodes.
-- Nodes are recorded by whatever name the game gives them, so a node missing
-- here is still recorded and shown; this table only adds the skill it needs
-- (for the colors) and a fitting icon.
local _, ns = ...

ns.CATEGORIES = { "Herb", "Mine", "Fish", "Treasure" }

-- skill line IDs (GetProfessionInfo's 7th return)
ns.SKILL_LINE = { Herb = 182, Mine = 186, Fish = 356 }

-- category look: fallback icon and the dot color when not colored by skill
ns.CATEGORY_ICON = {
    Herb = 2447,                                   -- item: Peacebloom
    Mine = 2770,                                   -- item: Copper Ore
    Fish = "Interface\\Icons\\INV_Misc_Fish_02",
    Treasure = "Interface\\Icons\\INV_Box_02",
}
ns.CATEGORY_COLOR = {
    Herb = { 0.30, 0.85, 0.30 },
    Mine = { 0.85, 0.55, 0.25 },
    Fish = { 0.30, 0.65, 1.00 },
    Treasure = { 1.00, 0.82, 0.10 },
}

-- Spells that gather, by category. Names are read from these IDs in the
-- client's language; every rank shares its name, so one ID is enough, but
-- several are listed in case the client lacks one.
ns.GATHER_SPELLS = {
    Herb = { 2366, 2368, 3570, 11993 },
    Mine = { 2575, 2576, 3564, 10248 },
    Fish = { 7620, 7731, 7732, 18248, 131474, 131476 },
    Treasure = { 3365, 6247, 6477, 6478, 22810, 1804 }, -- Opening (+ variants), Pick Lock
}

-- Find Herbs, Find Minerals, Find Fish, Find Treasure (tracking)
ns.TRACKING_SPELLS = {
    Herb = { 2383 },
    Mine = { 2580 },
    Fish = { 43308 },
    Treasure = { 2481 },
}

-- Herb item ID = skill its node needs. A herb node bears its herb's name.
ns.HERB_ITEMS = {
    [765] = 1, [2447] = 1, [2449] = 15, [785] = 50, [2450] = 70, [3820] = 85, [2453] = 100,
    [3355] = 115, [3369] = 120, [3356] = 125, [3357] = 150, [3818] = 160, [3821] = 170,
    [3358] = 185, [3819] = 195, [4625] = 205, [8831] = 210, [8836] = 220, [8838] = 230,
    [8839] = 235, [8845] = 245, [8846] = 250, [13464] = 260, [13463] = 270, [13465] = 280,
    [13466] = 285, [13467] = 290, [13468] = 300,
}

-- Ore nodes: English name, French name, skill needed, ore item (icon).
ns.ORES = {
    { "Copper Vein", "Filon de cuivre", 1, 2770 },
    { "Tin Vein", "Filon d'étain", 65, 2771 },
    { "Incendicite Mineral Vein", "Filon d'incendicite", 65, 3340 },
    { "Silver Vein", "Filon d'argent", 75, 2775 },
    { "Ooze Covered Silver Vein", "Filon d'argent couvert de limon", 75, 2775 },
    { "Lesser Bloodstone Deposit", "Gisement de pierre de sang inférieure", 75, 4278 },
    { "Iron Deposit", "Gisement de fer", 125, 2772 },
    { "Indurium Mineral Vein", "Filon d'indurium", 150, 5833 },
    { "Gold Vein", "Filon d'or", 155, 2776 },
    { "Ooze Covered Gold Vein", "Filon d'or couvert de limon", 155, 2776 },
    { "Mithril Deposit", "Gisement de mithril", 175, 3858 },
    { "Ooze Covered Mithril Deposit", "Gisement de mithril couvert de vase", 175, 3858 },
    { "Truesilver Deposit", "Gisement de vrai-argent", 230, 7911 },
    { "Ooze Covered Truesilver Deposit", "Gisement de vrai-argent couvert de vase", 230, 7911 },
    { "Dark Iron Deposit", "Gisement de sombrefer", 230, 11370 },
    { "Small Thorium Vein", "Petit filon de thorium", 245, 10620 },
    { "Ooze Covered Thorium Vein", "Filon de thorium couvert de limon", 245, 10620 },
    { "Rich Thorium Vein", "Riche filon de thorium", 275, 10620 },
    { "Ooze Covered Rich Thorium Vein", "Riche filon de thorium couvert de limon", 275, 10620 },
    { "Hakkari Thorium Vein", "Filon de thorium Hakkari", 275, 10620 },
}

-- Known fishing pool names (English). On other clients the names are learned
-- as you fish: a pool your mouse was over when you cast is remembered.
ns.FISH_SEEDS = {
    "Floating Wreckage", "Floating Debris", "Oil Spill", "Patch of Elemental Water",
    "Oily Blackmouth School", "Firefin Snapper School", "Sagefish School",
    "Greater Sagefish School", "Stonescale Eel Swarm", "School of Deviate Fish",
    "School of Tastyfish", "Bloodsail Wreckage", "Schooner Wreckage", "Waterlogged Wreckage",
}

-- A hovered object whose name looks like a pool is one, even never fished:
-- English and French pool names (Lua patterns, case as the game writes them).
-- Only checked when you know Fishing, which keeps a stray "Banc" (bench) out.
ns.FISH_PATTERNS = {
    "School", "Swarm", "Wreckage", "Debris", "Oil Spill", "Elemental Water",
    "^Banc d", "^Épave", "épave", "^Débris", "débris flottant", "^Nappe d", "eau élémentaire", "^Essaim",
}

ns.BOBBER_OBJECT = 35591 -- the fishing bobber (a loot source that is not a pool)

-- Merge radius in yards: a node recorded this close to one of the same kind
-- replaces it (nodes respawn on fixed spots; this keeps one icon per spot).
ns.MERGE_YARDS = { Herb = 15, Mine = 15, Fish = 25, Treasure = 15 }

ns.FISH_CAST_YARDS = 15 -- how far ahead of you a fished pool is placed
