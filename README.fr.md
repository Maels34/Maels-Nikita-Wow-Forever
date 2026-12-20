# Maels Nikita – Addons WoW Forever

🇬🇧 [English version](README.md)

Une petite collection d'addons World of Warcraft conçus pour **WoW Forever** (moteur 12.1, interface `16001`).

| Addon | Version | Ce qu'il fait |
|---|---|---|
| [Établi de l'artisan (Craft Bench)](#établi-de-lartisan-craft-bench) | 1.13.1 | Planificateur d'artisanat : coût des matériaux, arbre de fabrication, acheter ou fabriquer, bénéfice HV, comparaison |
| [GatherMate Forever](#gathermate-forever) | 1.0.0 | Enregistre les points de récolte et les affiche sur la carte et la minicarte |
| [Règle de carte (Map Ruler)](#règle-de-carte-map-ruler) | 1.3.0 | Mesure les distances sur la carte du monde |
| [Quest XP Percent](#quest-xp-percent) | 1.4.0 | Affiche le % de niveau rapporté par chaque quête prête |
| [Quel addon ? (Which Addon?)](#quel-addon--which-addon) | 1.1.0 | Survolez un élément de l'interface pour savoir à quel addon il appartient |

## Installation

1. Téléchargez le zip de l'addon voulu sur la page [Releases](../../releases) (ou **Code → Download ZIP** pour tout récupérer).
2. Décompressez-le dans le dossier `World of Warcraft\_<version>_\Interface\AddOns\`. Chaque addon doit être un dossier placé directement dans `AddOns` (ex. `AddOns\MapRuler\MapRuler.toc`).
3. Relancez le jeu ou tapez `/reload`.

**Vous ne trouvez pas votre dossier AddOns ?** Lancez [`Outils/Open-WoW-AddOns-Folder.bat`](Outils/Open-WoW-AddOns-Folder.bat) (double-clic). Il trouve toutes les installations de World of Warcraft sur votre PC (Retail, Classic, PTR, Forever…) et ouvre leur dossier `Interface\AddOns` dans l'Explorateur.

## Établi de l'artisan (Craft Bench)

Combien coûte une fabrication en matériaux, et que reste-t-il à acheter ? Cherchez une recette en français ou en anglais, choisissez une quantité, et obtenez la liste de courses, stock déduit.

- Nécessite **My Forever Recipe Book** (recettes de tous les métiers). Les prix viennent d'**Auctionator** (prix de l'hôtel des ventes et des marchands) ; vous pouvez aussi saisir un prix à la main.
- Les composants intermédiaires (rouleaux d'étoffe…) sont achetés ou fabriqués selon le moins cher (fabrication seulement pour les métiers de vos personnages) ; vous pouvez forcer l'un ou l'autre. La liste de courses affiche leurs matériaux en dessous, avec ce que fait économiser l'achat ou la fabrication.
- Arbre de fabrication, comparaison de plusieurs fabrications côte à côte (une quantité pour toutes ou une par recette), revente HV et bénéfice après la taxe de 5 %, liste d'achat Auctionator en un clic.
- Cartes de comparaison : « + Établi », « + Liste » (établi et liste à l'écran) et une croix pour retirer ; « Tout retirer » vide la comparaison.
- Enregistre les sacs de chaque personnage à la connexion et la banque quand vous l'ouvrez ; signale les recettes que vos personnages connaissent.
- S'ouvre avec son bouton de minicarte, un raccourci clavier, l'onglet sur la fenêtre de métier (ajoute la recette sélectionnée) ou `/etabli`.
- Deux apparences : le cadre classique du jeu ou un thème sombre épuré avec un menu latéral pour les pages (bouton en haut à droite, ou `/etabli skin`).
- Avec OneForAll : un bouton « Établi de l'artisan » sur son assistant de progression envoie les recettes du plan et leur nombre de fabrications dans l'établi (OneForAll n'est pas modifié).
- Liste à l'écran : une petite fenêtre déplaçable qui reste affichée en jeu, avec les recettes épinglées (« + Liste » sur une carte de l'établi) (- / + / retirer), les matériaux possédés / requis et sa propre recherche pour ajouter des recettes à la volée (clic droit sur le bouton de minicarte, ou `/etabli suivi`).
- Avec OneForAll : chaque carte de l'établi indique combien de membres de la guilde connaissent la recette ; survole-la pour savoir qui, en vert en ligne, en gris hors ligne.
- Survole le nom d'une recette dans l'établi : où l'apprendre (maître, marchand avec zone et coordonnées, butin, quête…) et, pour un patron, son prix à l'HV.
- La liste de fabrication est commune à tous les métiers ou limitée au métier choisi (bouton au-dessus de la liste) ; la liste de courses et les totaux suivent. Chaque fabrication décompte la recette dans la liste, qui en sort une fois tout fabriqué.
- Les enchantements sont répertoriés dans Enchantement (ils ne créent pas d'objet : pas de ligne de revente).
- Chaque carte de l'établi montre d'un coup d'œil si ce personnage peut la fabriquer : bande de couleur et état (vert : fabricable maintenant et combien, jaune : connue mais matériaux manquants, rouge : non apprise ou niveau trop bas, avec le reroll qui la connaît). Son bouton « Fabriquer » lance autant de fabrications que la liste en demande et que tes sacs le permettent, fenêtre du métier ouverte (le jeu l'exige ; sinon le bouton indique « Ouvre Couture ») ; un enchantement se lance, puis tu cliques sur l'objet.
- Dans la fenêtre de n'importe quel métier, « + Établi » et « + Liste » ajoutent la recette sélectionnée à l'établi (autant de fabrications que la quantité de la fenêtre) ou à l'établi et à la liste à l'écran.
- Maj-clic sur un objet (son icône partout, ou son nom dans la liste à l'écran) pour le lier dans le chat.
- Ctrl + Maj + clic sur une recette (carte de l'établi ou liste à l'écran), boîte de chat ouverte : envoie sur ce canal la recette, sa quantité et les matériaux nécessaires, une ligne par matériau, en liens (boîte fermée : aperçu visible par toi seul).
- Dans la liste à l'écran, un bouton lecture sur chaque recette la fabrique (vert quand c'est possible : fenêtre du métier ouverte, recette connue, matériaux dans les sacs ; survole-le pour voir ce qui manque).

## GatherMate Forever

Enregistre les herbes, filons, bancs de poissons et trésors au fil de vos récoltes et les affiche sur la carte du monde et la minicarte.

- Commandes : `/gmf` ou `/gatherforever` (ouvre les réglages)
- Accessible aussi depuis le menu des addons de la minicarte et son bouton de minicarte.

## Règle de carte (Map Ruler)

Mesure les distances sur la carte du monde, entre deux points ou le long d'un tracé de points, comme sur Google Maps.

- Commandes : `/regle`, `/mesure` ou `/ruler`
- Raccourcis (Options → Raccourcis → AddOns) : activer la règle, point suivant, terminer, effacer.

## Quest XP Percent

Affiche le pourcentage de niveau que rapporte chaque quête prête à être rendue, et ajoute des boutons de suivi rapide au journal de quêtes. Fonctionne avec le suivi et le journal de Blizzard, ou ceux de DaylightUI.

## Quel addon ? (Which Addon?)

Survolez n'importe quelle partie de l'interface pour savoir à quel addon elle appartient. Pratique pour savoir qui affiche un cadre ou trouver un conflit.

- Commandes : `/quel` ou `/whichaddon`
- Raccourci : activer le mode inspection.
- Fonctionne aussi sur Retail (interface 12.1).

## Licence

[MIT](LICENSE) – libre d'utiliser, modifier et partager, en gardant la mention de copyright.
