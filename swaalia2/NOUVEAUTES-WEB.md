# Nouveautés du jeu web à reprendre dans Swaalia 2

Demande d'Annabelle, le 29 décembre 2026 : donner à la session qui s'occupe de Swaalia 2 (branche `console-r36s`, dossier `swaalia2/`) la liste de ce qui a été ajouté au jeu web.

- État du jeu web : **version 1028**, branche `main`.
- Swaalia 2 a été comparé au web le 29 décembre 2026 par recherche de mots dans ses fichiers : rien sur Flora, le jardin, le compost ni les animaux de compagnie. Son fichier `reference/ile_web.js` date d'avant tout cela : relire plutôt `game.js` de `main`.
- **Swaalia 1 console (`gamedata/`) n'est pas concerné** : ces nouveautés ne sont pas pour lui.
- Les noms écrits en `code` sont à chercher dans `game.js` de `main`, et les images dans `assets/` de `main`. Les règles ci-dessous résument le code ; en cas de doute, le code a raison.
- Jours : le web compte `mini.dayNo` à partir de 0 (0 = lundi, 6 = dimanche). Swaalia 2 compte à partir de 1 (dimanche = jours 7, 14, 21).

## Ordre conseillé

1. Jardinières et arrosage. 2. Animal de compagnie. 3. Compost. 4. Tomba le dimanche. 5. Flora, fleurs rares et vases. 6. Le reste.
Le compost a besoin des jardinières ; Tomba a besoin du compost.

## 1. Jardinières et arrosage (v1018, v1019)

Code : `JA_MAX`, `jaFait`, `jaStep`, `jaDraw`, `jaPose`, `jaCueille`, `jaRend`.
Images : `assets/ile/d/jabac*` (jardinière, 3 trous), `jacarre*` (carré de terre) ; `_t` = terre mouillée, `_z` = zones de couleur. Plantes : `assets/ile/p/c0..c3` (graine à pousse), `b_*` (boutons), puis la fleur. Gestes de Myah : planche `walkcan` (`dig1..9`, `seed1..9`, `pour1..9`), placement dans `MY.walkcan`.

- 20 jardinières au plus. Vue de profil possible.
- Pas de menu pour arroser : Myah creuse à la pelle, sème, arrose, et ça pousse sous nos yeux.
- Deux jours : arroser le premier jour, arroser le deuxième, prêt le lendemain. Un seul arrosage utile par jour.
- Étapes `o.st` : 0 graine, 2 pousse, 4 bouton, 5 prêt. `o.aj` = dernier jour arrosé, `o.pl` = ce qui est semé.
- Huit fleurs des champs : tournesol, cosmos, lavande (`brin`), myosotis, œillet d'Inde (`souci`), zinnia, marguerite, œillet. On peut aussi semer les légumes de l'île du Cygne, avec leurs graines.
- Maman envoie un premier sachet de 6 graines de chaque légume, une seule fois.
- L'arrosoir rejoint les outils dès la première jardinière. La récolte se fait au panier.
- Personne ne marche sur une jardinière. Ranger un bac rend les graines ou la récolte.

## 2. L'animal de compagnie (v1023 à v1026)

Code : `petStep`, `petDraw`, `petMenu`, `petDemande`, `petAtelier`, `petGenre`, `PET_I` (numéros des images), `PET_GR` (tailles), `PET_NP` (découpes du mobilier).
Images : `assets/ile/pet/chien.webp`, `chat.webp` (cases de 216 x 140, 10 par ligne, pieds à 4 px du bas), `_z` pour les couleurs, `robes_*`, `croquettes.webp`, `sac.webp`. Mobilier : `assets/ile/d/petnic*`, `petpan*`, `petlit*`, `petgam*`, `petduo*`, `peteau*` ; `petgamv0` et `petduov0` = gamelles vides.

Arrivée :
- Au 7e jour sur l'île, Maman demande si Myah veut un animal. Oui, ou pas maintenant : elle peut le redemander plus tard.
- Choix chien ou chat, 6 pelages chacun, couleurs au choix, nom. Il arrive le lendemain matin sur le bateau de Zyno.
- À l'arrivée : « Biscuit est… » avec les logos ♂ **Un mâle** et ♀ **Une femelle** (pas « garçon » ni « fille »). Toutes les phrases suivent : il/elle, arrivé/arrivée. Se change dans « Nom et couleurs ».
- Maman offre une semaine de croquettes, la niche ou la litière, les gamelles et le bac à compost. Le mobilier brille dans le catalogue, avec le message « Il y a du mobilier pour ton animal dans le catalogue ! ». C'est l'enfant qui le place.
- Le panier est posé dans la maison de Myah, à droite du canapé, derrière l'échelle.

Vie de tous les jours :
- Il se promène seul. Promenade avec Myah seulement par « Se promener », sans laisse, avec un bouton pour finir. Fin automatique à 20 h.
- Il dort de 20 h à 8 h : le chien dans sa niche, le chat dans la maison. Siestes dans son panier.
- Un repas par jour. Un paquet = **7 portions**, 5 coquillages chez Kykah. La gamelle est vide : on la touche, « Remplir pour Biscuit ? », une portion part, il vient manger quand il en a envie, puis elle redevient vide. Sans gamelle : « Donner à manger » dans son menu.
- Quand il ne reste que 2 portions, Maman écrit une fois pour conseiller d'aller chez Kykah.
- Besoins une fois par jour, promené ou non : dehors sous un petit nuage, ou dans la litière pour le chat. Rien ne s'accumule si on oublie.
- Myah ramasse avec des gants jaunes (images `ram1..6`), porte le sac, et le met au compost (`dep1..11`).

À respecter : proportions justes par rapport à Myah et aux meubles, couleurs pas trop vives, et **l'arrière du corps passe derrière le bord du mobilier**, jamais par-dessus.

## 3. Le compost (v1027)

Code : `coSt`, `coMet`, `coFait`, `coDemande`, `coNourrit`, `coGeste`. Image : `assets/ile/d/compo*`.
Sauvegarde : `ile.co = { n: en cours, d: jour, t: terre prête, te: terre sur soi, fa: fleurs fanées, don, vu, j, a }`.

- On y met le sac de l'animal (1 portion) et les fleurs fanées (3 fleurs = 1 portion). La bonne terre est prête le lendemain, 12 portions au plus.
- Myah prend la terre à la pelle, puis touche une jardinière semée : « Nourrir la terre ? ».
- Une jardinière nourrie (`o.ng`) pousse en **un jour au lieu de deux**. Il faut toujours l'arroser.
- Des miettes de compost se voient sur la terre nourrie.
- Message : « Waouh, la belle terre ! » (surtout pas « Miam »).

## 4. Tomba le jardinier (v1027, v1028)

Code : `tomVient`, `tomBonjour`, `tomAide`, `tomTache`, `tomSuit`, `tomDraw`, `TOM_A`.
Image : `assets/ile/hab/arro_k_tomba.webp`, 30 images de 138 x 225, 10 par ligne ; `TOM_A.p` donne la pomme de l'arrosoir sur chaque image, `tomN` l'ordre des images.

- Le dimanche entre 13 h 30 et 16 h, il arrive par le bateau de Zyno et repart à 19 h. Il faut une jardinière ou un bac à compost.
- Première visite : il explique le compost, donne 2 portions, et offre le bac si Myah n'en a pas. Ensuite : « Pense à utiliser ton compost pour nourrir la terre. »
- « M'aider au jardin », une fois par jour : il arrose chaque jardinière qui a soif et le compost, dont la terre est prête tout de suite, avec 1 portion en plus.
- Il doit garder la même taille en marchant et en arrosant. Si son image n'est pas prête, il attend.

## 5. Flora, fleurs rares et vases (v988 à v1017)

Code : `fluStep`, `fluJour`, `fluVente`, `fluBoutique`, `fluCompo`, `FLU_F` (24 fleurs, prix, anecdotes), `VA_T` (20 vases), `VA_F`, `VA_J`.
Images : `assets/ile/fl/`, `assets/fleurs/` (`f_*` fleur, `x_*` fanée, `v_*` vase).

- Le lundi et le jeudi de 8 h à 17 h, elle pose son étal sur la plage. Quatre fleurs rares par visite ; les 24 passent en trois semaines.
- Elle vend dix vases en plus et fait des compositions, aussi avec les fleurs de Myah.
- En vase, une fleur reste belle 2 jours, puis elle fane.
- L'étal est opaque, ne touche jamais la mer et ne se pose pas sur les maisons.

## 6. Étals voyageurs (v1009)

Code : `AMB`, `ambJ`. Images : `assets/ile/fl/e_*`, `d_*`, `nuage_*`.
Kykah mardi et vendredi, Koki mercredi et samedi, Papa dimanche, de 8 h à 17 h. Leur boutique est fermée pendant ce temps.

## 7. Le reste, depuis le 28 décembre

- Bateau de Zyno qui amène et ramène les invités (`zbStep`, v971) ; visites surprises, deux personnes au plus (`imTick`, v969).
- Envies des habitants : deux habitants par semaine au plus (v983, v984) ; blagues, une par semaine (v986).
- Cascade, nichoir, lanternes, girouette, photomaton et cabane perchée avec son intérieur (v975 à v985).
- Voler sur l'île (v987). Talus à construire, avec escaliers (v991, `plaRt`).
- Maisons en chantier jusqu'à l'arrivée de l'habitant, puis paquet cadeau à frotter (v991 à v997). Maison ananas redessinée (v995, v996).
- Dallages et chemins redessinés (v973, v974). Vagues animées, cheminées et fumée (v962 à v966).
- Une fois par semaine, un habitant dépose un plat sur la table de la maison, et Myah mange assise (v1020 à v1022).

## Règles d'Annabelle, valables pour tout

- Objets toujours opaques. Seules les maisons s'estompent quand Myah est derrière.
- Tout reste recolorable.
- Personne n'apparaît ni ne disparaît sous les yeux de l'enfant.
- Pas de messages à répétition, et aucun message ni appel pendant un achat.
- **Jamais d'écran bleu ou vide** : garder l'écran de chargement tant que le lieu n'est pas prêt, quitte à attendre un peu.
- Vérifier les proportions à la taille du jeu, à côté de Myah.
- Textes en français correct, avec des phrases complètes (« Il aimerait bien se promener. »).
- On ne souhaite pas Noël.

## Pas encore fait, même sur le web

- La gamelle d'eau est seulement décorative.
