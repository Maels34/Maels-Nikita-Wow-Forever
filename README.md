# Maels Nikita – WoW Forever addons

🇫🇷 [Version française](README.fr.md)

A small collection of World of Warcraft addons made for **WoW Forever** (12.1 engine, interface `16001`).

| Addon | Version | What it does |
|---|---|---|
| [Craft Bench](#craft-bench) | 1.24.0 | Craft planner: material cost, crafting tree, buy vs craft, AH profit, compare recipes |
| [GatherMate Forever](#gathermate-forever) | 1.0.0 | Records gathering nodes and shows them on the world map and minimap |
| [Map Ruler](#map-ruler) | 1.3.0 | Measures distances on the world map |
| [Quest XP Percent](#quest-xp-percent) | 1.7.0 | Shows the % of a level each tracked quest gives |
| [Forever - Shopping List](#forever---shopping-list) | 1.3.0 | Shopping lists inside the Auction House: buy from the list, max price, recurring lists |
| [Strip Gear](#strip-gear) | 1.0.4 | One button to take off all your gear and put it back on |
| [Which Addon?](#which-addon) | 1.1.0 | Hover any UI element to see which addon owns it |

## Installation

1. Download the zip of the addon you want from the [Releases](../../releases) page (or click **Code → Download ZIP** to get them all).
2. Extract it into your `World of Warcraft\_<version>_\Interface\AddOns\` folder. Each addon must be its own folder directly inside `AddOns` (e.g. `AddOns\MapRuler\MapRuler.toc`).
3. Restart the game or type `/reload`.

**Can't find your AddOns folder?** Run [`Outils/Open-WoW-AddOns-Folder.bat`](Outils/Open-WoW-AddOns-Folder.bat) (double-click). It finds every World of Warcraft install on your PC (Retail, Classic, PTR, Forever…) and opens its `Interface\AddOns` folder in File Explorer.

## Craft Bench

Plan your crafts: what they cost in materials, what you still have to buy once your stock is deducted, whether to buy or craft the intermediate reagents, and what you earn selling the result. Requires **My Forever Recipe Book** (recipes of every profession). Prices come from **Auctionator**, else from **DaylightUI**'s Auction House (both optional; you can also type a price by hand).

**The bench** (`/craftbench`, minimap button, key binding, or the tab on the profession window)
- Search any recipe in English or French, set the quantity, add it to the crafting list. One list for all professions, or only the chosen one.
- Each card: cost per unit, what is left to buy with your stock deducted, total without stock, AH resale after the 5% cut and profit. Hover the name to see where the recipe is learned (trainers of your faction with zone, coordinates and fee, vendors, drops, quests…) and a pattern's AH price.
- At a glance, a coloured strip and a status tell whether this character can craft it now (green, with how many), knows it but lacks materials (yellow), or does not know it (red, with the alt who knows it). "Craft ×N" crafts while the profession window is open.
- Crafting tree, and a shopping list shown as a tree: crafted reagents (bolts of cloth…) show their materials underneath, with buy vs craft per unit and what the cheaper option saves. Crafting is only offered for professions your characters have, and you can force either. One-click Auctionator shopping list, "Clear the list".
- Each craft you make counts the recipe down; it leaves the list once all are made.
- Real stock: the bags of every character, and the bank whenever you open it.

**Compare**
- Several crafts side by side, with one quantity for all or one per recipe. Each reagent with need, stock, missing and cost, and its share of the cost; the cheapest is marked. "+ Bench", "+ List", remove, "Remove all".

**Missing recipes**
- The recipes of your crafting list this character has not learned (crafted reagents included), or every one of the chosen profession at the press of a button, by level, with the trainer or vendor to see and where, and the price: trainer, vendor and AH. On top, the next rank of each profession (Expert, Artisan…) and who opens it. Filter by profession, name, source or your skill; put it on the map or on the bench.

**On-screen list** (right-click the minimap button, or `/craftbench list`)
- A small movable window that stays up while you play: the recipes you pin (- / + / remove, and a play button that crafts), the materials in your bags (and in brackets those in your bank or on your alts) against what is needed, and its own search to add recipes on the fly. The "-" button folds it to its title bar, which then shows how many recipes are pinned and how many you can craft now.
- A profession can have a window of its own, with its recipes, materials and search: tick it in the menu of the two-squares button in the title bar. The cross of that window puts it back in the main list.

**Everywhere else**
- On the profession window of any profession (the game's or Daylight UI's), "+ Bench" and "+ List" add the selected recipe (as many crafts as the window's quantity box).
- Shift-click an item to link it in chat (a recipe gives the recipe's link, like [Tailoring: Green Silk Pack]). Ctrl + Shift + click a recipe to send it with its quantity and materials to the channel your chat box is open on, one line per material (chat box closed: a preview only you see).
- Ctrl-click a recipe you have not learned (card, list, comparison or search result) to put a pin on the map where to get it: nearest trainer, else vendor of the pattern, quest giver or creature that drops it.
- Enchants are listed under Enchanting.
- Two looks: the classic game frame, or a flat dark skin with a side menu.
- With OneForAll (optional, not modified): a button on its skill-up assistant sends the plan to the bench (replace or add), and each card shows which guild members know the recipe (green online, grey offline).

Commands: `/craftbench` or `/etabli`, followed by `list` (on-screen list), `skin` (classic / dark) or `button` (minimap button).

## GatherMate Forever

Records herb, ore, fishing pool and treasure locations as you gather them and shows them on the world map and minimap.

- Commands: `/gmf` or `/gatherforever` (opens the settings)
- Also available from the addon compartment (minimap addon menu) and its minimap button.

## Map Ruler

Measure distances on the world map, between two points or along a path of points, like Google Maps.

- Commands: `/ruler`, `/regle` or `/mesure`
- Key bindings (Options → Key Bindings → AddOns): toggle ruler, next point, finish, clear.

## Quest XP Percent

Shows how much of your level each tracked quest gives, in progress or ready to turn in, and adds quick tracking buttons to the quest log. Works with Blizzard's quest tracker and log, or DaylightUI's. In DaylightUI's NPC window, the quests an NPC offers show it too (Questie recommended). With Questie, so do the quests in its map icons' tooltips.

## Forever - Shopping List

Shopping lists in a tab of the Auction House window. Works with Blizzard's Auction House and with DaylightUI's, where the tab sits left of "Buy".

- Several named lists, shared by all your characters. Each item shows what you want, what you bought, what you own, its price, your max price and the total left to pay.
- Add an item by typing `20 Linen Cloth`, Shift-clicking or dragging it from your bags, from the item open in the Auction House, from a text, or from Craft Bench (missing materials).
- Buy without leaving the list: "Buy the next one" finds the item, shows the total, and buys once you confirm. Every purchase takes your own two clicks, nothing is ever bought by itself.
- Max price per item: dearer auctions are never bought from the list.
- Purchases count down by themselves, from any Auction House window.
- Recurring lists (raid supplies…): they keep their items, start again in one click, and count how many times they were bought in full.
- Drag an item onto another list to move it, with Ctrl to copy it. Export and import a list as text.
- Folder: `ForeverShoppingList`. Coming from 1.2 (folder `ShoppingListAH`): log in once with both folders to bring your lists over, then delete the old one. No command: open the Auction House. Auctionator is optional (prices).

## Strip Gear

A button on the character window (Daylight UI's, beside "Equipment sets", or the game's) takes off every equipped piece into your bags; click it again to put the very same pieces back on, each in its own slot. Hover it to see the pieces waiting to go back on.

- Commands: `/strip` or `/nu`
- Also in the addon compartment (minimap addon menu).
- Not in combat. If your bags are full, what does not fit stays equipped.

## Which Addon?

Hover any part of the interface to see which addon it belongs to. Handy to find out what is drawing a frame or to track down a conflict.

- Commands: `/quel` or `/whichaddon`
- Key binding: toggle inspection mode.
- Also works on retail (interface 12.1).

## License

[MIT](LICENSE) – free to use, modify and share, keep the copyright notice.
