-- Les emplacements des maisons : un meuble par emplacement, deja a sa place et a sa taille.
-- Le cadre exact { x, y, largeur, hauteur } est dans objets.lua, champ « kit », pour chaque collection.
-- s : emplacement, n : nom, piece, p : profondeur (ordre de dessin), haut : a l'etage, m : modeles possibles
-- t = "sol" ou "mur" : pas de meuble, un motif de assets/deco pour la piece r
-- le berceau se place tout seul : a l'etage, ou dans le salon s'il y a deux lits
return {
  { s = "lit", n = "Lit", piece = "Chambre", p = 500, haut = true, m = { "lit", "litd" } },
  { s = "lit2", n = "Deuxième lit", piece = "Chambre", p = 481, haut = true, m = { "lit2", "litd2" } },
  { s = "chevet", n = "Chevet", piece = "Chambre", p = 400, haut = true, m = { "chevet" } },
  { s = "commode", n = "Commode", piece = "Chambre", p = 410, haut = true, m = { "commode" } },
  { s = "armoire", n = "Armoire", piece = "Chambre", p = 482, haut = true, m = { "armoire" } },
  { s = "berceau", n = "Berceau", piece = "Chambre", p = 491, haut = true, m = { "brc" } },
  { s = "canape", n = "Canapé", piece = "Salon", p = 745, m = { "canape" } },
  { s = "basse", n = "Table basse", piece = "Salon", p = 790, m = { "basse" } },
  { s = "biblio", n = "Bibliothèque", piece = "Salon", p = 700, m = { "biblio" } },
  { s = "fauteuil", n = "Fauteuil", piece = "Salon", p = 850, m = { "fauteuil" } },
  { s = "evier", n = "Évier et four", piece = "Cuisine", p = 845, m = { "evier" } },
  { s = "frigo", n = "Frigo", piece = "Cuisine", p = 790, m = { "frigo" } },
  { s = "bain", n = "Baignoire ou douche", piece = "Salle de bain", p = 790, m = { "bain", "dch" } },
  { s = "lavabo", n = "Lavabo", piece = "Salle de bain", p = 795, m = { "lavabo" } },
  { s = "wc", n = "Toilettes", piece = "Salle de bain", p = 805, m = { "wc" } },
  { s = "sol4", n = "Sol de la chambre", piece = "Sols et murs", t = "sol", r = 4 },
  { s = "mur4", n = "Murs de la chambre", piece = "Sols et murs", t = "mur", r = 4 },
  { s = "sol1", n = "Sol du salon", piece = "Sols et murs", t = "sol", r = 1 },
  { s = "mur1", n = "Murs du salon", piece = "Sols et murs", t = "mur", r = 1 },
  { s = "sol2", n = "Sol de la cuisine", piece = "Sols et murs", t = "sol", r = 2 },
  { s = "mur2", n = "Murs de la cuisine", piece = "Sols et murs", t = "mur", r = 2 },
  { s = "sol3", n = "Sol de la salle de bain", piece = "Sols et murs", t = "sol", r = 3 },
  { s = "mur3", n = "Murs de la salle de bain", piece = "Sols et murs", t = "mur", r = 3 },
}
