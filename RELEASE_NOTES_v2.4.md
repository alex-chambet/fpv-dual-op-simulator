# FPV DUALOP v2.4 — une vue drone crédible, un bac à sable qui vole comme en session, des chargements qui ne figent plus

La 2.4 refait l'**incrustation de la vue drone**, qui filmait surtout le ciel, donne au drone automatique du **bac à sable** la même inertie qu'en session, supprime les **gels de l'écran de chargement**, et retouche les montagnes, la neige damée et les chaussures de ski. La **bannière de mise à jour** s'affiche enfin.

## Téléchargement

- **Windows 64 bits** : `FPV_DUALOP_v2.4.exe` + `FPV_DUALOP_v2.4.pck`. **Gardez les deux fichiers dans le même dossier.**
- **macOS** : `FPV_DUALOP_v2.4_macOS.zip` — binaire universel, Intel (macOS 11+) et Apple Silicon (macOS 13+). Voir « Ouvrir sur macOS » ci-dessous.
- **Linux 64 bits** : `FPV_DUALOP_v2.4.x86_64` + `FPV_DUALOP_v2.4.pck`, dans le même dossier. Voir « Lancer sur Linux » ci-dessous.
- Carte graphique compatible Vulkan requise (rendu Forward+). Sur Mac, le rendu passe par Metal.

### Ouvrir sur macOS

L'application n'est pas signée avec un compte développeur Apple ni notariée : au premier lancement, macOS la refusera (« impossible de vérifier le développeur », ou « endommagée »). Deux façons de l'autoriser, après avoir décompressé l'archive :

- **Clic droit sur l'application → Ouvrir**, puis confirmer. À faire une seule fois.
- Ou, si macOS la dit endommagée, retirer la mise en quarantaine dans le Terminal :
  ```
  xattr -dr com.apple.quarantine /chemin/vers/fpv-gimbal-trainer.app
  ```

L'application s'appelle toujours `fpv-gimbal-trainer.app` : c'est le nom interne du projet, et le renommer déplacerait le dossier des scores et de l'historique.

### Lancer sur Linux

Un fichier téléchargé n'est pas exécutable : après avoir mis les deux fichiers dans le même dossier,

```
chmod +x FPV_DUALOP_v2.4.x86_64
./FPV_DUALOP_v2.4.x86_64
```

---

## Nouveautés

### La vue drone ressemble à une vraie caméra FPV

L'incrustation en bas à droite (1 joueur) montrait surtout du ciel. Le drone n'y penchait que pour accélérer : à vitesse constante il restait à plat, et sa caméra relevée de 25° visait au-dessus de l'horizon, en moyenne de 23 à 27° sur les sessions mesurées.

- **Le drone vole nez en bas**, d'autant plus qu'il va vite, comme un vrai multirotor qui lutte contre l'air. Au freinage, le nez se relève.
- **L'angle de la caméra est réglé avant le vol**, comme sur un vrai drone : de 0 à 25° selon la vitesse de croisière et la pente de la session. L'image suit maintenant la trajectoire : de +3 à +6° au-dessus de l'horizon sur le circuit, la route et le VTT, et elle suit la pente en freeride.
- **Rotations adoucies** dans les virages.
- **Rendu d'objectif FPV** : lignes courbées et bords un peu assombris.

Au départ arrêté, l'image montre encore du ciel sur les sessions rapides comme le circuit : la caméra est réglée pour la vitesse de croisière, comme en vrai.

Cette inclinaison ne sert qu'à l'image : **le vol, le cadrage demandé, les scores et les replays ne changent pas**. Coût : environ 0,25 ms par image (RTX 4070). L'incrustation se désactive toujours dans Échap > Gameplay (« Vue du drone »).

### Le drone automatique du bac à sable a l'inertie d'un vrai drone

En mode automatique, le drone du bac à sable était posé sur sa trajectoire et s'inclinait d'un angle calculé : il ne flottait pas comme celui des sessions. Il la poursuit maintenant avec **la même masse et les mêmes réglages qu'en session** (légères oscillations, turbulence, pompage), qui montent progressivement au décollage et à la reprise après un autre mode.

Mesuré sur 40 minutes de vol (deux cartes) : écart à la trajectoire prévue 0,3 m (p95), 0,5 m au plus ; inclinaison 20° (p95), 26° au plus ; aucune collision, jamais à moins de 3 m d'un obstacle. Le passage d'un mode de vol à l'autre ne fait plus basculer l'image d'un coup.

### Les chargements ne figent plus la fenêtre

Pendant la construction d'un niveau, l'écran de chargement restait immobile plusieurs secondes et Windows pouvait marquer le jeu « Ne répond pas ». Il se redessine maintenant en continu. Un second chargement de shaders, qui figeait le jeu 3 à 4 s juste après la construction, est fait avant.

Plus long blocage mesuré : 4 à 9 s avant, moins de 1 s après (RTX 4070, shaders déjà en cache). L'ordre de construction des niveaux est inchangé : les replays n'en sont pas affectés.

### Montagnes, neige damée et chaussures de ski

- **Montagnes lointaines** : elles paraissaient plates, couvertes du même motif en vermicelles. Leurs contreforts, couloirs et arêtes sont maintenant sculptés dans le relief ; la neige tient dans les creux, les crêtes sont dégarnies, le fond des couloirs est plus sombre. Environ 0,15 s de chargement en plus.
- **Piste damée** : les sillons dessinaient un éventail de lignes tirées à la règle. Chaque passage de dameuse a maintenant son décalage, et les sillons ondulent, s'effritent et disparaissent là où la neige est usée.
- **Chaussures de ski** : la pointe traversait le ski. Les chaussures sont maintenant fixées sur le ski, entre butée et talonnière, et chaque ski suit son pied (le ski intérieur avance en virage).

### Voitures

- **Les pneus étaient creux** : on voyait le flanc opposé à travers. Corrigé pour toutes les voitures.
- **Bac à sable « Circuit »** : les voitures tiennent sur leurs deux essieux. Sur une bosse, leurs roues pouvaient flotter jusqu'à 17 cm au-dessus de la route. Seule la caisse bouge maintenant sur ses suspensions (plongée au freinage, roulis en virage).

### La bannière « nouvelle version disponible » s'affiche

Elle ne s'affichait jamais : la demande partait avant que le menu soit prêt, et sa réponse était perdue. Elle apparaît maintenant **en bas de l'accueil**, sans cacher le titre, et sa croix la ferme jusqu'à la fermeture du jeu. Sans connexion, rien ne s'affiche et aucune erreur n'apparaît.

Les joueurs en 2.3 ou avant ne la verront pas pour cette version : c'est à partir de la 2.4 qu'ils seront prévenus des suivantes.

---

## Compatibilité

- **Les sessions du circuit enregistrées en 2.2 ou avant sont refusées au replay**, avec un message. Depuis l'adoucissement du profil de la piste en 2.3, elles rejouaient la voiture jusqu'à 4 m à côté. Les sessions du circuit enregistrées en 2.3 se rejouent normalement.
- Les replays des autres sports ne sont pas touchés.
- Les meilleurs scores, l'historique et les réglages sont conservés.

## Limites connues

- **Plantage signalé sur Mac au lancement de certains niveaux d'entraînement** (Apple M1 Pro, macOS 13.5 : le moteur échoue à compiler des shaders avec Metal). **Toujours pas corrigé dans cette version.** Si vous le rencontrez, envoyez le fichier `godot.log` (`~/Library/Application Support/Godot/app_userdata/fpv-gimbal-trainer/logs/`).
- **Les builds macOS et Linux n'ont pas été lancés sur leur machine d'origine** : ils sont produits depuis Windows (macOS en signature ad-hoc, non notarié).
- La nouvelle vue drone a été vérifiée sur le freeride, la route, le circuit et le VTT, pas sur tous les sports.
- Le mode 2 joueurs et le vol acro n'ont pas été retestés avec deux manettes physiques sur cette version.
- Le niveau Expert reste validé surtout en simulation.
- Les athlètes restent des mannequins animés, sans visage.
- Le trail et le VTT de descente restent retirés du menu ; leurs sessions enregistrées se rejouent.
