-- Le catalogue du dehors : l'ordre des rubriques, l'objet qui sert d'image a chacune, un nom court si besoin, et ce qu'on n'y montre pas.
return {
  rubriques = {
    { "Nature", "coco" }, { "Maisons", "m_cygne" }, { "Coin repos", "d_banc" }, { "Lumières", "d_lcygne" },
    { "Chemins", "d_pont" }, { "Dallages", "d_dmosa" }, { "Jardin", "d_brouette" }, { "Eau", "d_fontaine" },
    { "Plage et camping", "d_parasol", "Plage" }, { "Tropical", "d_tikibar" }, { "Fête", "d_arche" }, { "Cinéma", "d_projo" },
    { "Aire de jeux", "d_toboggan" }, { "Jeux", "j_canards" }, { "Musique et rêve", "d_manege", "Musique" },
  },
  -- pour remettre un objet : l'enlever d'ici
  retire = {
    t_etoile = "se trouve en mer", t_conque = "se trouve en mer", t_nacre = "se trouve en mer",
    t_huitre = "se trouve en mer", t_turquoise = "se trouve en mer", t_coffre = "se trouve en mer",
    f_citron = "à planter, étape 6", f_goyave = "à planter, étape 6", f_papaye = "à planter, étape 6",
    f_carambole = "à planter, étape 6", f_pain = "à planter, étape 6", f_cacao = "à planter, étape 6",
    arche = "double de l'arche de roses", stand = "double du stand de limonade",
    table = "double de la table du goûter", couronne = "décor des fêtes de Swaalia 1",
  },
  -- seuls objets dont les images sont de vrais modeles au choix (ailleurs : des images d'animation)
  modeles = { fleur = 1, buisson = 1, ballons = 1, fanions = 1, arche = 1, stand = 1, table = 1, couronne = 1 },
}
