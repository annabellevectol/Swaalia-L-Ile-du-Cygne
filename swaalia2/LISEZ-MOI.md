# Swaalia 2 : « L'île secrète de Myah » pour la R36S

Un jeu **à part**. Swaalia 1 reste dans `../gamedata/` : ne pas le modifier depuis ici.

Essayer : `love swaalia2/gamedata`. Test automatique : `SWA_TEST=1 love swaalia2/gamedata` (doit écrire « ESSAI OK ») et `SWA_TEST=activites love swaalia2/gamedata` (deux semaines de la vie des habitants, « ACTIVITES OK ») et `SWA_TEST=soir` (chacun rentre chez lui, « SOIR OK ») et `SWA_TEST=outils` (outils, arbres fruitiers, plongée, « OUTILS OK »), `SWA_TEST=jeux` (« JEUX OK » ; `SWA_PART=1` s'asseoir, `2` jeux de plein air, `3` feu, lampes, canapés) et `SWA_TEST=soiree` (pyjama party, « SOIREE OK » ; `SWA_PART=2` : avec le tipi) `SWA_TEST=carnet` (« CARNET OK ») et `SWA_TEST=console` (enregistrer, quitter, partie abîmée, manette et clavier ensemble, « CONSOLE OK »), `SWA_TEST=debut` (parties, prénom, maison, premier habitant, « DEBUT OK »), `SWA_TEST=invites` (téléphone et amis des îles, « INVITES OK » ; `SWA_PART=2` : d'autres amis) et `SWA_TEST=deco` (sections, plusieurs objets à la suite, « DECO OK »).

Pour la console : `sh swaalia2/faire-console.sh` prépare `console-swaalia2/`, à copier dans `ports` à côté de Swaalia 1. Le jeu y est en un seul fichier `.love` : la carte exFAT perd 128 Ko par petit fichier. Le lanceur `Swaalia2.sh` se sert du moteur LÖVE de PortMaster, sinon de celui de Swaalia 1, sans rien y écrire. Sauvegarde : `ports/swaalia2/conf/`, avec une copie de secours. Quatre parties : `ile` (la première), `partie2`, `partie3`, `partie4`.
Sauvegarde séparée (`swaalia2`).

## L'idée

Demande d'Annabelle : « ce sera un peu Animal Crossing like en gros », sur l'île libre.

Myah a son île à elle. Elle plante, cueille, ramasse, pêche, décore, et des habitants viennent s'y installer. On joue un petit moment chaque jour, sans danger, sans chrono, sans perdre. L'île devient ce que l'enfant en fait.

Nos propres personnages, noms, images et textes uniquement : on garde l'esprit, on ne copie rien d'Animal Crossing.

## Une journée

1. Le matin : les arbres ont poussé, il y a de nouveaux coquillages, une demande d'habitant, parfois quelqu'un au ponton.
2. La journée : cueillir, pêcher, attraper des papillons, plonger **dans la mer** (jamais dans l'étang), aller chez Monsieur Trouvetout, décorer.
3. Le soir : les habitants rentrent, lucioles, feu de camp, barbecue et cinéma (18 h à 21 h), pyjama party.
4. La nuit : Myah dort dans son lit, ou sous la tente.

Dans la base de départ, une minute du jeu dure une seconde (une journée = 24 minutes). C'est réglable.

## Ce qui est déjà dans le dossier

| Dossier | Contenu |
|---|---|
| `gamedata/main.lua` | base qui marche : marcher, caméra, 5 lumières du jour, catalogue avec prix, poser, retourner, changer de modèle, ranger, cueillir, ramasser, un habitant qui se promène et parle, sauvegarde |
| `gamedata/interieur.lua` | entrer dans les maisons, monter à l'échelle, aménager en simple |
| `gamedata/couleurs.lua` | repeindre une image par zones, et la palette (24 couleurs : ne jamais changer leur ordre) |
| `gamedata/murs.lua` | le fond d'une maison : façade repeinte, sols et murs choisis |
| `gamedata/habitants.lua` | les habitants dehors, leur journée et leurs activités, le visiteur du ponton |
| `gamedata/boutique.lua` | Monsieur Trouvetout : prix, promos, limites, offres |
| `gamedata/outils.lua` | panier, filet, canne, hache ; papillons, lucioles, poissons sous l'eau ; arbres fruitiers ; le sac de Myah |
| `gamedata/plongee.lua` | la plongée en mer : fond, poissons, coquillages, palourdes, coffre |
| `gamedata/jeux.lua` | s'asseoir, s'allonger, jeux de plein air, feu, lampes, petits mots, le film du cygne |
| `gamedata/soiree.lua` | pyjama party, barbecue, cinéma, intérieur de la tente et du tipi |
| `gamedata/debut.lua` | l'accueil : les quatre parties, le prénom, la forme de la maison |
| `gamedata/minijeux.lua` | le coffre à jouets de Myah et ses 9 mini-jeux, repris de Swaalia classique. Leurs images sont regroupées dans `assets/coffre.dat` (un fichier zip, ouvert au premier jeu). Test : `SWA_TEST=coffre`, avec `SWA_PART=1` (seule) et `SWA_PART=2` (à deux, à trois, surnoms), « COFFRE OK » |
| `gamedata/amis.lua` | les amis de Swaalia 1 et le téléphone |
| `gamedata/carnet.lua` | le carnet de collection, ses cadeaux, le cygne doré |
| `gamedata/demandes.lua` | ce qu'ils demandent, leurs mercis, les cadeaux |
| `gamedata/essai.lua` | le test automatique |
| `gamedata/donnees/*.lua` | toutes les données du jeu web (voir plus bas) |
| `gamedata/assets/ile/` | toutes les images de l'île en PNG/JPG, déjà réduites pour la console |
| `gamedata/assets/myah, npc3, ui, items, brico, anim` | copiés de Swaalia 1 : Myah et ses planches, villageois, icônes |
| `reference/ile_web.js` | le code web de l'île, à lire pour les détails (ne pas le lancer) |
| `PRIX.md` | tous les prix |
| `REGLES.md` | interactions, habitants, demandes, limites |

### Images de `assets/ile/`

- racine : `midi`, `apm`, `coucher`, `nuit`, `lever` : la même île à cinq heures. Décor de 1376 x 774 unités.
- `d/` objets du dehors, `t/` tente et tipi, `j/` jeux de plein air, `m/` maisons (0, 1, 2 : les vues), `k/` meubles, `r/` petits meubles, `i/` intérieurs des maisons, `f/` fond de la mer, `hab/` habitants, `n/` nage et surf de Myah, `p/` et `p2/` poissons et animaux de la mer, `act/` Myah avec ses outils, `kit/` et `tv/` boutique.
- dans `i/` : `_s` cache les cloisons, `_etage`, `_ram` et `_ech` repassent devant Myah (étage, rambarde, échelle).
- ailleurs : `assets/deco/` sols et papiers peints, `fleurs/` vases et bouquets, `piano/`, `ui/items/` et `ui/deco/` icônes, `audio/` musique et notes du piano.
- `..._z.png` : zones de couleur (rouge, vert, bleu = 1re, 2e, 3e zone de `zn`). On repeint la zone en gardant ombres et reflets. **Tout doit rester recolorable.**
- `hab/<qui>_<pose>` : `f` face, `p` profil, `d` dos, avec `m` = la marche, une planche de 12 à 16 images côte à côte (le compte est dans `habitants.lua`) ; `s` et `a` assis ou en attente, `j` content, `t` portrait.
- `hab/an_<qui>_<geste>` : 4 images côte à côte, de largeur égale. `hab/ac_...` : la pose fixe. `hab/dodo_...` : endormi.

### Données de `donnees/`

- `objets.lua` : 517 objets. `n` nom, `h` hauteur (**Myah = 60**), `r` encombrement, `v` images, `prix`, `rubrique`, `dedans`, `ac` ce qu'on peut y faire, `zn` zones à peindre, `st` où l'on s'assoit, `cx` centre, `lum` lumière la nuit, `sol` = se pose à plat.
- `carte.lua` : contours de la terre, du sable, de l'étang, du ponton ; papillons, poissons, trésors.
- `habitants.lua`, `invites.lua` : textes, goûts, demandes, planning.
- `prix.lua`, `maison.lua`, `gestes.lua`. Les tailles de `gestes.lua` sont celles des images web : **ici, les diviser par 2**.

## Règles à respecter

Console :
- écran 640 x 480, LÖVE 11, manette ; pas de webp (LÖVE 11 ne le lit pas) ;
- mémoire courte : ne jamais tout charger d'un coup. `img()` dans `main.lua` oublie les images les plus anciennes ;
- écriture : `assets/fonts/swa.ttf`, la même que le jeu web (Borel). Pas plus petite que 18.
- touches : écrire « A : jouer », `touches.lua` dessine la pastille de couleur (A rouge, B jaune, X bleu, Y vert, L1/R1 violet) ;
- noix de coco, coquillages, fleurs, poissons : jamais en toutes lettres ni en abrégé, mais l'icône et le nombre à côté (demande d'Annabelle). Écrire « [noix]12  [coq]4  [fleur]3  [poi]1 », `touches.lua` dessine l'icône. Aussi : `[pap]` papillon, `[luc]` luciole, `[perle]`, `[bois]`, et les fruits `[citron]`, `[goyave]`, `[papaye]`, `[carambole]`, `[pain]`, `[cacao]` ;
- aucun texte ne dépasse ni ne touche le bord de son cadre.

Goûts d'Annabelle, à suivre partout :
- **proportions** : toujours par rapport à Myah (60). Un adulte s'assoit sur un banc comme Myah, une porte la laisse entrer ;
- jamais d'objet en transparence : un anneau vert ou rouge suffit pour dire si la place est bonne ;
- animations fluides, pas trop rapides, au rythme de Myah ;
- les habitants ne gênent jamais Myah, ne se chevauchent pas, n'apparaissent et ne disparaissent pas à l'écran ;
- ils saluent seulement si Myah est en face d'eux ou leur parle ; pas de messages en rafale ;
- personne ne flotte ni ne s'assoit à l'envers ; les pieds touchent le sol ;
- sous la tente : seulement des enfants, ou les parents ;
- dans une maison, aucun meuble ne passe par-dessus le bord : il est derrière (la cuisine est coupée par `BORD`, dans `interieur.lua`) ;
- pas de Noël ;
- textes courts, en français simple, doux.

Aménager une maison doit rester **très simple** (demande d'Annabelle : « pour que ce soit pas une galère à placer ») :
- jamais de meuble à déplacer à la main dans une maison : un emplacement prévu par meuble (`donnees/emplacements.lua`), à la bonne place et à la bonne taille ;
- on choisit la section, le meuble, puis le modèle en images, montré tout de suite à sa place ; A l'installe ou le range, et on continue jusqu'à « fini » ;
- Y installe toute une collection d'un coup, 15 % de moins ;
- pour la suite (couleurs, sols, murs, lampes, petite déco, vases), garder la même idée : choisir dans une liste, le jeu place tout seul.

## Étapes proposées

1. **Fait.** Couleurs des objets, rubriques en images, tri du catalogue (`donnees/catalogue.lua` : la liste `retire` dit ce qui est caché et pourquoi).
2. **Fait.** Maisons : couleurs, sols et murs, berceau, dormir, se laver. Reste pour plus tard : lampes, petite déco, vases.
3. **Fait.** Le ponton : un habitant demande à venir, on place sa maison, il emménage le lendemain.
4. **Fait.** Demandes, cadeaux et planning des habitants.
5. **Fait.** Boutique de Monsieur Trouvetout (`boutique.lua`) : collections, promos, limites par jour, forme de la maison. Tous les prix du jeu passent par `boutique.lua` (`B.prix`, `B.payer`). Test : `SWA_TEST=boutique` (« BOUTIQUE OK »), à lancer sans ancienne sauvegarde.
6. **Fait.** Outils : panier, filet, canne, hache (`outils.lua`) ; arbres fruitiers ; plongée en mer (`plongee.lua`). `S.vu` compte déjà chaque poisson et papillon attrapé, pour le carnet de l'étape 8. Le bois, les papillons, les lucioles et les perles se gardent dans le sac : ils ne servent pas encore.
7. **Fait.** Lits, assises, jeux de plein air, feu, lampes (`jeux.lua`) ; barbecue, cinéma, tente, pyjama party (`soiree.lua`). Sauvegarde : `o.on` (feu allumé), `o.off` (lampe éteinte), `S.pyj` (les invités du soir), `S.ten` et `S.tenc` (les objets de la tente et leurs couleurs). Reste pour plus tard : la planche de surf, le piano touche par touche.
8. **Fait.** Le carnet de collection (`carnet.lua`), dessin validé par Annabelle. Sauvegarde : `S.vu` (combien de chaque), `S.rare` (trésors), `S.carn` (cadeaux ouverts). Le cygne doré est `t_trophee` (`assets/ile/d/statue_or.png`, la statue du cygne royal en doré).

## Ce qui n'est pas prêt

- Annabelle a lancé une première version sur sa R36S. Les nouveautés (parties, téléphone, sections) n'ont été essayées que sur ordinateur.
- Les objets « peints par l'atelier » (`t = "b"`) et « dessinés par le jeu » (`t = "p"` : lampadaire, dalle...) n'ont pas d'image toute faite : les premiers sont dans `assets/brico/` (`<nom>_1` à `_3`, zones `_z1` à `_z3`), les seconds sont à dessiner (voir `reference/ile_web.js`). Ils ne sont pas encore dans le catalogue de départ.
- `k/..._f.png` (le pied des lits, pour passer devant qui dort) est tout blanc : la transparence a été perdue à la conversion. On ne s'en sert pas.
