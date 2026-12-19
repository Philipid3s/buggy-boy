# DUSTKICK : game design (v0.1)

> Jeu de course tout-terrain arcade, **original**, qui reprend l'énergie et les mécaniques de genre de *Buggy Boy* (course contre la montre, objets à ramasser, sauts, conduite sur deux roues), avec son propre nom, son univers, ses circuits, ses graphismes et sa musique. Aucun asset du jeu d'origine n'est réutilisé. Les chiffres de rythme viennent de l'analyse statistique de la ROM (voir [description.md](../description.md), § 4.5).

*Nom validé le 19/12/2026. Reste à vérifier qu'il est libre (marques déposées, autres jeux, nom de domaine, Steam) avant toute publication.*

---

## 1. Pitch

**L'Archipel de Rocaille accueille chaque été la Dustkick Cup** : une course de buggys en solo contre la montre, à travers cinq îles. On ne double personne : on fonce, on saute, on ramasse des **fanions** et on passe sous les **arches** pour faire exploser le score avant la fin du chrono.

- **Genre** : course arcade tout-terrain, contre la montre, en solo et orientée score.
- **Plateforme** : Godot 4, pour PC (Windows, Mac, Linux) et le web. Steam Deck en cible secondaire.
- **Session type** : une course de 3 à 4 minutes. On doit pouvoir dire « encore une ».
- **Public** : joueurs arcade et rétro, et joueurs occasionnels (prise en main en 10 secondes).

## 2. Piliers

1. **Toujours quelque chose à faire.** Un objet ou un danger arrive à chaque instant (environ 1,8 objet par tranche de route, moins de 7 % de tranches vides).
2. **Risque contre récompense à chaque seconde.** Les fanions et les arches sont placés près des dangers ; la ligne la plus sûre rapporte moins.
3. **Le chrono comme moteur.** Chaque checkpoint redonne du temps. Arriver avec du temps en réserve rapporte gros.
4. **Physique généreuse et spectaculaire.** Sauts, conduite sur deux roues, rebonds : jamais punitif, toujours lisible.
5. **Lisibilité arcade.** On lit en un coup d'œil ce qui se ramasse et ce qui fait mal. La couleur et la forme passent avant le détail.

## 2 bis. L'énergie à retrouver (priorité n° 1)

Ce qui donnait son énergie au jeu d'époque, ce n'était pas la quantité de fonctionnalités. C'était un **flux continu de décisions à grande vitesse**, sans temps mort. Toute fonctionnalité qui ralentit ce flux passe après. Ces cibles se mesurent et servent de **critères d'acceptation** :

| Ingrédient | Cible mesurable |
|---|---|
| **Défilement** | À vitesse max, **environ 6 tranches par seconde**, soit **environ 10 objets par seconde** qui défilent. À confirmer en chronométrant les étapes dans l'émulateur Hatari. La longueur d'une tranche en mètres se déduit de cette mesure, pas l'inverse. |
| **Aucun temps mort** | Moins de 7 % de tranches vides, jamais deux tranches vides d'affilée en étapes 2 à 5 |
| **Démarrage immédiat** | Du lancement du jeu au premier coup d'accélérateur : moins de 5 s. Entre deux courses : **une seule touche, moins de 1 s**, sans écran de chargement. |
| **Réactivité** | 60 images par seconde verrouillées, moins de 50 ms entre la commande et l'image, direction sans inertie molle |
| **Pression du chrono** | Chrono énorme et toujours visible ; **bip à chaque seconde sous 10 s** et musique qui accélère ; « EXTEND ! » annoncé en grand à chaque checkpoint |
| **Récompense instantanée** | Chaque ramassage déclenche en même temps un son, des points qui jaillissent à l'écran et un petit flash, en moins de 1 image |
| **Chocs qui ne cassent pas le rythme** | Un choc fait perdre du temps (1,5 s au maximum), jamais le contrôle de la partie : pas d'écran d'accident, pas de réapparition |
| **Sensation de vitesse** | Caméra basse, décor de bord dense qui défile (les couloirs 0-1 et 13-14 sont occupés sur plus de 40 % des tranches), champ de vision qui s'élargit avec la vitesse, légère vibration de la route |

**Règle de design** : en cas de doute entre « plus de contenu » et « plus de rythme », on choisit le rythme.

## 3. Boucle de jeu

```
Choix de l'île → Départ → [ Étape : conduire, ramasser, éviter, sauter ] × 5 → Arrivée → Score et classement → Rejouer
                              ↑ checkpoint : + temps, bonus d'étape ↓
```

- **Boucle de 30 secondes** : enchaîner une série de fanions, passer une arche, éviter un obstacle large.
- **Boucle de course (3 à 4 min)** : atteindre chaque checkpoint avant la fin du chrono.
- **Boucle longue** : battre son score, débloquer les îles, les variantes et les packs de circuits, grimper au classement.

## 4. Contrôles

| Action | Manette | Clavier |
|---|---|---|
| Accélérer | Gâchette droite | ↑ ou W |
| Freiner / reculer | Gâchette gauche | ↓ ou S |
| Diriger | Stick gauche | ← → ou A D |
| Boîte : rapport court / long | A (bascule) | Espace |
| Pause | Start | Échap |

**Deux rapports** (court et long), comme dans les bornes arcade : le court pour relancer après un choc ou une montée, le long pour la vitesse de pointe. En mode **Facile**, la boîte passe toute seule.

## 5. Le véhicule : « Pebble »

Un petit buggy surélevé, électrique-rétro, avec un gros arceau et des pneus ballon. Il est personnalisable en couleurs et en autocollants (cosmétique uniquement).

| Paramètre | Valeur de départ (à régler en test) |
|---|---|
| Vitesse max en rapport long | 190 km/h |
| Vitesse max en rapport court | 110 km/h |
| 0 à 100 km/h | 2,5 s en rapport court, 5 s en rapport long |
| Perte de vitesse dans l'herbe ou le sable hors piste | −40 % en 1 s |
| Choc frontal contre un obstacle | Arrêt, petite cabriole et 1,5 s de perte (pas de mort) |

**Mécaniques physiques clés :**

- **Saut** : un tremplin ou un tronc envoie le buggy en l'air. En l'air, la direction reste légèrement active, ce qui permet de viser un fanion. Plus on va vite, plus le saut est long.
- **Deux roues** : toucher une petite bosse ou une pierre plate d'un seul côté fait passer le buggy sur deux roues pendant 1 à 2 s. Il devient alors **plus étroit** et peut se faufiler entre deux obstacles. Ce n'est jamais un échec, c'est un état de jeu à exploiter.
- **Rebond latéral** : frôler un obstacle de bord fait rebondir sans arrêter le buggy, mais lui fait perdre 15 % de vitesse.
- **Eau, boue, neige** : chaque surface modifie l'adhérence et la vitesse. L'eau fait des gerbes qui gênent la vue un court instant.

## 6. Objets sur la piste

La piste est une **grille de 15 couloirs** en travers. Ce format est repris de l'analyse et donne un placement lisible et facile à éditer. Les couloirs 0-1 et 13-14 sont le bord, les couloirs 2 à 12 la zone de jeu.

### 6.1 À ramasser

| Objet | Description | Effet |
|---|---|---|
| **Fanions** (5 couleurs) | Petits fanions sur une tige, couleurs : rouge, jaune, vert, bleu, violet | +100 points chacun |
| **Arche** | Grande arche gonflable entre deux poteaux, couloirs espacés de 4 | +500 points multipliés par le **niveau de série** |
| **Sablier** | Rare, placé sur des lignes risquées | +3 s au chrono |
| **Pièce d'or** (bonus secret) | 1 par étape, souvent en l'air | Compte pour débloquer les cosmétiques |

**Système de série « Arc-en-ciel » :** ramasser les 5 couleurs **dans n'importe quel ordre** sans toucher d'obstacle complète une série. Ça rapporte +1 000 points et augmente le multiplicateur des arches (×1, ×2, ×3, maximum ×5). Un choc remet la série en cours à zéro, mais pas le multiplicateur. La série reste lisible d'un coup d'œil (5 pastilles dans le HUD) : elle donne une raison de viser, pas un système à étudier.

**Pas de turbo dans le jeu de base.** La vitesse se gagne en pilotant proprement (bon rapport, aucun choc, sans sortir de la piste), comme à l'époque. Un turbo pourra exister dans une variante du Défi du jour.

### 6.2 Dangers

| Type | Largeur | Exemples (selon l'île) |
|---|---|---|
| Petits obstacles | 1 couloir | Rocher, souche, cactus, borne de glace, caisse |
| **Obstacles larges** | 3 couloirs | Muret, épave, tas de rondins, congère |
| Zones | 2 à 6 couloirs | Flaque, boue, sable mou, plaque de glace |
| Mobiles (nouveauté) | 1 à 2 couloirs | Chèvre qui traverse, rocher qui roule, ballot emporté par le vent |

### 6.3 Éléments de terrain

- **Tremplin** (3 couloirs) : grand saut.
- **Tronc couché** (toute la largeur) : petit saut obligatoire.
- **Bosse latérale** (1 couloir) : déclenche la conduite sur deux roues.
- **Pont étroit** (5 couloirs) : le bord est mortel en vitesse. C'est un moment de tension.
- **Raccourci** (nouveauté) : une bifurcation rare, plus courte mais plus dense en dangers.

## 7. Structure d'une course

| Élément | Valeur |
|---|---|
| Longueur d'une course | Environ 1 000 tranches, soit environ **6 km** (1 tranche = 6 m) |
| Étapes | **5**, d'environ 200 tranches (environ 1,2 km, 30 à 40 s chacune) |
| Chrono de départ | 60 s |
| Temps ajouté à chaque checkpoint | Entre 25 et 35 s selon l'île et l'étape (à régler) |
| Densité d'objets | Environ 1,8 objet par tranche (fanions, dangers et décor de jeu) |
| Fanions | Présents sur environ 30 % des tranches, écart de 2 à 3 tranches |
| Obstacle large | Environ toutes les 7 tranches (environ 40 m) |
| Arches | 2 à 4 par étape |
| Virages | Environ 80 % de la piste en courbe, segments courts ; courbure de −3 à +4 |

Une courbe de difficulté s'applique **à l'intérieur de chaque course** : l'étape 1 est aérée, l'étape 4 est la plus dense et l'étape 5 se termine sur une ligne droite d'arrivée pour finir en beauté.

## 8. Score

| Source | Points |
|---|---|
| Fanion | 100 |
| Série Arc-en-ciel (5 couleurs) | 1 000 |
| Arche | 500 × multiplicateur (×1 à ×5) |
| Fin d'étape 1 / 2 / 3 / 4 | 1 500 / 2 500 / 4 000 / 6 000 |
| Arrivée | 10 000 |
| Temps restant à l'arrivée | 300 par seconde |
| Saut « propre » (réception droite) | 50 × durée en l'air (en dixièmes de seconde) |
| Passage sur deux roues entre deux obstacles | 250 (« Faufilage ») |

Les **médailles** se gagnent par île, avec des seuils de bronze, argent, or et « Rocaille », et un classement en ligne par île et par semaine.

## 9. Les îles (5 circuits)

| # | Île | Ambiance | Surface et dangers spécifiques | Difficulté |
|---|---|---|---|---|
| 1 | **Baie des Galets** | Plage, cabanes, phares, mi-journée | Sable mou, flaques de marée, caisses | ★ (tutoriel intégré) |
| 2 | **Canyon Ocre** | Roches rouges, pueblos, coucher de soleil | Rochers qui roulent, ponts de corde, cactus | ★★ |
| 3 | **Forêt des Grands Pins** | Sous-bois, scierie, brume | Rondins, boue, chèvres, raccourci forestier | ★★ |
| 4 | **Col Givré** | Montagne enneigée, chalets, aurore | Plaques de glace (adhérence −60 %), congères | ★★★ |
| 5 | **Volcan Basalte** | Lave refroidie, nuit, lueurs orange | Gerbes de cendre (visibilité), coulées à sauter, ponts étroits | ★★★★ |

On débloque les îles en remportant au moins le bronze sur l'île précédente. La Baie des Galets est disponible dès le départ.

## 10. Modes de jeu

- **Coupe Dustkick** : les 5 îles à la suite, avec score cumulé. C'est le mode arcade principal, **accessible en une touche depuis l'écran titre**.
- **Île libre** : une île au choix, pour s'entraîner et viser les médailles.
- **Défi du jour** : une île avec une variante (miroir, nuit, double fanion…) et un classement de 24 h.
- **Fantôme** : course contre son meilleur passage ou celui d'un autre joueur.
- **Packs de circuits** : des circuits supplémentaires chargés depuis des fichiers de données (format au § 12), produits par l'équipe ou par la communauté avec l'éditeur intégré (plus tard).

## 11. Direction artistique et son

- **Style** : 3D *low-poly* colorée, contours légers, ciel très saturé et lumière chaude. On vise l'esprit d'une borne d'arcade de 1985 réimaginée avec des moyens modernes, sans pixel art imité.
- **Caméra** : basse et derrière le buggy, avec un champ de vision large (80 à 90°) qui s'élargit avec la vitesse. Secousses courtes aux chocs et aux réceptions.
- **Lisibilité** : les objets à ramasser sont lumineux et animés (rotation, rebond). Les dangers sont mats, sombres et contourés de rouge à courte distance.
- **HUD** : en haut, chrono (énorme), étape et score ; en bas, compteur de vitesse, rapport, série Arc-en-ciel (5 pastilles) et multiplicateur. Rien d'autre.
- **Musique** : compositions originales, chiptune et synthwave « funk rallye ». Un thème par île, avec un tempo qui monte quand le chrono passe sous 10 s.
- **Sons** : moteur qui change avec le rapport, *jingles* courts au ramassage (la hauteur monte avec la série), voix d'annonceur pour les checkpoints et les records.

## 12. Données de circuit (format DUSTKICK)

On reprend le **principe** observé dans l'analyse (une file de tranches sur une grille de 15 couloirs, avec une courbure par tranche) dans un format texte moderne, éditable à la main ou par un éditeur :

```json
{
  "id": "galets",
  "name": "Baie des Galets",
  "slice_length_m": 6,
  "start_time_s": 60,
  "legs": [{ "length": 200, "time_bonus_s": 30 }],
  "slices": [
    { "curve": -1, "hill": 0, "surface": "sand",
      "objects": [{ "lane": 4, "type": "pennant", "color": "red" },
                  { "lane": 9, "type": "wall_wide" }] }
  ]
}
```

- `curve` va de −3 à +4 comme dans le modèle analysé ; on ajoute `hill` (relief) et `surface`, que le jeu d'origine gérait autrement.
- Un **générateur assisté** peut proposer une première passe d'objets en respectant les cibles de densité du § 7, que le level designer retouche ensuite.

## 13. Accessibilité et options

- Niveaux de difficulté : **Facile** (boîte automatique, chrono +20 %, choc moins pénalisant), **Normal** et **Arcade** (réglages d'origine).
- Palette adaptée aux daltoniens pour les fanions : en plus de la couleur, chaque fanion porte un **motif** (rond, carré, triangle, étoile, losange).
- Commandes réassignables, réduction des secousses de caméra et des flashs.

## 14. Périmètre de la première version jouable (*vertical slice*)

1. Un buggy et sa physique de base : accélération, boîte à 2 rapports, sortie de piste, choc.
2. Une île : la Baie des Galets, avec 5 étapes générées à partir du format JSON.
3. Fanions, série Arc-en-ciel, arches et obstacles simples et larges.
4. Tremplin et saut, conduite sur deux roues.
5. Chrono, checkpoints, score, écran de fin et meilleur score local.
6. Export web pour les tests.

**Critères de réussite :**
- toutes les cibles « énergie » du § 2 bis sont tenues (défilement, temps morts, relance en moins de 1 s, 60 images par seconde) ;
- un testeur qui découvre le jeu relance une partie sans qu'on le lui demande ;
- en comparant une étape de DUSTKICK et une étape du jeu d'époque dans l'émulateur, les testeurs jugent DUSTKICK **au moins aussi nerveux**.

## 15. Questions ouvertes

- Nom **DUSTKICK** validé : vérifier qu'il est libre avant publication. Identité visuelle (logo, typographie) à définir.
- Valeurs fines du chrono et de la vitesse : à caler après avoir mesuré le rythme dans l'émulateur Hatari et après des tests.
- Mode deux joueurs en écran partagé ou course de fantômes en ligne : on garde l'un, l'autre, ou les deux ?
- Modèle économique : jeu premium à petit prix, ou gratuit sur le web avec une version Steam complète ?
