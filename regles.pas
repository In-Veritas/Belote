unit Regles;
{ Le texte des règles, affiché par le menu « Règles du jeu » dans les deux
  versions (Lazarus et navigateur). }
{$mode objfpc}{$H+}

interface

const
  TEXTE_REGLES =
    'La belote se joue à quatre, en deux équipes : tu joues avec Paul, ' +
    'en face de toi, contre Giovanni et Martiniel. On utilise un jeu de ' +
    '32 cartes, du 7 à l''as dans les quatre couleurs.' + #10#10 +

    'La distribution' + #10 +
    'Chacun reçoit 5 cartes (3 puis 2), et la carte suivante est retournée ' +
    'au milieu de la table.' + #10#10 +

    'Le choix de l''atout' + #10 +
    'Premier tour : chacun peut prendre la carte retournée (« Je prends »), ' +
    'et sa couleur devient l''atout, ou passer (« Une ! »).' + #10 +
    'Deuxième tour : si personne n''a pris, chacun peut choisir une autre ' +
    'couleur comme atout, ou passer. Si personne ne prend, on redistribue.' +
    #10 +
    'Le preneur ramasse la carte retournée et 2 autres cartes, les autres ' +
    'joueurs 3 cartes. Tout le monde a alors 8 cartes.' + #10#10 +

    'Le jeu' + #10 +
    'Le joueur à gauche du donneur commence. Il faut :' + #10 +
    '- fournir la couleur demandée si on peut ;' + #10 +
    '- à l''atout, monter (jouer plus fort) si on peut ;' + #10 +
    '- sinon couper avec un atout, et surcouper si un adversaire a déjà ' +
    'coupé ; si on ne peut pas surcouper, on joue quand même atout ;' + #10 +
    '- si ton partenaire est maître du pli, tu peux jouer n''importe quelle ' +
    'carte.' + #10 +
    'La carte la plus forte de la couleur demandée remporte le pli, sauf si ' +
    'quelqu''un a coupé : alors c''est l''atout le plus fort. Celui qui ' +
    'remporte le pli commence le suivant.' + #10#10 +

    'L''ordre et la valeur des cartes' + #10 +
    'À l''atout : valet (20), 9 (14), as (11), 10 (10), roi (4), dame (3), ' +
    '8 et 7 (0).' + #10 +
    'Hors atout : as (11), 10 (10), roi (4), dame (3), valet (2), 9, 8 et 7 (0).' +
    #10 +
    'Le dernier pli vaut 10 points de plus (le « dix de der ») : une donne ' +
    'vaut 162 points en tout.' + #10#10 +

    'Belote et rebelote' + #10 +
    'Le joueur qui a le roi et la dame d''atout dit « Belote » en posant le ' +
    'premier et « Rebelote » en posant le second : son équipe marque 20 points.' +
    #10#10 +

    'Le compte des points' + #10 +
    'L''équipe du preneur doit faire plus de points que l''autre. Si elle y ' +
    'arrive, chaque équipe marque ses points. Sinon, elle est « dedans » : ' +
    'l''autre équipe marque les 162 points. Une équipe qui remporte tous les ' +
    'plis fait « capot » et marque 252 points.' + #10 +
    'La première équipe à 501 points gagne la partie.';

implementation

end.
