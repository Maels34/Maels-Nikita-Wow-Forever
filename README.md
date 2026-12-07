# Maels Nikita – WoW Forever addons

🇫🇷 [Version française](README.fr.md)

A small collection of World of Warcraft addons made for **WoW Forever** (12.1 engine, interface `16001`).

| Addon | Version | What it does |
|---|---|---|
| [GatherMate Forever](#gathermate-forever) | 1.0.0 | Records gathering nodes and shows them on the world map and minimap |
| [Map Ruler](#map-ruler) | 1.3.0 | Measures distances on the world map |
| [Quest XP Percent](#quest-xp-percent) | 1.4.0 | Shows the % of a level each ready quest gives |
| [Which Addon?](#which-addon) | 1.1.0 | Hover any UI element to see which addon owns it |

## Installation

1. Download the zip of the addon you want from the [Releases](../../releases) page (or click **Code → Download ZIP** to get them all).
2. Extract it into your `World of Warcraft\_<version>_\Interface\AddOns\` folder. Each addon must be its own folder directly inside `AddOns` (e.g. `AddOns\MapRuler\MapRuler.toc`).
3. Restart the game or type `/reload`.

**Can't find your AddOns folder?** Run [`Outils/Open-WoW-AddOns-Folder.bat`](Outils/Open-WoW-AddOns-Folder.bat) (double-click). It finds every World of Warcraft install on your PC (Retail, Classic, PTR, Forever…) and opens its `Interface\AddOns` folder in File Explorer.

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
