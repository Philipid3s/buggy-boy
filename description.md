# Projet : jeu de course tout-terrain arcade (inspiré de Buggy Boy)

## 1. Le jeu de référence

**Buggy Boy** (*Speed Buggy* en Amérique du Nord) est un jeu de course tout-terrain développé par **Tatsumi**, sorti en arcade en 1985.
La version cockpit utilise un affichage panoramique à trois écrans (déjà vu sur *TX-1*) ; une version verticale à un seul écran, *Buggy Boy Junior*, sort en 1986.
Le portage **Atari ST** (Elite Systems, 1988) est programmé par Martin W. Ward, avec une partie son de Jas. C. Brooke. C'est cette version qui sert de référence ici.

### Ce qui fait l'énergie du jeu

- Course **contre la montre** découpée en *legs* (étapes) avec checkpoints qui rallongent le temps.
- Route en pseudo-3D rapide, avec des obstacles à éviter (rochers, arbres, murets, bouées…).
- **Ramasser plutôt que dépasser** : drapeaux à collecter, portes bonus à traverser.
- **Rampes / troncs** qui font sauter le buggy, et conduite **sur deux roues** quand une roue touche un obstacle.
- Choix du circuit au départ, avec un tracé et un décor propres à chacun.
- Score très présent : bonus de leg, bonus de portes, bonus de temps restant.

## 2. Vision du projet

Créer un **jeu original et modernisé** qui garde l'énergie et les mécaniques de Buggy Boy :

- **Nom, personnages, graphismes, circuits et musique originaux.** On ne reprend aucun asset du jeu d'origine (sprites, décors, tracés, sons), qui restent la propriété de leurs ayants droit. On reprend seulement le **genre** et les **mécaniques de gameplay**.
- Sensations arcade : prise en main immédiate, parties courtes, envie de rejouer pour le score.
- Plateforme : **pas encore choisie** (pistes à étudier : navigateur web, PC avec Godot/Unity, consoles).

## 3. Contenu du dossier

```
description.md                 ce document
docs/game-design.md            game design du jeu original (DUSTKICK)
game/                          projet Godot 4.8 (plugin MCP godot-ai 4.6.2 activé)
.mcp.json                      configuration du MCP godot-ai pour Claude Code (télémétrie coupée)
tools/decode_courses.py        statistiques des circuits de COURSES.DAT
rom-atari-st/
  Buggy Boy (1988)(Elite)[cr Axel Follet][no title screen].zip
```

Le zip contient une image disque Atari ST `.st` (419 840 octets).

## 4. Analyse de la ROM Atari ST

### 4.1 Format du disque

| Élément | Valeur |
|---|---|
| Système de fichiers | FAT12 (format TOS standard) |
| Géométrie | 1 face, 82 pistes, 10 secteurs/piste, 512 octets/secteur |
| Clusters | 2 secteurs (1 Ko) ; 343 utilisés sur 401 |

### 4.2 Fichiers

| Fichier | Taille | Rôle |
|---|---:|---|
| `AUTO/STARTGEM.PRG` | 1 280 | Utilitaire de démarrage (lance un programme depuis le dossier AUTO) |
| `AUTO/AXEL.PRG` | 180 | Petit loader ajouté par le cracker |
| `AUTO/BUGGYBOY.PRG` | 49 372 | Exécutable du jeu (copie du `.TOS`) |
| `BUGGYBOY.TOS` | 49 372 | Exécutable 68000 (code : 48 376 octets) |
| `BUGGYBOY.NEO` | 0 | Écran titre NEOchrome, vidé par le crack (« no title screen ») |
| `COURSES.DAT` | 63 072 | Écran de sélection + données des circuits |
| `GRAPHICS.GRA` | 182 428 | Sprites et décors, en bitplanes ST avec masques |

### 4.3 Structure de `COURSES.DAT` (décodée dans le code 68000)

Le fichier est chargé en mémoire à une adresse de base ; le code le lit ensuite par blocs :

| Offset fichier | Contenu |
|---|---|
| `0x0000` à `0x1900` | Graphismes de l'écran de sélection, 0x500 octets par circuit |
| `0x1950` | Paramètres par circuit (32 octets), qui renvoient vers une table de 16 octets en `0x19F2` (vitesse et temps, à confirmer) |
| `0x20F8` | 4 octets par circuit (palette ou ambiance, à confirmer) |
| `0x210C` à `0x2250` | Noms des circuits : **OFFROAD, NORTH, EAST, WEST, SOUTH** |
| `0x225C` à `0x5300` | Tables de mise à l'échelle des sprites (perspective) |
| `0x55E0` à `0xF5E0` | **5 circuits × 8 Ko = 1 024 rangées de 8 octets chacun** |

**Format d'une rangée de route (8 octets)**, vérifié dans les routines `$0580` et `$1706` :

| Octets | Rôle |
|---|---|
| `+0` (word) | Masque de **15 colonnes** en travers de la route : un bit par colonne occupée |
| `+2` bits 0-2 | **Courbure** de la route (valeur − 3, soit de −3 à +4) |
| `+2` bits 3-7 | Pas ou longueur de la rangée (souvent 0 ou 8) |
| `+3…` | Un identifiant d'objet par colonne occupée, de la colonne 14 vers la 0 (jusqu'à 4 objets) |
| `+6` (word) | Si le bit 15 est à 1 : code d'événement (`$F0xx`, `$F012`…) |

Le jeu lit cette liste **à rebours, une rangée à la fois**, avec un masque `$1FF8`. Un circuit est donc une simple file d'objets sur une grille de 15 colonnes, et la courbure est stockée rangée par rangée. Les identifiants `$0D`, `$10`, `$13` et `$16` désignent des objets **larges de 3 colonnes** : le code y ajoute lui-même id+1 et id+2.

Le disque mentionne aussi un **« TRAK-PAK »** : un disque de circuits supplémentaires qui se chargeait à la place de `COURSES.DAT`. Le format des circuits était donc pensé comme modulaire.

L'outil [tools/decode_courses.py](tools/decode_courses.py) recalcule les statistiques ci-dessous. Il ne sort que des chiffres agrégés, jamais les tracés eux-mêmes.

### 4.4 Règles de score (lues dans les chaînes de l'exécutable)

| Événement | Points |
|---|---|
| Fin de leg 1 / 2 / 3 / 4 | 2 000 / 3 000 / 5 000 / 7 000 |
| Arrivée (*goal*) | 9 500 |
| Porte bonus | 500 par porte |
| Temps restant à l'arrivée | 250 par unité de temps |
| Checkpoint | `EXTEND` + temps ajouté |

- Une table `2000 2000 2000 2000 5000 2000 3000 5000 7000 9500` laisse penser que les bonus varient selon le circuit ou la difficulté.
- La séquence `40 39 38 35 30 25 20 15 10` est peut-être une table de temps ou de rangs (à vérifier).
- Le HUD affiche : `LEG`, `SCORE`, `SPEED`, `TIME`, et une table des meilleurs scores avec saisie du nom.
- Le moteur sonore expose les routines `INITFX`, `INITTUNE`, `VOLUME`, `EGFREQ` et `EGVOL` (enveloppes du YM2149).

### 4.5 Statistiques de level design (les 5 circuits)

Les catégories d'objets sont **déduites** des colonnes où chaque objet apparaît et de sa fréquence. Il faudra les confirmer visuellement dans un émulateur.

| Mesure | OFFROAD | NORTH | EAST | WEST | SOUTH |
|---|---:|---:|---:|---:|---:|
| Rangées utilisées | 885 | 975 | 1 024 | 1 008 | 1 024 |
| Objets par rangée (moyenne) | 1,70 | 1,78 | 1,77 | 1,85 | 1,79 |
| Rangées avec drapeau | 280 | 280 | 273 | 276 | 255 |
| Rangées avec obstacle large (3 colonnes) | 95 | 114 | 113 | 115 | 117 |
| Banderoles (départ, checkpoints, arrivée) | 5 | 6 | 6 | 6 | 6 |
| Lignes droites | 14 % | 20 % | 16 % | 19 % | 21 % |

**Ce qu'on en retient pour notre propre level design :**

- **Une course, c'est environ 1 000 rangées découpées en 5 legs d'environ 180 à 210 rangées**, avec une banderole à chaque checkpoint. Le découpage est très régulier.
- **Densité élevée et constante** : environ 1,8 objet par rangée, et moins de 7 % de rangées vides. Il se passe toujours quelque chose.
- **Les drapeaux sont partout** : environ 30 % des rangées en contiennent un, avec un écart médian de 2 à 3 rangées. Il y a 5 types répartis à parts égales (environ 60 de chaque par circuit), ce qui pousse à viser des séries.
- **Un obstacle large toutes les 6 à 9 rangées environ** : c'est la vraie contrainte de pilotage, qui oblige à choisir une ligne.
- **Grille de 15 colonnes** : bornes de bord de route aux colonnes 1 et 13, obstacles et bonus entre 2 et 12, décor thématique aux colonnes 0-1 et 13-14.
- **Route presque toujours en courbe** : seulement 14 à 21 % de lignes droites, avec des segments courts (6 à 7 rangées en médiane) et une courbure modérée (environ 1,2 sur une échelle de 4).
- **Même ossature pour tous les circuits** : chacun ne se distingue que par son décor de bord (des identifiants propres à NORTH, EAST/WEST, SOUTH…) et des variations de densité.

### 4.6 Ce qu'on peut exploiter (et ce qu'on ne doit pas reprendre)

**À exploiter comme référence de design :**
- les règles de score et l'équilibrage (ordres de grandeur ci-dessus) ;
- la structure d'une course : 4 legs + arrivée, checkpoints, temps limite ;
- la densité et le rythme des obstacles et des bonus, une fois le format à 8 octets décodé ;
- la sensation de vitesse et la physique du saut et des deux roues, à mesurer dans un émulateur (Hatari).

**À ne pas reprendre :**
- les sprites, décors, musiques, bruitages et tracés exacts des circuits. Le nouveau jeu crée les siens.

## 5. Choix de la plateforme : Godot 4

| Critère | Godot 4 | Unity | Unreal 5 |
|---|---|---|---|
| Adéquation à un jeu de course arcade stylisé | Très bonne | Très bonne | Surdimensionné (pensé pour le photoréalisme) |
| Coût et licence | Gratuit, open source (MIT), sans redevance | Gratuit jusqu'à un certain chiffre d'affaires, conditions qui ont déjà changé | 5 % de redevance au-delà d'un certain chiffre d'affaires |
| Poids et itération | Éditeur léger, lancement instantané | Moyen | Lourd (compilation des shaders, gros projets) |
| Exports | PC, Mac, Linux, Web, mobile ; consoles via des partenaires | Le plus large, consoles comprises | PC et consoles ; web non |
| Travail avec Claude | Scripts et scènes en texte (GDScript, `.tscn`), faciles à générer et à relire | C#, mais scènes et prefabs plus opaques | C++ et Blueprints visuels, peu adaptés |

**Décision : Godot 4.** Il couvre exactement le besoin : de la 3D stylisée ou de la pseudo-3D rapide, des parties courtes, un export web pour faire tester facilement, et un projet entièrement en texte, donc versionnable et pilotable par l'IA.
La limite à garder en tête : le portage console passe par des prestataires tiers. On ne la règle que si le projet va jusque-là.

**Rendu recommandé : 3D stylisée avec une caméra basse**, qui garde la lisibilité et le rythme du sprite scaling d'origine. On peut reprendre directement la grille de 15 colonnes et la courbure rangée par rangée comme format de nos propres circuits : un circuit devient un fichier de données simple, éditable, et le principe du « Trak-Pak » permet de prévoir des packs de circuits.

## 6. Prototype jouable (game/)

Ouvrir `game/` dans Godot 4.8, puis F5. Tout est construit par le code (aucun asset externe) :
la Baie des Galets est générée par `scripts/track_generator.gd` à partir des cibles de rythme du game design.

| Commande | Clavier | Manette |
|---|---|---|
| Accélérer / freiner | ↑ / ↓ (ou W / S) | Gâchette droite / gauche |
| Diriger | ← → (ou A D) | Stick gauche, croix |
| Rapport court ↔ long | Espace | A |
| Recommencer tout de suite | R | Back |
| Pause | Échap | Start |
| Mesures (img/s, tranches/s, objets/s) | F3 | — |
| Pilote automatique de test | F4 | — |

Mesures du pilote automatique (19/12/2026) : 190 km/h atteints en 7 s, **6,0 tranches/s** à pleine vitesse
(cible tenue), 10 à 20 objets/s qui défilent, 200 images/s affichées, un choc coûte environ 1 s puis on repart.

## 7. Pistes pour la suite

1. Lancer l'image dans **Hatari** pour chronométrer les legs, mesurer la vitesse max et confirmer la nature des objets (drapeaux, portes, rampes).
2. ~~Écrire le game design du jeu original~~ : fait, voir [docs/game-design.md](docs/game-design.md) (nom de travail **DUSTKICK**).
3. ~~Initialiser le projet Godot 4~~ : prototype jouable en place (§ 6).
4. Faire jouer des testeurs et régler le ressenti : rapport court/long, force des virages, punition des chocs.
5. Ajouter la musique, les autres îles et un écran titre.
