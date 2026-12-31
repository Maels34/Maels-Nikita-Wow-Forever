# Maels Nikita – Addons WoW Forever

🇬🇧 [English version](README.md)

Une petite collection d'addons World of Warcraft conçus pour **WoW Forever** (moteur 12.1, interface `16001`).

| Addon | Version | Ce qu'il fait |
|---|---|---|
| [Établi de l'artisan (Craft Bench)](#établi-de-lartisan-craft-bench) | 1.24.0 | Planificateur d'artisanat : coût des matériaux, arbre de fabrication, acheter ou fabriquer, bénéfice HV, comparaison |
| [GatherMate Forever](#gathermate-forever) | 1.0.0 | Enregistre les points de récolte et les affiche sur la carte et la minicarte |
| [Règle de carte (Map Ruler)](#règle-de-carte-map-ruler) | 1.3.0 | Mesure les distances sur la carte du monde |
| [Quest XP Percent](#quest-xp-percent) | 1.7.0 | Affiche le % de niveau rapporté par chaque quête suivie |
| [Forever - Shopping List](#forever---shopping-list) | 1.3.0 | Des listes d'achat dans l'hôtel des ventes : achat depuis la liste, prix max, listes récurrentes |
| [Tout déséquiper (Strip Gear)](#tout-déséquiper-strip-gear) | 1.0.4 | Un bouton pour retirer tout son équipement et le remettre |
| [Quel addon ? (Which Addon?)](#quel-addon--which-addon) | 1.1.0 | Survolez un élément de l'interface pour savoir à quel addon il appartient |

## Installation

1. Téléchargez le zip de l'addon voulu sur la page [Releases](../../releases) (ou **Code → Download ZIP** pour tout récupérer).
2. Décompressez-le dans le dossier `World of Warcraft\_<version>_\Interface\AddOns\`. Chaque addon doit être un dossier placé directement dans `AddOns` (ex. `AddOns\MapRuler\MapRuler.toc`).
3. Relancez le jeu ou tapez `/reload`.

**Vous ne trouvez pas votre dossier AddOns ?** Lancez [`Outils/Open-WoW-AddOns-Folder.bat`](Outils/Open-WoW-AddOns-Folder.bat) (double-clic). Il trouve toutes les installations de World of Warcraft sur votre PC (Retail, Classic, PTR, Forever…) et ouvre leur dossier `Interface\AddOns` dans l'Explorateur.

## Établi de l'artisan (Craft Bench)

Planifie tes fabrications : ce qu'elles coûtent en matériaux, ce qu'il te reste à acheter une fois ton stock déduit, s'il vaut mieux acheter ou fabriquer les composants intermédiaires, et ce que rapporte la revente. Nécessite **My Forever Recipe Book** (les recettes de tous les métiers). Les prix viennent d'**Auctionator**, sinon de l'hôtel des ventes de **DaylightUI** (facultatifs ; tu peux aussi saisir un prix à la main).

**L'établi** (`/etabli`, bouton de la minicarte, raccourci clavier, ou l'onglet de la fenêtre de métier)
- Cherche n'importe quelle recette en français ou en anglais, choisis la quantité, ajoute-la à la liste de fabrication. Une liste commune à tous les métiers, ou seulement celle du métier choisi.
- Chaque carte : coût à l'unité, ce qu'il reste à acheter stock déduit, total sans stock, revente HV après la taxe de 5 % et bénéfice. Survole le nom pour savoir où apprendre la recette (maîtres de ta faction avec zone, coordonnées et prix, marchands, butins, quêtes…) et le prix d'un patron à l'HV.
- D'un coup d'œil, une bande de couleur et un état indiquent si ce personnage peut la fabriquer maintenant (vert, avec combien), la connaît mais manque de matériaux (jaune), ou ne la connaît pas (rouge, avec le reroll qui la connaît). « Fabriquer ×N » lance la fabrication, fenêtre du métier ouverte.
- Arbre de fabrication, et liste de courses en arbre : les composants fabriqués (rouleaux d'étoffe…) affichent leurs matériaux dessous, avec acheter ou fabriquer à l'unité et ce que l'option la moins chère fait économiser. La fabrication n'est proposée que pour les métiers de tes personnages, et tu peux forcer l'un ou l'autre. Liste d'achat Auctionator en un clic, « Vider la liste ».
- Chaque fabrication décompte la recette dans la liste, qui en sort une fois tout fabriqué.
- Stock réel : les sacs de tous tes personnages, et la banque à chaque ouverture.

**Comparer**
- Plusieurs fabrications côte à côte, avec une quantité pour toutes ou une par recette. Chaque composant avec besoin, stock, manque et coût, et sa part dans le coût ; la moins chère est signalée. « + Établi », « + Liste », retirer, « Tout retirer ».

**Recettes manquantes**
- Les recettes de ta liste de fabrication que ce personnage n'a pas apprises (composants à fabriquer compris), ou toutes celles du métier choisi d'un clic sur un bouton, par niveau croissant, avec le maître ou le marchand à voir et où, et le prix : maître, marchand et HV. En tête, le prochain palier de chaque métier (Expert, Artisan…) et qui le débloque. Filtre par métier, par nom, par source ou selon ton niveau ; mets-les sur la carte ou dans l'établi.

**Liste à l'écran** (clic droit sur le bouton de la minicarte, ou `/etabli liste`)
- Une petite fenêtre déplaçable qui reste affichée pendant que tu joues : les recettes que tu épingles (- / + / retirer, et un bouton lecture qui fabrique), les matériaux dans tes sacs (et entre parenthèses ceux en banque ou sur tes rerolls) face aux besoins, et sa propre recherche pour ajouter des recettes à la volée. Le bouton « - » la réduit à sa barre de titre, qui indique alors le nombre de recettes épinglées et combien sont fabricables maintenant.
- Un métier peut avoir sa propre fenêtre, avec ses recettes, ses matériaux et sa recherche : coche-le dans le menu du bouton aux deux carrés, dans la barre de titre. La croix de cette fenêtre le remet dans la liste principale.

**Partout ailleurs**
- Dans la fenêtre de n'importe quel métier (celle du jeu ou celle de Daylight UI), « + Établi » et « + Liste » ajoutent la recette sélectionnée (autant de fabrications que la quantité de la fenêtre).
- Maj + clic sur un objet pour le lier dans le chat (sur une recette, c'est le lien de la recette, comme [Couture : Sac vert en soie]). Ctrl + Maj + clic sur une recette pour l'envoyer avec sa quantité et ses matériaux sur le canal où ta boîte de chat est ouverte, une ligne par matériau (boîte fermée : aperçu visible par toi seul).
- Ctrl + clic sur une recette non apprise (carte, liste, comparaison ou résultat de recherche) pour mettre un point sur la carte là où l'obtenir : le maître le plus proche, sinon le marchand du patron, le donneur de quête ou la créature qui le laisse tomber.
- Les enchantements sont répertoriés dans Enchantement.
- Deux apparences : le cadre classique du jeu, ou un thème sombre épuré avec un menu latéral.
- Avec OneForAll (facultatif, non modifié) : un bouton sur son assistant de progression envoie le plan dans l'établi (remplacer ou ajouter), et chaque carte indique quels membres de la guilde connaissent la recette (vert en ligne, gris hors ligne).

Commandes : `/etabli` ou `/craftbench`, suivi de `liste` (liste à l'écran), `apparence` (classique / sombre) ou `bouton` (bouton de la minicarte).

## GatherMate Forever

Enregistre les herbes, filons, bancs de poissons et trésors au fil de vos récoltes et les affiche sur la carte du monde et la minicarte.

- Commandes : `/gmf` ou `/gatherforever` (ouvre les réglages)
- Accessible aussi depuis le menu des addons de la minicarte et son bouton de minicarte.

## Règle de carte (Map Ruler)

Mesure les distances sur la carte du monde, entre deux points ou le long d'un tracé de points, comme sur Google Maps.

- Commandes : `/regle`, `/mesure` ou `/ruler`
- Raccourcis (Options → Raccourcis → AddOns) : activer la règle, point suivant, terminer, effacer.

## Quest XP Percent

Affiche le pourcentage de niveau que rapporte chaque quête suivie, en cours ou prête à être rendue, et ajoute des boutons de suivi rapide au journal de quêtes. Fonctionne avec le suivi et le journal de Blizzard, ou ceux de DaylightUI. Dans la fenêtre des PNJ de DaylightUI, les quêtes proposées l'affichent aussi (Questie recommandé). Avec Questie, les quêtes dans les infobulles de ses icônes sur la carte aussi.

## Forever - Shopping List

Des listes d'achat dans un onglet de la fenêtre de l'hôtel des ventes. Fonctionne avec l'hôtel des ventes de Blizzard et celui de DaylightUI, où l'onglet se place à gauche d'« Acheter ».

- Plusieurs listes nommées, communes à tous vos personnages. Chaque objet affiche la quantité voulue, achetée et possédée, son prix, votre prix max et le total restant à payer.
- Ajoutez un objet en tapant `20 Etoffe de lin`, avec Maj + clic ou en le glissant depuis les sacs, depuis l'objet ouvert à l'hôtel des ventes, depuis un texte, ou depuis l'Établi de l'artisan (matériaux manquants).
- Achetez sans quitter la liste : « Acheter le suivant » cherche l'objet, affiche le total, et achète une fois que vous confirmez. Chaque achat demande vos deux clics, rien ne s'achète tout seul.
- Prix max par objet : les annonces plus chères ne sont jamais achetées depuis la liste.
- Les achats se décomptent tout seuls, quelle que soit la fenêtre d'hôtel des ventes utilisée.
- Listes récurrentes (consommables de raid…) : elles gardent leurs objets, se relancent en un clic, et comptent combien de fois elles ont été achetées en entier.
- Glissez un objet sur une autre liste pour le déplacer, avec Ctrl pour le copier. Export et import d'une liste en texte.
- Dossier : `ForeverShoppingList`. Depuis la 1.2 (dossier `ShoppingListAH`) : connectez-vous une fois avec les deux dossiers pour reprendre vos listes, puis supprimez l'ancien. Pas de commande : ouvrez l'hôtel des ventes. Auctionator est facultatif (prix).

## Tout déséquiper (Strip Gear)

Un bouton sur la fenêtre du personnage (celle de Daylight UI, à côté d'« Ensembles d'équipement », ou celle du jeu) range dans les sacs toutes les pièces portées ; un second clic remet exactement les mêmes pièces, chacune à sa place. Survolez-le pour voir les pièces à remettre.

- Commandes : `/strip` ou `/nu`
- Aussi dans le compartiment d'addons (menu des addons de la minicarte).
- Pas en combat. Si les sacs sont pleins, ce qui ne rentre pas reste équipé.

## Quel addon ? (Which Addon?)

Survolez n'importe quelle partie de l'interface pour savoir à quel addon elle appartient. Pratique pour savoir qui affiche un cadre ou trouver un conflit.

- Commandes : `/quel` ou `/whichaddon`
- Raccourci : activer le mode inspection.
- Fonctionne aussi sur Retail (interface 12.1).

## Licence

[MIT](LICENSE) – libre d'utiliser, modifier et partager, en gardant la mention de copyright.
