# Maels Nikita – WoW Forever addons

🇫🇷 [Version française](README.fr.md)

A small collection of World of Warcraft addons made for **WoW Forever** (12.1 engine, interface `16001`).

| Addon | Version | What it does |
|---|---|---|
| [Craft Bench](#craft-bench) | 1.13.1 | Craft planner: material cost, crafting tree, buy vs craft, AH profit, compare recipes |
| [GatherMate Forever](#gathermate-forever) | 1.0.0 | Records gathering nodes and shows them on the world map and minimap |
| [Map Ruler](#map-ruler) | 1.3.0 | Measures distances on the world map |
| [Quest XP Percent](#quest-xp-percent) | 1.4.0 | Shows the % of a level each ready quest gives |
| [Which Addon?](#which-addon) | 1.1.0 | Hover any UI element to see which addon owns it |

## Installation

1. Download the zip of the addon you want from the [Releases](../../releases) page (or click **Code → Download ZIP** to get them all).
2. Extract it into your `World of Warcraft\_<version>_\Interface\AddOns\` folder. Each addon must be its own folder directly inside `AddOns` (e.g. `AddOns\MapRuler\MapRuler.toc`).
3. Restart the game or type `/reload`.

**Can't find your AddOns folder?** Run [`Outils/Open-WoW-AddOns-Folder.bat`](Outils/Open-WoW-AddOns-Folder.bat) (double-click). It finds every World of Warcraft install on your PC (Retail, Classic, PTR, Forever…) and opens its `Interface\AddOns` folder in File Explorer.

## Craft Bench

How much does a craft cost in materials, and what do you still have to buy? Search a recipe in English or French, set a quantity, and get the shopping list with your stock deducted.

- Requires **My Forever Recipe Book** (recipes of every profession). Prices come from **Auctionator** (auction and vendor prices); you can also type a price by hand.
- Intermediate reagents (bolts of cloth…) are bought or crafted, whichever is cheaper (crafting only for professions your characters have); you can force either. The shopping list shows their materials underneath, with what buying or crafting saves.
- Crafting tree, side-by-side comparison of several crafts (one quantity for all, or one per recipe), AH resale value and profit after the 5% cut, one-click Auctionator shopping list.
- Comparison cards: "+ Bench", "+ List" (bench and on-screen list) and a remove cross; "Remove all" empties the comparison.
- Tracks the bags of each character at login and the bank when you open it; marks recipes your characters know.
- Opens from its minimap button, a key binding, the tab on the profession window (adds the selected recipe), or `/craftbench`.
- Two looks: the classic game frame or a flat dark one with a side menu for the pages (button at the top right, or `/craftbench skin`).
- With OneForAll: a "Craft Bench" button on its skill-up assistant sends the planned recipes and their number of crafts to the bench (OneForAll itself is not modified).
- On-screen list: a small movable window that stays up while you play, with the recipes you pin ("+ List" on a bench card) (- / + / remove), the materials you own against what is needed, and its own search to add recipes on the fly (right-click the minimap button, or `/craftbench list`).
- With OneForAll: each bench card shows how many guild members know the recipe; hover it for who, green when online, grey when offline.
- Hover a recipe's name on the bench: where it is learned (trainer, vendor with zone and coordinates, drop, quest…) and, for a pattern, its AH price.
- The crafting list is shared by all professions or shown for the chosen profession only (button above the list); the shopping list and totals follow. Each craft you make counts the recipe down on the list, and it leaves the list once all are made.
- Enchants are listed under Enchanting (they make no item: no resale line).
- Each bench card shows at a glance whether this character can craft it: a coloured strip and status (green: craftable now with how many, yellow: known but materials missing, red: not learned or skill too low, with the alt who knows it). Its "Craft" button crafts as many as the list needs and your bags allow, while the profession window is open (the game requires it; otherwise the button reads "Open Tailoring"); an enchant is cast, then you click the item.
- On the profession window of any profession, "+ Bench" and "+ List" add the selected recipe to the bench (as many crafts as the window's quantity box) or to the bench and the on-screen list.
- Shift-click an item (its icon anywhere, or its name in the on-screen list) to link it in chat.
- Ctrl + Shift + click a recipe (bench card or on-screen list) with the chat box open: sends the recipe, its quantity and the materials it takes to that channel, one line per material, as links (chat box closed: a preview only you see).
- In the on-screen list, a play button on each recipe crafts it (green when you can: profession window open, recipe known, materials in your bags; hover it to see what is missing).

## GatherMate Forever

Records herb, ore, fishing pool and treasure locations as you gather them and shows them on the world map and minimap.

- Commands: `/gmf` or `/gatherforever` (opens the settings)
- Also available from the addon compartment (minimap addon menu) and its minimap button.

## Map Ruler

Measure distances on the world map, between two points or along a path of points, like Google Maps.

- Commands: `/ruler`, `/regle` or `/mesure`
- Key bindings (Options → Key Bindings → AddOns): toggle ruler, next point, finish, clear.

## Quest XP Percent

Shows how much of your level each ready-to-turn-in quest gives, and adds quick tracking buttons to the quest log. Works with Blizzard's quest tracker and log, or DaylightUI's.

## Which Addon?

Hover any part of the interface to see which addon it belongs to. Handy to find out what is drawing a frame or to track down a conflict.

- Commands: `/quel` or `/whichaddon`
- Key binding: toggle inspection mode.
- Also works on retail (interface 12.1).

## License

[MIT](LICENSE) – free to use, modify and share, keep the copyright notice.
