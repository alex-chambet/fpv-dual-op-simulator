# FPV DUALOP

**Un simulateur pour s'entraîner à cadrer avec une gimbal, accrochée à un drone FPV.**

Sur un tournage en drone, deux personnes travaillent ensemble : le **pilote** vole, le **cadreur** tient la gimbal et garde le sujet dans l'image. FPV DUALOP permet de s'entraîner à ce second rôle (ou aux deux), sans risquer un vrai drone ni un vrai tournage.

Vous tenez une manette, un drone vole autour d'un sujet (un skieur, une voiture, un vététiste…), et votre travail est de le garder bien cadré, de façon fluide.

> Projet réalisé avec le moteur Godot 4.7. Pour Windows 64 bits, macOS et Linux (Debian).

---

## Ce qu'on y fait

### Session d'entraînement (1 joueur)
Le drone vole tout seul autour du sujet. **Vous gérez uniquement la gimbal** : pan (gauche / droite), tilt (haut / bas) et roll. Une session dure environ une minute.

À la fin, vous recevez une **note sur 100** (et une lettre, jusqu'à S) :
- **Cadrage (45 %)** : le sujet reste-t-il dans le rectangle vert, sans toucher les bords ?
- **Fluidité (35 %)** : vos mouvements sont-ils doux, sans à-coups ?
- **Suivi (20 %)** : retrouvez-vous vite le sujet quand vous le perdez ?

Votre meilleur score est enregistré pour chaque sport. Vous pouvez revoir et rejouer vos sessions dans « Historique et replays ».

**Les sports** : ski alpin (slalom), ski de descente (3 km et 1 000 m de dénivelé façon Streif ou Bellevarde : un mur de départ à 70 %, de grands murs, des sauts de 50 m, une porte à chaque virage, plus de 130 km/h — voir [docs/ski_descente.md](fpv-gimbal-trainer/docs/ski_descente.md)), ski freeride (une grande face raide façon Freeride World Tour : barres rocheuses à sauter ou à passer par un couloir, tout-droit, virages serrés, vitesse qui change sans cesse : le plus dur à filmer), circuit de course (un tour complet du Nürburgring, voir plus bas), voiture sur la Départementale, voiture sur route de montagne. Chaque session est générée avec un trajet différent.

*Le trail et le VTT de descente sont temporairement retirés du menu (`in_menu = false` sur leur fiche). Ils restent dans le catalogue : les sessions déjà enregistrées se rejouent, et il suffit d'une ligne pour les remettre.*

**Le circuit de course.** Le Nürburgring (Grand-Prix-Strecke) réduit de moitié : 2,6 km, 15 virages, 20 m de dénivelé, stands, tribunes, pont Dunlop et forêt de l'Eifel. Une GT lancée fait **un tour complet en 1 min 30**. Sa vitesse n'est pas dessinée à la main : elle sort d'une **simulation de tour** de vraie voiture (appui aérodynamique, cercle d'adhérence, motricité, traînée, pente), le même modèle que les logiciels de temps au tour — à l'échelle 1 il donne 2'03 pour une GT3 et 2'12 pour une GT4, les vrais temps de ces catégories. Gros freinages avant le Castrol-S et la Dunlop-Kehre, relance dans la Mercedes-Arena, pleine charge dans le Schumacher-S : chaque changement de vitesse a une cause visible sur la piste. Détails : [docs/circuit.md](fpv-gimbal-trainer/docs/circuit.md).

**Les mouvements du drone** (au choix, ou au hasard) :

| Mouvement | Ce que fait le drone |
|---|---|
| Suivi latéral, poursuite arrière | À côté du sujet, ou derrière lui |
| Face au sujet | Recule devant le sujet en le filmant de face |
| Dévoilement | Le sujet est caché derrière un obstacle, puis découvert |
| Orbite | Tourne autour du sujet |
| Survol rapide | Croise le sujet de près, à grande vitesse |
| Entrée + orbite, Plongeon, Chorégraphie *(Expert)* | Figures de cinéma FPV, voir plus bas |

**Six niveaux de difficulté.** Plus le niveau monte, plus le drone est proche et plus il va vite. Le niveau 1 ne demande qu'un seul axe à la fois (pan ou tilt). À partir du niveau 3, il faut gérer les deux ensemble. Le drone vole toujours de façon fluide : la difficulté vient du mouvement, pas de coups de volant.

**Un drone qui vole comme un vrai.** Le drone a une masse : il prend du retard et déborde un peu quand la trajectoire change vite, s'incline pour accélérer, s'enfonce légèrement dans les virages serrés avant que le pilote ne le rattrape, et n'est jamais exactement sur sa ligne (les petites corrections permanentes d'un pilote FPV). En attendant le départ, il fait du stationnaire, jamais parfaitement immobile.

**Le niveau 6 – Expert** est conçu comme un vrai entraînement de cadreur : le drone s'éloigne puis revient à toute vitesse pour s'enrouler autour du sujet, plonge dessus, le croise face à face, enchaîne les figures, et passe à quelques mètres du sujet. Le sujet passe de minuscule à plein cadre en quelques secondes.

**Quatre optiques** : 24, 35, 50 et 85 mm, avec le vrai champ de vision d'un capteur plein format filmant en 16:9 (36 × 20,25 mm, type Sony FX3 / FX6) : 24 mm = 74° × 46°, 35 mm = 54° × 32°, 50 mm = 40° × 23°, 85 mm = 24° × 14°. Plus l'optique est serrée, plus le cadrage est difficile.

### Mouvements (exercices de figure)
Un onglet à part, à côté d'*Entraînement* et de *Bac à sable*. Ici, **une seule figure de drone, répétée du début à la fin**, autour d'un sujet qui ne fait rien d'autre qu'avancer tout droit : tout ce qui n'est pas le geste à apprendre est enlevé. Cinq figures — **orbite**, **spirale vers l'intérieur**, **reveal tilt bas vers haut**, **flyby par derrière** (le drone rattrape le sujet en passant derrière lui et ressort de l'autre côté), **vertical tilt** (il passe juste au-dessus, presque perpendiculairement, et il faut mélanger tilt et pan).

La progression se fait d'abord sur la **vitesse du sujet** : immobile, puis marche, course, 32 km/h. La figure, elle, ne change pas d'un pas à l'autre. Chaque carte montre la figure dessinée, et la page de réglages la montre **en vol, en boucle** — pas une vidéo, mais la trajectoire que le drone va réellement suivre, replanifiée quand on change de niveau. Détails : [docs/mouvements.md](fpv-gimbal-trainer/docs/mouvements.md).

### Mode 2 joueurs
Un joueur **pilote** le drone en mode acro (manette FPV, sans stabilisation, comme en vrai). L'autre tient la **gimbal**. Le pilote voit sa vue FPV en incrustation, ou sur un second écran. Les deux sont notés, et vous obtenez un score d'équipe.

### Bac à sable
Un monde ouvert, sans chrono ni score. Deux terrains au choix :
- **Campagne** : 1,6 × 1,6 km avec un village, des fermes, une rocade, des voitures, des camions, des cyclistes, des piétons, et un avion et un hélicoptère dans le ciel.
- **Circuit** : le Nürburgring à l'échelle ½, avec **neuf voitures de course** de six classes (GT3, GT4, tourisme, historique, GT de route, safety car) qui tournent à leur propre rythme, se rattrapent et se doublent toutes seules.
- **Sans manette, ou avec une seule** (celle de la gimbal) : le drone décolle tout seul et vole de façon aléatoire mais fluide dans toute la carte. C'est idéal pour régler sa gimbal et filmer ce qui passe.
- **Avec une 2e manette** : vol acro libre.
- **Au clavier** : vol assisté.

---

## Ce qu'il vous faut

- **Windows 64 bits**, ou **macOS** 11+ sur Intel et 13+ sur Apple Silicon (binaire universel), ou **Linux 64 bits** (testé sur Debian)
- Une **carte graphique compatible Vulkan** (la plupart des cartes de moins de 8 ans). Sur Mac, le rendu passe par Metal.
- Une **manette**, de préférence. Le clavier fonctionne aussi. Pour jouer à deux, il faut deux manettes.

## Installation

### Windows

1. Téléchargez les deux fichiers de la dernière version dans l'onglet **Releases** :
   `FPV_DUALOP_vX.Y.exe` et `FPV_DUALOP_vX.Y.pck`.
2. Mettez-les **dans le même dossier**.
3. Lancez le fichier `.exe`. Il n'y a rien d'autre à installer.

> Windows peut afficher un avertissement « SmartScreen » au premier lancement, car le programme n'est pas signé. Cliquez sur « Informations complémentaires » puis « Exécuter quand même ».

### macOS

1. Téléchargez `FPV_DUALOP_vX.Y_macOS.zip` et décompressez-le.
2. L'application n'étant ni signée avec un compte développeur Apple ni notariée, macOS la refusera au premier lancement : **clic droit sur l'application → Ouvrir**, puis confirmer. À faire une seule fois.
3. Si macOS la dit « endommagée », retirez la mise en quarantaine dans un Terminal :
   `xattr -dr com.apple.quarantine /chemin/vers/fpv-gimbal-trainer.app`

> L'application s'appelle `fpv-gimbal-trainer.app` : c'est le nom interne du projet, et le renommer déplacerait le dossier des scores et de l'historique.

### Linux (Debian)

1. Téléchargez les deux fichiers de la dernière version dans l'onglet **Releases** :
   `FPV_DUALOP_vX.Y.x86_64` et `FPV_DUALOP_vX.Y.pck`.
2. Mettez-les **dans le même dossier**.
3. Rendez le premier exécutable, puis lancez-le. Il n'y a rien d'autre à installer :
   `chmod +x FPV_DUALOP_vX.Y.x86_64 && ./FPV_DUALOP_vX.Y.x86_64`

> Le build Linux est nouveau (v2.3) et n'a été essayé que sur Debian. Les retours sont les bienvenus.

## Premiers pas

1. Sur l'accueil, cliquez sur **JOUER**.
2. Choisissez **Entraînement** (ou **Bac à sable** pour le vol libre), puis un **terrain** (touches 1 à 8).
3. Réglez le **mouvement du drone**, le **niveau** et l'**optique**. Au début : suivi latéral, niveau 1 ou 2, 24 mm.
4. **LANCER** (ou Entrée). Un compte à rebours de quelques secondes laisse le temps de s'installer.
5. Gardez le sujet dans le rectangle vert. À la fin, regardez votre note, et rejouez pour la battre.

Quand une version plus récente existe sur GitHub, un bandeau « Une nouvelle version est disponible » apparaît en haut de l'accueil, avec un lien de téléchargement et une croix pour le fermer. La vérification se fait une fois par lancement ; sans réseau, rien ne s'affiche.

Le menu se pilote aussi au clavier ou à la manette (flèches, Entrée, Échap pour revenir en arrière). Après une session, il rouvre directement la page de réglages de cette session, pour rejouer en un clic.

Pour changer les réglages de manette, de son et de graphismes : tuile **Paramètres** de l'accueil (ou Échap > Son / Échap > Graphismes en jeu).

## Commandes

| Action | Manette | Clavier |
|---|---|---|
| Pan / tilt | Sticks de la gimbal | Flèches ou WASD (en 2 joueurs et au bac à sable : WASD seulement) |
| Tilt de la caméra du drone (2 joueurs, bac à sable) | – | Flèche haut / bas |
| Roll | Selon votre configuration | Q / E |
| Sensibilité gimbal (lent / moyen / rapide) | – | 1 / 2 / 3 (ou menu Échap > Gameplay) |
| Grille des tiers | – | G |
| Masquer l'affichage | – | F1 |
| Pause | – | Échap |
| Recommencer | – | Entrée |

Dans le bac à sable : **M** change de mode de vol (auto, clavier, acro), **Retour arrière** ramène le drone sur la place du village. Sur l'accueil : **R** lance une session aléatoire.

**Configurer ses manettes** : menu « Paramètres » → « Configuration manette ». Vous pouvez y choisir la manette de la gimbal et celle du pilote, affecter chaque axe, inverser, régler la zone morte et l'expo.

**Radios RC (manettes USB génériques) sur macOS** : macOS peut confisquer une radio pour son propre système de manettes (GameController / MFi), qui l'empêche de répondre bien qu'elle apparaisse dans la liste. Le build macOS exporté désactive ce comportement automatiquement (aucune manip). Si vous lancez le projet depuis l'éditeur Godot — toujours **en fenêtre séparée** : la fenêtre de jeu intégrée à l'éditeur ne reçoit pas les manettes sur macOS — faites une fois, dans un Terminal, `launchctl setenv SDL_JOYSTICK_MFI 0`, puis relancez l'éditeur.

**Vue d'ensemble avant chaque niveau** (1 ou 2 joueurs) : une caméra vole juste au-dessus du terrain, derrière la tête d'un trait animé qui se dessine le long du chemin que va suivre le sujet (départ, arrivée, sauts ; le reste de la ligne apparaît en transparence), pour comprendre la ligne à filmer. Elle dure de 10 à 20 secondes selon la longueur du parcours ; **Entrée** la passe. Elle n'est pas rejouée quand on recommence le même niveau.

**Compte à rebours** : le 3 - 2 - 1 avant le départ s'affiche en grand au milieu de l'écran (puis « GO »), pour que le cadreur soit prêt.

**Vue du drone** : en 1 joueur, une petite incrustation en bas à droite montre ce que voit la caméra FPV du drone (dans l'axe du nez), pour savoir dans quelle direction il regarde. Elle se désactive dans Échap > Gameplay (« Vue du drone »). Le drone y vole nez en bas, d'autant plus qu'il va vite, comme un vrai multirotor qui lutte contre l'air ; l'angle de sa caméra est réglé d'avance pour la vitesse et la pente de la session, et l'image a la courbure d'un objectif FPV. Cette inclinaison ne sert qu'à l'image : le vol et les replays n'en dépendent pas. L'image est stable, sans bascule brutale, et le stationnaire de l'attente du départ reste à ±1-2°, comme à la main.

**Conseil pour le niveau Expert** : réglez la sensibilité gimbal sur Rapide (menu de la session, ou Échap > Gameplay). Les croisements demandent des pointes de plus de 100 °/s.

---

## Graphismes

Quatre niveaux de qualité (Basse, Moyenne, Haute, Ultra) et un **flou de mouvement** réaliste, par objet : le décor file derrière un sujet net, comme sur une vraie caméra. Si le jeu est lent sur votre machine, baissez la qualité ou l'**échelle de rendu** (agrandissement AMD FSR) dans « Paramètres » ou pendant la partie (Échap → Graphismes). Chaque détail se règle aussi à part (ombres, anticrénelage, herbe, spectateurs…), comme la synchro verticale, la limite d'images/s, le mode plein écran, la luminosité, le contraste, la saturation, les effets de caméra (vignettage, aberration, grain), et l'affichage en jeu (opacité et taille des infos, couleurs du cadre, dont une palette pour daltoniens).

- **Ambiances** : plein jour, matin, fin de journée, temps couvert, chute de neige (sur la neige), ou au hasard. Elles se choisissent sur la page de réglages de la session (ligne « Ambiance »).
- **Athlètes animés** : le coureur passe de la marche au sprint, le vététiste pédale sur un vrai VTT. Le **skieur** est posé image par image à partir du virage qu'il fait et de **celui qui arrive** : il s'écrase et s'angule dans la courbe, puis se grandit, balance le bâton en avant et traverse les genoux une bonne demi-seconde **avant** que ses skis ne changent de direction — de quoi anticiper le virage rien qu'en le regardant. Il porte une vraie tenue de ski (veste, pantalon, moufles, casque intégral et masque) avec un **dossard blanc devant et derrière**, repère facile à garder dans le cadre, et laisse deux traces continues dans la neige et un nuage de poudreuse.
- **Voitures sur leur suspension** : la caisse se penche vers l'extérieur du virage, plonge au freinage et s'accroupit à l'accélération, les roues avant braquent dans la courbe et les feux arrière s'allument au freinage — autant d'indices qui annoncent la trajectoire avant que la voiture ne l'ait changée.
- **Décors vivants** : public, drapeaux et banderoles sur la descente ; fermes, champs labourés et blés mûrs sur la Départementale ; parois rocheuses et massifs sur la route de montagne ; rayons de lumière dans la forêt (qualité Ultra).
- **Végétation, roche et voitures retravaillées (v2.3)** : les épicéas ont de vraies branches photographiées qui retombent, avec de la neige en tas sur le dessus ; les feuillus fourchent et ont un houppier en lobes ; les falaises et les rochers sont photographiés et vus de tous les côtés ; les montagnes lointaines montrent des faces rocheuses et des champs de neige au lieu d'un moucheté ; l'herbe forme un gazon continu ; les voitures ont des flancs galbés, un capot bombé et des passages de roue creusés dans la caisse. Le coût est d'environ +11 à +16 % de temps de rendu : si c'est trop lent, baissez la qualité (voir plus haut).
- **Rendu caméra** : vignettage, légère aberration chromatique, grain et **profondeur de champ**, comme une vraie
  optique. Le flou n'est pas décoratif : ce sont les vraies limites de netteté de l'optique choisie, à f/2. À 85 mm
  le sujet se détache du fond ; à 24 mm tout est net à partir de 6 m et rien ne se détache jamais — c'est la vraie
  raison de changer d'optique. La mise au point est *tirée* vers le sujet, comme un pointeur suit sa molette.
- **Sols photographiés** : par-dessus les couleurs procédurales, une couche de détail tirée de sets PBR CC0
  (ambientCG). La neige a enfin une croûte ; sur l'asphalte le gain est marginal, le procédural y faisait déjà le
  travail.

## Son

Le son est fait de **boucles empilées et mélangées en direct**, pilotées par ce que fait le sujet. Une seule prise
étirée au pitch sonne toujours comme une seule prise étirée : ici le moteur fond trois boucles l'une dans l'autre
selon le régime, le vent du drone en superpose trois selon la vitesse. Chaque boucle vient d'un fichier
(`assets/audio/`) s'il y en a un, sinon d'une boucle calculée — le jeu tourne donc sans aucun fichier audio.

- **Le sujet** sonne depuis l'endroit où il est, en 3D, avec effet Doppler : la note du moteur **tombe au moment où
  la voiture passe sous le drone** — c'est le signal pour lancer le panoramique. Les voitures ont une boîte
  6 vitesses, et comme les trois boucles moteur suivent ce régime, c'est le timbre qui retombe à chaque rapport,
  pas seulement la hauteur. Les skis ont leurs carres : fin et clair en carving, large et fort en dérapage,
  c'est-à-dire exactement quand le skieur ralentit.
- **Le drone** n'est pas une source 3D : on est assis dessus. Ses hélices montent quand il accélère ou qu'il monte,
  son vent suit sa vitesse. En entraînement, en 2 joueurs et au bac à sable.
- Trois volumes séparés (général, sujet, drone) dans **Paramètres > Son** ou **Échap > Son** en jeu : on peut
  couper le drone pour n'écouter que le sujet. Détails : [docs/son.md](fpv-gimbal-trainer/docs/son.md).

## Limites connues

- Les athlètes sont des **mannequins animés**, sans visage ni vêtements détaillés.
- Le vol acro à deux manettes n'a pas encore été testé sur tous les modèles de manette.
- Le niveau Expert a surtout été validé en simulation. Vos retours sont les bienvenus.

## Pour aller plus loin

- Ajouter un sport, régler la difficulté : [docs/ajouter_un_sport.md](fpv-gimbal-trainer/docs/ajouter_un_sport.md)
- Les exercices de mouvement : [docs/mouvements.md](fpv-gimbal-trainer/docs/mouvements.md)
- Le mode 2 joueurs : [docs/mode_2_joueurs.md](fpv-gimbal-trainer/docs/mode_2_joueurs.md)
- Le bac à sable : [docs/bac_a_sable.md](fpv-gimbal-trainer/docs/bac_a_sable.md)
- Le circuit du Nürburgring : [docs/circuit.md](fpv-gimbal-trainer/docs/circuit.md)
- Le ski de descente : [docs/ski_descente.md](fpv-gimbal-trainer/docs/ski_descente.md)
- La Départementale : [docs/departementale.md](fpv-gimbal-trainer/docs/departementale.md)
- Les graphismes : [docs/graphismes.md](fpv-gimbal-trainer/docs/graphismes.md)
- Le son : [docs/son.md](fpv-gimbal-trainer/docs/son.md)
- Performances mesurées et pistes d'optimisation : [docs/optimisation.md](fpv-gimbal-trainer/docs/optimisation.md)
- L'historique des versions : onglet **Releases**

Le code source est dans le dossier `fpv-gimbal-trainer/` (projet Godot 4.7).

## Crédits

- Mannequin animé des athlètes : « Universal Animation Library » de [Quaternius](https://quaternius.com), licence CC0 (domaine public).
- Détail des sols et de la roche : sets PBR Asphalt033, Snow010A, Grass004 et Rock030 d'[ambientCG](https://ambientcg.com),
  licence CC0 (domaine public), réduits et empaquetés en une image par surface (voir `assets/ground/LICENSE_ambientCG_CC0.txt`).
- Végétation : « Fir Tree 01 » de [Poly Haven](https://polyhaven.com/a/fir_tree_01), « LeafSet005 » et « Bark012 »
  d'[ambientCG](https://ambientcg.com), licence CC0, assemblés en branches et en bouquets (voir `assets/foliage/LICENSE_CC0.txt`).
- Tracé du circuit : d'après le plan « Nürburgring - Grand-Prix-Strecke » de [Wikimedia Commons](https://commons.wikimedia.org/wiki/File:N%C3%BCrburgring_-_Grand-Prix-Strecke.svg), aplati puis re-parcouru à courbure bornée (voir [docs/circuit.md](fpv-gimbal-trainer/docs/circuit.md)).
- Moteur : [Godot Engine](https://godotengine.org) (licence MIT).
